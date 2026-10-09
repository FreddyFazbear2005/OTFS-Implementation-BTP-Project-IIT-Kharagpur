module stage #(
    parameter DELAY = 512,
    parameter INPUT_WIDTH = 8,
    parameter TWIDDLE_WIDTH = 8,
    parameter TWIDDLE_MEMORY_SIZE = 1024,
    localparam TOTAL_WORD_SIZE = 3 * (TWIDDLE_WIDTH / 2)
) (
    input logic clk,
    input logic reset,
    input logic enable, 
    input logic load,
    input logic [TOTAL_WORD_SIZE-1:0] twiddle_value_real_to_be_loaded,
    input logic [TOTAL_WORD_SIZE-1:0] twiddle_value_imaginary_to_be_loaded,
    input logic signed [INPUT_WIDTH-1:0] input_real,
    input logic signed [INPUT_WIDTH-1:0] input_imaginary,
    output logic signed [INPUT_WIDTH:0] output_real,
    output logic signed [INPUT_WIDTH:0] output_imaginary
);

  localparam OUTPUT_WIDTH = INPUT_WIDTH + 1;
  localparam DELAY_BIT_LENGTH = $clog2(DELAY*2);

  logic [DELAY_BIT_LENGTH-1:0] counter;

  always_ff @(posedge clk) begin
    if (reset) 
        counter <= '0;
    else 
        counter <= counter + 1'b1;
  end

  logic signed [OUTPUT_WIDTH-1:0] real_fifo_delay[0:DELAY-1];
  logic signed [OUTPUT_WIDTH-1:0] imaginary_fifo_delay[0:DELAY-1];

  logic signed [OUTPUT_WIDTH-1:0] real_fifo_delay_out;
  logic signed [OUTPUT_WIDTH-1:0] imaginary_fifo_delay_out;

  logic signed [OUTPUT_WIDTH-1:0] real_fifo_delay_in;
  logic signed [OUTPUT_WIDTH-1:0] imaginary_fifo_delay_in;

  assign real_fifo_delay_out = real_fifo_delay[DELAY-1];
  assign imaginary_fifo_delay_out = imaginary_fifo_delay[DELAY-1];


  logic signed [OUTPUT_WIDTH-1:0] sum_real;
  logic signed [OUTPUT_WIDTH-1:0] sum_imaginary;

  logic signed [OUTPUT_WIDTH-1:0] difference_real;
  logic signed [OUTPUT_WIDTH-1:0] difference_imaginary;

  assign sum_real = $signed({input_real[INPUT_WIDTH-1], input_real}) + real_fifo_delay_out;
  assign sum_imaginary = $signed({input_imaginary[INPUT_WIDTH-1], input_imaginary}) + imaginary_fifo_delay_out;

  logic signed [OUTPUT_WIDTH-1:0] difference_real_post_twiddle;
  logic signed [OUTPUT_WIDTH-1:0] difference_imaginary_post_twiddle;

  logic twiddle_enable;
  assign twiddle_enable = enable && (counter >= DELAY);

  multiply_top #(
    .INPUT_WIDTH        (OUTPUT_WIDTH),
    .TWIDDLE_WIDTH      (TWIDDLE_WIDTH),
    .TWIDDLE_MEMORY_SIZE(TWIDDLE_MEMORY_SIZE)
   ) multiply_top (
    .clk                                 (clk),
    .enable                              (twiddle_enable),
    .load                                (load),
    .input_real                          (difference_real),
    .input_imaginary                     (difference_imaginary),
    .twiddle_value_real_to_be_loaded     (twiddle_value_real_to_be_loaded),
    .twiddle_value_imaginary_to_be_loaded(twiddle_value_imaginary_to_be_loaded),
    .output_real                         (difference_real_post_twiddle),
    .output_imaginary                    (difference_imaginary_post_twiddle)
  );


  assign difference_real = real_fifo_delay_out - $signed({input_real[INPUT_WIDTH-1], input_real});
  assign difference_imaginary = imaginary_fifo_delay_out - $signed({input_imaginary[INPUT_WIDTH-1], input_imaginary});

  assign real_fifo_delay_in = (counter < DELAY) ? $signed({input_real[INPUT_WIDTH-1], input_real}) : difference_real_post_twiddle;
  assign imaginary_fifo_delay_in = (counter < DELAY) ? $signed({input_imaginary[INPUT_WIDTH-1], input_imaginary}) : difference_imaginary_post_twiddle;

  assign output_real = (counter < DELAY) ? real_fifo_delay_out : sum_real;
  assign output_imaginary = (counter < DELAY) ? imaginary_fifo_delay_out : sum_imaginary;

  always_ff @(posedge clk) begin
    if (reset) begin
      for (int i = 0; i < DELAY; i++) begin
        real_fifo_delay[i] <= '0;
        imaginary_fifo_delay[i] <= '0;
      end
    end 
    else begin
      for (int i = 0; i < DELAY; i++) begin
        if (i == 0) begin
          real_fifo_delay[0] <= real_fifo_delay_in;
          imaginary_fifo_delay[0] <= imaginary_fifo_delay_in;
        end 
        else begin
          real_fifo_delay[i] <= real_fifo_delay[i-1];
          imaginary_fifo_delay[i] <= imaginary_fifo_delay[i-1];
        end
      end
    end
  end

endmodule
