# 2.3.0 夜航与 2.2.1 争月的差异

隔离开发起点为 `Lantern221-Source.zip`，58,517,752 字节，SHA-256 `f7e73af1be7ea9476c36c36cb041d4f3709660bc156dfb543e480e076a4b82c5`。保留原来的 12 关及其编号。新版桌面名「灯游记·夜航230」，独立应用 ID `cn.jaderiver.lantern.night230`。不会读写旧应用的沙盒。

| 范围 | 2.3.0 的变化 | 代码入口 |
|---|---|---|
| 关卡 | 手排 13–32；羽纹慢盏、指定珠过星、顺序锁；合计 32 关、46 印；四卷选关 | `NightVoyage.gd`、`TrailLevels.gd` |
| 规则闭环 | 物理、撤回、溅水回退、轨迹预演、起手示范、门槛与印记条件一致 | `RiverPhysics.gd`、`ShotLens.gd`、`Opening.gd` |
| 首页和图卷 | 直接打开首页，主操作反映正式进度；图卷、最佳、印记及试关共用 4×8 分页。设置和返回按入口分流 | `RiverNav.gd`、`MenuPaint.gd`、`River.gd`、`RiverHUD.gd` |
| 同网双人 | 房主选地址，加入方填 IPv4 + 六位码；双方就位，房主裁定、回合确认、结算、换先手、离房与错误恢复。对战板号 100–103 与剧情分开 | `LanTable.gd`、`LanWire.gd`、`LanDuel.gd`、`LanPaint.gd`、`MoonMatch.gd` |
| 防误触、可读性 | 试关提示与退出触区分离；锁/羽纹/序号避让；桌面和安卓使用同一正文子集，避免混排缺字 | `NightPaint.gd`、`Diorama.gd`、`art/path_star.gdshader`、`art/RiverText.otf` |
| 进度 | 兼容 8/12 关旧格式，32 关新档写明确长度，拒绝缺项和多余行。剧情最高 1,190 币；价格和 AI 奖励不变。练习/同网不计正式账 | `LocalTrail.gd`、`Shop.gd`、`ShopPaint.gd`、`River.gd` |
| 导出 | 版本码 230、横屏、双 ABI，保留私测 `duel_lab`；新增 `INTERNET` 供直接局域网，保留 `VIBRATE` | `project.godot`、`export_presets.cfg` |
| 测试和开发工具 | 新增首页、夜航、传输边界、网络同步、双进程、冻结包图形复验和 JSON 物理见证。旧断言按新首页与分页调整 | `checks/`、`tools/verify.py`、`tools/apk_payload.py`、`tools/witness.gd`、`tools/subset_body.py` |

**在候选构建上抓到并修复的两个例子：** 试关「不存档」原本碰到扩大过的退出热区，现用真实热区顶边安排，并消费手势；首景慢载时积压的合法心跳占满控制消息配额，现按已配对的同版完整心跳独立限流，不扩大控制、字节与无响应时限。复验和未覆盖设备见 [开发设计说明](DEVELOPMENT-DESIGN-v2.3.0.md)。

---

以下为较早版本的变更记录，包名、权限与关数只适用于相应历史版本。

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
