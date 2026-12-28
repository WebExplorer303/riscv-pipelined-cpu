module imem_tb;

    reg  [31:0] addr;
    wire [31:0] instr;

    imem dut (.addr(addr), .instr(instr));

    integer fails = 0;

    task check(input [31:0] a, input [31:0] expected);
        begin
            addr = a;
            #1;
            if (instr === expected)
                $display("PASS addr=%0d instr=%h", addr, instr);
            else begin
                $display("FAIL addr=%0d instr=%h expected %h", addr, instr, expected);
                fails = fails + 1;
            end
        end
    endtask

    initial begin
        // load a known program instead of relying on program.hex
        $readmemh("tests/add.hex", dut.mem);

        check(0, 32'h00500093);   // addi x1, x0, 5
        check(4, 32'h00a00113);   // addi x2, x0, 10
        check(8, 32'h002081b3);   // add  x3, x1, x2

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d TEST(S) FAILED", fails);
        $finish;
    end

endmodule
