#!/usr/bin/env bash
# 安装 / 更新「外包退项维权律师」本地插件
# 用法：scripts/install.sh [版本号]
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QROOT="${QODER_HOME:-$HOME/.qoder}"
PLUGINS="$QROOT/plugins"
NAME="waibao-tuixiang-lawyer"
MARKET="local"

manifest="$SRC/.qoder-plugin/plugin.json"
[ -f "$manifest" ] || { echo "缺少 $manifest" >&2; exit 1; }

VER="${1:-$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["version"])' "$manifest")}"
DISPLAY="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("displayName","waibao-tuixiang-lawyer"))' "$manifest")"
DEST="$PLUGINS/cache/$MARKET/$NAME/$VER"

mkdir -p "$(dirname "$DEST")"
rm -rf "$DEST"
mkdir -p "$DEST"
rsync -a \
  --exclude '.DS_Store' \
  --exclude '/scripts' \
  --exclude '/README.md' \
  --exclude '/CHANGELOG.md' \
  "$SRC/" "$DEST/"

python3 - "$PLUGINS" "$NAME" "$MARKET" "$VER" "$DEST" "$DISPLAY" <<'PY'
import json, os, sys, datetime

plugins_dir, name, market, ver, dest, display = sys.argv[1:7]
key = f"{name}@{market}"
reg_path = os.path.join(plugins_dir, "installed_plugins_v2.json")

if os.path.exists(reg_path):
    with open(reg_path, encoding="utf-8") as f:
        reg = json.load(f)
else:
    reg = {"version": 2, "plugins": {}}
reg.setdefault("version", 2)
plugins = reg.setdefault("plugins", {})

entries = plugins.get(key, [])
old = next((e for e in entries if e.get("scope") == "user"), None)
now = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")
entry = {
    "scope": "user",
    "installPath": dest,
    "version": ver,
    "installedAt": (old or {}).get("installedAt", now),
    "lastUpdated": now,
    "displayName": display,
    "userVisible": True,
}
plugins[key] = [e for e in entries if e.get("scope") != "user"] + [entry]

tmp = reg_path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(reg, f, ensure_ascii=False, indent=2)
    f.write("\n")
os.replace(tmp, reg_path)

settings_path = os.path.join(os.path.dirname(plugins_dir), "settings.json")
settings = {}
if os.path.exists(settings_path):
    try:
        with open(settings_path, encoding="utf-8") as f:
            settings = json.load(f)
    except Exception:
        settings = {}
settings.setdefault("enabledPlugins", {})[key] = True
tmp = settings_path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(settings, f, ensure_ascii=False, indent=2)
    f.write("\n")
os.replace(tmp, settings_path)

print(f"registered {key}")
print(f"installPath {dest}")
PY

echo
echo "完成。若插件列表未立即出现，重启 Qoder 即可。"
