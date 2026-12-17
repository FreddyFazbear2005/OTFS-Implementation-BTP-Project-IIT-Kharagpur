module fft_stage #(
    parameter DELAY = 512,
    parameter INPUT_WIDTH = 8,
    parameter TWIDDLE_WIDTH = 8,
    parameter TWIDDLE_MEMORY_SIZE = 1024,
    localparam TOTAL_WORD_SIZE = 3 * (TWIDDLE_WIDTH / 2)
) (
    input logic clk,
    input logic reset,
    input logic valid_in,
    input logic load,
    input logic [TOTAL_WORD_SIZE-1:0] twiddle_value_real_to_be_loaded,
    input logic [TOTAL_WORD_SIZE-1:0] twiddle_value_imaginary_to_be_loaded,
    input logic signed [INPUT_WIDTH-1:0] input_real,
    input logic signed [INPUT_WIDTH-1:0] input_imaginary,
    output logic signed [INPUT_WIDTH:0] output_real_registered,
    output logic signed [INPUT_WIDTH:0] output_imaginary_registered,
    output logic valid_out_registered
);

  logic signed [INPUT_WIDTH:0] output_real;
  logic signed [INPUT_WIDTH:0] output_imaginary;
  logic valid_out;

  stage #(
      .DELAY              (DELAY  /* default 512 */),
      .INPUT_WIDTH        (INPUT_WIDTH  /* default 8 */),
      .TWIDDLE_WIDTH      (TWIDDLE_WIDTH  /* default 8 */),
      .TWIDDLE_MEMORY_SIZE(TWIDDLE_MEMORY_SIZE  /* default 1024 */)
  ) stage (
      .clk                                 (clk),
      .reset                               (reset),
      .valid_in                            (valid_in),
      .load                                (load),
      .twiddle_value_real_to_be_loaded     (twiddle_value_real_to_be_loaded),
      .twiddle_value_imaginary_to_be_loaded(twiddle_value_imaginary_to_be_loaded),
      .input_real                          (input_real),
      .input_imaginary                     (input_imaginary),
      .output_real                         (output_real),
      .output_imaginary                    (output_imaginary),
      .valid_out                           (valid_out)
  );

  always_ff @(posedge clk) begin
    output_real_registered <= output_real;
    output_imaginary_registered <= output_imaginary;
    valid_out_registered <= valid_out;
  end


endmodule
