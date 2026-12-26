module pitch_estimator_tb;

    reg clk = 0;
    reg reset = 1;

    always #5 clk = ~clk;

    reg [15:0] s_axis_tdata = 0;
    reg s_axis_tvalid = 0;
    wire s_axis_tready;

    wire [15:0] m_axis_tdata;
    wire m_axis_tvalid;
    reg m_axis_tready = 0;

    reg signed [15:0] pattern6 [0:5];
    reg signed [15:0] pattern8 [0:7];

    pitch_estimator #(
        .FRAME_SIZE(48),
        .MIN_LAG(2),
        .MAX_LAG(12)
    ) dut (.*);

    task test_frame;
        input integer test_id;
        input integer expected_lag;
        input integer expected_score;

        integer i;

        begin

            // Send a complete frame
            for (i = 0; i < 48; i = i + 1) begin

                @(negedge clk);

                s_axis_tvalid = 1;

                case (test_id)
                    0: s_axis_tdata = pattern6[i % 6];
                    1: s_axis_tdata = pattern8[i % 8];
                    default: s_axis_tdata = 0;
                endcase

                @(posedge clk);

                while (!s_axis_tready)
                    @(posedge clk);

            end

            @(negedge clk);
            s_axis_tvalid = 0;

            // Wait for the result
            while (!m_axis_tvalid)
                @(negedge clk);

            if (m_axis_tdata !== expected_lag)
                $fatal(1, "Incorrect lag: %0d",
                       m_axis_tdata);

            if (dut.core.best_score !== expected_score)
                $fatal(1, "Incorrect score: %0d",
                       dut.core.best_score);

            // Check output stability during backpressure
            repeat (4) begin

                @(negedge clk);

                if (!m_axis_tvalid ||
                    m_axis_tdata !== expected_lag ||
                    s_axis_tready)
                    $fatal(1, "Handshake failure");

            end

            $display("PASS lag=%0d score=%0d",
                     m_axis_tdata, dut.core.best_score);

            // Accept the result
            m_axis_tready = 1;

            @(negedge clk);
            m_axis_tready = 0;

        end
    endtask

    initial begin

        pattern6[0] = 3;
        pattern6[1] = 8;
        pattern6[2] = 1;
        pattern6[3] = -6;
        pattern6[4] = -7;
        pattern6[5] = 1;

        pattern8[0] = 2;
        pattern8[1] = -5;
        pattern8[2] = 9;
        pattern8[3] = 1;
        pattern8[4] = -3;
        pattern8[5] = 4;
        pattern8[6] = -8;
        pattern8[7] = 0;

        repeat (2) @(negedge clk);
        reset = 0;

        test_frame(0, 6, 960);
        test_frame(1, 8, 911);
        test_frame(2, 0, 0);

        $display("ALL ACCELERATOR TESTS PASSED");

        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "Simulation timeout");
    end

endmodule
