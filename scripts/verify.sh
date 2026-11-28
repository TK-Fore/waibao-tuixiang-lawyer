#!/usr/bin/env bash
# 自检：清单、skill frontmatter、注册项、启用开关
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QROOT="${QODER_HOME:-$HOME/.qoder}"
NAME="waibao-tuixiang-lawyer"
MARKET="local"
KEY="$NAME@$MARKET"

python3 - "$SRC" "$QROOT" "$KEY" <<'PY'
import json, os, re, sys

src, qroot, key = sys.argv[1:4]
ok = True

def check(cond, msg):
    global ok
    print(("OK   " if cond else "FAIL ") + msg)
    if not cond:
        ok = False

manifest_path = os.path.join(src, ".qoder-plugin", "plugin.json")
try:
    with open(manifest_path, encoding="utf-8") as f:
        manifest = json.load(f)
    check(True, "plugin.json 可解析")
except Exception as e:
    check(False, f"plugin.json 解析失败: {e}")
    manifest = {}

check(manifest.get("name") == key.split("@")[0], "manifest name 与插件名一致")
check(bool(manifest.get("version")), "manifest 有 version")

skills_root = os.path.join(src, "skills")
skill_dirs = [d for d in os.listdir(skills_root) if os.path.isdir(os.path.join(skills_root, d))] if os.path.isdir(skills_root) else []
check(bool(skill_dirs), f"skills 目录存在，共 {len(skill_dirs)} 个")

for d in skill_dirs:
    p = os.path.join(skills_root, d, "SKILL.md")
    if not os.path.isfile(p):
        check(False, f"{d}: 缺少 SKILL.md")
        continue
    text = open(p, encoding="utf-8").read()
    m = re.match(r"^---\r?\n(.*?)\r?\n---(?:\r?\n|$)", text, re.S)
    check(m is not None, f"{d}: frontmatter 存在")
    fm = m.group(1) if m else ""
    check(re.search(r"^name:\s*\S+", fm, re.M) is not None, f"{d}: frontmatter 有 name")
    check(re.search(r"^description:\s*\S+", fm, re.M) is not None, f"{d}: frontmatter 有 description")

reg_path = os.path.join(qroot, "plugins", "installed_plugins_v2.json")
try:
    with open(reg_path, encoding="utf-8") as f:
        reg = json.load(f)
    entry = next((e for e in reg.get("plugins", {}).get(key, []) if e.get("scope") == "user"), None)
    check(entry is not None, f"注册表含 {key}")
    if entry:
        check(os.path.isdir(entry.get("installPath", "")), "installPath 存在")
        check(os.path.isfile(os.path.join(entry.get("installPath", ""), ".qoder-plugin", "plugin.json")), "安装目录含 manifest")
except Exception as e:
    check(False, f"注册表读取失败: {e}")

settings_path = os.path.join(qroot, "settings.json")
try:
    with open(settings_path, encoding="utf-8") as f:
        settings = json.load(f)
    check(settings.get("enabledPlugins", {}).get(key) is True, "settings 已启用该插件")
except Exception as e:
    check(False, f"settings 读取失败: {e}")

print()
print("全部通过" if ok else "存在失败项")
sys.exit(0 if ok else 1)
PY
