// word access tests for dmem (funct3 = 010 means sw/lw)
// byte and halfword accesses are covered by the narrow load/store test in cpu_pipe_tb
module dmem_tb;

    reg         clk = 0;
    reg         we;
    reg  [31:0] wd, addr;
    reg  [2:0]  funct3 = 3'b010;
    wire [31:0] rd;

    dmem dut (.clk(clk), .we(we), .wd(wd), .addr(addr), .funct3(funct3), .rd(rd));

    always #5 clk = ~clk;

    integer fails = 0;

    task check(input [31:0] expected, input [255:0] name);
        begin
            if (rd === expected)
                $display("PASS %0s", name);
            else begin
                $display("FAIL %0s: rd = %h, expected %h", name, rd, expected);
                fails = fails + 1;
            end
        end
    endtask

    initial begin
        // write a word to address 8 and read it back
        we = 1;
        addr = 8;
        wd = 32'hDEADBEEF;
        #10;
        we = 0;
        #1;
        check(32'hDEADBEEF, "write then read address 8");

        // an address that was never written reads as 0 (write disabled)
        addr = 12;
        wd = 99;
        #10;
        check(32'h0, "unwritten address 12 reads 0");

        // two writes to different addresses must not overwrite each other
        we = 1;
        addr = 0;
        wd = 32'hAAAA;
        #10;
        addr = 4;
        wd = 32'hBBBB;
        #10;
        we = 0;
        addr = 0;
        #1;
        check(32'hAAAA, "address 0 keeps its value");
        addr = 4;
        #1;
        check(32'hBBBB, "address 4 keeps its value");

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d TEST(S) FAILED", fails);
        $finish;
    end

endmodule
