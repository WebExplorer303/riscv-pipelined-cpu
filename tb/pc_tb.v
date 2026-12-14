module pc_tb;
reg clk = 0, reset = 1;
reg [31:0] next_pc;
wire [31:0] pc;

always #5 clk = ~clk;

pc dut(.clk(clk), .reset(reset), .next_pc(next_pc), .pc(pc));


    initial begin
     $monitor("time=%0t reset=%b pc=%0d", $time, reset, pc);
        #12 reset = 0;

        next_pc = 4;
        #10 next_pc = 8;
        #10 next_pc = 12;
        #10 next_pc = 16;

        #10 $finish;
    end

endmodule
