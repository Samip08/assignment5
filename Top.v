`include "RISCV_Def.v"
module Top (
    input clk,
    input rst
);

    wire [31:0] IF_pc, IF_instr;
    wire [31:0] ID_pc, ID_instr, ID_rs1_data, ID_rs2_data, ID_imm;
    wire [3:0] ID_ALUCtrl;
    wire ID_ALUSrc, ID_RegWrite, ID_MemRead, ID_MemWrite, ID_MemtoReg, ID_Branch;

    wire [31:0] EX_pc, EX_rs1_data, EX_rs2_data, EX_imm, EX_alu_result;
    wire [4:0]  EX_rs1_addr, EX_rs2_addr, EX_rd_addr;
    wire [3:0]  EX_ALUCtrl;
    wire EX_ALUSrc, EX_RegWrite, EX_MemRead, EX_MemWrite, EX_MemtoReg, EX_Branch;

    wire [31:0] MEM_alu_result, MEM_rs2_data, MEM_read_data;
    wire [4:0]  MEM_rd_addr;
    wire MEM_RegWrite, MEM_MemRead, MEM_MemWrite, MEM_MemtoReg;

    wire [31:0] WB_read_data, WB_alu_result, WB_final_data;
    wire [4:0]  WB_rd_addr;
    wire WB_RegWrite, WB_MemtoReg;

    wire alu_zero;
    wire [31:0] next_pc_logic;
    wire [1:0] ID_ALUOp;
    wire [1:0] ForwardA_wire, ForwardB_wire;
    wire ID_Jump;
    wire EX_Jump, MEM_Jump, WB_Jump;
    wire [31:0] MEM_pc, WB_pc;

wire [31:0] ALU_A_in = (ForwardA_wire == 2'b10) ? MEM_alu_result :
                       (ForwardA_wire == 2'b01) ? WB_final_data  :
                       EX_rs1_data;

wire [31:0] forward_rs2_val = (ForwardB_wire == 2'b10) ? MEM_alu_result :
                              (ForwardB_wire == 2'b01) ? WB_final_data  :
                              EX_rs2_data;

wire [31:0]  ALU_B_in = (EX_ALUSrc) ? EX_imm : forward_rs2_val;

wire [2:0] EX_Funct3;
wire flush = (rst) ? 1'b0 : (EX_Branch === 1'b1 && Taken_branch === 1'b1);
    assign ID_ALUCtrl = (ID_Branch) ? `ALU_SUB :  
                    (ID_ALUOp == 2'b00) ? `ALU_ADD :
                    (ID_ALUOp == 2'b10) ? (
                        (ID_instr[14:12] == 3'b000) ? (ID_instr[30] ? `ALU_SUB : `ALU_ADD) : 
                        (ID_instr[14:12] == 3'b111) ? `ALU_AND :
                        (ID_instr[14:12] == 3'b110) ? `ALU_OR  :
                        (ID_instr[14:12] == 3'b100) ? `ALU_XOR :
                        (ID_instr[14:12] == 3'b001) ? `ALU_SLL :
                        (ID_instr[14:12] == 3'b101) ? (ID_instr[30] ? `ALU_SRA : `ALU_SRL) :
                        (ID_instr[14:12] == 3'b010) ? `ALU_SLT : `ALU_ADD 
                    ) : 
                    (ID_ALUOp == 2'b11) ? (
                        (ID_instr[14:12] == 3'b000) ? `ALU_ADDI :
                        (ID_instr[14:12] == 3'b111) ? `ALU_ANDI :
                        (ID_instr[14:12] == 3'b110) ? `ALU_ORI  :
                        (ID_instr[14:12] == 3'b100) ? `ALU_XORI :
                        (ID_instr[14:12] == 3'b001) ? `ALU_SLLI :
                        (ID_instr[14:12] == 3'b101) ? (ID_instr[30] ? `ALU_SRAI : `ALU_SRLI) :
                        (ID_instr[14:12] == 3'b010) ? `ALU_SLTI : `ALU_ADDI
                    ) : `ALU_ADD;

    assign Taken_branch = (EX_Branch) ? (
        (EX_Funct3 == 3'b000) ? (alu_zero) :           // BEQ
        (EX_Funct3 == 3'b001) ? (!alu_zero) :          // BNE
        (EX_Funct3 == 3'b100) ? (EX_alu_result[31]) :  // BLT (Negative result)
        (EX_Funct3 == 3'b101) ? (!EX_alu_result[31]) : // BGE
        1'b0 ) : 1'b0;

wire pipeline_flush = Taken_branch || ID_Jump || rst;    
assign next_pc_logic = (Taken_branch) ? (EX_pc + EX_imm) : 
                       (ID_Jump)      ? (ID_pc + ID_imm) : 
                                        (IF_pc + 4);
wire lw_stall = (EX_MemRead === 1'b1) && ((EX_rd_addr == ID_instr[19:15]) || (EX_rd_addr == ID_instr[24:20]));
wire ID_EX_flush = flush || lw_stall;
    PC pc_inst ( .clk(clk), .rst(rst), .next_pc(next_pc_logic), .pc(IF_pc), .stall( lw_stall ) );
    IMEM imem_inst ( .addr(IF_pc), .instr(IF_instr) );

    IF_ID_Reg if_id_reg ( 
        .clk(clk), .rst(rst), .flush( pipeline_flush ), .stall( lw_stall ),
        .PC_in(IF_pc), .Instr_in(IF_instr),
        .PC_out(ID_pc), .Instr_out(ID_instr) 
    );

    RegFile reg_file_inst (
        .clk(clk), .rst(rst), .RegWrite(WB_RegWrite),
        .rs1_addr(ID_instr[19:15]), .rs2_addr(ID_instr[24:20]), .rd_addr(WB_rd_addr),
        .write_data(WB_final_data),
        .rs1_data(ID_rs1_data), .rs2_data(ID_rs2_data)
    );

    ImmGen imm_gen_inst ( .instr(ID_instr), .imm(ID_imm) );

    Control_unit control_unit_inst (
        .opcode(ID_instr[6:0]), 
        .RegWrite(ID_RegWrite), .ALUSrc(ID_ALUSrc), .MemRead(ID_MemRead), .MemWrite(ID_MemWrite), .MemtoReg(ID_MemtoReg), .Branch(ID_Branch),
        .ALUOp( ID_ALUOp), .Jump(ID_Jump)
    );

    ID_EX_Reg id_ex_reg (
        .clk(clk), .rst(rst), .flush( pipeline_flush || lw_stall ), .stall( 1'b0 ),
        .Rs1_addr_in(ID_instr[19:15]), .Rs2_addr_in(ID_instr[24:20]),
        .PC_in(ID_pc), .Rs1_data_in(ID_rs1_data), .Rs2_data_in(ID_rs2_data), .Imm_in(ID_imm), .Rd_addr_in(ID_instr[11:7]),
        .AluCtrl_in(ID_ALUCtrl), .Alusrc_in(ID_ALUSrc), .RegWrite_in(ID_RegWrite), .MemRead_in(ID_MemRead), .MemWrite_in(ID_MemWrite), .MemtoReg_in(ID_MemtoReg), .Branch_in(ID_Branch),
        .Rs1_addr_out(EX_rs1_addr), .Rs2_addr_out(EX_rs2_addr),.Jump_in(ID_Jump),
        .PC_out(EX_pc), .Rs1_data_out(EX_rs1_data), .Rs2_data_out(EX_rs2_data), .Imm_out(EX_imm),   .Rd_addr_out(EX_rd_addr),
        .AluCtrl_out(EX_ALUCtrl), .Alusrc_out(EX_ALUSrc), .RegWrite_out(EX_RegWrite), .MemRead_out(EX_MemRead), .MemWrite_out(EX_MemWrite), .MemtoReg_out(EX_MemtoReg), .Branch_out(EX_Branch),
        .Funct3_in(ID_instr[14:12]), .Funct3_out(EX_Funct3), .Jump_out(EX_Jump)
    );


    ALU alu_inst ( 
        .ALUIn1(ALU_A_in), .ALUIn2(ALU_B_in), 
        .ALUCtrl(EX_ALUCtrl), .ALUOut(EX_alu_result), .Zero(alu_zero)
    );

    EX_MEM_Reg ex_mem_reg (
        .clk(clk), .rst(rst), .flush( 1'b0 ), .stall( 1'b0 ),
        .Alu_result_in(EX_alu_result), .Rs2_data_in(forward_rs2_val), .Rd_addr_in(EX_rd_addr), .Pc_in(EX_pc),
        .RegWrite_in(EX_RegWrite), .MemRead_in(EX_MemRead), .MemWrite_in(EX_MemWrite), .MemtoReg_in(EX_MemtoReg),
        .Jump_in(EX_Jump),
        .Alu_result_out(MEM_alu_result), .Rs2_data_out(MEM_rs2_data), .Rd_addr_out(MEM_rd_addr), .Pc_out(MEM_pc),
        .RegWrite_out(MEM_RegWrite), .MemRead_out(MEM_MemRead), .MemWrite_out(MEM_MemWrite), .MemtoReg_out(MEM_MemtoReg),
        .Jump_out(MEM_Jump)
    );

    DataMem dmem_inst (
        .clk(clk), .MemWrite(MEM_MemWrite), .MemRead(MEM_MemRead),  
        .Address(MEM_alu_result), .WriteData(MEM_rs2_data),
        .ReadData(MEM_read_data)
    );

    MEM_WB_Reg mem_wb_reg (
        .clk(clk), .rst(rst), .flush( 1'b0 ), .stall( 1'b0 ),
        .Rd_data_in(MEM_read_data), .Alu_result_in(MEM_alu_result), .Rd_addr_in(MEM_rd_addr),
        .RegWrite_in(MEM_RegWrite), .MemtoReg_in(MEM_MemtoReg), .Pc_in(MEM_pc),
        .Jump_in(MEM_Jump),
        .Rd_data_out(WB_read_data), .Alu_result_out(WB_alu_result), .Rd_addr_out(WB_rd_addr),
        .RegWrite_out(WB_RegWrite), .MemtoReg_out(WB_MemtoReg), .Pc_out(WB_pc),
        .Jump_out(WB_Jump)
    );

    ForwardingUnit forwarding_unit_inst (
        .EX_rs1(EX_rs1_addr), .EX_rs2(EX_rs2_addr),
        .MEM_rd(MEM_rd_addr), .MEM_RegWrite(MEM_RegWrite),
        .WB_rd(WB_rd_addr), .WB_RegWrite(WB_RegWrite),
        .ForwardA(ForwardA_wire), .ForwardB(ForwardB_wire)
    );


    assign WB_final_data = (WB_Jump)      ? (WB_pc + 4) : 
                       (WB_MemtoReg)  ? WB_read_data : 
                                        WB_alu_result;
endmodule