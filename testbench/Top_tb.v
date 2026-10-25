`timescale 1ns / 1ps
// ============================================================================
// Top_tb.v  -  one program (instructions.hex), one testbench.
//
// Prints, for EVERY instruction, the time at which it ENDS (leaves write-back),
// flags the bubble cycles that delayed it, then prints cycles / IPC / CPI,
// stall + flush counts, and checks every register and memory word against a
// golden model that was baked into this file.
//
// Run from the folder that contains instructions.hex:
//     iverilog -g2005 -I rtl -o sim rtl/*.v Top_tb.v   (drop RISCV_Def.v from the list if it complains)
//     vvp sim
//
// Clock: 10 ns period = 100 MHz. Change HALF to try other values (sim is zero-delay,
// so this only rescales the printed times, it does NOT find your real Fmax).
// ============================================================================
module tb_Top;
    reg clk;
    reg rst;

    Top uut (.clk(clk), .rst(rst));

    localparam HALF   = 5;                 // half period in ns
    localparam N      = 593;             // instructions the program executes (golden model)
    localparam HALTPC = 16'h035c;        // the final "beq x0,x0,0"
    localparam PRED_CYCLES = 841;   // = 4 + N + stalls + 2*taken
    localparam PRED_STALLS = 34;   // load-use stalls per Top.v's rule
    localparam IDEAL_STALLS = 33; // stalls a correct dependency check would need
    localparam PRED_TAKEN  = 105;    // taken branches (2 bubbles each)

    always #HALF clk = ~clk;

    reg [15:0] trace [0:N];                // golden dynamic PC sequence (+ final next-PC = halt)
    reg        v_id, v_ex, v_mem, v_wb;    // shadow "is this stage a real instruction"
    integer    retired, cycle, last_ret, first_ret;
    integer    stalls, taken, trace_bad, bad, maxc;
    reg [15:0] pc;
    reg [31:0] w;
    real       ipc, ipc_ss, cpi, ns_total, mips;

    function [31:0] mn;
        input [31:0] x;
        begin
            case (x[6:0])
                7'h13:   mn = "ADDI";
                7'h33:   mn = "ADD ";
                7'h03:   mn = "LW  ";
                7'h23:   mn = "SW  ";
                7'h63:   mn = "BEQ ";
                default: mn = "??? ";
            endcase
        end
    endfunction

    task chk_reg;
        input integer idx;
        input [31:0] expv;
        begin
            if (uut.reg_file_inst.registers[idx] !== expv) begin
                bad = bad + 1;
                $display("  FAIL x%0d = %h  expected %h", idx, uut.reg_file_inst.registers[idx], expv);
            end
        end
    endtask

    task chk_mem;
        input integer byteaddr;
        input [31:0] expv;
        begin
            if (uut.dmem_inst.memory[byteaddr >> 2] !== expv) begin
                bad = bad + 1;
                $display("  FAIL mem[%0d] = %h  expected %h", byteaddr, uut.dmem_inst.memory[byteaddr >> 2], expv);
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_Top);

        trace[0] = 16'h0000;
        trace[1] = 16'h0004;
        trace[2] = 16'h0008;
        trace[3] = 16'h000c;
        trace[4] = 16'h0010;
        trace[5] = 16'h0014;
        trace[6] = 16'h0018;
        trace[7] = 16'h001c;
        trace[8] = 16'h0020;
        trace[9] = 16'h0024;
        trace[10] = 16'h0028;
        trace[11] = 16'h002c;
        trace[12] = 16'h0030;
        trace[13] = 16'h0034;
        trace[14] = 16'h0038;
        trace[15] = 16'h003c;
        trace[16] = 16'h0040;
        trace[17] = 16'h0044;
        trace[18] = 16'h0048;
        trace[19] = 16'h004c;
        trace[20] = 16'h0050;
        trace[21] = 16'h0054;
        trace[22] = 16'h0058;
        trace[23] = 16'h005c;
        trace[24] = 16'h0060;
        trace[25] = 16'h0064;
        trace[26] = 16'h0068;
        trace[27] = 16'h006c;
        trace[28] = 16'h0070;
        trace[29] = 16'h0074;
        trace[30] = 16'h0078;
        trace[31] = 16'h007c;
        trace[32] = 16'h0080;
        trace[33] = 16'h0084;
        trace[34] = 16'h0088;
        trace[35] = 16'h008c;
        trace[36] = 16'h0090;
        trace[37] = 16'h0094;
        trace[38] = 16'h0098;
        trace[39] = 16'h009c;
        trace[40] = 16'h00a0;
        trace[41] = 16'h00a4;
        trace[42] = 16'h00a8;
        trace[43] = 16'h00ac;
        trace[44] = 16'h00b0;
        trace[45] = 16'h00b4;
        trace[46] = 16'h00b8;
        trace[47] = 16'h00bc;
        trace[48] = 16'h00c0;
        trace[49] = 16'h00c4;
        trace[50] = 16'h00c8;
        trace[51] = 16'h00cc;
        trace[52] = 16'h00d0;
        trace[53] = 16'h00d4;
        trace[54] = 16'h00d8;
        trace[55] = 16'h00dc;
        trace[56] = 16'h00e0;
        trace[57] = 16'h00e4;
        trace[58] = 16'h00e8;
        trace[59] = 16'h00ec;
        trace[60] = 16'h00f0;
        trace[61] = 16'h00f4;
        trace[62] = 16'h00f8;
        trace[63] = 16'h00fc;
        trace[64] = 16'h0100;
        trace[65] = 16'h0104;
        trace[66] = 16'h0108;
        trace[67] = 16'h010c;
        trace[68] = 16'h0110;
        trace[69] = 16'h0114;
        trace[70] = 16'h0118;
        trace[71] = 16'h011c;
        trace[72] = 16'h0120;
        trace[73] = 16'h0124;
        trace[74] = 16'h0128;
        trace[75] = 16'h012c;
        trace[76] = 16'h0130;
        trace[77] = 16'h0134;
        trace[78] = 16'h0138;
        trace[79] = 16'h013c;
        trace[80] = 16'h0140;
        trace[81] = 16'h0144;
        trace[82] = 16'h0148;
        trace[83] = 16'h014c;
        trace[84] = 16'h0150;
        trace[85] = 16'h0154;
        trace[86] = 16'h0158;
        trace[87] = 16'h015c;
        trace[88] = 16'h0160;
        trace[89] = 16'h0164;
        trace[90] = 16'h0168;
        trace[91] = 16'h016c;
        trace[92] = 16'h0170;
        trace[93] = 16'h0174;
        trace[94] = 16'h0178;
        trace[95] = 16'h017c;
        trace[96] = 16'h0180;
        trace[97] = 16'h0184;
        trace[98] = 16'h0188;
        trace[99] = 16'h018c;
        trace[100] = 16'h0190;
        trace[101] = 16'h0194;
        trace[102] = 16'h0198;
        trace[103] = 16'h019c;
        trace[104] = 16'h01a0;
        trace[105] = 16'h01a4;
        trace[106] = 16'h01a8;
        trace[107] = 16'h01ac;
        trace[108] = 16'h01b0;
        trace[109] = 16'h01b4;
        trace[110] = 16'h01b8;
        trace[111] = 16'h01bc;
        trace[112] = 16'h01c0;
        trace[113] = 16'h01c4;
        trace[114] = 16'h01c8;
        trace[115] = 16'h01cc;
        trace[116] = 16'h01d0;
        trace[117] = 16'h01d4;
        trace[118] = 16'h01d8;
        trace[119] = 16'h01dc;
        trace[120] = 16'h01e0;
        trace[121] = 16'h01e4;
        trace[122] = 16'h01e8;
        trace[123] = 16'h01ec;
        trace[124] = 16'h01f0;
        trace[125] = 16'h01f4;
        trace[126] = 16'h01f8;
        trace[127] = 16'h01fc;
        trace[128] = 16'h0200;
        trace[129] = 16'h0204;
        trace[130] = 16'h0208;
        trace[131] = 16'h020c;
        trace[132] = 16'h0210;
        trace[133] = 16'h0214;
        trace[134] = 16'h0218;
        trace[135] = 16'h021c;
        trace[136] = 16'h0220;
        trace[137] = 16'h022c;
        trace[138] = 16'h0238;
        trace[139] = 16'h0244;
        trace[140] = 16'h0248;
        trace[141] = 16'h024c;
        trace[142] = 16'h0250;
        trace[143] = 16'h0254;
        trace[144] = 16'h0258;
        trace[145] = 16'h0264;
        trace[146] = 16'h0270;
        trace[147] = 16'h027c;
        trace[148] = 16'h0288;
        trace[149] = 16'h0294;
        trace[150] = 16'h0298;
        trace[151] = 16'h029c;
        trace[152] = 16'h02a0;
        trace[153] = 16'h02ac;
        trace[154] = 16'h02b0;
        trace[155] = 16'h02b4;
        trace[156] = 16'h02b8;
        trace[157] = 16'h02bc;
        trace[158] = 16'h02c0;
        trace[159] = 16'h02b4;
        trace[160] = 16'h02b8;
        trace[161] = 16'h02bc;
        trace[162] = 16'h02c0;
        trace[163] = 16'h02b4;
        trace[164] = 16'h02b8;
        trace[165] = 16'h02bc;
        trace[166] = 16'h02c0;
        trace[167] = 16'h02b4;
        trace[168] = 16'h02b8;
        trace[169] = 16'h02bc;
        trace[170] = 16'h02c0;
        trace[171] = 16'h02b4;
        trace[172] = 16'h02b8;
        trace[173] = 16'h02bc;
        trace[174] = 16'h02c0;
        trace[175] = 16'h02b4;
        trace[176] = 16'h02b8;
        trace[177] = 16'h02bc;
        trace[178] = 16'h02c0;
        trace[179] = 16'h02b4;
        trace[180] = 16'h02b8;
        trace[181] = 16'h02bc;
        trace[182] = 16'h02c0;
        trace[183] = 16'h02b4;
        trace[184] = 16'h02b8;
        trace[185] = 16'h02bc;
        trace[186] = 16'h02c0;
        trace[187] = 16'h02b4;
        trace[188] = 16'h02b8;
        trace[189] = 16'h02bc;
        trace[190] = 16'h02c0;
        trace[191] = 16'h02b4;
        trace[192] = 16'h02b8;
        trace[193] = 16'h02bc;
        trace[194] = 16'h02c0;
        trace[195] = 16'h02b4;
        trace[196] = 16'h02b8;
        trace[197] = 16'h02bc;
        trace[198] = 16'h02c0;
        trace[199] = 16'h02b4;
        trace[200] = 16'h02b8;
        trace[201] = 16'h02bc;
        trace[202] = 16'h02c0;
        trace[203] = 16'h02b4;
        trace[204] = 16'h02b8;
        trace[205] = 16'h02bc;
        trace[206] = 16'h02c0;
        trace[207] = 16'h02b4;
        trace[208] = 16'h02b8;
        trace[209] = 16'h02bc;
        trace[210] = 16'h02c0;
        trace[211] = 16'h02b4;
        trace[212] = 16'h02b8;
        trace[213] = 16'h02bc;
        trace[214] = 16'h02c0;
        trace[215] = 16'h02b4;
        trace[216] = 16'h02b8;
        trace[217] = 16'h02bc;
        trace[218] = 16'h02c0;
        trace[219] = 16'h02b4;
        trace[220] = 16'h02b8;
        trace[221] = 16'h02bc;
        trace[222] = 16'h02c0;
        trace[223] = 16'h02b4;
        trace[224] = 16'h02b8;
        trace[225] = 16'h02bc;
        trace[226] = 16'h02c0;
        trace[227] = 16'h02b4;
        trace[228] = 16'h02b8;
        trace[229] = 16'h02bc;
        trace[230] = 16'h02c0;
        trace[231] = 16'h02b4;
        trace[232] = 16'h02b8;
        trace[233] = 16'h02bc;
        trace[234] = 16'h02c0;
        trace[235] = 16'h02b4;
        trace[236] = 16'h02c4;
        trace[237] = 16'h02c8;
        trace[238] = 16'h02cc;
        trace[239] = 16'h02d0;
        trace[240] = 16'h02d4;
        trace[241] = 16'h02d8;
        trace[242] = 16'h02dc;
        trace[243] = 16'h02e0;
        trace[244] = 16'h02e4;
        trace[245] = 16'h02d0;
        trace[246] = 16'h02d4;
        trace[247] = 16'h02d8;
        trace[248] = 16'h02dc;
        trace[249] = 16'h02e0;
        trace[250] = 16'h02e4;
        trace[251] = 16'h02d0;
        trace[252] = 16'h02d4;
        trace[253] = 16'h02d8;
        trace[254] = 16'h02dc;
        trace[255] = 16'h02e0;
        trace[256] = 16'h02e4;
        trace[257] = 16'h02d0;
        trace[258] = 16'h02d4;
        trace[259] = 16'h02d8;
        trace[260] = 16'h02dc;
        trace[261] = 16'h02e0;
        trace[262] = 16'h02e4;
        trace[263] = 16'h02d0;
        trace[264] = 16'h02d4;
        trace[265] = 16'h02d8;
        trace[266] = 16'h02dc;
        trace[267] = 16'h02e0;
        trace[268] = 16'h02e4;
        trace[269] = 16'h02d0;
        trace[270] = 16'h02d4;
        trace[271] = 16'h02d8;
        trace[272] = 16'h02dc;
        trace[273] = 16'h02e0;
        trace[274] = 16'h02e4;
        trace[275] = 16'h02d0;
        trace[276] = 16'h02d4;
        trace[277] = 16'h02d8;
        trace[278] = 16'h02dc;
        trace[279] = 16'h02e0;
        trace[280] = 16'h02e4;
        trace[281] = 16'h02d0;
        trace[282] = 16'h02d4;
        trace[283] = 16'h02d8;
        trace[284] = 16'h02dc;
        trace[285] = 16'h02e0;
        trace[286] = 16'h02e4;
        trace[287] = 16'h02d0;
        trace[288] = 16'h02d4;
        trace[289] = 16'h02d8;
        trace[290] = 16'h02dc;
        trace[291] = 16'h02e0;
        trace[292] = 16'h02e4;
        trace[293] = 16'h02d0;
        trace[294] = 16'h02d4;
        trace[295] = 16'h02d8;
        trace[296] = 16'h02dc;
        trace[297] = 16'h02e0;
        trace[298] = 16'h02e4;
        trace[299] = 16'h02d0;
        trace[300] = 16'h02d4;
        trace[301] = 16'h02d8;
        trace[302] = 16'h02dc;
        trace[303] = 16'h02e0;
        trace[304] = 16'h02e4;
        trace[305] = 16'h02d0;
        trace[306] = 16'h02d4;
        trace[307] = 16'h02d8;
        trace[308] = 16'h02dc;
        trace[309] = 16'h02e0;
        trace[310] = 16'h02e4;
        trace[311] = 16'h02d0;
        trace[312] = 16'h02e8;
        trace[313] = 16'h02ec;
        trace[314] = 16'h02f0;
        trace[315] = 16'h02f4;
        trace[316] = 16'h02f8;
        trace[317] = 16'h02fc;
        trace[318] = 16'h0300;
        trace[319] = 16'h0304;
        trace[320] = 16'h0308;
        trace[321] = 16'h02f4;
        trace[322] = 16'h02f8;
        trace[323] = 16'h02fc;
        trace[324] = 16'h0300;
        trace[325] = 16'h0304;
        trace[326] = 16'h0308;
        trace[327] = 16'h02f4;
        trace[328] = 16'h02f8;
        trace[329] = 16'h02fc;
        trace[330] = 16'h0300;
        trace[331] = 16'h0304;
        trace[332] = 16'h0308;
        trace[333] = 16'h02f4;
        trace[334] = 16'h02f8;
        trace[335] = 16'h02fc;
        trace[336] = 16'h0300;
        trace[337] = 16'h0304;
        trace[338] = 16'h0308;
        trace[339] = 16'h02f4;
        trace[340] = 16'h02f8;
        trace[341] = 16'h02fc;
        trace[342] = 16'h0300;
        trace[343] = 16'h0304;
        trace[344] = 16'h0308;
        trace[345] = 16'h02f4;
        trace[346] = 16'h02f8;
        trace[347] = 16'h02fc;
        trace[348] = 16'h0300;
        trace[349] = 16'h0304;
        trace[350] = 16'h0308;
        trace[351] = 16'h02f4;
        trace[352] = 16'h02f8;
        trace[353] = 16'h02fc;
        trace[354] = 16'h0300;
        trace[355] = 16'h0304;
        trace[356] = 16'h0308;
        trace[357] = 16'h02f4;
        trace[358] = 16'h02f8;
        trace[359] = 16'h02fc;
        trace[360] = 16'h0300;
        trace[361] = 16'h0304;
        trace[362] = 16'h0308;
        trace[363] = 16'h02f4;
        trace[364] = 16'h02f8;
        trace[365] = 16'h02fc;
        trace[366] = 16'h0300;
        trace[367] = 16'h0304;
        trace[368] = 16'h0308;
        trace[369] = 16'h02f4;
        trace[370] = 16'h02f8;
        trace[371] = 16'h02fc;
        trace[372] = 16'h0300;
        trace[373] = 16'h0304;
        trace[374] = 16'h0308;
        trace[375] = 16'h02f4;
        trace[376] = 16'h02f8;
        trace[377] = 16'h02fc;
        trace[378] = 16'h0300;
        trace[379] = 16'h0304;
        trace[380] = 16'h0308;
        trace[381] = 16'h02f4;
        trace[382] = 16'h02f8;
        trace[383] = 16'h02fc;
        trace[384] = 16'h0300;
        trace[385] = 16'h0304;
        trace[386] = 16'h0308;
        trace[387] = 16'h02f4;
        trace[388] = 16'h030c;
        trace[389] = 16'h0310;
        trace[390] = 16'h0314;
        trace[391] = 16'h0318;
        trace[392] = 16'h031c;
        trace[393] = 16'h0320;
        trace[394] = 16'h0324;
        trace[395] = 16'h0328;
        trace[396] = 16'h032c;
        trace[397] = 16'h0318;
        trace[398] = 16'h031c;
        trace[399] = 16'h0320;
        trace[400] = 16'h0324;
        trace[401] = 16'h0328;
        trace[402] = 16'h032c;
        trace[403] = 16'h0318;
        trace[404] = 16'h031c;
        trace[405] = 16'h0320;
        trace[406] = 16'h0324;
        trace[407] = 16'h0328;
        trace[408] = 16'h032c;
        trace[409] = 16'h0318;
        trace[410] = 16'h031c;
        trace[411] = 16'h0320;
        trace[412] = 16'h0324;
        trace[413] = 16'h0328;
        trace[414] = 16'h032c;
        trace[415] = 16'h0318;
        trace[416] = 16'h031c;
        trace[417] = 16'h0320;
        trace[418] = 16'h0324;
        trace[419] = 16'h0328;
        trace[420] = 16'h032c;
        trace[421] = 16'h0318;
        trace[422] = 16'h031c;
        trace[423] = 16'h0320;
        trace[424] = 16'h0324;
        trace[425] = 16'h0328;
        trace[426] = 16'h032c;
        trace[427] = 16'h0318;
        trace[428] = 16'h031c;
        trace[429] = 16'h0320;
        trace[430] = 16'h0324;
        trace[431] = 16'h0328;
        trace[432] = 16'h032c;
        trace[433] = 16'h0318;
        trace[434] = 16'h031c;
        trace[435] = 16'h0320;
        trace[436] = 16'h0324;
        trace[437] = 16'h0328;
        trace[438] = 16'h032c;
        trace[439] = 16'h0318;
        trace[440] = 16'h031c;
        trace[441] = 16'h0320;
        trace[442] = 16'h0324;
        trace[443] = 16'h0328;
        trace[444] = 16'h032c;
        trace[445] = 16'h0318;
        trace[446] = 16'h031c;
        trace[447] = 16'h0320;
        trace[448] = 16'h0324;
        trace[449] = 16'h0328;
        trace[450] = 16'h032c;
        trace[451] = 16'h0318;
        trace[452] = 16'h031c;
        trace[453] = 16'h0320;
        trace[454] = 16'h0324;
        trace[455] = 16'h0328;
        trace[456] = 16'h032c;
        trace[457] = 16'h0318;
        trace[458] = 16'h031c;
        trace[459] = 16'h0320;
        trace[460] = 16'h0324;
        trace[461] = 16'h0328;
        trace[462] = 16'h032c;
        trace[463] = 16'h0318;
        trace[464] = 16'h0330;
        trace[465] = 16'h0334;
        trace[466] = 16'h0338;
        trace[467] = 16'h033c;
        trace[468] = 16'h0340;
        trace[469] = 16'h0344;
        trace[470] = 16'h0348;
        trace[471] = 16'h034c;
        trace[472] = 16'h0340;
        trace[473] = 16'h0344;
        trace[474] = 16'h0348;
        trace[475] = 16'h034c;
        trace[476] = 16'h0340;
        trace[477] = 16'h0344;
        trace[478] = 16'h0348;
        trace[479] = 16'h034c;
        trace[480] = 16'h0340;
        trace[481] = 16'h0344;
        trace[482] = 16'h0348;
        trace[483] = 16'h034c;
        trace[484] = 16'h0340;
        trace[485] = 16'h0344;
        trace[486] = 16'h0348;
        trace[487] = 16'h034c;
        trace[488] = 16'h0340;
        trace[489] = 16'h0350;
        trace[490] = 16'h0354;
        trace[491] = 16'h0338;
        trace[492] = 16'h033c;
        trace[493] = 16'h0340;
        trace[494] = 16'h0344;
        trace[495] = 16'h0348;
        trace[496] = 16'h034c;
        trace[497] = 16'h0340;
        trace[498] = 16'h0344;
        trace[499] = 16'h0348;
        trace[500] = 16'h034c;
        trace[501] = 16'h0340;
        trace[502] = 16'h0344;
        trace[503] = 16'h0348;
        trace[504] = 16'h034c;
        trace[505] = 16'h0340;
        trace[506] = 16'h0344;
        trace[507] = 16'h0348;
        trace[508] = 16'h034c;
        trace[509] = 16'h0340;
        trace[510] = 16'h0344;
        trace[511] = 16'h0348;
        trace[512] = 16'h034c;
        trace[513] = 16'h0340;
        trace[514] = 16'h0350;
        trace[515] = 16'h0354;
        trace[516] = 16'h0338;
        trace[517] = 16'h033c;
        trace[518] = 16'h0340;
        trace[519] = 16'h0344;
        trace[520] = 16'h0348;
        trace[521] = 16'h034c;
        trace[522] = 16'h0340;
        trace[523] = 16'h0344;
        trace[524] = 16'h0348;
        trace[525] = 16'h034c;
        trace[526] = 16'h0340;
        trace[527] = 16'h0344;
        trace[528] = 16'h0348;
        trace[529] = 16'h034c;
        trace[530] = 16'h0340;
        trace[531] = 16'h0344;
        trace[532] = 16'h0348;
        trace[533] = 16'h034c;
        trace[534] = 16'h0340;
        trace[535] = 16'h0344;
        trace[536] = 16'h0348;
        trace[537] = 16'h034c;
        trace[538] = 16'h0340;
        trace[539] = 16'h0350;
        trace[540] = 16'h0354;
        trace[541] = 16'h0338;
        trace[542] = 16'h033c;
        trace[543] = 16'h0340;
        trace[544] = 16'h0344;
        trace[545] = 16'h0348;
        trace[546] = 16'h034c;
        trace[547] = 16'h0340;
        trace[548] = 16'h0344;
        trace[549] = 16'h0348;
        trace[550] = 16'h034c;
        trace[551] = 16'h0340;
        trace[552] = 16'h0344;
        trace[553] = 16'h0348;
        trace[554] = 16'h034c;
        trace[555] = 16'h0340;
        trace[556] = 16'h0344;
        trace[557] = 16'h0348;
        trace[558] = 16'h034c;
        trace[559] = 16'h0340;
        trace[560] = 16'h0344;
        trace[561] = 16'h0348;
        trace[562] = 16'h034c;
        trace[563] = 16'h0340;
        trace[564] = 16'h0350;
        trace[565] = 16'h0354;
        trace[566] = 16'h0338;
        trace[567] = 16'h033c;
        trace[568] = 16'h0340;
        trace[569] = 16'h0344;
        trace[570] = 16'h0348;
        trace[571] = 16'h034c;
        trace[572] = 16'h0340;
        trace[573] = 16'h0344;
        trace[574] = 16'h0348;
        trace[575] = 16'h034c;
        trace[576] = 16'h0340;
        trace[577] = 16'h0344;
        trace[578] = 16'h0348;
        trace[579] = 16'h034c;
        trace[580] = 16'h0340;
        trace[581] = 16'h0344;
        trace[582] = 16'h0348;
        trace[583] = 16'h034c;
        trace[584] = 16'h0340;
        trace[585] = 16'h0344;
        trace[586] = 16'h0348;
        trace[587] = 16'h034c;
        trace[588] = 16'h0340;
        trace[589] = 16'h0350;
        trace[590] = 16'h0354;
        trace[591] = 16'h0338;
        trace[592] = 16'h0358;

        trace[N] = HALTPC;
        clk = 0; rst = 1;
        retired = 0; cycle = 0; stalls = 0; taken = 0; trace_bad = 0; bad = 0;
        last_ret = 0; first_ret = 0;
        v_id = 0; v_ex = 0; v_mem = 0; v_wb = 0;
        maxc = 30 * N + 200;

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;                           // released on a falling edge: no race

        $display("");
        $display(" #    | pc     | instr          | ends at   | cycle | gap");
        $display("------+--------+----------------+-----------+-------+-----");

        while (retired < N && cycle < maxc) begin
            @(negedge clk);                // mid-cycle: every signal has settled
            cycle = cycle + 1;

            // ---- (1) the instruction sitting in write-back this cycle ends now ----
            if (v_wb) begin
                pc = trace[retired];            // own PC from the golden sequence
                w  = uut.imem_inst.mem[pc >> 2];
                if (retired == 0) first_ret = cycle;
                case (pc)
                    16'h000c: $display("\n===== A: forwarding grind (EX->EX, MEM->EX, WB->EX, x0, regfile bypass) =====");
                    16'h00dc: $display("\n===== B: memory, load-use stalls, store->load, pointer chase =====");
                    16'h01e4: $display("\n===== C: branches (not-taken, taken+poison, bogus branch, stale operand, back-to-back, after load) =====");
                    16'h02ac: $display("\n===== D: beq-only loop, sum 20..1 =====");
                    16'h02c4: $display("\n===== E: array fill, then sum naive (load-use each) vs scheduled =====");
                    16'h0330: $display("\n===== F: nested loop 5 x 5 =====");
                    default: ;
                endcase
                $display(" %4d | 0x%04h | %s %h | %6d ns | %5d | %0d",
                         retired + 1, pc, mn(w), w, $time + HALF, cycle, cycle - last_ret);
                if (retired > 0 && cycle - last_ret > 1)
                    $display("      |        |                |           |       | ^ %0d bubble cycle(s) before this instruction",
                             cycle - last_ret - 1);
                // In this core WB_pc = the NEXT pc (pc+4, or the target of a taken branch)
                if (uut.WB_pc[15:0] !== trace[retired + 1]) begin
                    trace_bad = trace_bad + 1;
                    if (trace_bad <= 5)
                        $display("      !! next-PC %h but golden model expected %h here", uut.WB_pc[15:0], trace[retired + 1]);
                end
                last_ret = cycle;
                retired  = retired + 1;
            end

            // ---- (2) count stalls / taken branches (ignore the final halt loop) ----
            if (uut.lw_stall === 1'b1) stalls = stalls + 1;
            if (uut.EX_Branch === 1'b1 && uut.Taken_branch === 1'b1 && uut.EX_pc[15:0] !== HALTPC)
                taken = taken + 1;

            // ---- (3) advance the shadow pipeline to the next cycle (mirrors Top.v) ----
            v_wb  = v_mem;
            v_mem = v_ex;
            v_ex  = (uut.lw_stall === 1'b1 || uut.pipeline_flush === 1'b1) ? 1'b0 : v_id;
            if (uut.lw_stall !== 1'b1)
                v_id = (uut.pipeline_flush === 1'b1) ? 1'b0 : 1'b1;
        end

        repeat (3) @(negedge clk);         // let the last results settle

        // ------------------------------------------------------------ summary
        ipc      = retired;  ipc = ipc / last_ret;
        ipc_ss   = retired;  ipc_ss = ipc_ss / (last_ret - first_ret + 1);
        cpi      = last_ret; cpi = cpi / retired;
        ns_total = last_ret; ns_total = ns_total * (2.0 * HALF);
        mips     = ipc * 1000.0 / (2.0 * HALF);

        $display("");
        $display("============================== RESULT ==============================");
        if (retired < N)
            $display(" !! TIMEOUT: only %0d of %0d instructions retired (pipeline hung or shadow model out of step)", retired, N);
        $display(" instructions retired    : %0d   (golden model: %0d)", retired, N);
        $display(" cycles (reset -> last)  : %0d   (model predicts %0d)", last_ret, PRED_CYCLES);
        $display(" total time              : %0d ns at %0d MHz clock", last_ret * 2 * HALF, 1000 / (2 * HALF));
        $display(" IPC                     : %f   (CPI %f)", ipc, cpi);
        $display(" IPC excl. 4-cycle fill  : %f", ipc_ss);
        $display(" throughput at this clk  : %f MIPS", mips);
        $display(" load-use stall cycles   : %0d   (Top.v rule predicts %0d; a correct check needs only %0d)", stalls, PRED_STALLS, IDEAL_STALLS);
        $display("   -> avoidable (false) stalls: %0d cycle(s)", stalls - IDEAL_STALLS);
        $display(" taken branches (2 bub.) : %0d   (golden: %0d) = %0d bubble cycles", taken, PRED_TAKEN, 2 * taken);
        $display(" bubble budget           : %0d stalls + %0d flush = %0d of %0d cycles lost (%f %%)",
                 stalls, 2 * taken, stalls + 2 * taken, last_ret,
                 100.0 * (stalls + 2 * taken) / last_ret);
        if (last_ret != PRED_CYCLES)
            $display(" !! cycle count differs from the model by %0d : bubbles or speed-ups the model does not know about", last_ret - PRED_CYCLES);

        // ------------------------------------------------------------ correctness
        $display("");
        $display("---- architectural state vs golden model ----");
        chk_reg(1, 32'h000000b0);
        chk_reg(2, 32'h00000102);
        chk_reg(3, 32'h00000029);
        chk_reg(4, 32'h00000000);
        chk_reg(5, 32'h00000026);
        chk_reg(6, 32'h00000001);
        chk_reg(7, 32'h00000007);
        chk_reg(8, 32'h00000007);
        chk_reg(9, 32'h00000102);
        chk_reg(10, 32'h000004d2);
        chk_reg(11, 32'h00000002);
        chk_reg(12, 32'h00000019);
        chk_reg(13, 32'h00000000);
        chk_reg(14, 32'h00000000);
        chk_reg(15, 32'h0000006f);
        chk_reg(16, 32'h0000014d);
        chk_reg(17, 32'h000000de);
        chk_reg(18, 32'h00000001);
        chk_reg(19, 32'h0000014d);
        chk_reg(20, 32'h0000006f);
        chk_reg(21, 32'h00000040);
        chk_reg(22, 32'h00000040);
        chk_reg(23, 32'h0000006f);
        chk_reg(24, 32'h00000086);
        chk_reg(25, 32'h00000006);
        chk_reg(26, 32'h00000028);
        chk_reg(27, 32'h00000030);
        chk_reg(28, 32'h00000000);
        chk_reg(29, 32'h00000001);
        chk_reg(30, 32'h00000000);
        chk_reg(31, 32'h00000000);
        chk_mem(0, 32'h0000006f);
        chk_mem(4, 32'h000000de);
        chk_mem(8, 32'h0000006f);
        chk_mem(12, 32'h00000040);
        chk_mem(16, 32'h00000006);
        chk_mem(32, 32'h0000002c);
        chk_mem(36, 32'h00000030);
        chk_mem(40, 32'h00000034);
        chk_mem(44, 32'h00000038);
        chk_mem(48, 32'h0000003c);
        chk_mem(52, 32'h00000020);
        chk_mem(56, 32'h00000024);
        chk_mem(60, 32'h00000028);
        chk_mem(64, 32'h0000006f);
        chk_mem(80, 32'h0000004d);
        chk_mem(84, 32'h00000007);
        chk_mem(128, 32'h00000005);
        chk_mem(132, 32'h00000008);
        chk_mem(136, 32'h0000000b);
        chk_mem(140, 32'h0000000e);
        chk_mem(144, 32'h00000011);
        chk_mem(148, 32'h00000014);
        chk_mem(152, 32'h00000017);
        chk_mem(156, 32'h0000001a);
        chk_mem(160, 32'h0000001d);
        chk_mem(164, 32'h00000020);
        chk_mem(168, 32'h00000023);
        chk_mem(172, 32'h00000026);
        if (trace_bad != 0)
            $display("  FAIL: %0d instruction(s) retired with the wrong next-PC (control flow differs from golden model)", trace_bad);
        if (bad == 0 && trace_bad == 0 && retired == N)
            $display("  ALL PASS: 31 registers + 28 memory words + full retirement order match");
        else
            $display("  >>> %0d CHECKS FAILED <<<", bad + trace_bad);
        $display("====================================================================");
        $finish;
    end
endmodule
