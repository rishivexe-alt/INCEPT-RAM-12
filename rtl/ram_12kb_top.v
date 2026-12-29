// 12KB RAM: 3072 x 32, three 4KB banks. addr is a WORD address.
//   addr[11:10] = bank (0..2), addr[9:8] = block, addr[7:0] = word
// Bank 3 (addr >= 3072) does not exist: err pulses, writes are dropped,
// reads return 0. rvalid marks read data one cycle after the request.
module ram_12kb_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        en,
    input  wire        we,
    input  wire [11:0] addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata,
    output reg         rvalid,
    output reg         err
);
    wire [1:0]  bank = addr[11:10];
    wire [31:0] rd0, rd1, rd2;
    reg  [1:0]  sel_q;

    ram_bank_4kb u_bank0 (.clk(clk), .cs(en & (bank == 2'd0)), .we(we), .addr(addr[9:0]), .wdata(wdata), .rdata(rd0));
    ram_bank_4kb u_bank1 (.clk(clk), .cs(en & (bank == 2'd1)), .we(we), .addr(addr[9:0]), .wdata(wdata), .rdata(rd1));
    ram_bank_4kb u_bank2 (.clk(clk), .cs(en & (bank == 2'd2)), .we(we), .addr(addr[9:0]), .wdata(wdata), .rdata(rd2));

    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            sel_q  <= 2'd3;
            rvalid <= 1'b0;
            err    <= 1'b0;
        end else begin
            rvalid <= en & ~we & (bank != 2'd3);
            err    <= en & (bank == 2'd3);
            if (en & ~we) sel_q <= bank;
        end

    always @* case (sel_q)
        2'd0:    rdata = rd0;
        2'd1:    rdata = rd1;
        2'd2:    rdata = rd2;
        default: rdata = 32'd0;
    endcase
endmodule
