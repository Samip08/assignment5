`include "RISCV_Def.v"

module ImmGen(
    input [31:0] instr,
    output reg [31:0] imm
);

    always @(*) begin
        case(instr[6:0])
            `OP_I_TYPE, `OP_LOAD, `OP_JALR: 
                imm = {{20{instr[31]}}, instr[31:20]};
            `OP_STORE: 
                imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            `OP_BRANCH: 
                imm = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
            `OP_JAL: 
                imm = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};
            default: 
                imm = 32'b0;
        endcase 
    end

endmodule