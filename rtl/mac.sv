module mac (
    input wire clk,
    input wire reset,
    input wire clear,
    input wire enable,

    input wire signed [15:0] sample_a,
    input wire signed [15:0] sample_b,

    output reg signed [41:0] accumulator
);

    wire signed [31:0] product;
    wire signed [41:0] extended_product;

    assign product = sample_a * sample_b;

    // Sign-extend from 32 to 42 bits
    assign extended_product = {
        {10{product[31]}}, product
    };

    always @(posedge clk) begin

        if (reset || clear)
            accumulator <= 0;

        else if (enable)
            accumulator <= accumulator + extended_product;

    end

endmodule
