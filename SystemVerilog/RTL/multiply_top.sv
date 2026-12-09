module multiply_top #(
    parameter INPUT_WIDTH = 8,
    parameter TWIDDLE_WIDTH = 8,
    parameter TWIDDLE_MEMORY_SIZE = 1024,
    localparam TOTAL_WORD_SIZE = 3 * (TWIDDLE_WIDTH / 2)
) (
    input logic clk,
    input logic enable,
    input logic load,
    input logic signed [INPUT_WIDTH-1:0] input_real,
    input logic signed [INPUT_WIDTH-1:0] input_imaginary,
    input logic [TOTAL_WORD_SIZE-1:0] twiddle_value_real_to_be_loaded,
    input logic [TOTAL_WORD_SIZE-1:0] twiddle_value_imaginary_to_be_loaded,
    output logic signed [INPUT_WIDTH-1:0] output_real,
    output logic signed [INPUT_WIDTH-1:0] output_imaginary
);

  logic [TWIDDLE_WIDTH/2-1:0] twiddle_real_enable;  //if the coefficient exists
  logic [TWIDDLE_WIDTH/2-1:0] twiddle_real_select_even_odd;  //0 means even will be selected, one means odd will be selected
  logic [TWIDDLE_WIDTH/2-1:0] twiddle_real_sign;  // 0 means negative, one means positive

  logic [TWIDDLE_WIDTH/2-1:0] twiddle_imaginary_enable;  //if the coefficient exists
  logic [TWIDDLE_WIDTH/2-1:0] twiddle_imaginary_select_even_odd;  //0 means even will be selected, one means odd will be selected
  logic [TWIDDLE_WIDTH/2-1:0] twiddle_imaginary_sign;  // 0 means negative, one means positive
  twiddle_generator #(
      .TWIDDLE_WIDTH      (TWIDDLE_WIDTH),
      .TWIDDLE_MEMORY_SIZE(TWIDDLE_MEMORY_SIZE)
  ) twiddle_generator_real (
      .clk                       (clk),
      .enable                    (enable),
      .load                      (load),
      .twiddle_value_to_be_loaded(twiddle_value_real_to_be_loaded),
      .enable_twiddle            (twiddle_real_enable),
      .select_even_odd_twiddle   (twiddle_real_select_even_odd),
      .sign_twiddle              (twiddle_real_sign)
  );

  twiddle_generator #(
      .TWIDDLE_WIDTH      (TWIDDLE_WIDTH),
      .TWIDDLE_MEMORY_SIZE(TWIDDLE_MEMORY_SIZE)
  ) twiddle_generator_imaginary (
      .clk                       (clk),
      .enable                    (enable),
      .load                      (load),
      .twiddle_value_to_be_loaded(twiddle_value_imaginary_to_be_loaded),
      .enable_twiddle            (twiddle_imaginary_enable),
      .select_even_odd_twiddle   (twiddle_imaginary_select_even_odd),
      .sign_twiddle              (twiddle_imaginary_sign)
  );

  better_twiddle_multiply #(
      .INPUT_WIDTH  (INPUT_WIDTH),
      .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
  ) twiddle_multiply (
      .input_real                       (input_real),
      .input_imaginary                  (input_imaginary),
      .twiddle_real_enable              (twiddle_real_enable),
      .twiddle_real_select_even_odd     (twiddle_real_select_even_odd),
      .twiddle_real_sign                (twiddle_real_sign),
      .twiddle_imaginary_enable         (twiddle_imaginary_enable),
      .twiddle_imaginary_select_even_odd(twiddle_imaginary_select_even_odd),
      .twiddle_imaginary_sign           (twiddle_imaginary_sign),
      .output_real                      (output_real),
      .output_imaginary                 (output_imaginary)
  );

endmodule
