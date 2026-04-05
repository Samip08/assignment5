module IMEM(
    input [31:0] addr,
    output reg [31:0] instr
);

reg [31:0] mem [0:1023]; 

initial begin
    $readmemh("instructions.hex", mem);
end

always@(*) begin
    instr = mem[addr[31:2]];
end
endmodule