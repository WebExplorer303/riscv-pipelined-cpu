module pc (
    input             clk, reset,
    input      [31:0] next_pc,
    output reg [31:0] pc
);

    // asynchronous reset, so the pc is 0 as soon as reset is high
    always @(posedge clk or posedge reset) begin
        if (reset)
            pc <= 32'b0;
        else
            pc <= next_pc;
    end

endmodule
