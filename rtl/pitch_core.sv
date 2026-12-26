module pitch_core #(
    parameter FRAME_SIZE = 1024,
    parameter MIN_LAG = 32,
    parameter MAX_LAG = 160
)(
    input wire clk,
    input wire reset,

    output wire mem_we,
    output wire [$clog2(FRAME_SIZE)-1:0] mem_waddr,
    output wire [$clog2(FRAME_SIZE)-1:0] mem_raddr_a,
    output wire [$clog2(FRAME_SIZE)-1:0] mem_raddr_b,

    input wire signed [15:0] sample_a,
    input wire signed [15:0] sample_b,

    // AXI4-Stream input
    input wire s_axis_tvalid,
    output wire s_axis_tready,

    // AXI4-Stream output
    output wire [15:0] m_axis_tdata,
    output wire m_axis_tvalid,
    input wire m_axis_tready
);

    localparam ADDR_WIDTH = $clog2(FRAME_SIZE);
    localparam PAIR_COUNT = FRAME_SIZE - MAX_LAG;

    localparam LOAD    = 3'd0;
    localparam CLEAR   = 3'd1;
    localparam COMPUTE = 3'd2;
    localparam COMPARE = 3'd3;
    localparam OUTPUT  = 3'd4;

    reg [2:0] state;

    // Signed sample buffer


    reg [ADDR_WIDTH-1:0] write_index;
    reg [ADDR_WIDTH-1:0] pair_index;
    reg [ADDR_WIDTH-1:0] lag;

    reg [15:0] best_lag;
    reg signed [41:0] best_score;

    wire signed [41:0] accumulator;

    assign mem_we = s_axis_tvalid && s_axis_tready;
    assign mem_waddr = write_index;
    assign mem_raddr_a = pair_index;
    assign mem_raddr_b = pair_index + lag;

    // AXI4-Stream handshake signals
    assign s_axis_tready = (state == LOAD) && !reset;

    assign m_axis_tvalid = (state == OUTPUT) && !reset;
    assign m_axis_tdata = best_lag;

    // Reusable multiply-accumulate unit
    mac correlation_mac (
        .clk(clk),
        .reset(reset),
        .clear(state == CLEAR),
        .enable(state == COMPUTE),
        .sample_a(sample_a),
        .sample_b(sample_b),
        .accumulator(accumulator)
    );

    always @(posedge clk) begin

        if (reset) begin

            state <= LOAD;
            write_index <= 0;
            pair_index <= 0;
            lag <= MIN_LAG;
            best_lag <= 0;
            best_score <= 0;

        end

        else begin

            case (state)

                LOAD: begin

                    if (s_axis_tvalid && s_axis_tready) begin



                        if (write_index == FRAME_SIZE-1) begin
                            write_index <= 0;
                            pair_index <= 0;
                            lag <= MIN_LAG;
                            best_lag <= 0;
                            best_score <= 0;
                            state <= CLEAR;
                        end

                        else
                            write_index <= write_index + 1;
                    end
                end

                CLEAR: begin
                    pair_index <= 0;
                    state <= COMPUTE;
                end

                COMPUTE: begin

                    if (pair_index == PAIR_COUNT-1)
                        state <= COMPARE;

                    else
                        pair_index <= pair_index + 1;

                end

                COMPARE: begin

                    if (accumulator > best_score) begin
                        best_score <= accumulator;
                        best_lag <= lag;
                    end

                    if (lag == MAX_LAG)
                        state <= OUTPUT;

                    else begin
                        lag <= lag + 1;
                        state <= CLEAR;
                    end

                end

                OUTPUT: begin

                    if (m_axis_tvalid && m_axis_tready)
                        state <= LOAD;

                end

                default: state <= LOAD;

            endcase

        end

    end

endmodule
