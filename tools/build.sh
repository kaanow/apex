#!/bin/bash
# Builds Windows, macOS, Linux and web, one zip each, in build/. Needs Godot 4.8 with its export templates.
cd "$(dirname "$0")/.." || exit 1
mkdir -p build out; touch build/.gdignore out/.gdignore
rm -rf build/windows build/linux build/mac build/web build/*.zip
mkdir -p build/windows build/linux build/mac build/web
godot --headless --path . --import >/dev/null 2>&1
one() { timeout 300 godot --headless --path . --export-release "$1" "$2" >"out/export-$1.log" 2>&1 || echo "FAILED $1"; grep -E 'ERROR|WARNING' "out/export-$1.log" | sort -u; }
one Windows build/windows/Apex.exe & one Linux build/linux/Apex.x86_64 & one macOS build/mac/Apex-mac.zip & one Web build/web/index.html & wait
(cd build/windows && zip -q ../Apex-windows.zip ./*) & (cd build/linux && zip -q ../Apex-linux.zip ./*) & (cd build/web && zip -qr ../Apex-web.zip .) & wait
mv build/mac/Apex-mac.zip build/
ls -l build/*.zip
