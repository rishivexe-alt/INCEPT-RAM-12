// 1KB block: 256 x 32, single port, synchronous read (1 cycle).
// 16 groups of 16 words. Writes: two-level clock gating (group, word) and
// write data gated per group. Reads: one-hot AND-OR next to the storage.
// Everything idle stays quiet, so power follows accesses, not capacity.
module ram_block_1kb (
    input  wire        clk,
    input  wire        cs,
    input  wire        we,
    input  wire [7:0]  addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
); /*verilator hier_block*/  // compile once, reuse 12 times in simulation
    // Both decoders are gated by cs, so a deselected block stays quiet
    wire [15:0] dec_hi = {15'd0, cs} << addr[7:4];
    wire [15:0] dec_lo = {15'd0, cs} << addr[3:0];
    wire [2:0]  clk_i;   // left half, right half, output register
    wire [15:0] lo [0:1];   // low decode, buffered per half
    wire [15:0] hi;         // high decode, buffered per group
    wire        rd_clk;     // output register is clocked only on reads
    clk_root u_clkroot0 (.a(clk), .x(clk_i[0]));
    clk_root u_clkroot1 (.a(clk), .x(clk_i[1]));
    clk_root u_clkroot2 (.a(clk), .x(clk_i[2]));

    /* verilator lint_off UNOPTFLAT */  // OR chain, not a loop
    wire [31:0] rd_or [0:16];
    assign rd_or[0] = 32'd0;

    genvar g, k;
    generate
        for (g = 0; g < 2; g = g + 1) begin : g_half
            for (k = 0; k < 16; k = k + 1) begin : g_lo
                span_buf u_buf (.a(dec_lo[k]), .x(lo[g][k]));
            end
        end
        for (g = 0; g < 16; g = g + 1) begin : g_grp
            span_buf u_buf (.a(dec_hi[g]), .x(hi[g]));
            wire        grp_we = we & hi[g];
            wire        grp_clk;
            wire [31:0] grp_d = wdata & {32{grp_we}};
            wire [31:0] q  [0:15];
            wire [15:0] row;
            wire [31:0] yn [0:7];
            wire [31:0] hit0, hit1;
            clk_gate u_cg (.clk(clk_i[g/8]), .en(grp_we), .gclk(grp_clk));
            for (k = 0; k < 16; k = k + 1) begin : g_word
                wire word_clk;
                row_sel  u_sel (.a(hi[g]), .b(lo[g/8][k]), .x(row[k]));
                // grp_clk only pulses on a write, so row alone is enough here
                clk_gate u_cg  (.clk(grp_clk), .en(row[k]), .gclk(word_clk));
                word_ff  u_ff  (.clk(word_clk), .d(grp_d), .q(q[k]));
            end
            for (k = 0; k < 8; k = k + 1) begin : g_pair
                read_pair u_rd (.q0(q[2*k]), .s0(row[2*k]), .q1(q[2*k+1]), .s1(row[2*k+1]), .yn(yn[k]));
            end
            read_or4 u_nd0 (.an(yn[0]), .bn(yn[1]), .cn(yn[2]), .dn(yn[3]), .y(hit0));
            read_or4 u_nd1 (.an(yn[4]), .bn(yn[5]), .cn(yn[6]), .dn(yn[7]), .y(hit1));
            assign rd_or[g+1] = rd_or[g] | hit0 | hit1;
        end
    endgenerate

    clk_gate u_rdcg (.clk(clk_i[2]), .en(cs & ~we), .gclk(rd_clk));
    always @(posedge rd_clk) rdata <= rd_or[16];
endmodule
/* verilator lint_on UNOPTFLAT */
