`timescale 1ns/1ps
// Self-checking testbench. +test=0 fill/readback, 1..5 March C- elements,
// 6 out-of-range, 7 random (+seed=N +ops=N). +vcd dumps waves.
// Every test starts with a full unique fill and ends with a full readback.
module tb_ram_12kb;
    reg clk = 0, rst_n = 0, en = 0, we = 0;
    reg [11:0] addr = 0; reg [31:0] wdata = 0;
    wire [31:0] rdata; wire rvalid, err;
    integer seed = 1, ops = 10000, test = 0, pick, errors = 0, checks = 0, i;
    integer n_wr = 0, n_rd = 0, n_oor = 0, n_idle = 0;
    reg [31:0] model [0:3071];
    reg [31:0] last;

    ram_12kb_top dut (.clk(clk), .rst_n(rst_n), .en(en), .we(we), .addr(addr),
                      .wdata(wdata), .rdata(rdata), .rvalid(rvalid), .err(err));
    always #10 clk = ~clk;

    task check(input [31:0] d, input v, input e, input [255:0] what);
        begin
            checks = checks + 1;
            if (rdata !== d || rvalid !== v || err !== e) begin
                errors = errors + 1;
                if (errors <= 10) $display("FAIL %0s t=%0t addr=%0d got %h/%b/%b want %h/%b/%b",
                                           what, $time, addr, rdata, rvalid, err, d, v, e);
            end
        end
    endtask
    // One cycle: drive after an edge, sample just before the following one.
    task cyc(input e, input w, input [11:0] a, input [31:0] d);
        begin en = e; we = w; addr = a; wdata = d; @(posedge clk); #5; end
    endtask
    task wr(input [11:0] a, input [31:0] d);
        begin cyc(1, 1, a, d); if (a < 3072) model[a] = d;
              n_wr = n_wr + 1; check(last, 0, a >= 3072, "write"); end
    endtask
    task rd(input [11:0] a);
        begin cyc(1, 0, a, rnd(0)); last = (a < 3072) ? model[a] : 0;
              n_rd = n_rd + 1; check(last, a < 3072, a >= 3072, "read"); end
    endtask
    reg [31:0] prng;
    function [31:0] rnd(input dummy);
        begin prng = prng ^ (prng << 13); prng = prng ^ (prng >> 17);
              prng = prng ^ (prng << 5); rnd = prng; end
    endfunction
    function [31:0] pat(input integer a); pat = (a * 32'h9E3779B1) ^ 32'hA5A5_0F0F; endfunction

    initial begin
        if ($value$plusargs("seed=%d", seed)) ; if ($value$plusargs("ops=%d", ops)) ;
        if ($value$plusargs("test=%d", test)) ;
        if ($test$plusargs("vcd")) begin $dumpfile("ram.vcd"); $dumpvars(1, tb_ram_12kb); end
        prng = 32'h1234_5678 ^ (seed * 32'h9E3779B1);
        last = 0; repeat (3) @(posedge clk); #5 rst_n = 1;
        check(0, 0, 0, "reset");
        // 1. unique value everywhere, then read all: catches address aliasing
        for (i = 0; i < 3072; i = i + 1) wr(i, pat(i));
        for (i = 0; i < 3072; i = i + 1) rd(i);
        // 2. March C-: up w0; up r0w1; up r1w0; down r0w1; down r1w0; r0.
        //    Elements run separately, each from the state the previous leaves.
        if (test >= 1 && test <= 5)
            for (i = 0; i < 3072; i = i + 1) wr(i, (test == 2 || test == 4) ? ~0 : 0);
        case (test)
            1: for (i = 0; i < 3072; i = i + 1) begin rd(i); wr(i, ~0); end
            2: for (i = 0; i < 3072; i = i + 1) begin rd(i); wr(i, 0); end
            3: for (i = 3071; i >= 0; i = i - 1) begin rd(i); wr(i, ~0); end
            4: for (i = 3071; i >= 0; i = i - 1) begin rd(i); wr(i, 0); end
            5: for (i = 0; i < 3072; i = i + 1) rd(i);
            // 3. all 1024 out-of-range addresses: must flag err and not alias
            6: for (i = 3072; i < 4096; i = i + 1) begin wr(i, ~0); rd(i); n_oor = n_oor + 2; end
            // 4. random traffic against the model, with idles and mid-run reset
            7: for (i = 0; i < ops; i = i + 1) begin
                pick = rnd(0) % 8;
                case (pick)
                    0:       begin cyc(0, rnd(0), rnd(0), rnd(0));
                                   n_idle = n_idle + 1; check(last, 0, 0, "idle"); end
                    1, 2, 3: wr(rnd(0), rnd(0));
                    default: rd(rnd(0));
                endcase
                if (i == ops / 2) begin en = 0; rst_n = 0; #1 last = 0; check(0, 0, 0, "midreset");
                                        @(posedge clk); #5 rst_n = 1; end
            end
            default: ;
        endcase
        for (i = 0; i < 3072; i = i + 1) rd(i);   // contents intact at the end
        $display("test=%0d seed=%0d checks=%0d writes=%0d reads=%0d out_of_range_directed=%0d idles=%0d errors=%0d %0s",
                 test, seed, checks, n_wr, n_rd, n_oor, n_idle, errors, errors ? "FAILED" : "PASSED");
        $finish;
    end
endmodule
