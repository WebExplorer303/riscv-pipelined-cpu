module imem (
    input  [31:0] addr,
    output [31:0] instr
);

    reg [31:0] mem [0:255];

    // loads program.hex from the directory the simulator is run in
    initial $readmemh("program.hex", mem);

    // word addressed, so drop the two low bits of the byte address
    assign instr = mem[addr[9:2]];

endmodule
