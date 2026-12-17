module output_address_generator #(
    parameter OUTPUT_ADDRESS_WIDTH = 32,
    parameter FFT_SIZE = 1024
) (
    input logic clk,
    input logic reset,
    input logic enable,
    input logic load,
    input logic [OUTPUT_ADDRESS_WIDTH-1:0] initial_address,

    output logic [OUTPUT_ADDRESS_WIDTH-1:0] output_address
);

  localparam FFT_SIZE_BIT_LENGTH = $clog2(FFT_SIZE);

  logic [ FFT_SIZE_BIT_LENGTH-1:0] counter;
  logic [OUTPUT_ADDRESS_WIDTH-1:0] base_register;
  logic [ FFT_SIZE_BIT_LENGTH-1:0] counter_bit_reverse;

  genvar i;
  generate
    for (i = 0; i < FFT_SIZE_BIT_LENGTH; i = i + 1) begin
      assign counter_bit_reverse[i] = counter[FFT_SIZE_BIT_LENGTH-1-i];
    end
  endgenerate

  always_ff @(posedge clk) begin
    if (reset) begin
      counter <= 0;
      output_address <= '0;
      base_register <= '0;
    end else if (load) begin
      counter <= 0;
      output_address <= initial_address;
      base_register <= initial_address;
    end else if (enable) begin
      output_address <= base_register + counter_bit_reverse;
      counter <= (counter == FFT_SIZE - 1) ? 1'b0 : counter + 1'b1;
      base_register <= (counter == FFT_SIZE - 1) ? base_register + FFT_SIZE : base_register;
    end else begin
      output_address <= output_address;
      counter <= counter;
      base_register <= base_register;
    end
  end
endmodule
