# 設定集（保留備用）

2026-12-31 定案：標題《放學後的星光約定》、選單「節目牆」。其他設計全部留著，隨時可以換回來。

| 設計 | 在哪裡 | 怎麼換 |
|---|---|---|
| 9 款標題字（`titles.jpg`） | `assets/ui/logo.webp`、`logo1`～`logo8.webp`；原始設計 `tools/design/logo.html`、`logo2.html` | `scripts/story_manager.gd` 的 `title_id`（0～8） |
| 4 種選單版型（`menus.jpg`） | `scripts/menu.gd` 的 `_cute`、`_poster`、`_wall`、`_stage` | `scripts/story_manager.gd` 的 `menu_style`（0～3） |
| 粉彩風格（節目表、抽卡、收藏、衣櫃、設定、對話框、自由舞台 `free.gd`） | 原本的程式與圖片都還在 | `scripts/ui.gd` 的 `WALL` 改成 `false` |
| 舊開頭畫面（小奏跳上舞台、流星、彩紙、標題切換按鈕） | `title_v07.gd` | 複製回 `scripts/title.gd` |

整套 v0.7（定案前的完整版本）在歷史紀錄 `055aabb`：https://github.com/unicornwall-chen/starlight-secret-channel/tree/055aabb4f3f49d65a30ade37839cea5662a9305f
