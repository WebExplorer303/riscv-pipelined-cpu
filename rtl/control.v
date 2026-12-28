
module control(
    input  [6:0] opcode,
    input  [2:0] funct3,
    input  [6:0] funct7,

    output reg reg_write, alu_src, mem_write, mem_to_reg, branch, jump,
    output reg [3:0] alu_op
);

    always @(*) begin

        reg_write = 0;
        alu_src = 0;
        mem_write = 0;
        mem_to_reg = 0;
        branch = 0;
        jump = 0;
        alu_op = 4'b0000;

        case (opcode)

            7'b0110011: begin
                reg_write = 1;
                case (funct3)
                    3'b000: if (funct7[5]) alu_op = 4'b0001; else alu_op = 4'b0000;
                    3'b001: alu_op = 4'b0101;
                    3'b010: alu_op = 4'b1000;
                    3'b011: alu_op = 4'b1001;
                    3'b100: alu_op = 4'b0100;
                    3'b101: if (funct7[5]) alu_op = 4'b0111; else alu_op = 4'b0110;
                    3'b110: alu_op = 4'b0011;
                    3'b111: alu_op = 4'b0010;
                endcase
            end

            7'b0010011: begin
                reg_write = 1;
                alu_src = 1;
                case (funct3)
                    3'b000: alu_op = 4'b0000;
                    3'b001: alu_op = 4'b0101;
                    3'b010: alu_op = 4'b1000;
                    3'b011: alu_op = 4'b1001;
                    3'b100: alu_op = 4'b0100;
                    3'b101: if (funct7[5]) alu_op = 4'b0111; else alu_op = 4'b0110;
                    3'b110: alu_op = 4'b0011;
                    3'b111: alu_op = 4'b0010;
                endcase
            end

            7'b0000011: begin
                reg_write = 1;
                alu_src = 1;
                mem_to_reg = 1;
            end

            7'b0100011: begin
                alu_src = 1;
                mem_write = 1;
            end

            7'b1100011: begin
                branch = 1;
                alu_op = 4'b0001;
            end

            7'b0110111: begin
                reg_write = 1;
                alu_src = 1;
                alu_op = 4'b1010;
            end
            7'b0010111: begin  // AUIPC
    reg_write = 1;
    alu_src = 1;
    alu_op = 4'b0000;
end


            7'b1101111: begin
                reg_write = 1;
                jump = 1;
            end

            7'b1100111: begin  
            reg_write = 1;
            jump = 1;
        alu_src = 1;
            end

            default: ;

        endcase
    end

endmodule
