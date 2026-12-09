module stage #(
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
    output logic signed [INPUT_WIDTH:0] output_real,
    output logic signed [INPUT_WIDTH:0] output_imaginary,
    output logic valid_out
);

  localparam OUTPUT_WIDTH = INPUT_WIDTH + 1;
  localparam DELAY_BIT_LENGTH = $clog2(DELAY*2);

  localparam [TWIDDLE_WIDTH/2-1:0] ENABLE_CONSTANT = 4'b1111; //Fill these constants later;
  localparam [TWIDDLE_WIDTH/2-1:0] SELECT_EVEN_ODD_CONSTANT = 4'b1100; //Fill these constants later;
  localparam [TWIDDLE_WIDTH/2-1:0] SIGN_CONSTANT = 4'b0001; //Fill these constants later;

  logic [DELAY_BIT_LENGTH-1:0] counter;

  always_ff @(posedge clk) begin
    if (reset) 
        counter <= '0;
    else 
        //counter <= counter + 1'b1;
      if(valid_in) 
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

  logic signed [OUTPUT_WIDTH-1:0] sum_real_post_twiddle;
  logic signed [OUTPUT_WIDTH-1:0] sum_imaginary_post_twiddle;

  multiply #(
    .INPUT_WIDTH  (OUTPUT_WIDTH),
    .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
   ) multiply_constant_real (
    .input_data     (sum_real),
    .enable         (ENABLE_CONSTANT),
    .select_even_odd(SELECT_EVEN_ODD_CONSTANT),
    .sign           (SIGN_CONSTANT),
    .output_multiply(sum_real_post_twiddle)
  );

  multiply #(
    .INPUT_WIDTH  (OUTPUT_WIDTH),
    .TWIDDLE_WIDTH(TWIDDLE_WIDTH)
   ) multiply_constant_imaginary (
    .input_data     (sum_imaginary),
    .enable         (ENABLE_CONSTANT),
    .select_even_odd(SELECT_EVEN_ODD_CONSTANT),
    .sign           (SIGN_CONSTANT),
    .output_multiply(sum_imaginary_post_twiddle)
  );

  logic signed [OUTPUT_WIDTH-1:0] difference_real_post_twiddle;
  logic signed [OUTPUT_WIDTH-1:0] difference_imaginary_post_twiddle;

  logic twiddle_enable;
  assign twiddle_enable = valid_in && (counter >= DELAY);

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

  assign output_real = (counter < DELAY) ? real_fifo_delay_out : sum_real_post_twiddle;
  assign output_imaginary = (counter < DELAY) ? imaginary_fifo_delay_out : sum_imaginary_post_twiddle;

  logic started;
  always_ff @(posedge clk) begin 
    if(reset) 
      started <= 1'b0;
    else if(valid_in && counter >= DELAY)
      started <= 1'b1;
  end

  assign valid_out = valid_in && (started || counter >= DELAY);

  always_ff @(posedge clk) begin
    if (reset) begin
      for (int i = 0; i < DELAY; i++) begin
        real_fifo_delay[i] <= '0;
        imaginary_fifo_delay[i] <= '0;
      end
    end 
    else if(valid_in) begin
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
