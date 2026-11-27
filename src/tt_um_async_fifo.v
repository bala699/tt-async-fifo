`timescale 1ns / 1ps

module tt_um_async_fifo (
    input  wire [7:0] ui_in,    // Dedicated inputs: Data In [7:0]
    output wire [7:0] uo_out,   // Dedicated outputs: Data Out [7:0]
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (1 = output, 0 = input)
    input  wire       ena,      // always 1 when the design is powered
    input  wire       clk,      // Dedicated clock: wr_clk
    input  wire       rst_n     // Dedicated reset (active low)
);

    // Pin Mapping
    wire wr_clk = clk;
    wire rd_clk = uio_in[0];    // Read clock mapped to uio_in[0]
    
    // Gate enables with 'ena' for power management
    wire wr_en  = uio_in[1] & ena; 
    wire rd_en  = uio_in[2] & ena;

    wire [7:0] data_in  = ui_in;
    wire [7:0] data_out;
    
    wire full, empty, almost_full, almost_empty;

    // Set uio_oe (Output Enable)
    // uio_out[7:4] are outputs. uio_out[3:0] are inputs (unused)
    assign uio_oe = 8'b1111_0000;

    // Assign outputs to TT pins
    assign uo_out      = data_out;
    assign uio_out[7]  = almost_empty;
    assign uio_out[6]  = almost_full;
    assign uio_out[5]  = empty;
    assign uio_out[4]  = full;
    assign uio_out[3:0]= 4'b0000; // Unused IO outputs

    // Instantiate the original FIFO
    async_fifo #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4),
        .DEPTH(16),
        .ALMOST_FULL_THRESHOLD(12),
        .ALMOST_EMPTY_THRESHOLD(2)
    ) fifo_inst (
        .wr_clk(wr_clk),
        .rd_clk(rd_clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .data_in(data_in),
        .data_out(data_out),
        .full(full),
        .empty(empty),
        .almost_full(almost_full),
        .almost_empty(almost_empty)
    );

endmodule