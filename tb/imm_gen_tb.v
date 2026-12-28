module imm_gen_tb;

    reg  [31:0] instr;
    wire [31:0] imm;

    imm_gen dut (.instr(instr), .imm(imm));

    integer fails = 0;

    task check(input [31:0] i, input [31:0] expected);
        begin
            instr = i;
            #1;
            if (imm === expected)
                $display("PASS instr=%h imm=%h", i, imm);
            else begin
                $display("FAIL instr=%h got=%h expected=%h", i, imm, expected);
                fails = fails + 1;
            end
        end
    endtask

    initial begin
        // I-type
        check(32'h00500093, 32'h00000005);   // addi x1, x0, 5
        check(32'hFFF00093, 32'hFFFFFFFF);   // addi x1, x0, -1

        // S-type
        check(32'h0020A423, 32'h00000008);   // sw x2, 8(x1)

        // U-type
        check(32'h123450B7, 32'h12345000);   // lui x1, 0x12345

        // B-type
        check(32'h00000463, 32'h00000008);   // beq x0, x0, 8
        check(32'hFE000EE3, 32'hFFFFFFFC);   // beq x0, x0, -4

        // J-type
        check(32'h0080006F, 32'h00000008);   // jal x0, 8

        // opcode with no immediate (add x1, x2, x3), should give 0
        check(32'h003100B3, 32'h00000000);

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d TEST(S) FAILED", fails);
        $finish;
    end

endmodule
