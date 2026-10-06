module add #(
    parameter INPUT_WIDTH = 8,
    parameter TWIDDLE_WIDTH = 8,  //Try keeping the twiddle width even
    localparam OUTPUT_WIDTH_DATA_OUT_SHIFT = INPUT_WIDTH + TWIDDLE_WIDTH - 1
) (
    input logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] data_out_shift[0:TWIDDLE_WIDTH/2-1],
    output logic signed [INPUT_WIDTH-1:0] sum_out //Since we are mulitplying less than one, the bit width does not change 
);
  localparam ROUNDING_VALUE =
    OUTPUT_WIDTH_DATA_OUT_SHIFT'(
        1 << (OUTPUT_WIDTH_DATA_OUT_SHIFT - INPUT_WIDTH - 1)
    );
  logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] final_sum;
  always_comb begin
    final_sum = $signed('0);
    foreach (data_out_shift[i]) final_sum = final_sum + data_out_shift[i];
    final_sum += final_sum[OUTPUT_WIDTH_DATA_OUT_SHIFT-1] ? (ROUNDING_VALUE - 1) : ROUNDING_VALUE;
  end

  assign sum_out = $signed(
      final_sum[OUTPUT_WIDTH_DATA_OUT_SHIFT-1:OUTPUT_WIDTH_DATA_OUT_SHIFT-INPUT_WIDTH]
  );

endmodule
