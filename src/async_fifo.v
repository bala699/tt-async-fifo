
`timescale 1ns / 1ps

module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4,
    parameter DEPTH = 16,
    parameter ALMOST_FULL_THRESHOLD = 12,
    parameter ALMOST_EMPTY_THRESHOLD = 2
)(
    input wire wr_clk,
    input wire rd_clk,
    input wire rst_n,

    input wire wr_en,
    input wire rd_en,

    input wire [DATA_WIDTH-1:0] data_in,
    output reg [DATA_WIDTH-1:0] data_out,

    output reg full,
    output reg empty,
    output wire almost_full,
    output wire almost_empty
);

//================================================
// 1. FIFO MEMORY
//================================================

reg [DATA_WIDTH-1:0] fifo_mem [0:DEPTH-1];

//================================================
// 2. RESET SYNCHRONIZERS
// Asynchronous assertion, synchronous release
//================================================

(* ASYNC_REG = "TRUE" *) reg [1:0] wr_reset_sync;
(* ASYNC_REG = "TRUE" *) reg [1:0] rd_reset_sync;

always @(posedge wr_clk or negedge rst_n) begin
    if (!rst_n)
        wr_reset_sync <= 2'b00;
    else
        wr_reset_sync <= {wr_reset_sync[0], 1'b1};
end

always @(posedge rd_clk or negedge rst_n) begin
    if (!rst_n)
        rd_reset_sync <= 2'b00;
    else
        rd_reset_sync <= {rd_reset_sync[0], 1'b1};
end

wire wr_rst_n = wr_reset_sync[1];
wire rd_rst_n = rd_reset_sync[1];

//================================================
// 3. BINARY AND GRAY POINTERS
//================================================

reg [ADDR_WIDTH:0] wr_bin;
reg [ADDR_WIDTH:0] rd_bin;

reg [ADDR_WIDTH:0] wr_gray;
reg [ADDR_WIDTH:0] rd_gray;

//================================================
// 4. TWO-STAGE POINTER SYNCHRONIZERS
//================================================

// Read pointer synchronized into write domain
(* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] rd_gray_sync1;
(* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] rd_gray_sync2;

// Write pointer synchronized into read domain
(* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] wr_gray_sync1;
(* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] wr_gray_sync2;

always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin
        rd_gray_sync1 <= 0;
        rd_gray_sync2 <= 0;
    end
    else begin
        rd_gray_sync1 <= rd_gray;
        rd_gray_sync2 <= rd_gray_sync1;
    end
end

always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin
        wr_gray_sync1 <= 0;
        wr_gray_sync2 <= 0;
    end
    else begin
        wr_gray_sync1 <= wr_gray;
        wr_gray_sync2 <= wr_gray_sync1;
    end
end

//================================================
// 5. READ AND WRITE ACCEPTANCE
//================================================

wire wr_accept;
wire rd_accept;

assign wr_accept = wr_en && !full;
assign rd_accept = rd_en && !empty;

//================================================
// 6. NEXT POINTER CALCULATION
//================================================

wire [ADDR_WIDTH:0] wr_bin_next;
wire [ADDR_WIDTH:0] rd_bin_next;

wire [ADDR_WIDTH:0] wr_gray_next;
wire [ADDR_WIDTH:0] rd_gray_next;

assign wr_bin_next = wr_bin + wr_accept;
assign rd_bin_next = rd_bin + rd_accept;

assign wr_gray_next = (wr_bin_next >> 1) ^ wr_bin_next;
assign rd_gray_next = (rd_bin_next >> 1) ^ rd_bin_next;

//================================================
// 7. FULL AND EMPTY DETECTION
//================================================

wire full_next;
wire empty_next;

assign full_next =
    (wr_gray_next ==
     {~rd_gray_sync2[ADDR_WIDTH:ADDR_WIDTH-1],
       rd_gray_sync2[ADDR_WIDTH-2:0]});

assign empty_next = (rd_gray_next == wr_gray_sync2);

//================================================
// 8. WRITE POINTER AND FULL FLAG
//================================================

always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin
        wr_bin <= 0;
        wr_gray <= 0;
        full <= 1'b0;
    end
    else begin
        wr_bin <= wr_bin_next;
        wr_gray <= wr_gray_next;
        full <= full_next;
    end
end

//================================================
// 9. READ POINTER, EMPTY FLAG AND DATA OUTPUT
//================================================

always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin
        rd_bin <= 0;
        rd_gray <= 0;
        empty <= 1'b1;
        data_out <= 0;
    end
    else begin
        rd_bin <= rd_bin_next;
        rd_gray <= rd_gray_next;
        empty <= empty_next;

        if (rd_accept)
            data_out <= fifo_mem[rd_bin[ADDR_WIDTH-1:0]];
    end
end

//================================================
// 10. FIFO MEMORY WRITE
//================================================

always @(posedge wr_clk) begin
    if (wr_rst_n && wr_accept)
        fifo_mem[wr_bin[ADDR_WIDTH-1:0]] <= data_in;
end

//================================================
// 11. GRAY TO BINARY CONVERSION
//================================================

function [ADDR_WIDTH:0] gray_to_binary;
    input [ADDR_WIDTH:0] gray;
    integer i;

    begin
        gray_to_binary[ADDR_WIDTH] = gray[ADDR_WIDTH];

        for (i = ADDR_WIDTH-1; i >= 0; i = i-1)
            gray_to_binary[i] =
                gray_to_binary[i+1] ^ gray[i];
    end
endfunction

//================================================
// 12. FIFO OCCUPANCY ESTIMATION
//================================================

wire [ADDR_WIDTH:0] rd_bin_sync;
wire [ADDR_WIDTH:0] wr_bin_sync;

wire [ADDR_WIDTH:0] wr_occupancy;
wire [ADDR_WIDTH:0] rd_occupancy;

// Write-domain occupancy estimate
assign rd_bin_sync = gray_to_binary(rd_gray_sync2);
assign wr_occupancy = wr_bin - rd_bin_sync;

// Read-domain occupancy estimate
assign wr_bin_sync = gray_to_binary(wr_gray_sync2);
assign rd_occupancy = wr_bin_sync - rd_bin;

//================================================
// 13. ALMOST FULL AND ALMOST EMPTY FLAGS
//================================================

assign almost_full =
    (wr_occupancy >= ALMOST_FULL_THRESHOLD);

assign almost_empty =
    (rd_occupancy <= ALMOST_EMPTY_THRESHOLD);

endmodule
