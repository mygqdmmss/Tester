# Human Reaction Timer (人体反应测试仪)

一个基于 Verilog HDL 实现的人体反应时间测试仪。先在 Vivado / Icarus 中做行为与时序仿真、在 NVBoard 虚拟开发板上验证交互，最后移植到 Digilent Basys3 (Xilinx Artix-7 `xc7a35tcpg236-1`) 真实硬件。

## 功能概述

- 启动后随机延迟 0.5–5 s，再点亮"刺激" LED；
- 用户按下反应键，4 位数码管显示本次反应时间 (ms)；
- 连续测 3 次后显示平均值，可循环测试；
- 提前抢按判为犯规，显示 `----`；
- 16 个 LED 跑灯/闪烁等状态指示；
- 蜂鸣器接口预留（Basys3 板上未引出，未连接）。

## 仓库结构

```
.
├── rtl/                     # 与平台无关的核心 RTL（10 个 .v + 一份 xdc 模板）
│   ├── reaction_timer_top.v # 顶层
│   ├── reaction_fsm.v       # 主控状态机
│   ├── ms_tick_gen.v        # 毫秒节拍
│   ├── debounce.v           # 按键消抖
│   ├── lfsr_rng.v           # LFSR 随机数
│   ├── seg7_decoder.v       # 7 段译码
│   ├── display_mux.v        # 显示选择
│   ├── buzzer_ctrl.v        # 蜂鸣器
│   ├── led_effects.v        # LED 特效
│   └── constraints_example.xdc
│
├── sim/                     # Icarus Verilog 行为/时序仿真
│   ├── Makefile
│   ├── tb_reaction_timer.v  # 行为仿真 TB
│   └── tb_timing_sim.v      # 实现后时序仿真 TB（仅外部端口）
│
├── nvboard/                 # NVBoard 虚拟开发板（Verilator + GTK）
│   ├── Makefile             # NVBOARD_HOME 默认 $(HOME)/nvboard，可命令行覆盖
│   ├── vsrc/top.v           # NVBoard 适配顶层
│   ├── csrc/main.cpp        # 仿真驱动（含状态机日志）
│   └── constr/top.nxdc      # NVBoard 引脚约束
│
├── basys3/                  # Basys3 实板部署
│   ├── src/
│   │   ├── reaction_timer_basys3.v  # 100MHz 时钟 + 多路复用扫描 + 软复位 + LED 特效
│   │   └── basys3.xdc               # 全部 48 个 IO 约束
│   └── sim/
│       └── tb_reaction_timer_basys3.v  # 用 CLK_HZ=400k、SCAN_DIV=400 加速的 TB
│
└── docs/
    └── images/              # 系统框图、流程图
```

## 平台与工具

| 阶段 | 工具 | 说明 |
| --- | --- | --- |
| 行为/时序仿真 | Icarus Verilog 12 + GTKWave | `cd sim && make` |
| Vivado 行为/综合/实现/时序仿真 | Vivado 2023.2 | 直接把 `rtl/` 下文件加入工程 |
| 虚拟开发板 | NVBoard + Verilator | `cd nvboard && make NVBOARD_HOME=/path/to/nvboard run` |
| 真实硬件 | Digilent Basys3 (xc7a35tcpg236-1) | Vivado 2023.2 + 100 MHz 板载晶振 |

核心 RTL 默认 `CLK_FREQ = 50_000_000`；上板时通过 `parameter` 覆盖为 `100_000_000`，仿真时通过 TB 覆盖为更小的值以加速。

## 快速开始

### 1. Icarus 行为仿真

```bash
cd sim
make            # 生成 reaction_timer.vvp、reaction_timer.vcd
make wave       # 用 GTKWave 打开波形（可选）
make clean
```

### 2. NVBoard 虚拟开发板

需要先按 NVBoard 官方指南安装 NVBoard 与 Verilator。

```bash
cd nvboard
make NVBOARD_HOME=/path/to/nvboard run
```

按键映射：BTNC=开始 / BTNR=反应 / BTNU=软复位。

### 3. Basys3 上板

1. Vivado 2023.2 新建工程，目标器件 `xc7a35tcpg236-1`；
2. 添加 `rtl/` 下全部 `.v`（不要 `constraints_example.xdc`）和 `basys3/src/reaction_timer_basys3.v` 作为 design source；
3. 添加 `basys3/src/basys3.xdc` 作为 constraint；
4. 顶层设为 `reaction_timer_basys3`；
5. 综合 → 实现 → 生成 bitstream → 烧录到 Basys3。

板上操作：`SW0` 上拨为运行（下拨为复位）；`BTNU` 软复位；`BTNC` 开始 / 进入下一次；`BTNR` 反应键。

### 4. Basys3 行为仿真（Vivado XSim）

把 `basys3/sim/tb_reaction_timer_basys3.v` 加入 simulation source，TB 通过参数覆盖把时钟降到 400 kHz、扫描分频降到 400，并 `force` LFSR 输出固定延时，整套 6 个测试 ~1 s 内跑完。

## 引脚映射（Basys3）

| 信号 | 引脚 | 板上元件 |
| --- | --- | --- |
| `clk` | W5 | 100 MHz 晶振 |
| `rst_n` | V17 | SW0（上=运行 / 下=复位） |
| `btn_reset` | T18 | BTNU（软复位） |
| `btn_start` | U18 | BTNC |
| `btn_react` | T17 | BTNR |
| `seg[7:0]` | W7 V7 U7 V5 U5 V8 U8 W6 | CA–CG, DP（共阳） |
| `an[3:0]`  | U2 U4 V4 W4 | AN0–AN3（低有效） |
| `led[15:0]`| 见 `basys3/src/basys3.xdc` | LD0–LD15 |

## 许可

MIT License，详见 [LICENSE](LICENSE)。
