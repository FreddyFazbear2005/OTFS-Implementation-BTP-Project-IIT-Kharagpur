module multiply #(
    parameter INPUT_WIDTH   = 8,
    parameter TWIDDLE_WIDTH = 8   //Try keeping the twiddle width even
) (
    input logic signed [INPUT_WIDTH-1:0] input_data,
    input logic [TWIDDLE_WIDTH/2-1:0] enable,  //if the coefficient exists
    input logic [TWIDDLE_WIDTH/2-1:0] select_even_odd,  //0 means even will be selected, one means odd will be selected
    input logic [TWIDDLE_WIDTH/2-1:0] sign,  // 0 means negative, one means positive
    output logic signed [INPUT_WIDTH-1:0] output_multiply

);
  localparam OUTPUT_WIDTH = INPUT_WIDTH + TWIDDLE_WIDTH - 1;
  logic signed [OUTPUT_WIDTH-1:0] data_out_shift[0:TWIDDLE_WIDTH/2-1];

  shift #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) shift (
      .data_in        (input_data),
      .data_out       (data_out_shift),
      .enable         (enable),
      .select_even_odd(select_even_odd),
      .sign           (sign)
  );

  add_new #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) add_new (
      .data_out_shift(data_out_shift),
      .sum_out       (output_multiply)
  );


endmodule
