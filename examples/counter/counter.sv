// An 8-bit counter that can be paused with the enable input.
module counter (
    input  logic       clk,
    input  logic       reset,
    input  logic       enable,
    output logic [7:0] count
);

    logic [7:0] next_count;

    // Combinational logic: work out the next value.
    always_comb begin
        next_count = count;         // default, so every path assigns it
        if (enable) begin
            next_count = count + 1;
        end
    end

    // Register: take the next value on the clock edge.
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            count <= 0;
        end else begin
            count <= next_count;
        end
    end

endmodule
