RTL_DIR = ../rtl
TB_DIR  = ../tb

RTL_SRC = $(RTL_DIR)/ms_tick_gen.v \
          $(RTL_DIR)/debounce.v \
          $(RTL_DIR)/lfsr_rng.v \
          $(RTL_DIR)/seg7_decoder.v \
          $(RTL_DIR)/display_mux.v \
          $(RTL_DIR)/buzzer_ctrl.v \
          $(RTL_DIR)/reaction_fsm.v \
          $(RTL_DIR)/reaction_timer_top.v

TB_SRC  = $(TB_DIR)/tb_reaction_timer.v

.PHONY: all sim wave clean

all: sim

sim: $(RTL_SRC) $(TB_SRC)
	iverilog -o reaction_timer.vvp -g2012 $(RTL_SRC) $(TB_SRC)
	vvp reaction_timer.vvp

wave: sim
	gtkwave reaction_timer.vcd &

clean:
	rm -f reaction_timer.vvp reaction_timer.vcd
