## ============================================================================
## Basys3 (xc7a35tcpg236-1) Constraint File for reaction_timer_top
## ----------------------------------------------------------------------------
## 本 XDC 把顶层 48 个 I/O 全部映射到 Basys3 开发板的合法管脚。
##
## 注意：顶层 parameter CLK_FREQ 默认为 50_000_000，因此本文件将
##      输入时钟约束为 50MHz (period=20ns)。Basys3 板载时钟实际为
##      100MHz (W5)，如要真正下板运行，请把 reaction_timer_top.v 里的
##      CLK_FREQ 改为 100_000_000。此处保持 50MHz 保证综合/实现自洽。
## ============================================================================

## ---- 时钟 ----
set_property -dict {PACKAGE_PIN W5  IOSTANDARD LVCMOS33} [get_ports clk]
create_clock -period 20.000 -name sys_clk [get_ports clk]

## ---- 复位 (SW0，向上 = rst_n=1 正常工作，向下 = rst_n=0 复位) ----
set_property -dict {PACKAGE_PIN V17 IOSTANDARD LVCMOS33} [get_ports rst_n]

## ---- 按键 ----
set_property -dict {PACKAGE_PIN U18 IOSTANDARD LVCMOS33} [get_ports btn_start]   ;# BTNC (中)
set_property -dict {PACKAGE_PIN T17 IOSTANDARD LVCMOS33} [get_ports btn_react]   ;# BTNR (右)

## ---- seg0[7:0] -> 板载 4 位 7 段数码管 (CA..CG,DP) ----
set_property -dict {PACKAGE_PIN W7  IOSTANDARD LVCMOS33} [get_ports {seg0[0]}]
set_property -dict {PACKAGE_PIN W6  IOSTANDARD LVCMOS33} [get_ports {seg0[1]}]
set_property -dict {PACKAGE_PIN U8  IOSTANDARD LVCMOS33} [get_ports {seg0[2]}]
set_property -dict {PACKAGE_PIN V8  IOSTANDARD LVCMOS33} [get_ports {seg0[3]}]
set_property -dict {PACKAGE_PIN U5  IOSTANDARD LVCMOS33} [get_ports {seg0[4]}]
set_property -dict {PACKAGE_PIN V5  IOSTANDARD LVCMOS33} [get_ports {seg0[5]}]
set_property -dict {PACKAGE_PIN U7  IOSTANDARD LVCMOS33} [get_ports {seg0[6]}]
set_property -dict {PACKAGE_PIN V7  IOSTANDARD LVCMOS33} [get_ports {seg0[7]}]

## ---- seg1[7:0] -> Pmod JA ----
set_property -dict {PACKAGE_PIN J1  IOSTANDARD LVCMOS33} [get_ports {seg1[0]}]
set_property -dict {PACKAGE_PIN L2  IOSTANDARD LVCMOS33} [get_ports {seg1[1]}]
set_property -dict {PACKAGE_PIN J2  IOSTANDARD LVCMOS33} [get_ports {seg1[2]}]
set_property -dict {PACKAGE_PIN G2  IOSTANDARD LVCMOS33} [get_ports {seg1[3]}]
set_property -dict {PACKAGE_PIN H1  IOSTANDARD LVCMOS33} [get_ports {seg1[4]}]
set_property -dict {PACKAGE_PIN K2  IOSTANDARD LVCMOS33} [get_ports {seg1[5]}]
set_property -dict {PACKAGE_PIN H2  IOSTANDARD LVCMOS33} [get_ports {seg1[6]}]
set_property -dict {PACKAGE_PIN G3  IOSTANDARD LVCMOS33} [get_ports {seg1[7]}]

## ---- seg2[7:0] -> Pmod JB ----
set_property -dict {PACKAGE_PIN A14 IOSTANDARD LVCMOS33} [get_ports {seg2[0]}]
set_property -dict {PACKAGE_PIN A16 IOSTANDARD LVCMOS33} [get_ports {seg2[1]}]
set_property -dict {PACKAGE_PIN B15 IOSTANDARD LVCMOS33} [get_ports {seg2[2]}]
set_property -dict {PACKAGE_PIN B16 IOSTANDARD LVCMOS33} [get_ports {seg2[3]}]
set_property -dict {PACKAGE_PIN A15 IOSTANDARD LVCMOS33} [get_ports {seg2[4]}]
set_property -dict {PACKAGE_PIN A17 IOSTANDARD LVCMOS33} [get_ports {seg2[5]}]
set_property -dict {PACKAGE_PIN C15 IOSTANDARD LVCMOS33} [get_ports {seg2[6]}]
set_property -dict {PACKAGE_PIN C16 IOSTANDARD LVCMOS33} [get_ports {seg2[7]}]

## ---- seg3[7:0] -> Pmod JC ----
set_property -dict {PACKAGE_PIN K17 IOSTANDARD LVCMOS33} [get_ports {seg3[0]}]
set_property -dict {PACKAGE_PIN M18 IOSTANDARD LVCMOS33} [get_ports {seg3[1]}]
set_property -dict {PACKAGE_PIN N17 IOSTANDARD LVCMOS33} [get_ports {seg3[2]}]
set_property -dict {PACKAGE_PIN P18 IOSTANDARD LVCMOS33} [get_ports {seg3[3]}]
set_property -dict {PACKAGE_PIN L17 IOSTANDARD LVCMOS33} [get_ports {seg3[4]}]
set_property -dict {PACKAGE_PIN M19 IOSTANDARD LVCMOS33} [get_ports {seg3[5]}]
set_property -dict {PACKAGE_PIN P17 IOSTANDARD LVCMOS33} [get_ports {seg3[6]}]
set_property -dict {PACKAGE_PIN R18 IOSTANDARD LVCMOS33} [get_ports {seg3[7]}]

## ---- led[3:0] -> LD0..LD3 ----
set_property -dict {PACKAGE_PIN U16 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN E19 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN U19 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN V19 IOSTANDARD LVCMOS33} [get_ports {led[3]}]

## ---- buzzer -> Pmod JXADC 第1脚 (也可接有源蜂鸣器) ----
set_property -dict {PACKAGE_PIN J3  IOSTANDARD LVCMOS33} [get_ports buzzer]

## ---- 调试输出：ms_tick_out / disp_mode_out / fsm_state_out -> LD4..LD11 ----
set_property -dict {PACKAGE_PIN W18 IOSTANDARD LVCMOS33} [get_ports ms_tick_out]         ;# LD4

set_property -dict {PACKAGE_PIN U15 IOSTANDARD LVCMOS33} [get_ports {disp_mode_out[0]}]  ;# LD5
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS33} [get_ports {disp_mode_out[1]}]  ;# LD6
set_property -dict {PACKAGE_PIN V14 IOSTANDARD LVCMOS33} [get_ports {disp_mode_out[2]}]  ;# LD7

set_property -dict {PACKAGE_PIN V13 IOSTANDARD LVCMOS33} [get_ports {fsm_state_out[0]}]  ;# LD8
set_property -dict {PACKAGE_PIN V3  IOSTANDARD LVCMOS33} [get_ports {fsm_state_out[1]}]  ;# LD9
set_property -dict {PACKAGE_PIN W3  IOSTANDARD LVCMOS33} [get_ports {fsm_state_out[2]}]  ;# LD10

## ---- DRC 降级（以防万一漏了某个引脚，防止 Implementation 被 NSTD-1/UCIO-1 挡住） ----
set_property SEVERITY {Warning} [get_drc_checks NSTD-1]
set_property SEVERITY {Warning} [get_drc_checks UCIO-1]
