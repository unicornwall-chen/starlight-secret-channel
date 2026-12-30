# 星光秘密頻道 Starlight Secret Channel

放學後，撿到一張發光的卡片……變身秘密偶像，跟著節拍一起閃閃發光！
Godot 4.5.1 製作的劇情＋音樂節奏＋卡片收集遊戲。WALLDY STUDIO

**網頁版：https://unicornwall-chen.github.io/starlight-secret-channel/**（手機請轉橫）

## 目前進度（v0.5）
- 第 1～3 集完整可玩：劇情、選項、LIVE、隱藏花絮、下集預告（看完前一集才能播下一集）
- 自由舞台：3 首歌，各有簡單／普通／困難；夥伴會一起上台跳舞
- 抽卡：一集一個卡池，看完那一集才開放（不會先抽到還沒登場的角色），每 5 抽必得新卡，重複的卡片可換星塵再兌換
- 全季 80 張卡片：每集 6 張抽卡＋19 張過關卡＋1 張集滿紀念卡，未播出的集數不會顯示
- 卡片收藏、偶像衣櫃（可以看跳舞）、設定（音量、節拍校正、全螢幕）
- 4 星卡有銀粉、5 星卡有金粉，抽卡會先看到卡背再翻面
- 開頭與選單是會動的背景（`scripts/alive.gd`）；標題字有 5 款，在開頭畫面左下角切換
- 手機點一下自動全螢幕；iPhone 請用 Safari「分享 → 加入主畫面」

## 操作
| 動作 | 手機 | 電腦 |
|---|---|---|
| 接星光、跟波浪 | 手指按住左右滑 | 滑鼠移動，或 ← → |
| 星光翻面 | 快速點兩下，或按「翻面」 | 空白鍵 |

## 檔案
| 位置 | 內容 |
|---|---|
| `story/e01.txt`～`e03.txt` | 劇本（要改台詞改這裡），執行 `python3 tools/build_story.py` 轉成遊戲資料 |
| `data/charts/` | 譜面，由 `tools/build_chart.py`、`build_chart23.py` 產生 |
| `web/music/` | 歌曲與背景音樂 |
| `tools/build_cards.py` | 80 張卡片的文字與卡面（改名稱、台詞改這裡，再執行一次） |
| `tools/design/` | 卡背與標題字的原稿 |
| `tools/bot.gd` | 自動試玩：上傳後會先自動玩完每一集，走不完就不會發佈 |

改完推送到 `main`，約 3 分鐘後網頁版會自動更新。

## 素材
- 圖片：Google Gemini 生成；音效：程式合成
- 字型：[jf open 粉圓](https://github.com/justfont/open-huninn-font)（SIL OFL 1.1，授權文件在 `assets/fonts/`）
