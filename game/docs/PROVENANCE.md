# 2.3.0 夜航私测 · 素材来源

本版保留原有四幅场景插画和音频，没有采购、抓取或复制第三方游戏界面。首页重新安排原有月夜画卷的裁切、暗部、船与标题位置，配合当前装备珠、程序灯火、金色波纹和图标。星轨、锁、慢盏标志、选关册、同网房间与数字键盘由项目代码实时绘制。夜航新增 20 套独立的棋盘数据，并非 20 幅全新背景。

- **正文 River Text Bold。** 从 Debian `fonts-noto-cjk` 中 Noto Sans CJK SC Bold 2.004（`NotoSansCJK-Bold.ttc`，face 2）按本项目所用字符裁切，重新命名字体家族、PostScript 和 CFF 字段。原字体文件 SHA-256 `faa5f3656a78b2e2d450d27fe8382c778bc2b6bb5ea29c986664a6a435056ceb`，成品 `art/RiverText.otf` SHA-256 `eec1680516cb991db1e6c718938da2ca547998ac7cc5a368f43c376cd58509e3`。字形来源 [Noto CJK](https://github.com/notofonts/noto-cjk)，SIL OFL 1.1 见 [随包版权与许可](../art/OFL-RiverText.txt)。重新制作示例：`python3 tools/subset_body.py --ttc /path/to/NotoSansCJK-Bold.ttc`；覆盖检查 `python3 tools/subset_body.py --check`。需要 fontTools。
- **题字 River Brush。** 老项目中的 Ma Shan Zheng 原字库与许可保持不变，用 `tools/subset_font.py` 更新收录字形；见 [OFL-MaShanZheng.txt](../art/OFL-MaShanZheng.txt)。正文独立，毛笔字缺失时不依赖厂商提供同一套系统字体。
- **声音。** 春、雨、灯会、月夜等配乐与触碰、碰撞、收灯音效延用此前的项目资源。首页复用月景配乐，对局和章节切换沿用原双播放器淡入淡出。
- **引擎与工具。** Godot 4.7.2 标准版与正式安卓导出模板、Android SDK Build Tools 36.0.0、Java 21。工程不含开发者机器配置、密钥、SDK 或模板。使用 Godot 需遵循其 [引擎与第三方许可](https://godotengine.org/license/)，商业发行前需单独复核许可展示与原素材权属；字体许可与引擎许可不等于整个游戏已开源。

---

以下为历史版本的素材说明。旧段落提到「系统中文字体」「不联网」或较早包名时，只描述当时的实现。

# 2.2.1 争月私测 · 素材来源

本版沿用 2.2.0 全部素材，未替换、重制或新增图像、字体、音频。提示实底由现有 HUD 绘制。当前包名为 `cn.jaderiver.lantern.duel221`，其余旧包名仅用于下方沿革说明。

## 2.2.0 争月私测 · 素材变动

本轮在 2.1.4 备份工程上增加三种球皮的程序纹样、球皮预览、争月计分圈、四景场地和灯市界面。制作方法见 [灯市](灯市.md)，原有背景、音频和字体的来源延续下文。文末的包名属于旧版；2.2.0 包名为 `cn.jaderiver.lantern.duel`。实际预设与安装条件见 [本版构建说明](../README.md)。

## 以往版本素材及工程说明

- 原作游戏《珠落山河》独立新编；离线手感版本从原项目三关快照继续，第四及第五幅参考前期实测资料，后三幅重新设计。并非在旧手机安装包上直接覆盖，也没有采用第三方游戏资产。
- 画卷、角色、锦鲤图标母图是本次使用图像生成工具为游戏原创的插画；riverland 春水、rainfall 雨桥、moon 月渡、lanterns 灯会。tools/title_art.gd 将游戏内锦鲤与描金构图合成启动画和桌面徽记。
- 棋盘、灯槽、铜钮、桥、弹珠和投影均由 Godot 3D 网格及着色器实时绘制。背景为分层插画配合动态水光与天气，不是自由漫游的全 3D 场景。界面和碰撞特效由 2D 绘制。
- 毛笔标题：Ma Shan Zheng（马善政）字库，SIL Open Font License 1.1。见 art/OFL-MaShanZheng.txt。tools/subset_font.py 用 fontTools 构建子集 River Brush。普通中文使用系统字体，安卓设备之间允许字形略有差别。
- 默认背景配乐和音效由程序合成：tools/bells.py、tools/sound.py。项目保留旧音效和新编曲，实际加载顺序以 River.gd 为准。
- 包名 cn.jaderiver.lantern，可与过往 cn.jaderiver.marbles 并存，游戏记录各自独立。横屏、离线、音效及震动可关闭。没有联网、广告、付费内容或收集用户资料的逻辑。

## 2.1.2 试映增补

- 四幅残局沿用四幅原始插画，另加独立盘边灯纹、铭牌、障碍和水道布局。盘上白珠传力，朱梅、青月和金菱同时依靠轮廓和色彩识别。五种蓝珠花纹来自实时材质，藏珠阁图标是对应网格的透明实渲，不是另一套替身美术。
- 首幅曲保留 lantern.wav；新增 mist.wav（檐下听雨）、fair.wav（花灯过巷）、nocturne.wav（枕月泊舟），新编曲见 tools/river_score.py。四曲与场景配套，循环总长约 294 秒。tools/ceramic.py 是此版八个碰撞与结算短音的合成脚本，取代先前同名音效。操作目标是闭目也能分辨碰珠、碰墩和落水；并未做听辨率调查。
- 新增程序生成材质、物理关卡、音色与 UI 组合，不附第三方角色或游戏代码。字形授权仍见 art/OFL-MaShanZheng.txt。
- 发布工程仍保留 cn.jaderiver.lantern；面向体验的实际包是 cn.jaderiver.lantern.preview，名称“灯游记·试映”。它不会替换 2.0.2，不自动读旧包沙盒。试映签名与正式发行签名分开。工程中没有附任何私钥；不能直接用此包在商店覆盖旧版。
