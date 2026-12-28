module dmem(
    input clk, we,
    input  [31:0] addr, wd,
    input [2:0] funct3,
    output reg [31:0] rd
);
    reg [31:0] mem [0:255];

    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'b0;
    end

    always @(*) begin
    case (funct3)

        // LB: Load signed byte
        3'b000: begin
            case (addr[1:0])
                2'b00: rd = {{24{mem[addr[9:2]][7]}},  mem[addr[9:2]][7:0]};
                2'b01: rd = {{24{mem[addr[9:2]][15]}}, mem[addr[9:2]][15:8]};
                2'b10: rd = {{24{mem[addr[9:2]][23]}}, mem[addr[9:2]][23:16]};
                2'b11: rd = {{24{mem[addr[9:2]][31]}}, mem[addr[9:2]][31:24]};
            endcase
        end

        // LH: Load signed halfword
        3'b001:
            rd = addr[1] ?
                 {{16{mem[addr[9:2]][31]}}, mem[addr[9:2]][31:16]} :
                 {{16{mem[addr[9:2]][15]}}, mem[addr[9:2]][15:0]};

        // LW: Load word
        3'b010:
            rd = mem[addr[9:2]];

        // LBU: Load unsigned byte
        3'b100: begin
            case (addr[1:0])
                2'b00: rd = {24'b0, mem[addr[9:2]][7:0]};
                2'b01: rd = {24'b0, mem[addr[9:2]][15:8]};
                2'b10: rd = {24'b0, mem[addr[9:2]][23:16]};
                2'b11: rd = {24'b0, mem[addr[9:2]][31:24]};
            endcase
        end

        // LHU: Load unsigned halfword
        3'b101:
            rd = addr[1] ?
                 {16'b0, mem[addr[9:2]][31:16]} :
                 {16'b0, mem[addr[9:2]][15:0]};

        default: rd = 32'b0;

    endcase
end

always @(posedge clk) begin
    if (we) begin
        case (funct3)

            // SB: Store byte
            3'b000: begin
                case (addr[1:0])
                    2'b00: mem[addr[9:2]][7:0]   <= wd[7:0];
                    2'b01: mem[addr[9:2]][15:8]  <= wd[7:0];
                    2'b10: mem[addr[9:2]][23:16] <= wd[7:0];
                    2'b11: mem[addr[9:2]][31:24] <= wd[7:0];
                endcase
            end

            // SH: Store halfword
            3'b001: begin
                if (addr[1] == 0)
                    mem[addr[9:2]][15:0] <= wd[15:0];
                else
                    mem[addr[9:2]][31:16] <= wd[15:0];
            end

            // SW: Store word
            3'b010:
                mem[addr[9:2]] <= wd;

            default: ;
        endcase
    end
end

endmodule