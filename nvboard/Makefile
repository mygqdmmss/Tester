TOPNAME = top
NXDC_FILES = constr/top.nxdc
INC_PATH ?=

VERILATOR = verilator
VERILATOR_CFLAGS += -MMD -cc \
	-O3 --x-assign fast --x-initial fast --noassert \
	-Wno-WIDTH -Wno-CASEINCOMPLETE -Wno-UNUSED

BUILD_DIR = ./build
OBJ_DIR = $(BUILD_DIR)/obj_dir
BIN = $(BUILD_DIR)/$(TOPNAME)

default: $(BIN)

$(shell mkdir -p $(BUILD_DIR))

# NVBoard home (override on the command line, e.g. `make NVBOARD_HOME=/path/to/nvboard`)
NVBOARD_HOME ?= $(HOME)/nvboard

# Constraint file -> auto_bind.cpp
SRC_AUTO_BIND = $(abspath $(BUILD_DIR)/auto_bind.cpp)
$(SRC_AUTO_BIND): $(NXDC_FILES)
	python3 $(NVBOARD_HOME)/scripts/auto_pin_bind.py $^ $@

# Verilog sources
RTL_DIR = $(abspath ../rtl)
VSRCS = $(abspath ./vsrc/top.v)
VSRCS += $(RTL_DIR)/reaction_timer_top.v
VSRCS += $(RTL_DIR)/reaction_fsm.v
VSRCS += $(RTL_DIR)/ms_tick_gen.v
VSRCS += $(RTL_DIR)/debounce.v
VSRCS += $(RTL_DIR)/lfsr_rng.v
VSRCS += $(RTL_DIR)/seg7_decoder.v
VSRCS += $(RTL_DIR)/display_mux.v
VSRCS += $(RTL_DIR)/buzzer_ctrl.v

# C++ sources
CSRCS = $(shell find $(abspath ./csrc) -name "*.c" -or -name "*.cc" -or -name "*.cpp")
CSRCS += $(SRC_AUTO_BIND)

# NVBoard build rules
include $(NVBOARD_HOME)/scripts/nvboard.mk

# Verilator flags
INCFLAGS = $(addprefix -I, $(INC_PATH))
CXXFLAGS += $(INCFLAGS) -DTOP_NAME="\"V$(TOPNAME)\""

# Step 1: Run Verilator to generate C++ and Makefile
# Step 2: Build using generated Makefile
# Pass C++ sources directly to verilator so they appear in VM_USER_CLASSES
$(BIN): $(VSRCS) $(CSRCS) $(NVBOARD_ARCHIVE)
	@rm -rf $(OBJ_DIR)
	$(VERILATOR) $(VERILATOR_CFLAGS) \
		--top-module $(TOPNAME) $(VSRCS) $(CSRCS) \
		$(addprefix -CFLAGS , $(CXXFLAGS)) $(addprefix -LDFLAGS , $(LDFLAGS)) \
		--Mdir $(OBJ_DIR) --exe -o $(abspath $(BIN))
	make -C $(OBJ_DIR) -f V$(TOPNAME).mk \
		USER_LDLIBS="$(NVBOARD_ARCHIVE)" \
		USER_CPPFLAGS="$(CXXFLAGS)"

all: default

run: $(BIN)
	@$^

clean:
	rm -rf $(BUILD_DIR)

.PHONY: default all clean run
