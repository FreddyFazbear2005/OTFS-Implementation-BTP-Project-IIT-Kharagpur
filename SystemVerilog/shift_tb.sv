module shift_tb;

  localparam INPUT_WIDTH   = 8;
  localparam TWIDDLE_WIDTH = 8;
  localparam OUTPUT_WIDTH  = INPUT_WIDTH + TWIDDLE_WIDTH - 1;
  localparam NUM_TERMS     = TWIDDLE_WIDTH / 2;

  logic signed [INPUT_WIDTH-1:0] data_in;

  logic signed [OUTPUT_WIDTH-1:0] data_out[0:NUM_TERMS-1];

  logic [NUM_TERMS-1:0] enable;
  logic [NUM_TERMS-1:0] select_even_odd;
  logic [NUM_TERMS-1:0] sign;


  // ====================================================
  // DUT
  // ====================================================

  shift #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) dut (
      .data_in(data_in),
      .data_out(data_out),
      .enable(enable),
      .select_even_odd(select_even_odd),
      .sign(sign)
  );


  // ====================================================
  // Self-checking task
  // ====================================================

  task automatic check_output();

    logic signed [OUTPUT_WIDTH-1:0] expected;
    integer shift_amount;

    for (int i = 0; i < NUM_TERMS; i++) begin

      // Determine selected shift
      if (select_even_odd[i]) shift_amount = TWIDDLE_WIDTH - 2 * i - 2;
      else shift_amount = TWIDDLE_WIDTH - 2 * i - 1;

      // Calculate expected magnitude
      expected = $signed(data_in) <<< shift_amount;

      // Apply sign
      if (!sign[i]) expected = -expected;

      // Apply enable
      if (!enable[i]) expected = '0;

      // Compare DUT output with expected value
      assert (data_out[i] === expected)
      else begin
        $error(
            "MISMATCH: i=%0d | data_in=%0d | enable=%b | select=%b | sign=%b | expected=%0d | actual=%0d",
            i, data_in, enable[i], select_even_odd[i], sign[i], expected, data_out[i]);

        $fatal(1, "SHIFT MODULE TEST FAILED");
      end

    end

  endtask


  // ====================================================
  // Test sequence
  // ====================================================

  initial begin

    $display("========================================");
    $display("        SHIFT MODULE TESTBENCH");
    $display("========================================");


    // =================================================
    // Directed tests
    // =================================================

    $display("\nRunning directed tests...");


    // Test 1: Positive input, all even shifts
    data_in         = 8'sd10;
    enable          = 4'b1111;
    select_even_odd = 4'b0000;
    sign            = 4'b1111;

    #1;
    check_output();


    // Test 2: Positive input, all odd shifts
    data_in         = 8'sd10;
    enable          = 4'b1111;
    select_even_odd = 4'b1111;
    sign            = 4'b1111;

    #1;
    check_output();


    // Test 3: Mixed shift selection and signs
    data_in         = 8'sd10;
    enable          = 4'b1111;
    select_even_odd = 4'b0101;
    sign            = 4'b1010;

    #1;
    check_output();


    // Test 4: Some coefficients disabled
    data_in         = 8'sd10;
    enable          = 4'b0101;
    select_even_odd = 4'b0000;
    sign            = 4'b1111;

    #1;
    check_output();


    // Test 5: Negative input
    data_in         = -8'sd10;
    enable          = 4'b1111;
    select_even_odd = 4'b0000;
    sign            = 4'b1111;

    #1;
    check_output();


    // Test 6: Maximum positive input
    data_in         = 8'sd127;
    enable          = 4'b1111;
    select_even_odd = 4'b0000;
    sign            = 4'b1111;

    #1;
    check_output();


    // Test 7: Maximum negative input
    data_in         = -8'sd128;
    enable          = 4'b1111;
    select_even_odd = 4'b1111;
    sign            = 4'b0000;

    #1;
    check_output();


    // Test 8: Everything disabled
    data_in         = 8'sd127;
    enable          = 4'b0000;
    select_even_odd = 4'b1111;
    sign            = 4'b0000;

    #1;
    check_output();


    $display("Directed tests PASSED.");


    // =================================================
    // Random tests
    // =================================================

    $display("\nRunning 10000 random tests...");

    for (int test = 0; test < 10000; test++) begin

      // Generate every possible 8-bit signed value
      data_in         = $signed($urandom_range(0, 255));

      // Random control signals
      enable          = $urandom;
      select_even_odd = $urandom;
      sign            = $urandom;

      #1;

      check_output();

    end


    // =================================================
    // Final result
    // =================================================

    $display("\n========================================");
    $display("       ALL TESTS PASSED");
    $display("       10008 TEST CASES PASSED");
    $display("========================================");

    $finish;

  end

endmodule
