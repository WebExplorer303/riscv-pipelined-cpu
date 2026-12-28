module pc_tb;

    reg         clk = 0, reset = 1;
    reg  [31:0] next_pc = 0;
    wire [31:0] pc;

    pc dut (.clk(clk), .reset(reset), .next_pc(next_pc), .pc(pc));

    always #5 clk = ~clk;

    integer fails = 0;

    task check(input [31:0] expected, input [255:0] name);
        begin
            if (pc === expected)
                $display("PASS %0s: pc = %0d", name, pc);
            else begin
                $display("FAIL %0s: pc = %0d, expected %0d", name, pc, expected);
                fails = fails + 1;
            end
        end
    endtask

    initial begin
        #12;
        check(0, "held at 0 during reset");

        reset = 0;
        next_pc = 4;
        #10;
        check(4, "follows next_pc");

        next_pc = 8;
        #10;
        check(8, "follows next_pc");

        next_pc = 12;
        #10;
        check(12, "follows next_pc");

        // reset is asynchronous, so pc clears right away without waiting for a clock edge
        reset = 1;
        #1;
        check(0, "async reset");

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d TEST(S) FAILED", fails);
        $finish;
    end

endmodule
