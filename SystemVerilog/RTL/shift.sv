module shift #(
    parameter INPUT_WIDTH = 8,
    parameter TWIDDLE_WIDTH = 8,  //Try keeping the twiddle width even
    localparam OUTPUT_WIDTH = INPUT_WIDTH + TWIDDLE_WIDTH - 1
) (
    input logic signed [INPUT_WIDTH-1:0] data_in,
    output logic signed [OUTPUT_WIDTH-1:0] data_out[0:TWIDDLE_WIDTH/2-1],
    input logic [TWIDDLE_WIDTH/2-1:0] enable,  //if the coefficient exists
    input logic [TWIDDLE_WIDTH/2-1:0] select_even_odd,  //0 means even will be selected, one means odd will be selected
    input logic [TWIDDLE_WIDTH/2-1:0] sign  // 0 means negative, one means positive

);


  initial
    assert (TWIDDLE_WIDTH % 2 == 0)
    else $fatal(1, "TWIDDLE WIDTH MUST BE EVEN");

  logic signed [OUTPUT_WIDTH-1:0] x_external;
  assign x_external = $signed(OUTPUT_WIDTH'(data_in) <<< (TWIDDLE_WIDTH - 1));
  logic signed [OUTPUT_WIDTH-1:0] data_out_all[0:TWIDDLE_WIDTH-1];
  logic signed [OUTPUT_WIDTH-1:0] data_out_magnitude[0:TWIDDLE_WIDTH/2-1];


  genvar i;
  generate
    for (i = 0; i < TWIDDLE_WIDTH; i++) begin : shift_module
      assign data_out_all[i] = x_external >>> i;
    end
  endgenerate

  genvar j;
  generate
    for (j = 0; j < TWIDDLE_WIDTH / 2; j++) begin : magnitude_and_sign
      assign data_out_magnitude[j] = select_even_odd[j] ? data_out_all[2*j+1] : data_out_all[2*j];
      assign data_out[j] = enable[j] ? (sign[j] ? data_out_magnitude[j] : -data_out_magnitude[j]) : $signed(
          '0
      );
    end
  endgenerate


endmodule
