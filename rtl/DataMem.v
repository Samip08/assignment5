module DataMem(
    input clk,
    input MemWrite,
    input MemRead,  
    input [31:0] Address,
    input [31:0] WriteData,
    output [31:0] ReadData
);

reg [31:0] memory [0:1023]; 

assign ReadData = (MemRead) ? memory[Address[31:2]] : 32'b0;

always@(posedge clk) begin
    if (MemWrite) begin
        memory[Address[31:2]] <= WriteData; 
    end
end
endmodule 