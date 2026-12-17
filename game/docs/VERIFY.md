# 复验与重建｜夜航私测 2.3.0

## 0. 区分三个问题

1. **这是原来的 APK 吗？** 校验安装包 SHA-256、签名证书、ABI、权限。不要把重签或重新导出当成同一二进制。
2. **这份代码和导出的游戏内容能不能独立过关？** 运行隔离测试；另从指定 APK 复制游戏资源，用相同版本的桌面 Godot 重播证据。桌面重播不验证安卓壳、触摸驱动和网络权限。
3. **目标机能玩、能直接开热点吗？** 在双方同意的两台实体手机上按文末验收。这件事不能由桌面回环、安卓模拟器、静态权限表或任意一张截图替代。

## 1. 安装包核对

安卓标识 `cn.jaderiver.lantern.night230`；版本 `2.3.0 / 230`；最小 API 24、目标 API 36；ABI `arm64-v8a` 与 `x86_64`。私测证书 SHA-256 `e8a7ffa79f1845bd09e818cd3ac89d2aa3427b755631002660256f9b74755d36`。仅 `INTERNET` 和 `VIBRATE` 两项权限，未设置系统级可调试标志。应用内保留 `duel_lab`。

```bash
# 在存放安装包的目录。aapt、zipalign、apksigner 来自 Android Build Tools。
sha256sum Lantern230.apk
apksigner verify --verbose --print-certs Lantern230.apk
zipalign -c -P 16 4 Lantern230.apk
aapt dump badging Lantern230.apk
aapt dump permissions Lantern230.apk
# 若源码解压后与安装包并排，可再用 Python 标准库核对本包的 4 个原生库：
python3 Lantern230/tools/native_check.py Lantern230.apk
```

私测包 SHA-256：`46c54bb8e20242caed24df49e4cacd3a57b9fb3d4a531db53c53bd3412e7e7a5`。Windows 可用 `Get-FileHash .\Lantern230.apk -Algorithm SHA256`。v2/v3 均应通过。第三方重新签名的文件不能和这一份混作相同测试证据。

[Android 16 KB 页面核对说明](https://developer.android.com/guide/practices/page-sizes)区分 APK 文件对齐、ELF 可加载段与真机运行。这里四个 `.so` 均为压缩条目，不能把压缩数据在 ZIP 里的偏移说成 16 KiB 对齐。`native_check.py` 只接受上面这份 APK；逐库读出 ABI、解压后摘要、每个 `PT_LOAD` 的文件偏移、虚拟地址和 `p_align`，另检查 `GNU_RELRO` 末页之后是否还挤着需要写入的字节。四库共 12 个载入段均为 16,384 字节对齐，未发生末页混用。没有在 16 KiB 页面实体设备上实跑。

### 一条命令核对冻结包

在源码根目录，假设 APK 位于上一级；Linux 或 WSL、Python 3.9+、Godot 4.7.2 标准编辑器。先在解压后运行 `sha256sum -c SHA256SUMS.txt` 核对源码本身。以下选一条即可：

```bash
# 只跑本地物理、存档、四组窗口双指与出杆验证；不开监听。
python3 -B tools/verify_frozen.py ../Lantern230.apk --godot godot
# 另加局域网模拟：只走 127.0.0.1，需本机 TCP 40532 空闲。
python3 -B tools/verify_frozen.py ../Lantern230.apk --godot godot --lan
```

脚本只认上文的 2.3.0 私测 APK 和同版逐弹见证，先检查整包 SHA-256，再核对原生库和 141 个游戏资源。每一项桌面引擎检查都在临时目录启动，用户数据、缓存、配置与日常游戏分开。加 `--lan` 会专门等两次约 65 秒的真实无响应超时，再打六房、24 场本机回环；等待时不是卡死。成功最后一行为 `FROZEN PASS` 开头。这个命令不安装 APK，不调用 ADB，不测试真实 Wi-Fi，也不替代签名工具。若要改游戏后测试新源码，使用下一节的 `verify.py`，不要把新包摘要硬改进本次已封存的证据。

## 2. 运行源码级测试

环境：Linux 或 WSL（解压到 Linux 文件系统）、标准版 Godot 4.7.2、Python 3。GDScript 文件用 LF 换行；先校验源包，再打开编辑器。测试器会把项目复制到临时目录，改为临时应用名、隔离 XDG 数据/缓存/配置目录。不要对日常游戏存档运行单独的场景测试。

```bash
cd Lantern230
sha256sum -c SHA256SUMS.txt
# godot 可替换为 Godot 可执行文件的绝对路径
python3 tools/verify.py --godot godot
# 增加长遍历和双进程回环（需要本机 40532 空闲）
python3 tools/verify.py --godot godot --all --lan
# 单独复现首个场景暂挂：先跑正常配对，再保持客端约 44.5 秒不轮询
python3 tools/verify.py --godot godot --lan --only pair --delay 44.5
```

`--all --lan` 的 39 组分为 22 个基础组、13 个扩展组、3 个本地网络测试和一个双进程组；导入另计，双进程组正常/冷载各做一次。不启用 `--lan` 就不运行回环监听。慢机器上的开局遍历可能要几分钟或更久，等待末行 `VERIFIED`，中途停止不能算通过。网络测试把两个进程放在同一个本机网络环境，只使用 `127.0.0.1`。该地址仅限桌面编辑器且使用隔离测试标志时开放，安卓游戏不会接受这个地址。

- `levels_and_routes`、`encore_routes`、`voyage_routes`：原八关、四残局和二十新关分开检验。新关包含 25 条路线、93 弹、几何、印记、预演、回退、局部偏差压力测试。`opening_sweep` 的 92,160 次仅是第 9 至 32 关那一弹的采样（24 关 × 两种辅瞄 × 8 档力度 × 240 方向），不是完整通关数。
- `encore_journey` 检查正式触控、拾遗、印记和重载。`album` 校验最佳回看。`market_journey` 专测旧 12 关的 465 基线、购买、反复点击和工具；全 32 关经济看下面的 `scrapbook.gd`。
- `duel_rules` 覆盖 24 场、36 个边界端点和记分；`duel_ui` 与 `duel_lab_gate` 检查界面与私测开关。`lan_bounds` 专测截断与粘包、控制帧/心跳、缓冲与不合法输入；`lan_audit` 检查不同座位、画面、转场、断线、存档隔离；`pair` 比较不同进程的逐弹停球和每景结算。
- `trial_badge`、`visible_reach`、`lift_safety` 与 `view_controls` 覆盖标签、力度表避让、收杆、双指和旋转等。无屏模式只能检查可计算状态；不能据此断言像素可读或真机触感良好。

### 单独重放 49 条向量

```bash
godot --headless --editor --import
godot --headless --path . --script tools/witness.gd
# 8/12/32 关内存存档结构与 950 个异常样本，不读取或写入玩家目录：
godot --headless --path . --script checks/profile_matrix.gd
# 只在新增关卡或修订见证时，生成一个尚不存在的新文件；不会覆盖现有记录。
godot --headless --path . --script tools/witness.gd -- --write-new /tmp/night-comparison.json
```

[见证 JSON](ROUTE-WITNESSES-v2.3.0.json) 中 `id` 从 0 开始，`chapter` 从 1 开始。`pulls_m` 是物理回拉向量（米，右为正 x、下为正 y），发射方向相反；新建一张空棋局直接调 `launch`，每次调用 `tick` 到停稳，**不加辅助瞄准**。`settles` 记录剩余目标、点星位掩码、桥是否打开和本弹物理步数。`mark_mask` 是该局触发的位，不等于印记个数。例如第 4 关要分别触发 8 和 16，合成 24 才有一枚印。`best_witness` 是样本中最短的过关弹数，不是数学最优性证明。

`drag_at_720` 是前十二关另一套独立的、按短边 720 标定的触控输入，并非物理向量简单乘比例。新 20 关触控测试把回拉向量按默认视角、行程和屏幕短边投影，再通过正常的触摸事件与辅瞄。49 条物理路线与 46 次完整触摸通关是两套统计；不要把 204 弹与 188 弹混为同一局结果。

## 3. 针对原 APK 的桌面复核（分步）

只对自己核验过的可信包运行以下命令。`apk_payload.py` 先检查完整 APK 摘要，只复制 `assets/` 下的游戏资源到新 ZIP，逐项比较解压后的 SHA-256，并确认关键 GDC、场景重映射、项目配置与测试脚本隔离。目标 ZIP 必须还不存在。驱动来自源码，真正运行的游戏脚本、场景和资源来自包内。桌面模式不使用安卓系统库。

```bash
# 在源码根目录；示例假设 APK 与源码目录并排。
set -eu
game="$PWD"
work="$(mktemp -d)"
python3 tools/apk_payload.py ../Lantern230.apk "$work/game.zip" \
  --sha256 46c54bb8e20242caed24df49e4cacd3a57b9fb3d4a531db53c53bd3412e7e7a5
cd "$work"
godot --headless --main-pack "$work/game.zip" --script "$game/tools/witness.gd" \
  -- "$game/docs/ROUTE-WITNESSES-v2.3.0.json"

# 需要可用的 X11/GL 图形环境，不能用 --headless 来保存画面。
mkdir "$work/images"
XDG_DATA_HOME="$(mktemp -d)" JADERIVER_TEST_PROFILE=isolated \
  OUT_PATH="$work/images" DP_SHORT=320 \
  godot --audio-driver Dummy --rendering-method gl_compatibility \
    --main-pack "$work/game.zip" --resolution 1600x720 \
    --script "$game/checks/scrapbook.gd" -- "$game/docs/ROUTE-WITNESSES-v2.3.0.json"
```

`scrapbook.gd` 用输入事件进首页、图卷、AI、试关、调分、灯市；回闯关，正式依序清 32 关，重走 14 条拾遗，重开读取 46 枚印记和 32 段最佳回放，再买齐并启用五件商品。可另设 `GALLERY_MENU_ONLY=1` 只跑菜单。短边 dp 是测试注入的布局参数，不是模拟真实设备的分辨率换算。截图从运行中的视口直接读取，不是设计稿。

### 多次换房与角色互换

```bash
# 在源码根目录，使用原安装包。需 Linux、Python 3.9+、Godot 4.7.2。
python3 tools/tide_test.py ../Lantern230.apk --godot godot --lan
```

该工具先检查原包 SHA-256、逐项复核游戏资源，再启动两个独立的无屏桌面进程，分别用空的临时目录构造**非空的正式进度**。一端先通过第一关，再把第二关的桥放下；另一端直接选第 32 关，白珠搭桥后离开。两边轮流开房，共六房、每房四场、每场四景；轮换精瞄与松手即弹。比较 480 组已观测的开局/停稳节点，记录球位的 float32 位型、得分、轮次、月心与先手，用 SHA-256 比对两端完整顺序，重新打开游戏验证正式进度不变。临时文件只传一次性房码和每个房间的结束栅栏；出杆、坐标与分数全由原 TCP 实现传输。测试不模拟外部 Wi-Fi、热点防火墙或硬件网络质量。

图形联机驱动 `checks/linked_play.gd` 另需两个独立桌面进程、两个空的 `XDG_DATA_HOME`，使用同一包和局部隔离的回环网络。两边均设置 `JADERIVER_TEST_PROFILE=isolated`、`OUT_PATH`（新目录）、`LAN_SYNC`（同一临时目录中尚不存在的绝对文件名）。房主 `LAN_SEAT=host`，等该文件写入完整六位码再启动 `LAN_SEAT=guest`。上面的 `--main-pack` 指令改用此驱动，不传见证文件。临时房间码不归档。相同图形环境会出现两个窗口，建议分配独立测试显示器，以免失焦影响结果。

### 双指看盘与撤回重瞄

在上面 `game` 和 `work` 已设置、冻结包资源已提取的同一终端中：

```bash
cd "$work"
for TEST_SIZE in 1600x720 1440x1080 1200x1110 900x900; do
  TEST_SIZE="$TEST_SIZE" XDG_DATA_HOME="$(mktemp -d)" JADERIVER_TEST_PROFILE=isolated \
    godot --headless --main-pack "$work/game.zip" \
      --script "$game/checks/twist_routes.gd" -- "$game/docs/ROUTE-WITNESSES-v2.3.0.json"
done
```

测试驱动在无屏模式显式设置窗口大小；短边布局参数分别为 320、576、438 和 280 dp。日志分开记录像素窗口与 Godot 拉伸后的逻辑画布。每种尺寸下的六套设置覆盖左右手、三档回拉行程、球路显示、辅瞄、精瞄或松手即弹，**不是所有选项的笛卡尔积**。每次均从真实 3D 相机把期望的物理方向投到屏幕，再向视口发送 `InputEventScreenTouch` 和 `InputEventScreenDrag`，比较控制器实际识别的向量。双指手势在 −141° 到 169° 的六个角度、0.82 到 1.94 的六个缩放间轮换，并交替松指顺序。试关里撤回后重新瞄准、确认，验证球局能精确重现，退出后第二关正式进度和文件摘要不变。该组是桌面无屏引擎精确坐标测试；选项调用其正常按键处理函数，不能代替像素、手指或硬件测试。

注意 `pulls_m` 是死区和起步缓动处理以后的物理量，不等于屏幕拖动长度。若把最轻的球也直接按比例换算，短拉档第 32 关第二条路线的第二弹会偏弱。脚本对低于 0.26 米的小力度单独做单调曲线反算；普通区间仍按行程比例，未改变游戏输入或物理设定。

### 中断与退回

下列命令承接上面的 `game`（源码绝对路径）与 `work`（从冻结 APK 得到的临时目录）两个变量，不要在真实玩家数据目录里跑：

```bash
cd "$work"
XDG_DATA_HOME="$(mktemp -d)" JADERIVER_TEST_PROFILE=isolated \
  godot --headless --main-pack "$work/game.zip" \
    --script "$game/checks/lan_recovery.gd" -- --idle
```

这个测试使用同一进程中的两份游戏场景和一份临时、非空的第二关存档，不是两部手机。同一条本机回环 TCP 链路的两席分别在 13 个节点中断：刚配好对、仅一方准备、首景等待确认、可以瞄准、拖动中、精瞄待确认、珠子滚动、等待停稳确认、客方刚申请出杆、说明页、退出确认、分景结算、等待下一景。每次只中断一席，分别用应用暂停/恢复通知和实际关闭本机套接字。另有 `--idle` 两次真实等待，分别让房主或客机静默，另一方继续正常轮询直到约 65 秒的无响应超时。去掉 `-- --idle` 可以只跑前 52 次。

逐次核对中断提示、释放端口、清理草稿和拖动、回到首页、生命期内保留正式对局对象、停钮与金币、存档摘要不变，最后重开游戏复查。恢复指**回到原来的单人进度、能继续开新房**，不意味着自动接续被打断的双人局。暂停是测试驱动调用 Godot 通知，不模拟手机系统杀进程。

## 4. 导出自己的安卓包

安装 Godot **4.7.2 对应的正式安卓导出模板**；配置 Android SDK、构建工具与 Java。此次构建环境为 Java 21、Build Tools 36.0.0，Godot 兼容渲染。`export_presets.cfg` 的 `River` 预设禁用 Godot 直接签名，源码内没有任何私钥。以新输出目录为例：

```bash
godot --headless --editor --import
godot --headless --export-release River ../night-unsigned.apk
zipalign -P 16 4 ../night-unsigned.apk ../night-aligned.apk
# 用你自己的私钥，按提示输入密码。不要把密钥或口令写入代码和历史记录。
apksigner sign --ks /path/to/your-own.keystore --out ../night-private.apk ../night-aligned.apk
apksigner verify --verbose --print-certs ../night-private.apk
zipalign -c -P 16 4 ../night-private.apk
```

仅针对 Godot 4.7.2 和本版单节点场景的复验工具：

```bash
python3 tools/compare_export.py ../Lantern230.apk ../night-unsigned.apk
```

第一份必须是本版原 APK。脚本逐项核对两份包里的游戏资源，比较 23 份编译后脚本的实际内容，并解析 UID 映射、资源索引和场景的根节点 ID。重新导入可能改变节点 ID 或索引条目排序，只有这些已识别的生成差异可以通过。这不是整包一致性、平台代码或签名检查。请同时保留 APK 的独立校验。

只有自己持有的签名能用于自己的包。想与当前私测包并存，先改包名和桌面名称。改签名还沿用同一包名不会自动覆盖旧版，**不要为了试装卸载有存档的旧包**。若准备商城发行，移除预设中的 `duel_lab`，在无隔离测试标记的实际导出包中重查菜单和进入权限；另做正式签名、隐私合规、网络权限与设备测试。

## 5. 实体设备补验单

建议每次记录手机型号、系统版本、安装包摘要、房主/客机角色、网络方式和故障现象，不记录热点密码或完整私有地址。以下是**待测清单**，不表示已完成实体设备验证。

1. A 开手机热点，B 连接；确认 A 自动列出的地址是否包含 B 网关。若不包含，走手填。交换两机角色各试一次。
2. 双方都看到冷启动首页；试错误房号、正确房号、双方准备、首景冷载、轮到谁才能拉杆。首弹和最后一弹后记录双方球位与比分。
3. 完成四景后比较每景分、总分、月心数、换先手。重赛打一弹后退出，再立即开房；两份正式存档、金币和印记都不应变化。
4. 在已连状态测试切后台、断开 Wi-Fi 和网络隔离提示。确认能回首页继续闯关、AI、灯市。换普通可信 Wi-Fi 再对打一局。
5. 横屏左右握持、刘海朝向、平板、大字、双指操作和折叠开合分别测试。特别看旧版易混的第 12 关试关标签、末关同时出现锁/羽纹以及长 IP。测帧率、热量、震动与 30 分钟连续游玩，和模拟器报告分开记录。
