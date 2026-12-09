module twiddle_multiply #(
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

  logic signed [INPUT_WIDTH-1:0] real_product1;
  logic signed [INPUT_WIDTH-1:0] real_product2;

  logic signed [INPUT_WIDTH-1:0] imaginary_product1;
  logic signed [INPUT_WIDTH-1:0] imaginary_product2;

  multiply #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) multiply_real_product1 (
      .input_data     (input_real),
      .enable         (twiddle_real_enable),
      .select_even_odd(twiddle_real_select_even_odd),
      .sign           (twiddle_real_sign),
      .output_multiply(real_product1)
  );

  multiply #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) multiply_real_product2 (
      .input_data     (input_imaginary),
      .enable         (twiddle_imaginary_enable),
      .select_even_odd(twiddle_imaginary_select_even_odd),
      .sign           (twiddle_imaginary_sign),
      .output_multiply(real_product2)
  );

  assign output_real = real_product1 - real_product2;

  multiply #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) multiply_imaginary_product1 (
      .input_data     (input_real),
      .enable         (twiddle_imaginary_enable),
      .select_even_odd(twiddle_imaginary_select_even_odd),
      .sign           (twiddle_imaginary_sign),
      .output_multiply(imaginary_product1)
  );

  multiply #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) multiply_imaginary_product2 (
      .input_data     (input_imaginary),
      .enable         (twiddle_real_enable),
      .select_even_odd(twiddle_real_select_even_odd),
      .sign           (twiddle_real_sign),
      .output_multiply(imaginary_product2)
  );

  assign output_imaginary = imaginary_product1 + imaginary_product2;

endmodule
