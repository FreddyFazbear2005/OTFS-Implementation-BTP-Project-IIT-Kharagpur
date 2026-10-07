`timescale 1ns / 1ps

// Self-checking testbench for the ring-register twiddle_generator.
// Checks: serial load order, rotation order, wrap-around, hold when enable=0,
// and a second reload of the ring with different data.

module twiddle_generator_tb;

  localparam TWIDDLE_WIDTH = 8;
  localparam SIZE          = 1024;                 // set to 1024 (or 512) for the real depth
  localparam TERMS         = TWIDDLE_WIDTH / 2;  // matches DUT (floor)
  localparam WORD          = 3 * TERMS;

  logic clk = 0;
  logic enable = 0;
  logic load = 0;
  logic [WORD-1:0] twiddle_value = '0;
  logic [TERMS-1:0] enable_twiddle, select_even_odd_twiddle, sign_twiddle;

  twiddle_generator #(
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH),
      .TWIDDLE_MEMORY_SIZE(SIZE)
  ) dut (
      .clk(clk),
      .enable(enable),
      .load(load),
      .twiddle_value(twiddle_value),
      .enable_twiddle(enable_twiddle),
      .select_even_odd_twiddle(select_even_odd_twiddle),
      .sign_twiddle(sign_twiddle)
  );

  always #5 clk = ~clk;

  int errors = 0;
  int seed_offset = 11;  // changes between the two load rounds

  // Distinct word per index (odd multiplier => no repeats for i < 2^WORD)
  function automatic logic [WORD-1:0] pattern(int i);
    return WORD'(i * 37 + seed_offset);
  endfunction

  function automatic logic [WORD-1:0] observed();
    return {enable_twiddle, select_even_odd_twiddle, sign_twiddle};
  endfunction

  task automatic check(string what, int idx);
    if (observed() !== pattern(idx)) begin
      errors++;
      $error("%s: idx=%0d expected %h got %h", what, idx, pattern(idx), observed());
    end
  endtask

  // Shift in SIZE words serially, word 0 first
  task automatic load_ring();
    for (int i = 0; i < SIZE; i++) begin
      @(negedge clk);
      load = 1;
      twiddle_value = pattern(i);
    end
    @(negedge clk);
    load = 0;
    twiddle_value = '0;
  endtask

  // Rotate for 'cycles' enables, expecting pattern(1), pattern(2), ... (mod SIZE)
  task automatic rotate_and_check(int cycles);
    enable = 1;
    for (int k = 1; k <= cycles; k++) begin
      @(negedge clk);
      check("rotate", k % SIZE);
    end
    enable = 0;
  endtask

  task automatic hold_and_check(int idx);
    repeat (5) begin
      @(negedge clk);
      check("hold", idx);
    end
  endtask

  initial begin
    // ---- Round 1 ----
    load_ring();
    check("after load", 0);  // word 0 must be at the output

    rotate_and_check(2 * SIZE + 3);  // two full wraps plus a bit
    hold_and_check((2 * SIZE + 3) % SIZE);

    // ---- Round 2: reload with different data ----
    seed_offset = 99;
    load_ring();
    check("after reload", 0);
    rotate_and_check(SIZE + 2);

    if (errors == 0) $display("PASS: twiddle_generator ring behaves as expected");
    else $display("FAIL: %0d errors", errors);
    $finish;
  end

  // Safety timeout
  initial begin
    #(20 * (100 * SIZE + 100));
    $fatal(1, "Timeout");
  end

endmodule
