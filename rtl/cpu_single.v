// single-cycle version, kept as a simple reference
// supports only add/sub/logic ops, addi, lw/sw, beq/bne, jal and lui
module cpu_single (
    input clk, reset
);

    wire [31:0] pc_now, pc_plus4, pc_target, next_pc;
    wire [31:0] instr, imm, rd1, rd2, alu_b, alu_result, dmem_rd, wb_data;
    wire        zero, take_branch;
    wire        reg_write, alu_src, mem_write, mem_to_reg, branch, jump;
    wire [3:0]  alu_op;

    wire [6:0] opcode = instr[6:0];
    wire [4:0] rd     = instr[11:7];
    wire [2:0] funct3 = instr[14:12];
    wire [4:0] rs1    = instr[19:15];
    wire [4:0] rs2    = instr[24:20];
    wire [6:0] funct7 = instr[31:25];

    assign pc_plus4    = pc_now + 4;
    assign pc_target   = pc_now + imm;
    assign take_branch = branch & (funct3[0] ? ~zero : zero);
    assign next_pc     = (jump | take_branch) ? pc_target : pc_plus4;
    assign alu_b       = alu_src ? imm : rd2;
    assign wb_data     = jump ? pc_plus4 : (mem_to_reg ? dmem_rd : alu_result);

    pc      u_pc      (.clk(clk), .reset(reset), .next_pc(next_pc), .pc(pc_now));
    imem    u_imem    (.addr(pc_now), .instr(instr));

    control u_control (.opcode(opcode), .funct3(funct3), .funct7(funct7),
                       .reg_write(reg_write), .alu_src(alu_src), .mem_write(mem_write),
                       .mem_to_reg(mem_to_reg), .branch(branch), .jump(jump),
                       .alu_op(alu_op));

    regfile u_regfile (.clk(clk), .we(reg_write & ~reset), .rs1(rs1), .rs2(rs2),
                       .rd(rd), .wd(wb_data), .rd1(rd1), .rd2(rd2));

    imm_gen u_imm_gen (.instr(instr), .imm(imm));

    alu     u_alu     (.a(rd1), .b(alu_b), .alu_op(alu_op),
                       .result(alu_result), .zero(zero));

    dmem    u_dmem    (.clk(clk), .we(mem_write & ~reset), .addr(alu_result),
                       .wd(rd2), .funct3(funct3), .rd(dmem_rd));

endmodule
