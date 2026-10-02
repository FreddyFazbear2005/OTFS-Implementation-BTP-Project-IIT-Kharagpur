module butterfly #(
    parameter INPUT_WIDTH = 8;
    ) (
        input logic signed [INPUT_WIDTH-1:0] input_a;
        input logic signed [INPUT_WIDTH-1:0] input_b;

        output logic signed [INPUT_WIDTH:0] sum;
        output logic signed [INPUT_WIDTH:0] difference;
    );

    assign sum = input_a + input_b;
    assign difference = input_a - input_b;
endmodule
