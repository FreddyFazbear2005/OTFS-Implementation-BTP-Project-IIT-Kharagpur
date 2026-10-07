module add_tree #(
    parameter INPUT_WIDTH = 8,
    parameter NUMBER_OF_TERMS = 4,  //Try keeping the twiddle width even
    parameter TWIDDLE_WIDTH = 8,
    localparam OUTPUT_WIDTH_DATA_OUT_SHIFT = INPUT_WIDTH + TWIDDLE_WIDTH - 1
) (
    input logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] data_out_shift[0:NUMBER_OF_TERMS-1],
    output logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] sum_out //Since we are mulitplying less than one, the bit width does not change 
);


  generate
    if (NUMBER_OF_TERMS == 1) begin : ONLY_ONE_TERM
      assign sum_out = data_out_shift[0];
    end else if (NUMBER_OF_TERMS == 2) begin : ONLY_TWO_TERMS
      assign sum_out = data_out_shift[0] + data_out_shift[1];
    end else begin : MULTIPLE_TERMS
      localparam MID_POINT = NUMBER_OF_TERMS / 2;
      logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] final_sum_left;
      logic signed [OUTPUT_WIDTH_DATA_OUT_SHIFT-1:0] final_sum_right;
      add_tree #(
          .INPUT_WIDTH(INPUT_WIDTH),
          .NUMBER_OF_TERMS(MID_POINT),
          .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
      ) add_left (
          .data_out_shift(data_out_shift[0:MID_POINT-1]),
          .sum_out       (final_sum_left)
      );
      add_tree #(
          .INPUT_WIDTH(INPUT_WIDTH),
          .NUMBER_OF_TERMS(NUMBER_OF_TERMS - MID_POINT),
          .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
      ) add_right (
          .data_out_shift(data_out_shift[MID_POINT:NUMBER_OF_TERMS-1]),
          .sum_out       (final_sum_right)
      );
      assign sum_out = final_sum_left + final_sum_right;
    end
  endgenerate
endmodule
