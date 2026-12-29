`timescale 1ns/1ps
// One 1KB block on real cell models (RTL with SKY130, or a layout netlist).
// +seed=N +ops=N. Fill, read back, inverse fill, random traffic, read back.
module tb_block;
    reg clk = 0, cs = 0, we = 0; reg [7:0] addr = 0; reg [31:0] wdata = 0; wire [31:0] rdata;
    reg [31:0] model [0:255]; reg [31:0] last, prng; integer seed = 1, ops = 3000, i, errors = 0, checks = 0; reg valid = 0;
    ram_block_1kb dut (.clk(clk), .cs(cs), .we(we), .addr(addr), .wdata(wdata), .rdata(rdata));
    always #10 clk = ~clk;
    function [31:0] rnd(input dummy);
        begin prng = prng ^ (prng << 13); prng = prng ^ (prng >> 17); prng = prng ^ (prng << 5); rnd = prng; end
    endfunction
    task cyc(input c, input w, input [7:0] a, input [31:0] d);
        begin
            cs = c; we = w; addr = a; wdata = d; @(posedge clk);
            if (c && w) model[a] = d; if (c && !w) begin last = model[a]; valid = 1; end
            #8;   // well after the edge, before the next inputs
            if (valid) begin checks = checks + 1; if (rdata !== last) begin errors = errors + 1;
                if (errors <= 10) $display("FAIL t=%0t addr=%0d got %h want %h", $time, a, rdata, last); end end
        end
    endtask
    initial begin
        if ($value$plusargs("seed=%d", seed)) ; if ($value$plusargs("ops=%d", ops)) ;
        prng = 32'h1234_5678 ^ (seed * 32'h9E3779B1);
        #28; for (i = 0; i < 256; i = i + 1) cyc(1, 1, i, (i * 32'h01000193) ^ 32'hA5A50F0F);
        for (i = 0; i < 256; i = i + 1) cyc(1, 0, i, rnd(0));
        for (i = 255; i >= 0; i = i - 1) cyc(1, 1, i, ~model[i]);
        for (i = 0; i < 256; i = i + 1) cyc(1, 0, i, rnd(0));
        for (i = 0; i < ops; i = i + 1) begin wdata = rnd(0); cyc(wdata[12:10] != 0, wdata[9], wdata[7:0], rnd(0)); end
        for (i = 0; i < 256; i = i + 1) cyc(1, 0, i, rnd(0));
        $display("block seed=%0d checks=%0d errors=%0d %0s", seed, checks, errors, errors ? "FAILED" : "PASSED"); $finish;
    end
endmodule
