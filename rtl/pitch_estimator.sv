module pitch_estimator #(
    parameter FRAME_SIZE = 1024,
    parameter MIN_LAG = 32,
    parameter MAX_LAG = 160
)(
    input wire clk,
    input wire reset,

    input wire [15:0] s_axis_tdata,
    input wire s_axis_tvalid,
    output wire s_axis_tready,

    output wire [15:0] m_axis_tdata,
    output wire m_axis_tvalid,
    input wire m_axis_tready
);

    localparam ADDR_WIDTH = $clog2(FRAME_SIZE);

    wire mem_we;

    wire [ADDR_WIDTH-1:0] mem_waddr;
    wire [ADDR_WIDTH-1:0] mem_raddr_a;
    wire [ADDR_WIDTH-1:0] mem_raddr_b;

    wire signed [15:0] sample_a, sample_b;

    reg signed [15:0] sample_memory [0:FRAME_SIZE-1];

    pitch_core #(
        .FRAME_SIZE(FRAME_SIZE),
        .MIN_LAG(MIN_LAG),
        .MAX_LAG(MAX_LAG)
    ) core (.*);

    always @(posedge clk) begin
        if (mem_we)
            sample_memory[mem_waddr] <= s_axis_tdata;
    end

    assign sample_a = sample_memory[mem_raddr_a];
    assign sample_b = sample_memory[mem_raddr_b];

endmodule
