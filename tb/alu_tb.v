module alu_tb;

    reg  [31:0] a, b;
    reg  [3:0]  alu_op;
    wire [31:0] result;
    wire        zero;

    alu dut (.a(a), .b(b), .alu_op(alu_op), .result(result), .zero(zero));

    integer fails = 0;

    task run(input [3:0] op, input [31:0] x, input [31:0] y, input [31:0] expected);
        begin
            alu_op = op; a = x; b = y;
            #10;
            if (result === expected)
                $display("PASS op=%b a=%h b=%h result=%h", op, x, y, result);
            else begin
                $display("FAIL op=%b a=%h b=%h got=%h expected=%h", op, x, y, result, expected);
                fails = fails + 1;
            end
        end
    endtask

    initial begin
        // add
        run(4'b0000, 32'd5,        32'd3,        32'd8);
        run(4'b0000, 32'hFFFFFFFF, 32'd1,        32'h00000000);  // wraps around

        // sub
        run(4'b0001, 32'd5,        32'd3,        32'd2);
        run(4'b0001, 32'd3,        32'd5,        32'hFFFFFFFE);  // negative result

        // and, or, xor
        run(4'b0010, 32'hF0F0F0F0, 32'hFF00FF00, 32'hF000F000);
        run(4'b0011, 32'hF0F0F0F0, 32'h0F0F0F0F, 32'hFFFFFFFF);
        run(4'b0100, 32'hFFFF0000, 32'hFF00FF00, 32'h00FFFF00);

        // sll, srl, sra
        run(4'b0101, 32'd1,        32'd4,        32'h00000010);
        run(4'b0101, 32'd1,        32'd33,       32'd2);         // only the low 5 bits of the shift amount count
        run(4'b0110, 32'h80000000, 32'd4,        32'h08000000);  // srl fills with zeros
        run(4'b0111, 32'h80000000, 32'd4,        32'hF8000000);  // sra keeps the sign
        run(4'b0111, 32'h7FFFFFFF, 32'd4,        32'h07FFFFFF);

        // slt (signed) and sltu (unsigned)
        run(4'b1000, 32'hFFFFFFFF, 32'd1,        32'd1);         // -1 < 1
        run(4'b1001, 32'hFFFFFFFF, 32'd1,        32'd0);         // big unsigned number is not < 1
        run(4'b1000, 32'd1,        32'hFFFFFFFF, 32'd0);
        run(4'b1001, 32'd1,        32'hFFFFFFFF, 32'd1);
        run(4'b1000, 32'd5,        32'd5,        32'd0);         // equal is not less

        // zero flag
        run(4'b0001, 32'd5, 32'd5, 32'd0);
        if (zero !== 1'b1) begin
            $display("FAIL zero should be 1");
            fails = fails + 1;
        end
        run(4'b0001, 32'd5, 32'd3, 32'd2);
        if (zero !== 1'b0) begin
            $display("FAIL zero should be 0");
            fails = fails + 1;
        end

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d TEST(S) FAILED", fails);
        $finish;
    end

endmodule
