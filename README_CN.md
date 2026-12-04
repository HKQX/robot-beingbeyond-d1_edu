# robot-beingbeyond-d1_edu

*[English](./README.md)*

`robonix.robot.beingbeyond.d1_edu` — BeingBeyond D1 EDU 桌面机器人的 Robonix 整机部署仓：
固定底座 2 自由度头部 + 6 自由度机械臂（共用一条串口链路）+ 六轴灵巧手 + 左眼 USB 双目相机。

核心是**方块抓取技能**（`cube_grasp`，6 个 MCP 工具），
由 `rbnx chat` 经 pilot 触发。无 ROS 2——所有原语直连厂商 SDK 并以 gRPC 提供能力。

<img src="./assets/robot.jpg" alt="BeingBeyond D1 EDU 桌面机器人" width="560">

## 能力

| MCP 工具 | 作用 |
|---|---|
| `grasp_cube` | 单次调用完成检测 → 抓取 → 放回原位 → 退回。**chat 默认入口** |
| `pick_cube` / `place_cube` | 抓起并保持 holding / 放回并退回 |
| `detect` | 只读：返回桌面方块的基座系坐标与朝向 |
| `verify` | 复核某位置有无方块 |
| `show_cubes` | 头部转到标定视角，机器人桌面弹出实时画面 |

设备调用总开关为环境变量 `D1_GRASP_LIVE=1`（默认关闭）；自动动作不需要终端，
分阶段流程需要交互终端。调用语义、参数与失败数据见技能包 `CAPABILITY.md`。

## 平台与硬件盘点

**计算平台**：Jetson（aarch64），native（非容器）。**无 ROS 2**——原语直连 EDU SDK/DexHand SDK，
以 gRPC 提供能力。Python 3.10（部署 venv `~/d1_edu_deploy/venv-py310`）。构建验证所用
Robonix 版本：`rbnx 1.1.0`（commit `e66e4abe…`，2026-11-28 构建）。

**硬件与连接**：

| 设备 | 连接 |
|---|---|
| 头部 + 机械臂（2 + 6 DOF） | 串口 `/dev/ttyUSB0` @ 1000000（**头与臂共用这一个口**，优先 `/dev/serial/by-id/...`） |
| 灵巧手 | PCAN-USB（0c72:000c）`can1` @ 1000000（`start.sh` 只读识别；DOWN 时由手原语 init 拉起） |
| 相机 | USB 双目（SunplusIT SPCA2100），取左眼 640×480@30 |

**坐标系**：整机只维护一棵 URDF（`urdf/robot_right_hand.urdf`，与 EDU SDK 默认模型逐字节一致），
根 link 为 `link0`，头链、臂链、手与相机 frame 均在其内。固定底座、无 ROS 2，故没有 TF 发布方——
像素→base 的变换由技能内手眼标定单应完成，标定文件是这条链路的唯一真值来源。

**安全边界**：

- **无软件急停**。只能靠硬件断电 / 物理急停。首次运动前必须验证硬件急停可独立停住臂与手。
- arm 的 `move_pose` 仅在 IK 收敛且位置误差 ≤ `ik_pos_tol`（默认 0.01 m）、姿态误差 ≤ `ik_rot_tol` 时下发，
  否则报错不动作；命令成功 ≠ 到位，闭手/接触 ≠ 抓牢。
- 总线权限：串口需 `dialout` 组或 udev 规则；手 CAN 的免密 sudo 规则见手原语 README。
- 看门狗：任何提供方在输入超时、进程退出或 `CMD_SHUTDOWN` 时停止硬件输出。
- 无碰撞规划与桌面接触检测；技能不做碰撞检查，运动期间须有人到场。

## 部署构成

| 类型 | 实例名 | 包 | 来源 |
|---|---|---|---|
| primitive | `d1_arm` | `robonix.primitive.beingbeyond.d1_edu.arm` | 本仓同级 `primitive-beingbeyond-d1_edu-arm-rbnx` |
| primitive | `d1_hand` | `robonix.primitive.beingbeyond.d1_edu.hand` | 本仓同级 `primitive-beingbeyond-d1_edu-hand-rbnx` |
| primitive | `d1_camera` | `robonix.primitive.beingbeyond.d1_edu.camera` | 本仓同级 `primitive-beingbeyond-d1_edu-camera-rbnx` |
| skill | `cube_grasp` | `robonix.skill.cube_grasp` | 本仓同级 `skill-cube_grasp-rbnx` |

本仓只做**组装与本体专属配置**：清单、soma/urdf、离线标定工具。每个包的能力表、配置字段
（`config.spec`）与安全说明见各包自己的 README；技能不随包携带 YOLO 权重等私人资产，
运行时经配置指向本机位置（见技能包 `models/README.md`）。

## 结构

```
robot-beingbeyond-d1_edu/
├── robonix_manifest.yaml   # 部署清单：系统组件 + 3 原语 + 1 技能
├── soma.yaml               # D1 EDU body model（urdf.path → ./urdf/）
├── .env.example            # 设备路径 + VLM 端点模板（copy 为 .env）
├── assets/robot.jpg        # catalog 预览图
├── build.sh / start.sh / stop.sh   # 便捷入口（内联环境准备）
├── urdf/
│   ├── robot_right_hand.urdf   # 整机 URDF（供 soma / IK 用），根 link = link0
│   └── meshes/                 # URDF 引用的 STL（含 right_hand/）
└── tools/
    └── arm_calibration/    # 手眼标定工具链（采点/拟合/验证；可运动，须现场授权）
```

## 部署与启动

前置：EDU SDK 已装入部署 venv（`requirements.txt` 见各包）、`rbnx` 在 PATH
（或 `RBNX_BIN` 指定）、三个设备就绪且总线权限已配。

```bash
cp .env.example .env && $EDITOR .env    # 设备路径 + VLM_BASE_URL / VLM_API_KEY / VLM_MODEL
bash build.sh                           # rbnx build -f（占位设备变量，不碰硬件）
bash start.sh                           # 校验设备 → rbnx boot（启动真实原语，激活可能运动）
```

另一终端验收：

```bash
rbnx caps -v                            # 3 原语为 ACTIVE；技能 INACTIVE（规范行为）
rbnx logs -d ./rbnx-boot/logs -l warn
rbnx chat                               # 例："抓一下红色方块"
bash stop.sh                            # 可能触发回 home 与张手，不能当急停
```

**首次上机不要从运动开始**：先复制清单为无运动副本（移除运动原语条目），只验证相机快照、
`arm/get_state`、技能 `detect` 等只读能力；确认返回坐标合理后再逐个加回运动实例。
抓取前提：桌面只有一个方块（当前模型只识别红方块）、手臂范围内无人无物；技能返回 `unknown` 时必须有人到场检查。

## 说明

- 技能的标定/对准/手型数据在技能包 `models/`（本机专属，指纹绑定）；YOLO OBB 权重
  （best.pt 及推理 venv）为个人模型，暂不放入包内，运行时经配置指向本机位置。
- 对准参数只在桌面中间一个位置校准过；目标偏离该位置越远，落点偏差越大，抓取前先用
  `detect`/`verify` 复核。
- 头部相机重装或桌面高度变化后必须重新标定（`tools/arm_calibration/`）。
- arm 运动档位、速度等本体参数在清单 `config:` 中调整，依据见各包 `config.spec`。

## License

MulanPSL-2.0
