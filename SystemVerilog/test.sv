//=====================================================================
// SDF Radix-2 DIF Butterfly Stage
// Single-path delay feedback stage with 1-bit width growth
// (e.g. Stage 1 of a 1024-pt FFT: IN_WIDTH=8 -> OUT_WIDTH=9)
//
// Behavior (standard R2SDF commutator):
//   - "store" half of the N-sample block: incoming x is sign-extended
//     and written into the depth-N/2 delay line; the value shifted
//     out (a completed butterfly result from the PREVIOUS block) is
//     passed straight to the output.
//   - "combine" half of the block: the incoming x is summed with /
//     subtracted from the value shifted out of the delay line
//     (which now holds this block's first-half samples). The sum is
//     output immediately; the difference is twiddle-rotated and
//     written back into the delay line to be shifted out next block.
//=====================================================================

module sdf_r2dif_stage #(
    parameter int STAGE_SIZE = 1024,  // N handled by this stage
    parameter int IN_WIDTH   = 8,     // input data width (real/imag each)
    parameter int TW_WIDTH   = 8,     // twiddle coefficient width (CSD ROM)
    parameter int TW_FRAC    = 7      // twiddle fractional bits
) (
    input logic clk,
    input logic rst_n,
    input logic en,

    input logic signed [IN_WIDTH-1:0] xr_in,
    input logic signed [IN_WIDTH-1:0] xi_in,

    output logic signed [IN_WIDTH:0] yr_out,  // OUT_WIDTH = IN_WIDTH + 1
    output logic signed [IN_WIDTH:0] yi_out
);

  localparam int OUT_WIDTH = IN_WIDTH + 1;
  localparam int HALF      = STAGE_SIZE / 2;
  localparam int CNT_W     = $clog2(STAGE_SIZE);

  //-----------------------------------------------------------
  // Commutator counter — tracks position within the N-sample
  // block so the stage knows whether it's in the store half
  // or the combine half.
  //-----------------------------------------------------------
  logic [CNT_W-1:0] cnt;
  logic             combine_half;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) cnt <= '0;
    else if (en) cnt <= (cnt == STAGE_SIZE - 1) ? '0 : cnt + 1'b1;
  end

  assign combine_half = (cnt >= HALF[CNT_W-1:0]);

  //-----------------------------------------------------------
  // Delay line (shift register) of depth N/2, width OUT_WIDTH
  // since it must hold post-butterfly values once the stage
  // starts folding. This is the data delay line, distinct from
  // the twiddle ring registers.
  //-----------------------------------------------------------
  logic signed [OUT_WIDTH-1:0] fifo_r[0:HALF-1];
  logic signed [OUT_WIDTH-1:0] fifo_i[0:HALF-1];
  logic signed [OUT_WIDTH-1:0] fifo_r_out, fifo_i_out;

  assign fifo_r_out = fifo_r[HALF-1];
  assign fifo_i_out = fifo_i[HALF-1];

  //-----------------------------------------------------------
  // Butterfly: sum/diff of the current sample against the
  // value shifted out of the delay line. Sign-extending both
  // IN_WIDTH-bit operands by one bit before add/sub guarantees
  // no overflow — this is exactly the 8 -> 9 bit growth.
  //-----------------------------------------------------------
  logic signed [OUT_WIDTH-1:0] sum_r, sum_i, diff_r, diff_i;

  assign sum_r  = {xr_in[IN_WIDTH-1], xr_in} + fifo_r_out;
  assign sum_i  = {xi_in[IN_WIDTH-1], xi_in} + fifo_i_out;
  assign diff_r = fifo_r_out - {xr_in[IN_WIDTH-1], xr_in};
  assign diff_i = fifo_i_out - {xi_in[IN_WIDTH-1], xi_in};

  //-----------------------------------------------------------
  // Twiddle multiply (CSD, ring-register driven) — instantiate
  // your CSD multiplier here. Output is rounded back down to
  // OUT_WIDTH (round-to-nearest), matching the MATLAB model's
  // round(PRODUCT / 2^TWIDDLE_FRAC) step.
  //-----------------------------------------------------------
  logic signed [TW_WIDTH-1:0] tw_r, tw_i;  // one coeff/cycle from ring reg
  logic signed [OUT_WIDTH-1:0] tw_diff_r, tw_diff_i;

  csd_twiddle_mult #(
      .DATA_WIDTH(OUT_WIDTH),
      .TW_WIDTH  (TW_WIDTH),
      .TW_FRAC   (TW_FRAC)
  ) u_tw_mult (
      .clk     (clk),
      .ar      (diff_r),
      .ai      (diff_i),
      .tw_r    (tw_r),
      .tw_i    (tw_i),
      .pr_round(tw_diff_r),  // rounded back to OUT_WIDTH
      .pi_round(tw_diff_i)
  );

  //-----------------------------------------------------------
  // FIFO write mux: store half writes x straight through
  // (sign-extended to OUT_WIDTH); combine half writes the
  // twiddle-rotated difference.
  //-----------------------------------------------------------
  logic signed [OUT_WIDTH-1:0] fifo_wr_r, fifo_wr_i;

  assign fifo_wr_r = combine_half ? tw_diff_r : {xr_in[IN_WIDTH-1], xr_in};
  assign fifo_wr_i = combine_half ? tw_diff_i : {xi_in[IN_WIDTH-1], xi_in};

  always_ff @(posedge clk) begin
    if (en) begin
      for (int k = HALF - 1; k > 0; k--) begin
        fifo_r[k] <= fifo_r[k-1];
        fifo_i[k] <= fifo_i[k-1];
      end
      fifo_r[0] <= fifo_wr_r;
      fifo_i[0] <= fifo_wr_i;
    end
  end

  //-----------------------------------------------------------
  // Output mux: store half emits the old FIFO content
  // (completed butterfly results from the previous block);
  // combine half emits the fresh sum.
  //-----------------------------------------------------------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      yr_out <= '0;
      yi_out <= '0;
    end else if (en) begin
      yr_out <= combine_half ? sum_r : fifo_r_out;
      yi_out <= combine_half ? sum_i : fifo_i_out;
    end
  end

endmodule
