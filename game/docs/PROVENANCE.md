# 素材及工程说明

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
