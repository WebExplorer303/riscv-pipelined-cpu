
module dmem_tb;

    reg clk = 0;
    reg we;
    reg [31:0] wd, addr;
    wire [31:0] rd;

    dmem dut(
        .clk(clk),
        .we(we),
        .wd(wd),
        .addr(addr),
        .rd(rd)
    );

    always #5 clk = ~clk;

    initial begin
        we = 1;
        addr = 8;
        wd = 32'hDEADBEEF;

        #10;
        we = 0;
        #1;

        if (rd == 32'hDEADBEEF)
            $display("TEST 1 PASSED");
        else
            $display("TEST 1 FAILED: rd = %h", rd);


        we = 0;
        addr = 12;
        wd = 99;

        #10;

        if (rd == 0)
            $display("TEST 2 PASSED");
        else
            $display("TEST 2 FAILED: rd = %h", rd);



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

        if (rd == 32'hAAAA)
            $display("Address 0 PASSED");
        else
            $display("Address 0 FAILED: rd = %h", rd);

        addr = 4;
        #1;

        if (rd == 32'hBBBB)
            $display("Address 4 PASSED");
        else
            $display("Address 4 FAILED: rd = %h", rd);

        $finish;

    end

endmodule
