`timescale 1ns / 1ps

module tt_async_fifo_tb;

// Tiny Tapeout Pins
reg [7:0] ui_in;
wire [7:0] uo_out;
reg [7:0] uio_in;
wire [7:0] uio_out;
wire [7:0] uio_oe;
reg ena;
reg clk;
reg rst_n;

// Testbench variables
integer i;
integer pass_count;
integer fail_count;

// Instantiate the Tiny Tapeout Wrapper
tt_um_async_fifo DUT (
    .ui_in(ui_in),
    .uo_out(uo_out),
    .uio_in(uio_in),
    .uio_out(uio_out),
    .uio_oe(uio_oe),
    .ena(ena),
    .clk(clk),
    .rst_n(rst_n)
);

// Assignments for easier reading
wire wr_clk = clk;
wire rd_clk = uio_in[0];
wire wr_en = uio_in[1];
wire rd_en = uio_in[2];
wire full = uio_out[4];
wire empty = uio_out[5];
wire almost_full = uio_out[6];
wire almost_empty = uio_out[7];

// Write clock: 100 MHz
initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
end

// Read clock: 50 MHz (Driven via uio_in[0])
initial begin
    uio_in[0] = 1'b0;
    forever #10 uio_in[0] = ~uio_in[0];
end

// Write Task
task write_data;
    input [7:0] value;
    begin
        @(negedge wr_clk);
        if (full !== 1'b0) begin
            $display("FAIL: FIFO full while writing %h", value);
            fail_count = fail_count + 1;
        end
        else begin
            uio_in[1] = 1'b1; // wr_en
            ui_in = value;
            @(posedge wr_clk);
            #1;
            uio_in[1] = 1'b0; // wr_en
        end
    end
endtask

// Read and Check Task
task read_and_check;
    input [7:0] expected;
    begin
        @(negedge rd_clk);
        if (empty !== 1'b0) begin
            $display("FAIL: FIFO empty while expecting %h", expected);
            fail_count = fail_count + 1;
        end
        else begin
            uio_in[2] = 1'b1; // rd_en
            @(posedge rd_clk);
            #1;
            if (uo_out === expected) begin
                $display("PASS: Expected=%h Actual=%h", expected, uo_out);
                pass_count = pass_count + 1;
            end
            else begin
                $display("FAIL: Expected=%h Actual=%h", expected, uo_out);
                fail_count = fail_count + 1;
            end
            @(negedge rd_clk);
            uio_in[2] = 1'b0; // rd_en
        end
    end
endtask

// Main Test
initial begin
    // Initialize Pins
    rst_n = 1'b0;
    ena = 1'b1; // Always enabled
    ui_in = 8'h00;
    uio_in = 8'h00;
    
    pass_count = 0;
    fail_count = 0;

    $display("======================================");
    $display(" TINY TAPEOUT ASYNC FIFO TEST");
    $display("======================================");

    // Generate waveform file for GTKWave
    $dumpfile("fifo_waves.vcd");
    $dumpvars(0, tt_async_fifo_tb);

    #30;
    rst_n = 1'b1;

    // Wait for reset synchronizers to release
    wait (DUT.fifo_inst.wr_rst_n === 1'b1);
    wait (DUT.fifo_inst.rd_rst_n === 1'b1);
    repeat (2) @(posedge wr_clk);
    repeat (2) @(posedge rd_clk);

    // Check Empty
    if (empty === 1'b1) begin
        $display("PASS: FIFO initially empty");
        pass_count = pass_count + 1;
    end

    // Write Data
    $display("\n--- WRITING DATA ---");
    for (i = 0; i < 16; i = i + 1) begin
        write_data(8'hA0 + i);
    end
    
    wait(full === 1'b1);
    $display("PASS: FIFO FULL detected");
    pass_count = pass_count + 1;

    // Read Data
    $display("\n--- READING DATA ---");
    for (i = 0; i < 16; i = i + 1) begin
        read_and_check(8'hA0 + i);
    end

    // Check Empty Again
    if (empty === 1'b1) begin
        $display("PASS: FIFO EMPTY detected after reading all data");
        pass_count = pass_count + 1;
    end

    $display("\n======================================");
    $display(" PASS COUNT = %0d", pass_count);
    $display(" FAIL COUNT = %0d", fail_count);
    $display("======================================");

    if (fail_count == 0)
        $display("FINAL RESULT: TEST PASSED");
    else
        $display("FINAL RESULT: TEST FAILED");

    #50;
    $finish;
end

endmodule