`define OP_R_TYPE    7'b0110011 //add,sub,and ,or,slt
`define OP_I_TYPE    7'b0010011 //addi, andi, slti, ori
`define OP_LOAD      7'b0000011 //lw
`define OP_STORE     7'b0100011 //sw
`define OP_BRANCH    7'b1100011 //beq, bne, blt, bge
`define OP_JAL       7'b1101111 //jal
`define OP_JALR      7'b1100111 //jalr

//Arithmetic/Logical 
`define FUNCT3_ADD     3'b000
`define FUNCT3_SUB     3'b000
`define FUNCT3_SLL     3'b001
`define FUNCT3_SLT     3'b010
`define FUNCT3_SLTU    3'b011
`define FUNCT3_XOR     3'b100
`define FUNCT3_SRL     3'b101
`define FUNCT3_SRA     3'b101
`define FUNCT3_AND     3'b111
`define FUNCT3_OR      3'b110

`define FUNCT7_ADD     7'b0000000
`define FUNCT7_SUB     7'b0100000
`define FUNCT7_SRA     7'b0100000
`define FUNCT7_SRL     7'b0000000

//Branch
`define FUNCT3_BEQ     3'b000
`define FUNCT3_BNE     3'b001
`define FUNCT3_BLT     3'b100
`define FUNCT3_BGE     3'b101

//Load/Store
`define FUNCT3_LW      3'b010
`define FUNCT3_SW      3'b010

//ALU Control 
`define ALU_ADD  4'b0000
`define ALU_SUB  4'b0001
`define ALU_AND  4'b0010
`define ALU_OR   4'b0011
`define ALU_XOR  4'b0100
`define ALU_SLT  4'b0101
`define ALU_SLL  4'b0110
`define ALU_SRL  4'b0111
`define ALU_ADDI 4'b0000
`define ALU_ANDI 4'b0010
`define ALU_ORI  4'b0011
`define ALU_XORI 4'b0100
`define ALU_SLLI 4'b0110
`define ALU_SRLI 4'b0111
`define ALU_SRA  4'b1001
`define ALU_SRAI 4'b1001
`define ALU_SLTI 4'b0101
`define ALU_LUI  4'b1000
