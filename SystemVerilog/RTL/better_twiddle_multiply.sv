module better_twiddle_multiply #(
    parameter INPUT_WIDTH   = 8,
    parameter TWIDDLE_WIDTH = 8
) (
    input logic signed [INPUT_WIDTH-1:0] input_real,
    input logic signed [INPUT_WIDTH-1:0] input_imaginary,
    input logic [TWIDDLE_WIDTH/2-1:0] twiddle_real_enable,
    input logic [TWIDDLE_WIDTH/2-1:0] twiddle_real_select_even_odd,
    input logic [TWIDDLE_WIDTH/2-1:0] twiddle_real_sign,

    input logic [TWIDDLE_WIDTH/2-1:0] twiddle_imaginary_enable,
    input logic [TWIDDLE_WIDTH/2-1:0] twiddle_imaginary_select_even_odd,
    input logic [TWIDDLE_WIDTH/2-1:0] twiddle_imaginary_sign,

    output logic signed [INPUT_WIDTH-1:0] output_real,
    output logic signed [INPUT_WIDTH-1:0] output_imaginary
);

  localparam OUTPUT_WIDTH = INPUT_WIDTH + TWIDDLE_WIDTH - 1;



  logic signed [OUTPUT_WIDTH-1:0] real_product1[0:TWIDDLE_WIDTH/2-1];
  logic signed [OUTPUT_WIDTH-1:0] real_product2[0:TWIDDLE_WIDTH/2-1];
  logic signed [OUTPUT_WIDTH-1:0] imaginary_product1[0:TWIDDLE_WIDTH/2-1];
  logic signed [OUTPUT_WIDTH-1:0] imaginary_product2[0:TWIDDLE_WIDTH/2-1];
  logic signed [OUTPUT_WIDTH-1:0] total_real_product[0:TWIDDLE_WIDTH-1];
  logic signed [OUTPUT_WIDTH-1:0] total_imaginary_product[0:TWIDDLE_WIDTH-1];

  assign total_real_product = {real_product1, real_product2};
  assign total_imaginary_product = {imaginary_product1, imaginary_product2};



  shift #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) shift_real_product_1 (
      .data_in        (input_real),
      .data_out       (real_product1),
      .enable         (twiddle_real_enable),
      .select_even_odd(twiddle_real_select_even_odd),
      .sign           (twiddle_real_sign)
  );

  shift #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) shift_real_product_2 (
      .data_in        (input_imaginary),
      .data_out       (real_product2),
      .enable         (twiddle_imaginary_enable),
      .select_even_odd(twiddle_imaginary_select_even_odd),
      .sign           (~twiddle_imaginary_sign)
  );

  add_new #(
      .INPUT_WIDTH(INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH),
      .NUMBER_OF_TERMS(TWIDDLE_WIDTH)
  ) output_real_add (
      .data_out_shift(total_real_product),
      .sum_out       (output_real)
  );

  shift #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) shift_imaginary_product_1 (
      .data_in        (input_real),
      .data_out       (imaginary_product1),
      .enable         (twiddle_imaginary_enable),
      .select_even_odd(twiddle_imaginary_select_even_odd),
      .sign           (twiddle_imaginary_sign)
  );

  shift #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) shift_imaginary_product_2 (
      .data_in        (input_imaginary),
      .data_out       (imaginary_product2),
      .enable         (twiddle_real_enable),
      .select_even_odd(twiddle_real_select_even_odd),
      .sign           (twiddle_real_sign)
  );

  add_new #(
      .INPUT_WIDTH(INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH),
      .NUMBER_OF_TERMS(TWIDDLE_WIDTH)
  ) output_imaginary_add (
      .data_out_shift(total_imaginary_product),
      .sum_out       (output_imaginary)
  );

endmodule
