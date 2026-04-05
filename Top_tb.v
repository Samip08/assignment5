`timescale 1ns / 1ps

module tb_Top;
    reg clk;
    reg rst;

    // Instantiate Top Module
    Top uut (
        .clk(clk),
        .rst(rst)
    );

    // Clock generation (100MHz)
    always #5 clk = ~clk;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_Top);

        // Reset Sequence
        clk = 0;
        rst = 1;
        #15 rst = 0;

        // Run for enough cycles to clear the pipeline
        #300;
        
        $display("\n--- FINAL REGISTER VALUES ---");
        $display("x1: %d | x2: %d | x3: %d", uut.reg_file_inst.registers[1], uut.reg_file_inst.registers[2], uut.reg_file_inst.registers[3]);
        $display("x4: %d | x5: %d | x7: %d", uut.reg_file_inst.registers[4], uut.reg_file_inst.registers[5], uut.reg_file_inst.registers[7]);
        $display("x6 (Should be 0): %d", uut.reg_file_inst.registers[6]);
        
        $finish;
    end

    // --- PIPELINE DEBUG MONITOR ---
    // Prints the state of every stage at every rising edge
    always @(posedge clk) begin
        if (!rst) begin
            $display("----------------------------------------------------------------------------");
            $display("Time: %0t | Cycle", $time);
            $display("[FETCH]  PC: %h | Instr: %h", uut.IF_pc, uut.IF_instr);
            $display("[DECODE] PC: %h | rs1: %d | rs2: %d | Imm: %d", uut.ID_pc, uut.ID_instr[19:15], uut.ID_instr[24:20], uut.ID_imm);
            $display("[EXEC]   PC: %h | ALU Out: %h | ForwardA: %b | ForwardB: %b", uut.EX_pc, uut.EX_alu_result, uut.ForwardA_wire, uut.ForwardB_wire);
            $display("[MEM]    PC: %h | MemAddr: %h | MemData: %h", uut.MEM_pc, uut.MEM_alu_result, uut.MEM_read_data);
            $display("[WB]     PC: %h | WriteData: %h | RegWrite: %b", uut.WB_pc, uut.WB_final_data, uut.WB_RegWrite);
            
            if (uut.lw_stall)      $display(">>> STALL DETECTED: Freezing Fetch/Decode");
            if (uut.pipeline_flush) $display(">>> FLUSH DETECTED: Clearing IF/ID");
        end
    end
endmodule