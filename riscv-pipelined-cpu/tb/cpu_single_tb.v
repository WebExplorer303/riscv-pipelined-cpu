// testbench for the single-cycle cpu
module cpu_single_tb;

    reg clk = 0, reset = 1;
    always #5 clk = ~clk;

    cpu_single dut (.clk(clk), .reset(reset));

    integer i, fails = 0;

    // zero the register file and data memory
    task clear_state;
        begin
            for (i = 0; i < 32;  i = i + 1) dut.u_regfile.regs[i] = 32'b0;
            for (i = 0; i < 256; i = i + 1) dut.u_dmem.mem[i]     = 32'b0;
        end
    endtask

    task load_and_run(input string file, input integer cycles);
        begin
            reset = 1;
            for (i = 0; i < 256; i = i + 1) dut.u_imem.mem[i] = 32'b0;
            $readmemh(file, dut.u_imem.mem);
            repeat (2) @(posedge clk);
            #1;
            clear_state;
            reset = 0;
            repeat (cycles) @(posedge clk);
            #1;
            $display("--- %0s ---", file);
        end
    endtask

    task check_reg(input integer r, input [31:0] expected);
        begin
            if (dut.u_regfile.regs[r] === expected)
                $display("PASS x%0d = %h", r, dut.u_regfile.regs[r]);
            else begin
                $display("FAIL x%0d: got %h expected %h", r, dut.u_regfile.regs[r], expected);
                fails = fails + 1;
            end
        end
    endtask

    task check_mem(input integer w, input [31:0] expected);
        begin
            if (dut.u_dmem.mem[w] === expected)
                $display("PASS mem[%0d] = %h", w, dut.u_dmem.mem[w]);
            else begin
                $display("FAIL mem[%0d]: got %h expected %h", w, dut.u_dmem.mem[w], expected);
                fails = fails + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("cpu_single.vcd");
        $dumpvars(0, cpu_single_tb);
        #1;

        load_and_run("tests/add.hex", 20);
        check_reg(1, 32'd5);
        check_reg(2, 32'd10);
        check_reg(3, 32'd15);

        load_and_run("tests/ldst.hex", 20);
        check_reg(1, 32'd42);
        check_reg(2, 32'd42);
        check_mem(2, 32'd42);

        load_and_run("tests/loop.hex", 60);
        check_reg(1, 32'd15);
        check_reg(2, 32'd0);
        check_reg(3, 32'd99);

        load_and_run("tests/jal_lui.hex", 20);
        check_reg(1, 32'd4);
        check_reg(3, 32'd0);
        check_reg(5, 32'h12345000);

        // x0 must stay zero even when an instruction writes to it
        load_and_run("tests/x0.hex", 20);
        check_reg(0, 32'd0);

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d CHECK(S) FAILED", fails);
        $finish;
    end

endmodule
