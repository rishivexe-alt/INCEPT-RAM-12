`timescale 1ns/1ps
// Short waveform demo: one word per bank, read back, then an out-of-range access.
module tb_demo;
    reg clk = 0, rst_n = 0, en = 0, we = 0; reg [11:0] addr = 0; reg [31:0] wdata = 0;
    wire [31:0] rdata; wire rvalid, err;
    ram_12kb_top dut (.clk(clk), .rst_n(rst_n), .en(en), .we(we), .addr(addr), .wdata(wdata), .rdata(rdata), .rvalid(rvalid), .err(err));
    always #10 clk = ~clk;
    task op(input e, input w, input [11:0] a, input [31:0] d); begin en = e; we = w; addr = a; wdata = d; @(posedge clk); #3; end endtask
    initial begin
        $dumpfile("demo.vcd"); $dumpvars(1, tb_demo);
        #13 rst_n = 1; #20;
        op(1, 1, 12'h005, 32'hB0B0_0005); op(1, 1, 12'h405, 32'hB1B1_0405); op(1, 1, 12'h805, 32'hB2B2_0805);
        op(1, 0, 12'h005, 0); op(1, 0, 12'h405, 0); op(1, 0, 12'h805, 0); op(1, 0, 12'hC05, 0); op(0, 0, 0, 0); op(0, 0, 0, 0); $finish;
    end
endmodule
