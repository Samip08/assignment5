module ID_EX_Reg(
    input clk, rst, flush, stall,
    input [31:0] PC_in, Rs1_data_in, Rs2_data_in, Imm_in,
    input [4:0] Rs1_addr_in, Rs2_addr_in, Rd_addr_in, 
    input [3:0] AluCtrl_in,
    input Alusrc_in, RegWrite_in, MemRead_in, MemWrite_in, MemtoReg_in, Branch_in,
    input [2:0] Funct3_in,
    input Jump_in,

    output reg [2:0] Funct3_out,
    output reg [31:0] PC_out, Rs1_data_out, Rs2_data_out, Imm_out,
    output reg [4:0] Rs1_addr_out, Rs2_addr_out, Rd_addr_out, 
    output reg [3:0] AluCtrl_out,
    output reg Alusrc_out, RegWrite_out, MemRead_out, MemWrite_out, MemtoReg_out, Branch_out,
    output reg Jump_out
);

    always @(posedge clk) begin
        if (rst || flush) begin
            PC_out <= 0;
            Rs1_data_out <= 0;
            Rs2_data_out <= 0;
            Imm_out <= 0;
            Rs1_addr_out <= 0;
            Rs2_addr_out <= 0;
            Rd_addr_out <= 0;
            AluCtrl_out <= 0;
            Alusrc_out <= 0;
            RegWrite_out <= 0;
            MemRead_out <= 0;
            MemWrite_out <= 0;
            MemtoReg_out <= 0;
            Branch_out <= 0;
            Funct3_out <= 0;
            Jump_out <= 0;
        end else if (!stall) begin
            PC_out <= PC_in;
            Rs1_data_out <= Rs1_data_in;
            Rs2_data_out <= Rs2_data_in;
            Imm_out <= Imm_in;
            Rs1_addr_out <= Rs1_addr_in;
            Rs2_addr_out <= Rs2_addr_in;
            Rd_addr_out <= Rd_addr_in;
            AluCtrl_out <= AluCtrl_in;
            Alusrc_out <= Alusrc_in;
            RegWrite_out <= RegWrite_in;
            MemRead_out <= MemRead_in;
            MemWrite_out <= MemWrite_in;
            MemtoReg_out <= MemtoReg_in;
            Branch_out <= Branch_in; 
            Funct3_out <= Funct3_in;
            Jump_out <= Jump_in;
        end
    end

endmodule