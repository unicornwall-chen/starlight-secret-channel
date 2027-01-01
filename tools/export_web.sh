#!/bin/bash
# 匯出網頁版：bash tools/export_web.sh <godot 執行檔> <版本代號>
set -e
G="$1"; V="$2"
rm -rf build; mkdir -p build/web; touch build/.gdignore
"$G" --headless --path . --import || true
"$G" --headless --path . --import > check.log 2>&1 || true
for A in "--pick=0" "--pick=1 --skill=0.55"; do
  timeout 1200 "$G" --headless --path . --audio-driver Dummy --fixed-fps 60 -- --bot $A >> check.log 2>&1 || { cat check.log; echo "自動試玩沒有走完，停止發佈"; exit 1; }
done
grep BOT check.log
if grep -E "SCRIPT ERROR|Parse Error|Failed to load script" check.log; then echo "程式有錯誤，停止發佈"; exit 1; fi
rm -f check.log
"$G" --headless --path . --export-release "Web" build/web/index.html
test -f build/web/index.pck
touch build/web/.nojekyll
cp web/*.png web/*.jpg web/manifest.json build/web/
cp -r web/music web/full web/dance build/web/
# 手機會快取舊檔：每次發佈換一個新網址
sed -i "s/\"executable\":\"index\"/\"executable\":\"index\",\"mainPack\":\"index.pck?v=$V\"/; s/?v=\$V/?v=$V/" build/web/index.html
grep -q "index.pck?v=$V" build/web/index.html
ls -la build/web
