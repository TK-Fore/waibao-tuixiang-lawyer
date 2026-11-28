#!/usr/bin/env bash
# 建卷与收资
# 用法：
#   init_case.sh <案件代号> [存放目录]     创建案件文件夹
#   init_case.sh --status <案件目录>       查看每个文件夹已收到多少文件
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ASSETS="$SKILL_DIR/assets"

leaves=(
"01-身份与合同/01-劳动合同|劳动合同全部版本、续签合同、补充协议。拍照或 PDF，文件名：日期-劳动合同-甲方名称.pdf"
"01-身份与合同/02-补充协议与offer|Offer、入职登记表、岗位薪酬确认单、调岗通知、续签意向书"
"01-身份与合同/03-工牌门禁与账号|工牌、门禁卡、客户方系统账号截图、企业邮箱截图、工位照片"
"02-工资与个税/01-工资条|逐月工资条，至少近 12 个月，最好从入职起全部。注意保留“所属期间”"
"02-工资与个税/02-银行流水|工资卡流水，从入职当月起，能拉多久拉多久。银行 APP 导出带章的 PDF 最好"
"02-工资与个税/03-个税与汇算|个人所得税 APP 的“收入纳税明细查询”截图、年度汇算记录、专项附加扣除填报情况"
"03-社保与公积金/01-社保缴费明细|当地政务 App、人社网厅、12333 导出的逐月缴费明细：所属期、基数、单位额、个人额、险种"
"03-社保与公积金/02-公积金缴存明细|公积金中心官网、12329、政务 App 的逐月缴存明细：基数、单位比例、个人比例、月缴存额"
"03-社保与公积金/03-年度对账单|历年公积金年度对账单（7 月 1 日至次年 6 月 30 日）"
"04-退项与沟通/01-退项与解除通知|退项通知、离场通知、待岗通知、解除通知，书面件拍照或扫描"
"04-退项与沟通/02-邮件eml|原始邮件 .eml 文件，不要用普通转发件。文件名：日期-发件人-主题.eml"
"04-退项与沟通/03-聊天记录|钉钉/微信/飞书聊天截图或导出，保留群名、成员、时间"
"04-退项与沟通/04-录音录像|与 HR、主管、客户方沟通的录音录像原始文件，不剪辑"
"05-考勤与绩效/01-考勤与排班|考勤统计导出、排班表、打卡记录、值班表"
"05-考勤与绩效/02-请假加班审批|请假、加班、调休审批流截图，显示审批人"
"05-考勤与绩效/03-绩效与奖惩|绩效评语、考核表、奖惩通知、通报邮件"
"06-公司方案与协议|公司给的补偿方案、待岗协议、协商解除协议、自愿离职书、任何让你签的文件"
"07-文书草稿|催告函、律师函、仲裁申请书、代理词等草稿与定稿"
"08-测算与笔记|金额测算、时间轴、进度记录、你自己的笔记"
)

note() {
  local f="$1/_请把材料放这里.txt"
  [ -f "$f" ] || printf '%s\n%s\n' "$2" "命名建议：YYYY-MM-DD-内容-来源，例如 YYYY-MM-DD-退项邮件-工作邮箱.eml" > "$f"
}

make_case() {
  local code="$1" base="$2"
  local safe dir
  safe="$(printf '%s' "$code" | tr -d '/\\:*?"<>|' | tr -s ' ')"
  [ -n "$safe" ] || { echo "案件代号不能为空" >&2; exit 1; }
  base="${base:-${CASE_BASE:-$HOME/Desktop/外包退项案件}}"
  dir="$base/外包退项案件-$safe"

  mkdir -p "$base"
  if [ -d "$dir" ]; then
    echo "目录已存在，继续补建缺失文件夹：$dir"
  else
    mkdir -p "$dir"
    echo "已创建：$dir"
  fi

  local item path desc
  for item in "${leaves[@]}"; do
    path="${item%%|*}"; desc="${item#*|}"
    mkdir -p "$dir/$path"
    note "$dir/$path" "$desc"
  done

  [ -f "$dir/00-案件卡.md" ] || cp "$ASSETS/00-案件卡模板.md" "$dir/00-案件卡.md"
  [ -f "$dir/99-待补清单.md" ] || cp "$ASSETS/99-待补清单模板.md" "$dir/99-待补清单.md"
  [ -f "$dir/08-测算与笔记/进度.md" ] || cat > "$dir/08-测算与笔记/进度.md" <<'EOF'
# 进度记录

每完成一件事，加一行：日期 — 做了什么 — 下一步。

EOF

  echo
  echo "卷宗位置：$dir"
  echo
  echo "下一步："
  echo "1. 打开 00-案件卡.md，把基本情况填上（也可以把回答写进 08-测算与笔记/回答.txt）"
  echo "2. 把材料按文件夹分类放进去，不要发到聊天里"
  echo "3. 放好后回对话说：材料已放好，路径是 $dir"
  echo
  echo "查看收集进度："
  echo "  bash \"$0\" --status \"$dir\""
}

show_status() {
  local dir="$1"
  [ -d "$dir" ] || { echo "目录不存在：$dir" >&2; exit 1; }
  printf '%s  %s\n' "文件夹" "已收到文件数"
  printf '%s  %s\n' "------" "------------"
  local item path desc count
  for item in "${leaves[@]}"; do
    path="${item%%|*}"
    count=0
    if [ -d "$dir/$path" ]; then
      count="$(find "$dir/$path" -maxdepth 1 -type f ! -name '_请把材料放这里.txt' ! -name '.DS_Store' | wc -l | tr -d ' ')"
    fi
    printf '%s  %s\n' "$path" "$count"
  done
  echo
  echo "案件卡：$([ -f "$dir/00-案件卡.md" ] && echo 已生成 || echo 缺失)"
  echo "待补清单：$([ -f "$dir/99-待补清单.md" ] && echo 已生成 || echo 缺失)"
}

case "${1:-}" in
  ""|-h|--help)
    echo "用法："
    echo "  init_case.sh <案件代号> [存放目录]   创建案件文件夹"
    echo "  init_case.sh --status <案件目录>     查看收集进度"
    exit 0
    ;;
  --status)
    show_status "${2:-}"
    ;;
  *)
    make_case "$1" "${2:-}"
    ;;
esac
