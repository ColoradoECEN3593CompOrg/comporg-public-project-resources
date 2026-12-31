module counter_tb;

    logic       clk;
    logic       reset;
    logic       enable;
    logic [7:0] count;

    counter dut (
        .clk(clk),
        .reset(reset),
        .enable(enable),
        .count(count)
    );

    // Record every signal in this module and below.
    initial begin
        $dumpfile("counter_tb.vcd");
        $dumpvars(0, counter_tb);
    end

    // Clock with a period of 10 time units; rising edges at 5, 15, 25, ...
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        reset  = 1;
        enable = 0;
        #10;                // inputs change at 10, 60, 90: away from rising edges
        reset  = 0;
        enable = 1;
        #50;                // 5 rising edges: count goes from 0 to 5
        enable = 0;
        #30;                // paused: count stays at 5

        $display("(%0t) count = %0d", $time, count);
        if (count == 5) $display("PASS");
        else            $display("FAIL: expected 5");
        $finish;
    end

endmodule
