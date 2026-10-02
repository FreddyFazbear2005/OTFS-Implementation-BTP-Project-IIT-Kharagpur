module output_address_generator_tb;
    localparam OUTPUT_ADDRESS_WIDTH = 8;
    localparam FFT_SIZE = 16;
    localparam NUMBER_OF_CYCLES = 300;


    logic clk;
    logic reset;
    logic enable;
    logic load;
    logic [OUTPUT_ADDRESS_WIDTH-1:0] initial_address;

    logic [OUTPUT_ADDRESS_WIDTH-1:0] output_address;


    output_address_generator #(
        .OUTPUT_ADDRESS_WIDTH(OUTPUT_ADDRESS_WIDTH),
        .FFT_SIZE(FFT_SIZE)
    ) dut (
        .clk(clk),
        .reset(reset),
        .enable(enable),
        .load(load),
        .initial_address(initial_address),
        .output_address(output_address)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        enable = 0;
        load = 0;
        repeat(5) begin
            @(negedge clk);
        end
        reset = 0;
        load = 1;
        enable = 0;
        initial_address = 67;
        @(negedge clk);
        reset = 0;
        enable = 1;
        load = 0;
        repeat(NUMBER_OF_CYCLES) begin
            @(negedge clk);
            $display("The current output address is %0d",output_address);
        end
        $finish;
    end

endmodule
