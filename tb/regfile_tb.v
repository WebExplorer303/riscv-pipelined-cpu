module regfile_tb;

    reg        clk = 0;
    reg        we = 0;
    reg [4:0]  rs1 = 0, rs2 = 0, rd = 0;
    reg [31:0] wd = 0;
    wire [31:0] rd1, rd2;

    regfile dut (.clk(clk), .we(we), .rs1(rs1), .rs2(rs2),
                 .rd(rd), .wd(wd), .rd1(rd1), .rd2(rd2));

    always #5 clk = ~clk;

    integer fails = 0;

    task write_reg(input w1, input [4:0] r, input [31:0] v);
        begin
            we = w1; rd = r; wd = v;
            @(posedge clk);
            #1;
            we = 0;
        end
    endtask

    task check_reg(input [4:0] r, input [31:0] expected);
        begin
            rs1 = r;
            #1;
            if (rd1 === expected)
                $display("PASS x%0d = %0d", r, rd1);
            else begin
                $display("FAIL x%0d: got %0d, expected %0d", r, rd1, expected);
                fails = fails + 1;
            end
        end
    endtask

    initial begin
        // test 1: write 42 to x5
        write_reg(1, 5, 42);
        check_reg(5, 42);

        // test 2: x0 must stay 0
        write_reg(1, 0, 99);
        check_reg(0, 0);

        // test 3: write disabled, x6 must not change
        write_reg(1, 6, 7);
        write_reg(0, 6, 99);    // we = 0, so this must be ignored
        check_reg(6, 7);

        // test 4: write x1 and x2, read both at the same time
        write_reg(1, 1, 11);
        write_reg(1, 2, 22);
        rs1 = 1; rs2 = 2;
        #1;
        if (rd1 === 32'd11 && rd2 === 32'd22)
            $display("PASS x1 and x2 read together");
        else begin
            $display("FAIL: rd1=%0d rd2=%0d, expected 11 and 22", rd1, rd2);
            fails = fails + 1;
        end

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d TEST(S) FAILED", fails);
        $finish;
    end

endmodule
