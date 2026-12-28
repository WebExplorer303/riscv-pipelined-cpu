// testbench for the pipelined cpu
// each test loads a hex program, runs it for a fixed number of cycles
// and then checks registers and memory
module cpu_pipe_tb;

    reg clk = 0, reset = 1;
    always #5 clk = ~clk;

    cpu_pipe dut (.clk(clk), .reset(reset));

    integer i, fails = 0;
    integer stall_count = 0;

    // zero the register file and data memory
    task clear_state;
        begin
            for (i = 0; i < 32;  i = i + 1) dut.u_regfile.regs[i] = 32'b0;
            for (i = 0; i < 256; i = i + 1) dut.u_dmem.mem[i]     = 32'b0;
        end
    endtask

    // reset the cpu and load a program, but do not start it yet
    // (lets a test preset registers or memory before it runs)
    task start_program(input string file);
        begin
            reset = 1;
            for (i = 0; i < 256; i = i + 1) dut.u_imem.mem[i] = 32'b0;
            $readmemh(file, dut.u_imem.mem);
            repeat (3) @(posedge clk);
            #1;
            clear_state;
        end
    endtask

    // release reset and run for a number of clock cycles
    task run_cycles(input integer cycles);
        begin
            reset = 0;
            repeat (cycles) @(posedge clk);
            #1;
        end
    endtask

    task load_and_run(input string file, input integer cycles);
        begin
            start_program(file);
            run_cycles(cycles);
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

    // count the cycles where the pipeline stalls
    always @(posedge clk) begin
        if (!reset && dut.stall)
            stall_count = stall_count + 1;
    end

    initial begin
        $dumpfile("cpu_pipe.vcd");
        $dumpvars(0, cpu_pipe_tb);
        #1;

        // basic ALU ops, nops between instructions so there are no hazards
        load_and_run("tests/pipe_add.hex", 40);
        check_reg(1, 32'd5);
        check_reg(2, 32'd10);
        check_reg(3, 32'd15);

        // sw then lw
        load_and_run("tests/pipe_ldst.hex", 40);
        check_reg(1, 32'd42);
        check_reg(2, 32'd42);
        check_mem(2, 32'd42);

        // back-to-back dependent instructions, needs forwarding
        load_and_run("tests/pipe_fwd.hex", 40);
        check_reg(1, 32'd5);
        check_reg(2, 32'd8);
        check_reg(3, 32'd13);
        check_reg(4, 32'd26);
        check_reg(6, 32'd26);
        check_mem(0, 32'd26);

        // loop with bne, wrong-path instructions must be flushed
        load_and_run("tests/loop.hex", 80);
        check_reg(1, 32'd15);
        check_reg(2, 32'd0);
        check_reg(3, 32'd99);

        // jal and lui
        load_and_run("tests/jal_lui.hex", 40);
        check_reg(1, 32'd4);
        check_reg(3, 32'd0);
        check_reg(5, 32'h12345000);

        // load-use hazard: lw followed by an instruction that uses the loaded value
        start_program("tests/pipe_load_use.hex");
        dut.u_regfile.regs[1] = 32'd100;
        dut.u_regfile.regs[3] = 32'd10;
        dut.u_dmem.mem[25]    = 32'd75;
        stall_count = 0;
        run_cycles(15);
        $display("--- Load-use hazard test ---");
        if (stall_count == 1)
            $display("PASS: Exactly one stall occurred");
        else begin
            $display("FAIL: Expected 1 stall, got %0d", stall_count);
            fails = fails + 1;
        end
        check_reg(5, 32'd75);
        check_reg(6, 32'd85);

        // all six branch conditions, x1 = -1 and x2 = 1 (signed and unsigned differ)
        start_program("tests/pipe_branch.hex");
        dut.u_regfile.regs[1] = 32'hFFFFFFFF;
        dut.u_regfile.regs[2] = 32'd1;
        run_cycles(35);
        $display("--- Branch test ---");
        check_reg(10, 32'd1);
        check_reg(13, 32'd1);
        check_reg(14, 32'd1);
        check_reg(11, 32'd0);
        check_reg(12, 32'd0);
        check_reg(15, 32'd0);

        // jalr to a computed address
        load_and_run("tests/pipe_jalr.hex", 20);
        $display("--- JALR test ---");
        check_reg(5, 32'd24);
        check_reg(1, 32'd16);
        check_reg(6, 32'd42);
        check_reg(7, 32'd0);
        check_reg(8, 32'd0);

        // function call with jal and return with jalr
        load_and_run("tests/pipe_jalr_return.hex", 25);
        $display("--- JALR function return test ---");
        check_reg(5, 32'd8);
        check_reg(2, 32'd42);
        check_reg(3, 32'd99);
        check_reg(4, 32'd0);

        // auipc
        load_and_run("tests/pipe_auipc.hex", 10);
        $display("--- AUIPC test ---");
        check_reg(5, 32'd8204);

        // sb, sh, lb, lbu, lh, lhu, lw
        load_and_run("tests/pipe_narrow_ldst.hex", 20);
        $display("--- Narrow load/store test ---");
        check_reg(4, 32'hFFFFFF80);
        check_reg(5, 32'h00000080);
        check_reg(6, 32'hFFFF8001);
        check_reg(7, 32'h00008001);
        check_reg(8, 32'h80010080);

        if (fails == 0) $display("ALL TESTS PASSED");
        else            $display("%0d CHECK(S) FAILED", fails);
        $finish;
    end

endmodule
