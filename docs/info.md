## How it works

This project is an 8-bit wide, 16-word deep Asynchronous FIFO. It is designed to safely transfer data between two independent clock domains. 

It uses Gray-code pointers and two-stage flip-flop synchronizers to prevent metastability during clock domain crossing. It also includes synchronized reset release, and status flags for `full`, `empty`, `almost_full`, and `almost_empty`.

- **Write Clock:** Connected to the dedicated `clk` pin.
- **Read Clock:** Connected to `uio_in[0]`.
- **Data In:** `ui_in[7:0]`.
- **Data Out:** `uo_out[7:0]`.
- **Write Enable:** `uio_in[1]`.
- **Read Enable:** `uio_in[2]`.
- **Status Flags:** `full` on `uio_out[4]`, `empty` on `uio_out[5]`, `almost_full` on `uio_out[6]`, and `almost_empty` on `uio_out[7]`.

## How to test

To test the FIFO, apply a clock to the `clk` pin and a different clock (e.g., half the frequency) to `uio_in[0]`.

1. Drive `rst_n` low, then high to reset the FIFO.
2. Set `uio_in[1]` (write enable) high, and put data on `ui_in`.
3. Apply a rising edge on `clk` to write the data into the FIFO.
4. Repeat until the `full` flag (`uio_out[4]`) goes high.
5. Set `uio_in[2]` (read enable) high.
6. Apply a rising edge on `uio_in[0]` (read clock) to read the data out on `uo_out`.
7. The data should come out in the exact same order it was written. The `empty` flag (`uio_out[5]`) will go high when all data is read.

## External hardware

None required. The design can be tested using the standard Tiny Tapeout demo board or a standard logic analyzer.
