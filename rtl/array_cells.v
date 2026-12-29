// Leaf cells of the storage array, 32 bits wide where it matters.
// SKY130 selects library cells (placed by scripts/place_array.py); otherwise
// a behavioural model with the same ports and function.

// Glitch-free clock gate
module clk_gate (input wire clk, input wire en, output wire gclk);
`ifdef SKY130
    sky130_fd_sc_hd__dlclkp_4 u_icg (.CLK(clk), .GATE(en), .GCLK(gclk));
`else
    reg en_q;
    /* verilator lint_off LATCH */
    always @(clk or en) if (!clk) en_q = en;   // transparent while clk is low
    /* verilator lint_on LATCH */
    assign gclk = clk & en_q;
`endif
endmodule

// Row select driver
module row_sel (input wire a, input wire b, output wire x);
`ifdef SKY130
    wire n;
    sky130_fd_sc_hd__nand2_2 u0 (.A(a), .B(b), .Y(n));
    sky130_fd_sc_hd__inv_8   u1 (.A(n), .Y(x));
`else
    assign x = a & b;
`endif
endmodule

// One stored word
module word_ff (input wire clk, input wire [31:0] d, output wire [31:0] q);
`ifdef SKY130
    genvar b;
    generate for (b = 0; b < 32; b = b + 1) begin : g
        sky130_fd_sc_hd__dfxtp_1 u (.CLK(clk), .D(d[b]), .Q(q[b]));
    end endgenerate
`else
    reg [31:0] r;
    always @(posedge clk) r <= d;
    assign q = r;
`endif
endmodule

// Read level 1: two adjacent words, active-low
module read_pair (input wire [31:0] q0, input wire s0, input wire [31:0] q1, input wire s1, output wire [31:0] yn);
`ifdef SKY130
    genvar b;
    generate for (b = 0; b < 32; b = b + 1) begin : g
        sky130_fd_sc_hd__a22oi_1 u (.A1(q0[b]), .A2(s0), .B1(q1[b]), .B2(s1), .Y(yn[b]));
    end endgenerate
`else
    assign yn = ~((q0 & {32{s0}}) | (q1 & {32{s1}}));
`endif
endmodule

// Read level 2: four pairs, active-high
module read_or4 (input wire [31:0] an, input wire [31:0] bn, input wire [31:0] cn, input wire [31:0] dn, output wire [31:0] y);
`ifdef SKY130
    genvar b;
    generate for (b = 0; b < 32; b = b + 1) begin : g
        sky130_fd_sc_hd__nand4_1 u (.A(an[b]), .B(bn[b]), .C(cn[b]), .D(dn[b]), .Y(y[b]));
    end endgenerate
`else
    assign y = ~(an & bn & cn & dn);
`endif
endmodule

// Root clock buffer of a block
module clk_root (input wire a, output wire x);
`ifdef SKY130
    sky130_fd_sc_hd__clkbuf_16 u (.A(a), .X(x));
`else
    assign x = a;
`endif
endmodule

// Strong buffer for a signal that spans half the array
module span_buf (input wire a, output wire x);
`ifdef SKY130
    sky130_fd_sc_hd__clkbuf_8 u (.A(a), .X(x));
`else
    assign x = a;
`endif
endmodule
