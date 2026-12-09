module round_off #(
    parameter INPUT_WIDTH = 8,
    parameter TWIDDLE_WIDTH = 8,  //Try keeping the twiddle width even
    localparam OUTPUT_WIDTH_DATA_OUT_SHIFT = INPUT_WIDTH + TWIDDLE_WIDTH - 1
) (
    input logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] data_out_add_tree,
    output logic signed [INPUT_WIDTH-1:0] sum_out //Since we are mulitplying less than one, the bit width does not change 
);
  localparam ROUNDING_VALUE =
    OUTPUT_WIDTH_DATA_OUT_SHIFT'(
        1 << (OUTPUT_WIDTH_DATA_OUT_SHIFT - INPUT_WIDTH - 1)
    );
  logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] final_sum;
  logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] round_off_value;
  assign round_off_value = data_out_add_tree[OUTPUT_WIDTH_DATA_OUT_SHIFT-1] ? (ROUNDING_VALUE - 1) : ROUNDING_VALUE;
  assign final_sum = data_out_add_tree + round_off_value;

  assign sum_out = $signed(
      final_sum[OUTPUT_WIDTH_DATA_OUT_SHIFT-1:OUTPUT_WIDTH_DATA_OUT_SHIFT-INPUT_WIDTH]
  );

endmodule
