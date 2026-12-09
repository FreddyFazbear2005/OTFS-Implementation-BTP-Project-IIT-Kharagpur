module twiddle_generator #(
    parameter TWIDDLE_WIDTH = 8,  //Try keeping the twiddle width even
    parameter TWIDDLE_MEMORY_SIZE = 1024,
    localparam TOTAL_WORD_SIZE = 3 * (TWIDDLE_WIDTH / 2)
) (
    input logic clk,
    input logic enable,
    input logic load,
    input logic [TOTAL_WORD_SIZE-1:0] twiddle_value_to_be_loaded,
    output logic [TWIDDLE_WIDTH/2-1:0] enable_twiddle,  //if the coefficient exists
    output logic [TWIDDLE_WIDTH/2-1:0] select_even_odd_twiddle,  //0 means even will be selected, one means odd will be selected
    output logic [TWIDDLE_WIDTH/2-1:0] sign_twiddle  // 0 means negative, one means positive
);


  logic [TOTAL_WORD_SIZE-1:0] twiddle_memory[0:TWIDDLE_MEMORY_SIZE-1];

  always_ff @(posedge clk) begin
    if (load || enable) begin
      for (int i = 0; i < TWIDDLE_MEMORY_SIZE - 1; i++) begin
        twiddle_memory[i] <= twiddle_memory[i+1];
      end
      twiddle_memory[TWIDDLE_MEMORY_SIZE-1] <= load ? twiddle_value_to_be_loaded : twiddle_memory[0];
    end
  end
  assign {enable_twiddle, select_even_odd_twiddle, sign_twiddle} = twiddle_memory[0];
endmodule

