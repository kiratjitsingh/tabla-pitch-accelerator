module full_frame_tb;
    parameter MIN_LAG = 32;
    parameter MAX_LAG = 160;

    reg clk = 0;
    reg reset = 1;

    always #5 clk = ~clk;

    reg [15:0] s_axis_tdata = 0;
    reg s_axis_tvalid = 0;
    wire s_axis_tready;

    wire [15:0] m_axis_tdata;
    wire m_axis_tvalid;
    reg m_axis_tready = 0;

    reg [15:0] samples [0:1023];

    string filename;

    integer expected_lag;
    reg signed [41:0] expected_score;

    integer cycle_count = 0;
    integer start_cycle;
    integer compute_cycles;
    integer i;

    always @(posedge clk)
        cycle_count <= cycle_count + 1;

    pitch_estimator #(.MIN_LAG(MIN_LAG), .MAX_LAG(MAX_LAG)) dut (.*);

    initial begin

        if (!$value$plusargs("samples=%s", filename))
            $fatal(1, "Missing sample file");

        if (!$value$plusargs("lag=%d", expected_lag))
            $fatal(1, "Missing expected lag");

        if (!$value$plusargs("score=%d", expected_score))
            $fatal(1, "Missing expected score");

        $readmemh(filename, samples);

        repeat (2) @(negedge clk);
        reset = 0;

        // Load 1024 samples
        for (i = 0; i < 1024; i = i + 1) begin

            @(negedge clk);

            s_axis_tvalid = 1;
            s_axis_tdata = samples[i];

            @(posedge clk);

            while (!s_axis_tready)
                @(posedge clk);

        end

        @(negedge clk);
        s_axis_tvalid = 0;

        start_cycle = cycle_count;

        // Wait for the correlation engine
        while (!m_axis_tvalid) begin

            if (s_axis_tready)
                $fatal(1, "Unexpected input readiness");

            @(negedge clk);

        end

        compute_cycles = cycle_count - start_cycle;

        // Compare RTL output against Python
        if (m_axis_tdata !== expected_lag)
            $fatal(1, "Lag mismatch");

        if (dut.core.best_score !== expected_score)
            $fatal(1, "Correlation score mismatch");

        if (compute_cycles != ((MAX_LAG-MIN_LAG+1)*(1024-MAX_LAG+2)))
            $fatal(1, "Unexpected computation latency");

        $display("PASS: lag=%0d score=%0d compute_cycles=%0d",
                 m_axis_tdata,
                 dut.core.best_score,
                 compute_cycles);

        m_axis_tready = 1;

        @(negedge clk);
        $finish;

    end

    initial begin
        #3000000;
        $fatal(1, "Simulation timeout");
    end

endmodule
