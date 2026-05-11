#include <nvboard.h>
#include <Vtop.h>
#include <stdio.h>
#include <time.h>

#define SIM_CLK_FREQ 400000UL

static TOP_NAME dut;
void nvboard_bind_all_pins(TOP_NAME* top);

static void single_cycle() {
    dut.clk = 0; dut.eval();
    dut.clk = 1; dut.eval();
}

static void reset(int n) {
    dut.rst = 1;
    while (n-- > 0) single_cycle();
    dut.rst = 0;
}

static long get_us() {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1000000L + ts.tv_nsec / 1000;
}

static const char* state_name(int s) {
    switch (s) {
        case 0: return "IDLE";
        case 1: return "WAIT (----)";
        case 2: return "GO!  (||||)";
        case 3: return "RESULT";
        case 4: return "AVERAGE";
        default: return "???";
    }
}

int main() {
    nvboard_bind_all_pins(&dut);
    nvboard_init();
    reset(10);

    printf("\n  BTNC (middle) = START\n");
    printf("  BTNR (right)  = REACT\n\n");

    int prev_state = -1;
    long start_us = get_us();
    unsigned long sim_cycles = 0;

    while (1) {
        long now_us = get_us();
        long real_elapsed_us = now_us - start_us;

        unsigned long target_cycles = (unsigned long)(
            (double)real_elapsed_us * SIM_CLK_FREQ / 1000000.0);

        unsigned long to_run = 0;
        if (target_cycles > sim_cycles)
            to_run = target_cycles - sim_cycles;

        if (to_run > SIM_CLK_FREQ / 10)
            to_run = SIM_CLK_FREQ / 10;

        for (unsigned long i = 0; i < to_run; i++)
            single_cycle();
        sim_cycles += to_run;

        nvboard_update();

        int state = dut.top__DOT__u_core__DOT__u_fsm__DOT__state;
        if (state != prev_state) {
            int val  = dut.top__DOT__u_core__DOT__display_val;
            int mode = dut.top__DOT__u_core__DOT__disp_mode;
            unsigned long sim_ms = sim_cycles / (SIM_CLK_FREQ / 1000);
            printf("  [%lu.%lus] %s", sim_ms/1000, (sim_ms/100)%10,
                   state_name(state));
            switch (state) {
                case 2: printf("  >>> PRESS R! <<<"); break;
                case 3:
                    if (mode == 4) printf("  FAIL!");
                    else           printf("  %d ms", val);
                    break;
                case 4: printf("  avg = %d ms", val); break;
            }
            printf("\n");
            fflush(stdout);
            prev_state = state;
        }

        struct timespec ts = {0, 2000000};
        nanosleep(&ts, NULL);
    }

    nvboard_quit();
    return 0;
}
