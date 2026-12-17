#!/usr/bin/env bash
# 在 GitHub Actions 上安裝 Godot 與網頁匯出範本。版本由 GODOT_VERSION / GODOT_RELEASE 決定。
set -euo pipefail
base="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-${GODOT_RELEASE}"
curl -fsSL -o godot.zip "${base}/Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_linux.x86_64.zip"
curl -fsSL -o templates.tpz "${base}/Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_export_templates.tpz"
unzip -q godot.zip
sudo mv "Godot_v${GODOT_VERSION}-${GODOT_RELEASE}_linux.x86_64" /usr/local/bin/godot
dest="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.${GODOT_RELEASE}"
mkdir -p "$dest"
unzip -q templates.tpz
mv templates/* "$dest/"
rm -rf templates godot.zip templates.tpz
godot --version
