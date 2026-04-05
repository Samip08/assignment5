module IF_ID_Reg(
   input clk, rst, flush, stall,
   input [31:0] PC_in, Instr_in,
   output reg [31:0] PC_out, Instr_out
);

always@(posedge clk) begin
   if(rst || flush) begin
      PC_out <= 0;
      Instr_out <= 32'h00000013;
   end else if (!stall)begin
      PC_out <= PC_in;
      Instr_out <= Instr_in;
   end
end
endmodule