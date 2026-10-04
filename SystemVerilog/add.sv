module add #(
    parameter PREVIOUS_STAGE_DATA_WIDTH = 8
    parameter TWIDDLE_WIDTH = 8,  //Try keeping the twiddle width even
    localparam SUM_INPUT_WIDTH = PREVIOUS_STAGE_DATA_WIDTH + TWIDDLE_WIDTH
    )(
    input logic signed [SUM_INPUT_WIDTH-1:0] sum_in[0:TWIDDLE_WIDTH/2-1],
    output logic signed [PREVIOUS_STAGE_DATA_WIDTH:0] product_out
);

    logic signed [SUM_INPUT_WIDTH-1:0] full_sum;
    foreach

endmodule

