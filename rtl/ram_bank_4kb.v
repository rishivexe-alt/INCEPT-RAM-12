// 4KB bank: 1024 x 32, built from four 1KB blocks.
module ram_bank_4kb (
    input  wire        clk,
    input  wire        cs,
    input  wire        we,
    input  wire [9:0]  addr,
    input  wire [31:0] wdata,
    output wire [31:0] rdata
);
    wire [3:0]  blk_cs = {4{cs}} & (4'd1 << addr[9:8]);
    wire [31:0] rd0, rd1, rd2, rd3;
    reg  [1:0]  sel_q;

    always @(posedge clk) if (cs & ~we) sel_q <= addr[9:8];

    ram_block_1kb u_blk0 (.clk(clk), .cs(blk_cs[0]), .we(we), .addr(addr[7:0]), .wdata(wdata), .rdata(rd0));
    ram_block_1kb u_blk1 (.clk(clk), .cs(blk_cs[1]), .we(we), .addr(addr[7:0]), .wdata(wdata), .rdata(rd1));
    ram_block_1kb u_blk2 (.clk(clk), .cs(blk_cs[2]), .we(we), .addr(addr[7:0]), .wdata(wdata), .rdata(rd2));
    ram_block_1kb u_blk3 (.clk(clk), .cs(blk_cs[3]), .we(we), .addr(addr[7:0]), .wdata(wdata), .rdata(rd3));

    assign rdata = sel_q[1] ? (sel_q[0] ? rd3 : rd2) : (sel_q[0] ? rd1 : rd0);
endmodule
