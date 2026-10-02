`timescale 1ns / 1ps

// Self-checking testbench for the SDF radix-2 DIF butterfly stage.
// Input blocks are N = 2*DELAY samples long. For block k, sample index n:
//   n <  DELAY : out = (k==0) ? 0 : x[k-1][n] - x[k-1][n+DELAY]   (delayed difference)
//   n >= DELAY : out = x[k][n-DELAY] + x[k][n]                    (sum)
module stage_tb;

  localparam int DELAY = 8;  // keep small; try 1, 2, 4, 16 too
  localparam int W = 8;
  localparam int N = 2 * DELAY;
  localparam int NBLK = 8;  // real data blocks
  localparam int TOTAL = (NBLK + 1) * N;  // +1 zero block flushes last differences
  localparam bit CHECK_STARTUP = 1;  // set 0 if you remove the FIFO reset (X in block 0)

  logic clk = 0;
  logic reset;
  logic signed [W-1:0] in_r, in_i;
  logic signed [W:0] out_r, out_i;

  stage #(
      .DELAY(DELAY),
      .INPUT_WIDTH(W)
  ) dut (
      .clk(clk),
      .reset(reset),
      .input_real(in_r),
      .input_imaginary(in_i),
      .output_real(out_r),
      .output_imaginary(out_i)
  );

  always #5 clk = ~clk;

  int xr[TOTAL];
  int xi[TOTAL];
  int errors = 0;
  int checks = 0;
  int k, n;  // stimulus loop temporaries

  task automatic check(input int t);
    int k, n, er, ei;
    k = t / N;
    n = t % N;
    if (n < DELAY) begin
      if (k == 0) begin
        if (!CHECK_STARTUP) return;
        er = 0;
        ei = 0;
      end else begin
        er = xr[(k-1)*N+n] - xr[(k-1)*N+n+DELAY];
        ei = xi[(k-1)*N+n] - xi[(k-1)*N+n+DELAY];
      end
    end else begin
      er = xr[k*N+n-DELAY] + xr[k*N+n];
      ei = xi[k*N+n-DELAY] + xi[k*N+n];
    end
    checks++;
    if (out_r !== er[W:0] || out_i !== ei[W:0]) begin
      errors++;
      if (errors <= 20)
        $display(
            "MISMATCH t=%0d blk=%0d n=%0d : got (%0d,%0d) expected (%0d,%0d)",
            t,
            k,
            n,
            out_r,
            out_i,
            er,
            ei
        );
    end
  endtask

  initial begin
    // ---- stimulus ----
    for (int t = 0; t < TOTAL; t++) begin
      k = t / N;
      n = t % N;
      if (k == 0) begin  // ramp
        xr[t] = n;
        xi[t] = -n;
      end else if (k == 1) begin  // impulse at n = 0
        xr[t] = (n == 0) ? 100 : 0;
        xi[t] = 0;
      end else if (k == 2) begin  // extremes: tests 9-bit growth
        xr[t] = (n % 2) ? -(1 << (W - 1)) : (1 << (W - 1)) - 1;
        xi[t] = (n % 2) ? (1 << (W - 1)) - 1 : -(1 << (W - 1));
      end else if (k < NBLK) begin  // random
        xr[t] = $urandom_range(0, (1 << W) - 1) - (1 << (W - 1));
        xi[t] = $urandom_range(0, (1 << W) - 1) - (1 << (W - 1));
      end else begin  // flush block
        xr[t] = 0;
        xi[t] = 0;
      end
    end

    // ---- reset ----
    reset = 1;
    in_r  = 0;
    in_i  = 0;
    repeat (3) @(posedge clk);
    #1 reset = 0;  // first sample must be applied in the cycle where counter == 0

    // ---- run ----
    for (int t = 0; t < TOTAL; t++) begin
      in_r = xr[t][W-1:0];
      in_i = xi[t][W-1:0];
      @(negedge clk);
      check(t);
      @(posedge clk);
      #1;
    end

    if (errors == 0) $display("PASS: %0d checks, 0 errors", checks);
    else $display("FAIL: %0d errors out of %0d checks", errors, checks);
    $finish;
  end

endmodule
