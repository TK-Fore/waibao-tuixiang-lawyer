#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
外包退项劳动争议金额计算器（劳动者方）
- 经济补偿 N / 违法解除 2N / N+1
- 浙江待岗工资差额（第一个周期按合同，之后按最低工资或 80%）
- 未休年假（另付 200%）
- 加班费
- 未签书面合同二倍工资（最多 11 个月）

免责：结果为测算，不构成法律意见；社平工资、最低工资、封顶口径以案发地官方公布为准。
"""

from __future__ import annotations

import argparse
import calendar
import json
from dataclasses import dataclass, asdict
from datetime import date
from typing import Optional


def parse_date(s: str) -> date:
    y, m, d = map(int, s.split("-"))
    return date(y, m, d)


def add_months(d: date, months: int) -> date:
    y = d.year + (d.month - 1 + months) // 12
    m = (d.month - 1 + months) % 12 + 1
    day = min(d.day, calendar.monthrange(y, m)[1])
    return date(y, m, day)


def service_period(start: date, end: date) -> tuple[int, int, int, float]:
    """Return (full_years, remaining_months, remaining_days, years_factor)."""
    if end < start:
        raise ValueError("解除日期不能早于入职日期")

    years = end.year - start.year
    anniversary = add_months(start, years * 12)
    if anniversary > end:
        years -= 1
        anniversary = add_months(start, years * 12)

    months = (end.year - anniversary.year) * 12 + (end.month - anniversary.month)
    anchor = add_months(anniversary, months)
    if anchor > end:
        months -= 1
        anchor = add_months(anniversary, months)
    days = (end - anchor).days

    if months >= 6:
        factor = float(years + 1)
    elif months > 0 or days > 0:
        factor = years + 0.5
    else:
        factor = float(years)

    return years, months, days, factor


@dataclass
class Result:
    mode: str
    monthly_wage: float
    service_years: float
    severance_base: float
    severance_n: float
    compensation: float
    standby_diff: float
    annual_leave_pay: float
    overtime_pay: float
    double_wage: float
    total: float
    notes: list[str]


def calculate(args: argparse.Namespace) -> Result:
    notes: list[str] = []
    wage = float(args.wage)

    years = 0
    months = 0
    days = 0
    factor = 0.0
    if args.start and args.end:
        years, months, days, factor = service_period(parse_date(args.start), parse_date(args.end))
        notes.append(f"工作年限：{years} 年 {months} 个月 {days} 天，折算 {factor:g} 个月工资。")
    elif args.years is not None:
        factor = float(args.years)
        notes.append(f"工作年限（手工）：{factor:g} 年。")

    base = wage
    cap_applied = False
    if args.avg_wage:
        cap = float(args.avg_wage) * 3
        if wage > cap:
            base = cap
            cap_applied = True
            if factor > 12:
                factor = 12.0
                notes.append("月工资超过社平 3 倍：按 3 倍封顶，年限最高 12 年。")
            else:
                notes.append("月工资超过社平 3 倍：按 3 倍封顶。")

    n = factor * base

    mode = args.mode
    if mode == "illegal":
        compensation = n * 2
        notes.append("违法解除：2N（劳动合同法第 87 条）。")
    elif mode == "lawful":
        compensation = n
        notes.append("合法解除/协商解除/被迫解除：N（第 46、47 条）。")
    elif mode == "lawful-no-notice":
        compensation = n + wage
        notes.append("第 40 条合法解除且未提前 30 日：N+1（代通知金按上月工资）。")
    elif mode == "none":
        compensation = 0.0
        notes.append("不主张经济补偿/赔偿金。")
    else:
        raise ValueError(f"未知 mode: {mode}")

    # 待岗差额
    standby_diff = 0.0
    if args.standby_months and args.standby_months > 0:
        min_wage = float(args.min_wage) if args.min_wage else 2660.0
        paid = float(args.standby_paid or 0)
        worked = bool(args.standby_worked)
        first_due = wage
        standby_diff += max(0.0, first_due - paid)
        if args.standby_months > 1:
            later_due = wage if worked else min_wage * 0.8
            standby_diff += max(0.0, later_due - paid) * (args.standby_months - 1)
        notes.append(
            f"待岗 {args.standby_months} 个月，每月实发 {paid:,.2f}；"
            f"第一个周期按合同工资 {first_due:,.2f}，之后按 {'正常工资' if worked else '最低工资 80%'}。"
        )

    # 年假
    annual_leave_pay = 0.0
    if args.annual_leave_days:
        daily = wage / 21.75
        annual_leave_pay = daily * float(args.annual_leave_days) * 2
        notes.append(f"未休年假 {args.annual_leave_days} 天：日工资 {daily:,.2f} × 200%。")

    # 加班费
    overtime_pay = 0.0
    if args.overtime_hours:
        hourly = wage / 21.75 / 8
        multiplier = {"weekday": 1.5, "restday": 2.0, "holiday": 3.0}[args.overtime_type]
        overtime_pay = hourly * float(args.overtime_hours) * multiplier
        notes.append(f"加班 {args.overtime_hours} 小时（{args.overtime_type}，{multiplier:g} 倍）。")

    # 二倍工资
    double_wage = 0.0
    if args.double_wage_months:
        m = min(float(args.double_wage_months), 11.0)
        double_wage = wage * m
        notes.append(f"未签书面合同二倍工资：{m:g} 个月（最多 11 个月）。")

    total = compensation + standby_diff + annual_leave_pay + overtime_pay + double_wage

    if cap_applied:
        notes.append("提示：2N 是否受 3 倍封顶/12 年限制存在争议，建议准备两套测算。")
    notes.append("提示：社平工资、最低工资、封顶口径以立案时当地官方公布为准。")

    return Result(
        mode=mode,
        monthly_wage=round(wage, 2),
        service_years=factor,
        severance_base=round(base, 2),
        severance_n=round(n, 2),
        compensation=round(compensation, 2),
        standby_diff=round(standby_diff, 2),
        annual_leave_pay=round(annual_leave_pay, 2),
        overtime_pay=round(overtime_pay, 2),
        double_wage=round(double_wage, 2),
        total=round(total, 2),
        notes=notes,
    )


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="外包退项劳动争议金额计算器")
    p.add_argument("--wage", type=float, required=True, help="解除前 12 个月平均工资（元/月）")
    p.add_argument("--start", help="入职日期 YYYY-MM-DD")
    p.add_argument("--end", help="解除日期 YYYY-MM-DD")
    p.add_argument("--years", type=float, help="工作年限（无法用日期时手工输入）")
    p.add_argument("--mode", choices=["illegal", "lawful", "lawful-no-notice", "none"], default="illegal")
    p.add_argument("--avg-wage", type=float, help="当地上年度职工月平均工资（用于 3 倍封顶）")
    p.add_argument("--standby-months", type=int, default=0, help="待岗月数")
    p.add_argument("--standby-paid", type=float, default=0, help="待岗每月实发")
    p.add_argument("--min-wage", type=float, default=2660, help="当地月最低工资（默认杭州 2026：2660）")
    p.add_argument("--standby-worked", type=int, choices=[0, 1], default=0, help="待岗期间是否提供正常劳动")
    p.add_argument("--annual-leave-days", type=float, default=0, help="未休年假天数")
    p.add_argument("--overtime-hours", type=float, default=0, help="加班小时数")
    p.add_argument("--overtime-type", choices=["weekday", "restday", "holiday"], default="weekday")
    p.add_argument("--double-wage-months", type=float, default=0, help="未签书面合同月数（最多 11）")
    p.add_argument("--json", action="store_true", help="输出 JSON")
    return p


def main() -> None:
    args = build_parser().parse_args()
    r = calculate(args)

    if args.json:
        print(json.dumps(asdict(r), ensure_ascii=False, indent=2))
        return

    print("=" * 52)
    print("外包退项劳动争议金额测算")
    print("=" * 52)
    print(f"月平均工资        : {r.monthly_wage:>12,.2f} 元")
    print(f"补偿月数          : {r.service_years:>12,.2f} 个月")
    print(f"补偿基数          : {r.severance_base:>12,.2f} 元")
    print(f"N（经济补偿）     : {r.severance_n:>12,.2f} 元")
    print(f"补偿/赔偿金       : {r.compensation:>12,.2f} 元")
    print(f"待岗差额          : {r.standby_diff:>12,.2f} 元")
    print(f"未休年假          : {r.annual_leave_pay:>12,.2f} 元")
    print(f"加班费            : {r.overtime_pay:>12,.2f} 元")
    print(f"二倍工资          : {r.double_wage:>12,.2f} 元")
    print("-" * 52)
    print(f"合计              : {r.total:>12,.2f} 元")
    print("-" * 52)
    for n in r.notes:
        print(f"· {n}")


if __name__ == "__main__":
    main()
