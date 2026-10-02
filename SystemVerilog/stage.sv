module stage #(
    parameter DELAY = 512,
    parameter INPUT_WIDTH = 8
) (
    input logic clk,
    input logic reset,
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

  assign difference_real = real_fifo_delay_out - $signed({input_real[INPUT_WIDTH-1], input_real});
  assign difference_imaginary = imaginary_fifo_delay_out - $signed({input_imaginary[INPUT_WIDTH-1], input_imaginary});

  assign real_fifo_delay_in = (counter < DELAY) ? $signed({input_real[INPUT_WIDTH-1], input_real}) : difference_real;
  assign imaginary_fifo_delay_in = (counter < DELAY) ? $signed({input_imaginary[INPUT_WIDTH-1], input_imaginary}) : difference_imaginary;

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
