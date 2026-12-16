# 灯游记 · 素材图鉴
**2.1.4（214）私测快照** · [项目首页](README.md) / [分类下载](assets/) / [逐项来源与哈希](assets/manifest.csv)

[assets/](assets/) 是这版游戏的素材副本，独立于 Godot 工程。**想取素材，打开分类目录；想改游戏，改 [game/art/](game/art/) 下的原件。** 两份初始内容逐字节一致，之后不会自动同步。关卡和特效中由代码生成的部分见下方源码索引。

## 四幅画卷，四支曲子

画面都是 1902 × 827 的横幅 PNG。点画可看原图，曲名链接指向 32 kHz 双声道 WAV。标题、场景顺序和关卡配对取自 [River.gd](game/River.gd) 的 `PAINTINGS`、`THEME`、`SCENES`、`SONGS`，四曲共 294.016 秒。

| 画卷 | 对应关卡 | 配乐 |
|:--|:--|:--|
| [![春江寻锦](assets/scenes/riverland.png)](assets/scenes/riverland.png) | **春江寻锦**<br>I、IV、IX | [lantern.wav](assets/music/lantern.wav)<br>45.440s |
| [![檐下听雨](assets/scenes/rainfall.png)](assets/scenes/rainfall.png) | **檐下听雨**<br>II、VI、X | [mist.wav](assets/music/mist.wav)<br>75.456s |
| [![花灯过巷](assets/scenes/lanterns.png)](assets/scenes/lanterns.png) | **花灯过巷**<br>III、VIII、XII | [fair.wav](assets/music/fair.wav)<br>85.760s |
| [![枕月泊舟](assets/scenes/moon.png)](assets/scenes/moon.png) | **枕月泊舟**<br>V、VII、XI | [nocturne.wav](assets/music/nocturne.wav)<br>87.360s |

## 藏珠阁

珠子展示图是 320 × 320 的透明 PNG。盘上滚动的珠子不是贴这张图，而是由 [玻璃着色器](game/art/marble.gdshader) 和 [主珠纹样](game/art/riverwear.gdshaderinc) 实时绘制。灯印只解锁外观，不改变弹力。

| 澄蓝 | 风荷 | 江月 | 游龙 | 锦鲤 |
|:--:|:--:|:--:|:--:|:--:|
| [![澄蓝](assets/marbles/skin0.png)](assets/marbles/skin0.png) | [![风荷](assets/marbles/skin1.png)](assets/marbles/skin1.png) | [![江月](assets/marbles/skin2.png)](assets/marbles/skin2.png) | [![游龙](assets/marbles/skin3.png)](assets/marbles/skin3.png) | [![锦鲤](assets/marbles/skin4.png)](assets/marbles/skin4.png) |
| 初始 | 3 枚 | 8 枚 | 15 枚 | 21 枚 |

## 更多视觉素材

| 分类 | 取用与制作 |
|:--|:--|
| 主角与材质 | [锦鲤精灵](assets/illustration/koi_spirit.png) 和 [石材纹理](assets/textures/limestone.png)，均为 1254 × 1254 |
| 启动与图标 | [启动图](assets/branding/lantern_boot.png) 1600 × 900、[徽记](assets/branding/lantern_crest.png) 1024 × 1024；[合成脚本](game/tools/title_art.gd) |
| 标题字 | [子集](assets/fonts/RiverBrush.ttf)、[完整字体](assets/fonts/MaShanZheng-Regular.ttf)、[OFL 1.1](assets/fonts/OFL-MaShanZheng.txt)。新增标题字后在工程副本中运行 [subset_font.py](game/tools/subset_font.py)。普通中文沿用设备系统字体。 |
| 设计图（含解法） | [路线图](assets/routes/ROUTES.png)、[替代路线](assets/routes/ALTERNATIVES.png)，各 1250 × 2520。不是 APK 内场景素材。 |

## 一弹里有哪些声音？

轻触、拉杆、出珠和入槽各有音色。下表包括工程加载的全部 13 条短音，而不只是这轮重制的 8 条。点击文件名可下载原始 WAV。

| 用途 | 原声 | 时长 | 对应生成脚本 |
|:--|:--|--:|:--|
| 出珠 | [flick.wav](assets/sounds/flick.wav) | 0.161s | [ceramic.py](game/tools/ceramic.py) |
| 珠碰珠 | [clack.wav](assets/sounds/clack.wav) | 0.143s | [ceramic.py](game/tools/ceramic.py) |
| 碰石墩 | [stone.wav](assets/sounds/stone.wav) | 0.225s | [ceramic.py](game/tools/ceramic.py) |
| 擦岸反弹 | [wall.wav](assets/sounds/wall.wav) | 0.160s | [ceramic.py](game/tools/ceramic.py) |
| 木桥落下 | [bridge.wav](assets/sounds/bridge.wav) | 0.510s | [ceramic.py](game/tools/ceramic.py) |
| 落水 | [water.wav](assets/sounds/water.wav) | 0.418s | [ceramic.py](game/tools/ceramic.py) |
| 入灯槽 | [dock.wav](assets/sounds/dock.wav) | 0.470s | [ceramic.py](game/tools/ceramic.py) |
| 收印与结算 | [seal.wav](assets/sounds/seal.wav) | 1.210s | [ceramic.py](game/tools/ceramic.py) |
| 按下起手 | [touch.wav](assets/sounds/touch.wav) | 0.180s | [bells.py](game/tools/bells.py) |
| 蓄力拨弦 | [pluck.wav](assets/sounds/pluck.wav) | 0.350s | [bells.py](game/tools/bells.py) |
| 轻触界面 | [quiet.wav](assets/sounds/quiet.wav) | 0.201s | [sound.py](game/tools/sound.py) |
| 亮灯或确认 | [clear.wav](assets/sounds/clear.wav) | 1.370s | [bells.py](game/tools/bells.py) |
| 备用点击音，已加载 | [click.wav](assets/sounds/click.wav) | 0.100s | [bells.py](game/tools/bells.py) |

春江配乐由 [bells.py](game/tools/bells.py) 合成，其余三曲见 [river_score.py](game/tools/river_score.py)。现成 WAV 已随工程提供。旧脚本会覆盖部分同名音效，请在副本里试制，不要直接对基线批量重跑。

## 立体棋盘、材质与特效

棋盘、桥、灯槽和弹珠是运行时生成的网格，没有单独的 FBX 或贴图序列。着色器副本见 [shaders/](assets/shaders/)，其中 11 个主程序和 2 个共用片段。引用仍按 Godot 的 `res://art/` 解析，单独使用请带上依赖。

- [铜铃环纹](assets/shaders/bell_ring.gdshader)、[木桥纹理](assets/shaders/bridgewood.gdshader)、[瓷釉表面](assets/shaders/ceramic.gdshader)、[落地阴影](assets/shaders/contact.gdshader)。
- [灯槽](assets/shaders/cup.gdshader)、[碰撞闪光](assets/shaders/glint.gdshader)、[灯晕](assets/shaders/glow.gdshader)、[弹珠表面](assets/shaders/marble.gdshader)。
- [画卷背景](assets/shaders/panorama.gdshader)、[石材](assets/shaders/stone.gdshader)、[水面](assets/shaders/water.gdshader)。
- [主珠花纹](assets/shaders/riverwear.gdshaderinc)、[目标纹样](assets/shaders/sealmotif.gdshaderinc)。

| 想改的内容 | 在哪里动手 |
|:--|:--|
| 棋盘、石墩、灯槽、庭院和桥 | [Diorama.gd](game/Diorama.gd#L120) 的网格函数、[make](game/Diorama.gd#L265) 与 [garden](game/Diorama.gd#L617) |
| 碰珠、入灯、落水等光效 | [visual_event](game/Diorama.gd#L411) 选取颜色、寿命、强度；[glint](game/art/glint.gdshader) 绘制冲击光 |
| 锦鲤力度盘、球杆、天气、投印 | [力度盘](game/RiverHUD.gd#L412)、[球杆](game/RiverHUD.gd#L616)、[风与天气](game/RiverHUD.gd#L730)、[结算印章](game/RiverHUD.gd#L874) |
| 关卡摆位和障碍 | 第一幅在 [RiverPhysics.gd](game/RiverPhysics.gd) 的 FIRST，第二到八幅在 [TrailLevels.gd](game/TrailLevels.gd)，四幅残局在 [Challenge.gd](game/Challenge.gd)；造型与碰撞都依赖关卡坐标 |

## 范围与可复核性

- 独立目录 **48 份**：13 张游戏 PNG、17 条 WAV、13 份着色器及片段、1 份标题字体子集和 1 份字体许可，另附完整字库与 2 张设计图。工程的导入设置和资源 ID 留在原位置。
- [逐项清单](assets/manifest.csv) 含来源、尺寸或采样规格、SHA-256 与 APK 资源路径。核对了全部 45 份游戏资源与许可：31 份通过导入 UID 和目标路径对照，另 14 份为直接打包的着色器和许可。启动图、徽记同时带原图，故直接比对字节共 16 项。对应 APK 的 31 个导入描述、31 个转换文件、16 个直接文件共 78 项；不把引擎辅助文件和编译脚本算作美术。导入产物并不等同于原图或原音的字节。
- 在 Git Bash 或 Linux 的仓库根目录执行 `(cd assets && sha256sum -c SHA256SUMS.txt)` 校验 48 份快照，执行 `(cd game && sha256sum -c SHA256SUMS.txt)` 校验原工程 198 项。应在首次打开编辑器前核对。
- [来源说明](game/docs/PROVENANCE.md) 记载了插画生成、程序音频与字体信息。此处保存的是实际工程交付件，不含分层画稿或生成前草稿。Ma Shan Zheng 及其子集沿用 [SIL OFL 1.1](assets/fonts/OFL-MaShanZheng.txt)，转存字体请携带许可；该许可不覆盖游戏其他素材。私有备份不等于公开再分发授权。
