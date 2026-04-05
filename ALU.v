module ALU(
    input [31:0] ALUIn1,
    input [31:0] ALUIn2,
    input [3:0] ALUCtrl,
    output reg [31:0] ALUOut,
    output reg Zero
);

    wire [31:0] A = (^ALUIn1 === 1'bx) ? 32'b0 : ALUIn1;
    wire [31:0] B = (^ALUIn2 === 1'bx) ? 32'b0 : ALUIn2;

    always @(*) begin
        case (ALUCtrl)
            4'b0000: ALUOut = A + B;
            4'b0001: ALUOut = $signed(A) - $signed(B);
            4'b0010: ALUOut = A & B;
            4'b0011: ALUOut = A | B;
            4'b0100: ALUOut = A ^ B;
            4'b0101: ALUOut = ($signed(A) < $signed(B)) ? 32'b1 : 32'b0;
            4'b0110: ALUOut = A << B[4:0];
            4'b0111: ALUOut = A >> B[4:0];
            4'b1000: ALUOut = 32'b0; 
            4'b1001: ALUOut = $signed(A) >>> B[4:0];
            default: ALUOut = 32'b0;
        endcase
        Zero = (ALUOut == 32'b0);
    end

endmodule