module RegFile(
    input clk, rst, RegWrite,
    input [4:0] rs1_addr,
    input [4:0] rs2_addr,
    input [4:0] rd_addr,
    input [31:0] write_data,
    output [31:0] rs1_data,
    output [31:0] rs2_data
);

    reg [31:0] registers [0:31];
    integer i;

    assign rs1_data = (rs1_addr == 5'b0 || (^rs1_addr === 1'bx)) ? 32'b0 : 
                      (RegWrite && (rd_addr == rs1_addr)) ? write_data : registers[rs1_addr];
    
    assign rs2_data = (rs2_addr == 5'b0 || (^rs2_addr === 1'bx)) ? 32'b0 : 
                      (RegWrite && (rd_addr == rs2_addr)) ? write_data : registers[rs2_addr];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'b0;
            end
        end else if (RegWrite && (rd_addr != 5'b0) && (^rd_addr !== 1'bx)) begin
            registers[rd_addr] <= write_data;
        end
    end

endmodule