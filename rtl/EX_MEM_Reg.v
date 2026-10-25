module EX_MEM_Reg(
    input clk,rst,flush,stall,
    input [31:0] Alu_result_in,Rs2_data_in,
    input [4:0] Rd_addr_in,
    input RegWrite_in,MemWrite_in,MemRead_in,MemtoReg_in,
    input [31:0] Pc_in,
    input Jump_in,

    output reg [31:0] Alu_result_out,Rs2_data_out,
    output reg [4:0] Rd_addr_out,
    output reg RegWrite_out,MemWrite_out,MemRead_out,MemtoReg_out,
    output reg [31:0] Pc_out,
    output reg Jump_out
);

always@(posedge clk or posedge rst)begin
    if(rst || flush)begin
        Alu_result_out <= 0;
        Rs2_data_out <= 0;
        Rd_addr_out <= 0;
        RegWrite_out <= 0;
        MemWrite_out <= 0;
        MemRead_out <= 0;
        MemtoReg_out <= 0;
        Pc_out <= 0;
        Jump_out <= 0;
    end else if(!stall) begin
        Alu_result_out <= Alu_result_in;
        Rs2_data_out <= Rs2_data_in;
        Rd_addr_out <= Rd_addr_in;
        RegWrite_out <= RegWrite_in;
        MemWrite_out <= MemWrite_in;
        MemRead_out <= MemRead_in;
        Pc_out <= Pc_in;
        MemtoReg_out <= MemtoReg_in;
        Jump_out <= Jump_in;
    end
end
endmodule
