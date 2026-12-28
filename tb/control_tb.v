module control_tb;

    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg  [6:0] funct7;
    wire       reg_write, alu_src, mem_write, mem_to_reg, branch;
    wire [3:0] alu_op;

    control dut (.opcode(opcode), .funct3(funct3), .funct7(funct7),
                 .reg_write(reg_write), .alu_src(alu_src), .mem_write(mem_write),
                 .mem_to_reg(mem_to_reg), .branch(branch), .alu_op(alu_op));

    integer fails = 0;

    // expected = {reg_write, alu_src, mem_write, mem_to_reg, branch, alu_op}
    task check(input [6:0] op, input [2:0] f3, input [6:0] f7,
               input [8:0] expected, input [127:0] name);
        begin
            opcode = op; funct3 = f3; funct7 = f7;
            #1;
            if ({reg_write, alu_src, mem_write, mem_to_reg, branch, alu_op} === expected)
                $display("PASS %0s", name);
            else begin
                $display("FAIL %0s: got %b expected %b", name,
                         {reg_write, alu_src, mem_write, mem_to_reg, branch, alu_op}, expected);
                fails = fails + 1;
            end
        end
    endtask

    initial begin
        //    opcode      f3         f7            rw as mw m2r br  alu_op
        check(7'b0110011, 3'b000, 7'b0000000, 9'b1_0_0_0_0_0000, "add");
        check(7'b0110011, 3'b000, 7'b0100000, 9'b1_0_0_0_0_0001, "sub");
        check(7'b0110011, 3'b111, 7'b0000000, 9'b1_0_0_0_0_0010, "and");
        check(7'b0010011, 3'b000, 7'b0000000, 9'b1_1_0_0_0_0000, "addi");
        check(7'b0010011, 3'b000, 7'b0100000, 9'b1_1_0_0_0_0000, "addi, funct7[5]=1 must stay ADD");
        check(7'b0010011, 3'b101, 7'b0000000, 9'b1_1_0_0_0_0110, "srli");
        check(7'b0010011, 3'b101, 7'b0100000, 9'b1_1_0_0_0_0111, "srai");
        check(7'b0000011, 3'b010, 7'b0000000, 9'b1_1_0_1_0_0000, "lw");
        check(7'b0100011, 3'b010, 7'b0000000, 9'b0_1_1_0_0_0000, "sw");
        check(7'b1100011, 3'b000, 7'b0000000, 9'b0_0_0_0_1_0001, "beq");
        check(7'b1111111, 3'b000, 7'b0000000, 9'b0_0_0_0_0_0000, "unknown opcode");

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d TEST(S) FAILED", fails);
        $finish;
    end

endmodule
