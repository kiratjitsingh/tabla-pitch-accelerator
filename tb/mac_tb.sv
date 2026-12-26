module mac_tb;

    reg clk = 0;
    reg reset = 1;
    reg clear = 0;
    reg enable = 0;

    reg signed [15:0] sample_a = 0;
    reg signed [15:0] sample_b = 0;

    wire signed [41:0] accumulator;

    integer passed = 0;

    always #5 clk = ~clk;

    mac dut (.*);

    task check_step;
        input clr, en;
        input signed [15:0] a, b;
        input signed [41:0] expected;

        begin
            @(negedge clk);

            clear = clr;
            enable = en;
            sample_a = a;
            sample_b = b;

            @(posedge clk);
            #1;

            if (accumulator !== expected)
                $fatal(1, "Expected %0d, got %0d",
                       expected, accumulator);

            passed = passed + 1;

            $display("PASS: accumulator=%0d",
                     accumulator);
        end
    endtask

    initial begin

        repeat (2) @(negedge clk);
        reset = 0;

        // Positive multiplication
        check_step(0, 1, 3, 3, 9);

        // Accumulation
        check_step(0, 1, 8, 8, 73);

        // Negative product
        check_step(0, 1, -6, 4, 49);

        // Two negative operands
        check_step(0, 1, -7, -7, 98);

        // Disabled accumulator holds value
        check_step(0, 0, 9, 9, 98);

        // Clear accumulator
        check_step(1, 0, 0, 0, 0);

        // Full-range signed multiplication
        check_step(0, 1, -32768, -32768,
                   42'sd1073741824);

        check_step(0, 1, -32768, -32768,
                   42'sd2147483648);

        check_step(0, 1, -32768, -32768,
                   42'sd3221225472);

        // Large negative product
        check_step(0, 1, -32768, 32767,
                   42'sd2147516416);

        $display("ALL %0d MAC TESTS PASSED", passed);

        $finish;
    end

endmodule
