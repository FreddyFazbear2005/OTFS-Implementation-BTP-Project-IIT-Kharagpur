module add_new #(
    parameter INPUT_WIDTH = 8,
    parameter TWIDDLE_WIDTH = 8,  //Try keeping the twiddle width even
    localparam NUMBER_OF_TERMS = TWIDDLE_WIDTH / 2,
    localparam OUTPUT_WIDTH_DATA_OUT_SHIFT = INPUT_WIDTH + TWIDDLE_WIDTH - 1
) (
    input logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] data_out_shift[0:TWIDDLE_WIDTH/2-1],
    output logic signed [INPUT_WIDTH-1:0] sum_out //Since we are mulitplying less than one, the bit width does not change 
);

  logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] sum_before_rounding;

  add_tree #(
      .INPUT_WIDTH    (INPUT_WIDTH),
      .NUMBER_OF_TERMS(NUMBER_OF_TERMS),
      .TWIDDLE_WIDTH  (TWIDDLE_WIDTH)
  ) add_tree (
      .data_out_shift(data_out_shift),
      .sum_out       (sum_before_rounding)
  );

  round_off #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) round_off (
      .data_out_add_tree(sum_before_rounding),
      .sum_out          (sum_out)
  );

endmodule
