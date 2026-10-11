`timescale 1ns / 1ps

// Self-checking testbench for one radix-2 DIF SDF stage (unitary 1/sqrt(2) scaling on both paths).
//
// Golden model per block of BLK = 2*DELAY input samples x[0..BLK-1], n = 0..DELAY-1:
//   sum[n]  = (x[n] + x[n+DELAY]) / sqrt(2)
//   diff[n] = (x[n] - x[n+DELAY]) * W_BLK^n / sqrt(2),   W_BLK^n = exp(-j*2*pi*n/BLK)
// Output stream order (valid_out high): sum[0..D-1] of block 0, diff[0..D-1] of block 0,
// sum[0..D-1] of block 1, diff[0..D-1] of block 1, ...
// The diffs of the last real block come out during the first half of a trailing all-zero block
// (this is the flush block).
//
// ASSUMPTIONS you may need to edit (all marked "ASSUMPTION"):
//   1. twiddle load protocol (one word per cycle while load=1)
//   2. packing of the CSD word  {enable, select_even_odd, sign}, bit k = term k
//   3. select_even_odd: 1 = odd digit position (2k+1); sign: 1 = positive
//   4. digit position p has weight 2^p / 128 (Q1.7 coefficient); term k covers right-shifts 2k, 2k+1

module stage_tb;

  // ---------------------------------------------------------------- parameters
  localparam int DELAY = 1024;  // stage handles blocks of 2*DELAY samples
  localparam int INPUT_WIDTH = 8;
  localparam int TWIDDLE_WIDTH = 8;
  localparam int NUM_BLOCKS = 20;  // real blocks (one zero flush block is added)
  localparam int TOL = 3;  // allowed error in LSBs when BIT_EXACT = 0
  localparam bit  BIT_EXACT     = 1'b1;   // 1: golden model uses the same quantised coefficients as the DUT
                                          //    and half-away-from-zero rounding -> must match with 0 LSB error
                                          // 0: ideal (unquantised) coefficients, error allowed up to TOL
  localparam int GAP_PCT = 20;  // % chance of a valid_in=0 gap before each sample
  localparam bit LOAD_REVERSED = 1'b0;  // ASSUMPTION 1: set to 1 if the ring wants W^(D-1) first

  localparam int TOL_EFF = BIT_EXACT ? 0 : TOL;
  localparam int OUTPUT_WIDTH = INPUT_WIDTH + 1;
  localparam int NUM_TERMS = TWIDDLE_WIDTH / 2;
  localparam int WORD_W = 3 * NUM_TERMS;
  localparam int BLK = 2 * DELAY;
  localparam int TOTAL_IN = (NUM_BLOCKS + 1) * BLK;
  localparam int TOTAL_OUT = NUM_BLOCKS * BLK;
  localparam real SCALE = 0.70710678118654752;
  localparam real PI = 3.14159265358979323846;

  // ---------------------------------------------------------------- DUT
  logic clk = 1'b0;
  logic reset = 1'b1;
  logic valid_in = 1'b0;
  logic load = 1'b0;
  logic [WORD_W-1:0] tw_re_word = '0;
  logic [WORD_W-1:0] tw_im_word = '0;
  logic signed [INPUT_WIDTH-1:0] in_re = '0;
  logic signed [INPUT_WIDTH-1:0] in_im = '0;
  logic signed [OUTPUT_WIDTH-1:0] out_re;
  logic signed [OUTPUT_WIDTH-1:0] out_im;
  logic valid_out;

  stage #(
      .DELAY              (DELAY),
      .INPUT_WIDTH        (INPUT_WIDTH),
      .TWIDDLE_WIDTH      (TWIDDLE_WIDTH),
      .TWIDDLE_MEMORY_SIZE(DELAY)
  ) dut (
      .clk                                 (clk),
      .reset                               (reset),
      .valid_in                            (valid_in),
      .load                                (load),
      .twiddle_value_real_to_be_loaded     (tw_re_word),
      .twiddle_value_imaginary_to_be_loaded(tw_im_word),
      .input_real                          (in_re),
      .input_imaginary                     (in_im),
      .output_real                         (out_re),
      .output_imaginary                    (out_im),
      .valid_out                           (valid_out)
  );

  always #5 clk = ~clk;

  // ---------------------------------------------------------------- helpers
  // Round(v * 128) clamped to the Q1.7 range.
  function automatic int quant(input real v);
    int q;
    q = $rtoi($floor(v * 128.0 + 0.5));
    if (q > 127) q = 127;
    if (q < -128) q = -128;
    return q;
  endfunction

  // Round half away from zero (same rule as round_off).
  function automatic int rnd_away(input real v);
    return (v < 0.0) ? -$rtoi($floor(-v + 0.5)) : $rtoi($floor(v + 0.5));
  endfunction

  // Canonical-signed-digit encode of an integer coefficient (value*128) into the
  // {enable, select_even_odd, sign} word. Term k covers digit positions 2k and 2k+1.
  function automatic logic [WORD_W-1:0] csd_word(input int coef);
    int c, r, pe, po;
    int digit[0:TWIDDLE_WIDTH-1];
    logic [NUM_TERMS-1:0] en, sel, sgn;
    c = coef;
    for (int i = 0; i < TWIDDLE_WIDTH; i++) begin
      if (c % 2 != 0) begin
        r = c % 4;
        if (r < 0) r += 4;  // r is 1 or 3
        digit[i] = (r == 1) ? 1 : -1;
        c = c - digit[i];
      end else begin
        digit[i] = 0;
      end
      c = c / 2;
    end
    for (int k = 0; k < NUM_TERMS; k++) begin
      // term k = right-shift 2k (even) or 2k+1 (odd), i.e. digit position p = 7 - shift
      pe     = TWIDDLE_WIDTH - 1 - 2 * k;  // digit at even shift 2k
      po     = TWIDDLE_WIDTH - 2 - 2 * k;  // digit at odd shift 2k+1
      en[k]  = (digit[pe] != 0) || (digit[po] != 0);
      sel[k] = (digit[po] != 0);  // ASSUMPTION 3: 1 = odd shift
      sgn[k] = (digit[pe] > 0) || (digit[po] > 0);  // ASSUMPTION 3: 1 = positive
    end
    return {en, sel, sgn};  // ASSUMPTION 2: packing order
  endfunction

  // ---------------------------------------------------------------- stimulus + golden model
  int xr[0:TOTAL_IN-1];
  int xi[0:TOTAL_IN-1];
  real exp_re[0:TOTAL_OUT-1];
  real exp_im[0:TOTAL_OUT-1];

  task automatic build_vectors();
    real cq, dq, ss, dr, di;
    int a_r, a_i, b_r, b_i;
    // random data, then override block 1 with the worst-case corner (diff = 255+255j)
    for (int i = 0; i < TOTAL_IN; i++) begin
      xr[i] = $urandom_range(255) - 128;
      xi[i] = $urandom_range(255) - 128;
    end
    for (int i = 0; i < BLK; i++) begin
      xr[BLK+i] = (i < DELAY) ? 127 : -128;
      xi[BLK+i] = (i < DELAY) ? 127 : -128;
    end
    // trailing flush block = zeros
    for (int i = NUM_BLOCKS * BLK; i < TOTAL_IN; i++) begin
      xr[i] = 0;
      xi[i] = 0;
    end
    // golden outputs
    for (int b = 0; b < NUM_BLOCKS; b++) begin
      for (int n = 0; n < DELAY; n++) begin
        a_r = xr[b*BLK+n];
        a_i = xi[b*BLK+n];
        b_r = xr[b*BLK+n+DELAY];
        b_i = xi[b*BLK+n+DELAY];
        // coefficients: ideal, or the exact integers the DUT is loaded with
        ss = BIT_EXACT ? quant(SCALE) / 128.0 : SCALE;
        cq = BIT_EXACT ? quant(SCALE * $cos(2.0 * PI * n / BLK)) / 128.0 :
            SCALE * $cos(2.0 * PI * n / BLK);
        dq = BIT_EXACT ? quant(-SCALE * $sin(2.0 * PI * n / BLK)) / 128.0 :
            -SCALE * $sin(2.0 * PI * n / BLK);
        exp_re[b*BLK+n] = ss * (a_r + b_r);
        exp_im[b*BLK+n] = ss * (a_i + b_i);
        dr = a_r - b_r;
        di = a_i - b_i;
        exp_re[b*BLK+DELAY+n] = dr * cq - di * dq;  // (dr + j di)(cq + j dq)
        exp_im[b*BLK+DELAY+n] = dr * dq + di * cq;
      end
    end
  endtask

  // ASSUMPTION 1: one word per cycle while load=1, first word ends up in ring slot 0.
  task automatic load_twiddles();
    int  n;
    real ang;
    for (int j = 0; j < DELAY; j++) begin
      n   = LOAD_REVERSED ? (DELAY - 1 - j) : j;
      ang = 2.0 * PI * n / BLK;
      @(negedge clk);
      load       = 1'b1;
      tw_re_word = csd_word(quant(SCALE * $cos(ang)));
      tw_im_word = csd_word(quant(-SCALE * $sin(ang)));
    end
    @(negedge clk);
    load = 1'b0;
  endtask

  // ---------------------------------------------------------------- checker
  int got = 0;
  int errors = 0;
  int in_cnt = 0;  // valid input samples accepted so far

  always @(posedge clk) begin : monitor
    int ere, eim, dre, dim, blk_i, pos;
    if (!reset && valid_in) begin
      if (valid_out && got < TOTAL_OUT) begin
        if (got == 0 && in_cnt != DELAY) begin
          $error("first valid_out after %0d samples, expected %0d", in_cnt, DELAY);
          errors++;
        end
        ere = rnd_away(exp_re[got]);
        eim = rnd_away(exp_im[got]);
        dre = out_re - ere;
        dim = out_im - eim;
        if (dre < 0) dre = -dre;
        if (dim < 0) dim = -dim;
        if (dre > TOL_EFF || dim > TOL_EFF) begin
          blk_i = got / BLK;
          pos   = got % BLK;
          $error("out %0d (block %0d, %s[%0d]): got (%0d, %0d), expected (%0d, %0d)", got, blk_i,
                 (pos < DELAY) ? "sum" : "diff", pos % DELAY, out_re, out_im, ere, eim);
          errors++;
        end
        got++;
      end
      in_cnt++;
    end
  end

  // ---------------------------------------------------------------- main sequence
  initial begin
    build_vectors();

    repeat (3) @(negedge clk);
    reset = 1'b0;

    load_twiddles();

    for (int i = 0; i < TOTAL_IN; i++) begin
      @(negedge clk);
      while ($urandom_range(
          99
      ) < GAP_PCT) begin  // random bubbles: stage must simply pause
        valid_in = 1'b0;
        in_re    = $urandom;
        in_im    = $urandom;
        @(negedge clk);
      end
      valid_in = 1'b1;
      in_re    = xr[i];
      in_im    = xi[i];
    end
    @(negedge clk);
    valid_in = 1'b0;
    repeat (5) @(negedge clk);

    if (got != TOTAL_OUT) begin
      $error("received %0d outputs, expected %0d", got, TOTAL_OUT);
      errors++;
    end
    if (errors == 0) $display("PASS: %0d outputs match within +/-%0d LSB", got, TOL_EFF);
    else $display("FAIL: %0d error(s)", errors);
    $finish;
  end

  initial begin
    #(10 * 1000 * (TOTAL_IN + 2 * DELAY + 100));
    $error("timeout");
    $finish;
  end

endmodule
