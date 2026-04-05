module PC(
    input wire clk,
    input wire rst,
    input stall,
    input wire [31:0] next_pc,
    output reg [31:0] pc
);

always@(posedge clk or posedge rst) begin
    if(rst==1) begin
        pc <= 32'h00000000;
    end
    else if(stall==0) begin
        pc <= next_pc;
    end
end 
endmodule 