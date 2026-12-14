module imem_tb;
  reg  [31:0] addr;
  wire [31:0] instr;

  imem dut(.addr(addr), .instr(instr));

  initial begin
    addr = 0;  #1 $display("addr=%0d instr=%h (expect 00500093)", addr, instr);
    addr = 4;  #1 $display("addr=%0d instr=%h (expect 00a00113)", addr, instr);
    addr = 8;  #1 $display("addr=%0d instr=%h (expect 002081b3)", addr, instr);
    $finish;
  end
endmodule