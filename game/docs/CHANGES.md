# 2.2.1 与 2.2.0 的差异

本轮只修一处试关可读性问题，另设独立私测包。旧版完整源码档 `Lantern220-Source.zip` 的 SHA-256：`b35c3752439a09824746e917bd21adec046fa7ca39ef463f6eb838a97c17153c`。

| 文件 | 变化 |
|---|---|
| `RiverHUD.gd` | 在共享试关入口 `duel_entry()` 中，为「不存档」加不透明深色底、金字和字号适配。沿用 `near_ball` 检查球和目标位置，避免新增实底遮挡棋局。退出按钮使用原位置与热区。 |
| `project.godot` | 项目版本改为 2.2.1。 |
| `export_presets.cfg` | 版本码 221、包名 `cn.jaderiver.lantern.duel221`、独立桌面名称「灯游记·争月221」。 |
| `checks/trial_badge.gd` 和对应 `.uid` | 新增隔离的布局、退出、投影和图像检查；不打进 APK。 |
| `README.md`、`docs/CHANGES.md`、`docs/PROVENANCE.md`、`SHA256SUMS.txt` | 更新安装、版本与核验说明，保留之前的差异记录。 |

与 2.2.0 的源文件逐一核对：没有删除任何文件。美术、音频、AI、物理、关卡、商店、正式局存储和已有输入脚本未动。安卓桌面名称来自导出预设，游戏内标题没有更改。2.2.1 是一次性签名的独立私测包，不能覆盖安装 2.2.0，也不包含任何私钥。

---

# 2.2.0 与 2.1.4 的源文件差异

基准：完整的 `Lantern214-Source.zip`，SHA-256 为 `fc7c7d95f56cc22fbea2d3c7e3cbbbdbb2a31464e04bed461fa3d1e0a55e5ea8`。此表逐文件比较解压后的字节，忽略重新生成的校验表与本表。

## 新增

- `MoonMatch.gd`
- `MoonMatch.gd.uid`
- `Shop.gd`
- `Shop.gd.uid`
- `ShopPaint.gd`
- `ShopPaint.gd.uid`
- `art/skin5.png`
- `art/skin5.png.import`
- `art/skin6.png`
- `art/skin6.png.import`
- `art/skin7.png`
- `art/skin7.png.import`
- `checks/duel_lab_gate.gd`
- `checks/duel_lab_gate.gd.uid`
- `checks/duel_rules.gd`
- `checks/duel_rules.gd.uid`
- `checks/duel_ui.gd`
- `checks/duel_ui.gd.uid`
- `checks/market_journey.gd`
- `checks/market_journey.gd.uid`
- `docs/MOON.md`
- `docs/灯市.md`
- `tools/market_materials.gd`
- `tools/market_materials.gd.uid`

## 修改

- `.gitignore`
- `Diorama.gd`
- `LocalTrail.gd`
- `README.md`
- `River.gd`
- `RiverHUD.gd`
- `ShotLens.gd`
- `art/RiverBrush.ttf`
- `art/riverwear.gdshaderinc`
- `art/stone.gdshader`
- `docs/PROVENANCE.md`
- `export_presets.cfg`
- `project.godot`
- `tools/verify.py`

## 删除

无。
