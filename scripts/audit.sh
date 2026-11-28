#!/usr/bin/env bash
# 脱敏审计：扫描插件内容中可能识别到具体个人或案件的信息
# 分两级：FAIL（可识别个人或具体案件，必须清零）；WARN（执业地域与法律常数，需人工确认）
set -uo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGETS=("$SRC/skills" "$SRC/.qoder-plugin")
FAIL=0

scan_fail() {
  local label="$1" pat="$2"
  local hits
  hits="$(grep -RInE "$pat" "${TARGETS[@]}" 2>/dev/null || true)"
  if [ -n "$hits" ]; then
    echo "[命中·必须处理] $label"
    echo "$hits"
    FAIL=1
  fi
}

scan_warn() {
  local label="$1" pat="$2"
  local hits
  hits="$(grep -RInE "$pat" "${TARGETS[@]}" 2>/dev/null || true)"
  if [ -n "$hits" ]; then
    echo "[提示·人工确认] $label"
    echo "$hits" | head -20
    echo
  fi
}

echo "扫描范围：skills/ 与 .qoder-plugin/"
echo

# ---- 一级：可识别个人或具体案件，必须为零 ----
scan_fail "手机号"           '(^|[^0-9])1[3-9][0-9]{9}([^0-9]|$)'
scan_fail "电子邮箱"         '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
scan_fail "身份证号"         '(^|[^0-9])[0-9]{17}[0-9Xx]([^0-9]|$)'
scan_fail "银行卡号"         '(^|[^0-9])[0-9]{16,19}([^0-9]|$)'
scan_fail "统一社会信用代码" '9[0-9A-Z]{17}'
scan_fail "具体年月"         '20[0-9]{2}[[:space:]]*[-年./][[:space:]]*[0-9]{1,2}'
scan_fail "案号"             '[（(][0-9]{4}[）)][^[:space:]，。；]{0,14}号'
scan_fail "本机绝对路径"     '/Users/[^[:space:]"'"'"'）)]+'
scan_fail "网址"             'https?://[^[:space:]）)]+'
scan_fail "具体地址园区客户方" '余杭|西湖区|滨江区|萧山|拱墅|上城|阿里|蚂蚁|支付宝|淘宝|天猫|赛银|未来科技城|文一西路'
scan_fail "已知姓名或公司简称" '张涌泉|王佳琪|赵怡昕|博彦'
scan_fail "公司全称"         '[一-龥]{2,18}(有限公司|股份有限公司|集团)'

# ---- 二级：执业地域与法律常数，属正当内容，但需人工确认不是案件信息 ----
echo "--- 以下为提示项，不阻断安装 ---"
echo
scan_warn "省市名（执业地域，非个人标识）" '浙江|杭州'
scan_warn "千分位与万位数字（应为法律常数，不是当事人金额）" '[0-9]{1,3}(,[0-9]{3})+|[0-9]+(\.[0-9]+)?[[:space:]]*万'

echo
if [ "$FAIL" -eq 0 ]; then
  echo "脱敏检查通过：未发现可识别个人或具体案件的信息。"
  echo "注意：提示项中的省市名与法律常数需人工确认；若是当事人金额或案发地，请替换为占位符。"
else
  echo "脱敏检查未通过：请处理上面标记为「必须处理」的内容。"
fi
exit "$FAIL"