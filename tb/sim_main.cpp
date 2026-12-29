// Event loop for the Verilator build (--binary does not work with --hierarchical).
#include "Vtb_ram_12kb.h"
#include "verilated.h"
int main(int argc, char** argv) {
    VerilatedContext ctx;
    ctx.commandArgs(argc, argv);
    Vtb_ram_12kb top{&ctx};
    while (!ctx.gotFinish()) {
        top.eval();
        if (!top.eventsPending()) break;
        ctx.time(top.nextTimeSlot());
    }
    top.final();
    return 0;
}
