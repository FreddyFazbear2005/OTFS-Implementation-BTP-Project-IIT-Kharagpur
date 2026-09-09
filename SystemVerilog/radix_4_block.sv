typedef struct packed {
  logic signed [constants::REAL_IMG_WIDTH-1:0] real_part;
  logic signed [constants::REAL_IMG_WIDTH-1:0] imaginary_part;
} complex_number;
module radix_4_block (
    input logic clk,
    input complex_number x0,
    input complex_number x1,
    input complex_number x2,
    input complex_number x3,

    output complex_number y0,
    output complex_number y1,
    output complex_number y2,
    output complex_number y3
);

  always_ff @(posedge clk) begin
    y0.real_part <= x0.real_part + x1.real_part + x2.real_part + x3.real_part;
    y0.imaginary_part <= x0.imaginary_part + x1.imaginary_part + x2.imaginary_part + x3.imaginary_part;

    y1.real_part <= x0.real_part + x1.imaginary_part - x2.real_part - x3.imaginary_part;
    y1.imaginary_part <= x0.imaginary_part - x1.real_part - x2.imaginary_part + x3.real_part;

    y2.real_part <= x0.real_part - x1.real_part + x2.real_part - x3.real_part;
    y2.imaginary_part <= x0.imaginary_part - x1.imaginary_part + x2.imaginary_part - x3.imaginary_part;

    y3.real_part <= x0.real_part - x1.imaginary_part - x2.real_part + x3.imaginary_part;
    y3.imaginary_part <= x0.imaginary_part + x1.real_part - x2.imaginary_part - x3.real_part;
  end
endmodule
