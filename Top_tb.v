`timescale 1ns/1ps

module Top_tb;
    reg clk, rst;
    Top uut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_final.vcd"); 
        $dumpvars(0, Top_tb);
        clk = 0; rst = 1;
        #25 rst = 0;
        
        // TIMEOUT PROTECTION: If it doesn't finish in 500ns, something is stuck.
        #500000; 
        $display("\n[ERROR] Simulation Timed Out. Branch might be jumping to the wrong place.");
        $finish;
    end

    initial begin
        // Wait until PC is past the loop entirely.
        // 0x10 is speculatively fetched on EVERY iteration (then flushed).
        // 0x18 is only reachable once the BLT is finally NOT taken (loop exit).
        wait(uut.IF_pc == 32'h00000018); 

        repeat(5) @(posedge clk);

        $display("\n--- FINAL REGISTER AUDIT ---");
        $display("Reg[x1] (Counter)     | Actual: %h", uut.reg_file_inst.registers[1]);
        $display("Reg[x2] (Accumulator) | Actual: %h", uut.reg_file_inst.registers[2]);
        
        if (uut.reg_file_inst.registers[1] == 32'h0000000f)
            $display("\n[SUCCESS] Loop finished. Counter x1 reached 15.");
        else
            $display("\n[FAILURE] Result mismatch.");
            
        $finish;
    end

    always @(posedge clk) begin
        if (!rst) begin
            $display("----------------------------------------------------------------------------");
            $display("Time: %0t | PC: %h | Instr: %h", $time, uut.IF_pc, uut.ID_instr);
            $display("DEBUG EX: ALU_Res: %h | Imm: %h | Funct3: %b", 
                     uut.EX_alu_result, uut.EX_imm, uut.EX_Funct3);
            $display("FORWARD: A: %b | B: %b | ALU_A: %h | ALU_B: %h", 
                     uut.ForwardA_wire, uut.ForwardB_wire, uut.ALU_A_in, uut.ALU_B_in);
            $display("HAZARDS: Flush: %b | Taken: %b | Stall: %b", 
                     uut.flush, uut.Taken_branch, uut.lw_stall);
            $display("REGS:    x1: %h | x2: %h", 
                     uut.reg_file_inst.registers[1], uut.reg_file_inst.registers[2]);
        end
    end
endmodule