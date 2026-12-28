module alu (
    input  [31:0]     a, b,
    input  [3:0]      alu_op,
    output reg [31:0] result,
    output            zero
);

    always @(*) begin
        case (alu_op)
            4'b0000: result = a + b;                    // add
            4'b0001: result = a - b;                    // sub
            4'b0010: result = a & b;                    // and
            4'b0011: result = a | b;                    // or
            4'b0100: result = a ^ b;                    // xor
            4'b0101: result = a << b[4:0];              // sll
            4'b0110: result = a >> b[4:0];              // srl
            4'b0111: result = $signed(a) >>> b[4:0];    // sra
            4'b1000: result = $signed(a) < $signed(b);  // slt
            4'b1001: result = a < b;                    // sltu
            4'b1010: result = b;                        // copy b (used by lui)
            default: result = 32'b0;
        endcase
    end

    assign zero = (result == 32'b0);

endmodule
