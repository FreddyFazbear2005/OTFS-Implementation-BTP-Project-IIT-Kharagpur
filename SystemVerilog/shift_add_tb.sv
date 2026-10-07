module shift_add_tb;

  localparam INPUT_WIDTH = 8;
  localparam TWIDDLE_WIDTH = 8;

  localparam SHIFT_OUTPUT_WIDTH = INPUT_WIDTH + TWIDDLE_WIDTH - 1;
  localparam NUM_TERMS = TWIDDLE_WIDTH / 2;

  // Twiddle is Q1.(TWIDDLE_WIDTH-1): product has TWIDDLE_WIDTH-1 fractional bits
  localparam FRAC_BITS = TWIDDLE_WIDTH - 1;
  localparam longint HALF_LSB = longint'(1) << (FRAC_BITS - 1);

  localparam integer COEF_MIN = -(1 << (TWIDDLE_WIDTH - 1));
  localparam integer COEF_MAX = (1 << (TWIDDLE_WIDTH - 1)) - 1;
  localparam integer DATA_MIN = -(1 << (INPUT_WIDTH - 1));
  localparam integer DATA_MAX = (1 << (INPUT_WIDTH - 1)) - 1;


  // ============================================================
  // Signals
  // ============================================================

  logic signed [INPUT_WIDTH-1:0] data_in;

  logic [NUM_TERMS-1:0] enable;
  logic [NUM_TERMS-1:0] select_even_odd;
  logic [NUM_TERMS-1:0] sign;

  logic signed [SHIFT_OUTPUT_WIDTH-1:0] data_out_shift[0:NUM_TERMS-1];

  logic signed [INPUT_WIDTH-1:0] product_out;

  integer num_checked = 0;
  integer num_skipped = 0;


  // ============================================================
  // DUT: SHIFT
  // ============================================================

  shift #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) shift_dut (
      .data_in(data_in),
      .data_out(data_out_shift),
      .enable(enable),
      .select_even_odd(select_even_odd),
      .sign(sign)
  );


  // ============================================================
  // DUT: ADD
  // ============================================================

  add_new #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) add_dut (
      .data_out_shift(data_out_shift),
      .sum_out(product_out)
  );


  // ============================================================
  // CSD control generation
  //
  // coefficient is the INTEGER representation of a Q1.7 value.
  //
  // Pair p (bit p of enable/select_even_odd/sign) covers shifts:
  //   pair 0 -> 7,6    pair 1 -> 5,4    pair 2 -> 3,2    pair 3 -> 1,0
  //
  // select_even_odd = 1 -> even shift (lower of the pair)
  // select_even_odd = 0 -> odd shift  (upper of the pair)
  // sign            = 1 -> positive term, 0 -> negative term
  //
  // Example: 127 = +2^7 - 2^0
  //   +2^7 -> pair 0, odd,  positive
  //   -2^0 -> pair 3, even, negative
  //   enable          = 1001
  //   select_even_odd = 1000
  //   sign            = 0001
  // ============================================================

  task automatic generate_csd(input integer coefficient);

    integer magnitude;
    integer remaining;
    integer digit;  // digit of the MAGNITUDE (+1 / 0 / -1)
    integer signed_digit;  // digit after applying the coefficient sign
    integer pair_index;

    begin

      enable          = '0;
      select_even_odd = '0;
      sign            = '0;

      magnitude       = (coefficient < 0) ? -coefficient : coefficient;
      remaining       = magnitude;

      for (int k = 0; k < TWIDDLE_WIDTH; k++) begin

        if (remaining == 0) break;

        if ((remaining % 2) == 0) begin
          digit = 0;
        end else begin
          // NAF: remaining % 4 == 1 -> +1, == 3 -> -1
          digit = ((remaining % 4) == 1) ? 1 : -1;
        end

        if (digit != 0) begin

          signed_digit                = (coefficient < 0) ? -digit : digit;

          pair_index                  = (TWIDDLE_WIDTH - 1 - k) / 2;

          enable[pair_index]          = 1'b1;
          select_even_odd[pair_index] = ((k % 2) == 0);
          sign[pair_index]            = (signed_digit > 0);

        end

        // Update with the ORIGINAL (magnitude) digit, not the sign-flipped one
        remaining = (remaining - digit) / 2;

      end

      if (remaining != 0) begin
        $fatal(1, "CSD generation failed: coefficient %0d not representable", coefficient);
      end

    end

  endtask


  // ============================================================
  // Decode the generated controls back to an integer
  // (independent check that generate_csd is correct)
  // ============================================================

  function automatic integer decode_csd();
    integer acc;
    integer top;
    integer k;
    begin
      acc = 0;
      for (int p = 0; p < NUM_TERMS; p++) begin
        if (enable[p]) begin
          top = TWIDDLE_WIDTH - 1 - 2 * p;
          k   = select_even_odd[p] ? top - 1 : top;
          acc = acc + (sign[p] ? (1 << k) : -(1 << k));
        end
      end
      return acc;
    end
  endfunction


  // ============================================================
  // Reference model
  //
  // MATLAB round(product / 2^FRAC_BITS): ties away from zero.
  // The magnitude is shifted BEFORE negating, otherwise >>> floors
  // negative values the wrong way.
  // ============================================================

  function automatic longint reference_full(input integer coefficient);

    longint signed product;

    begin
      product = longint'(data_in) * longint'(coefficient);

      if (product >= 0) return (product + HALF_LSB) >>> FRAC_BITS;
      else return -((-product + HALF_LSB) >>> FRAC_BITS);
    end

  endfunction


  // ============================================================
  // Self-checking task
  // ============================================================

  task automatic check_output(input integer coefficient);

    longint full;
    logic signed [INPUT_WIDTH-1:0] expected;

    begin

      // Encoder sanity check
      if (decode_csd() != coefficient) begin
        $fatal(1, "CSD ENCODER BUG: coefficient=%0d decoded=%0d enable=%b sel=%b sign=%b",
               coefficient, decode_csd(), enable, select_even_odd, sign);
      end

      full = reference_full(coefficient);

      // Result does not fit in INPUT_WIDTH (only data=-128, coef=-128 -> +128).
      // The DUT has no saturation, so this case is excluded.
      if (full > DATA_MAX || full < DATA_MIN) begin
        num_skipped++;
        return;
      end

      expected = INPUT_WIDTH'(full);
      num_checked++;

      assert (product_out === expected)
      else begin
        $error("========================================");
        $error("MISMATCH");
        $error("data_in          = %0d", data_in);
        $error("coefficient      = %0d", coefficient);
        $error("enable           = %b", enable);
        $error("select_even_odd  = %b", select_even_odd);
        $error("sign             = %b", sign);
        $error("expected         = %0d", expected);
        $error("actual           = %0d", product_out);

        for (int i = 0; i < NUM_TERMS; i++) begin
          $error("data_out_shift[%0d] = %0d", i, data_out_shift[i]);
        end

        $fatal(1, "SHIFT + ADD TEST FAILED");
      end

    end

  endtask


  // ============================================================
  // Apply one stimulus and check it
  // ============================================================

  task automatic run_case(input integer data, input integer coefficient);
    begin
      data_in = data;
      generate_csd(coefficient);
      #1;
      check_output(coefficient);
    end
  endtask


  // ============================================================
  // Tests
  // ============================================================

  initial begin

    $display("========================================");
    $display("       SHIFT + ADD TESTBENCH");
    $display("========================================");


    // ========================================================
    // Directed tests
    // ========================================================

    $display("\nRunning directed tests...");

    run_case(100, 0);  // zero
    run_case(100, 127);  // max positive
    run_case(100, -128);  // -1.0
    run_case(100, 64);  // +0.5
    run_case(100, -64);  // -0.5
    run_case(100, 32);  // +0.25
    run_case(100, -32);  // -0.25
    run_case(100, 85);  // CSD-heavy: 64+16+4+1
    run_case(100, -85);

    // Rounding ties (product = +-64 -> +-0.5 LSB, must round away from zero)
    run_case(1, 64);  // +0.5 -> +1
    run_case(-1, 64);  // -0.5 -> -1
    run_case(1, -64);  // -0.5 -> -1
    run_case(-1, -64);  // +0.5 -> +1
    run_case(3, 64);  // +1.5 -> +2
    run_case(-3, 64);  // -1.5 -> -2

    // Near-tie values
    run_case(-100, 1);  // -0.78 -> -1
    run_case(-63, 1);  // -0.49 -> 0
    run_case(-65, 1);  // -0.51 -> -1

    // Extremes
    run_case(-128, 127);
    run_case(127, -128);
    run_case(-128, -127);

    $display("Directed tests PASSED.");


    // ========================================================
    // Exhaustive: every signed input x every signed coefficient
    // ========================================================

    $display("\nRunning exhaustive test (%0d x %0d combinations)...", DATA_MAX - DATA_MIN + 1,
             COEF_MAX - COEF_MIN + 1);

    for (int c = COEF_MIN; c <= COEF_MAX; c++) begin
      for (int d = DATA_MIN; d <= DATA_MAX; d++) begin
        run_case(d, c);
      end
    end


    // ========================================================
    // Final result
    // ========================================================

    $display("\n========================================");
    $display("       ALL TESTS PASSED");
    $display("       checked : %0d", num_checked);
    $display("       skipped : %0d (output overflow, no saturation)", num_skipped);
    $display("========================================");

    $finish;

  end

endmodule
