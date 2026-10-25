module MEM_WB_Reg(
    input wire clk, rst, flush,stall, 
    input wire [31:0] Rd_data_in, Alu_result_in,
    input wire [4:0] Rd_addr_in,
    input wire [31:0] Pc_in,
    input wire Jump_in,
    input wire RegWrite_in, MemtoReg_in,
    output reg [31:0] Rd_data_out, Alu_result_out,
    output reg [4:0] Rd_addr_out,
    output reg RegWrite_out, MemtoReg_out,
    output reg [31:0] Pc_out,
    output reg Jump_out
);

always@(posedge clk or posedge rst) begin
    if(rst || flush) begin
        Rd_data_out <= 0;
        Alu_result_out <= 0;
        Rd_addr_out <= 0;
        RegWrite_out <= 0;
        MemtoReg_out <= 0;
        Pc_out <= 0;
        Jump_out <= 0;
    end else if(!stall) begin
        Rd_data_out <= Rd_data_in;
        Alu_result_out <= Alu_result_in;
        Rd_addr_out <= Rd_addr_in;
        RegWrite_out <= RegWrite_in;
        MemtoReg_out <= MemtoReg_in;
        Pc_out <= Pc_in;
        Jump_out <= Jump_in;
    end
end
endmodule 