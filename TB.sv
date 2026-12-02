`timescale 1ns/1ps
// Self-checking testbench: the core runs in lockstep with a reference model.
// After every instruction the PC, all registers and all data memory are compared.
module TB();

	localparam int PROGRAMS = 500, CYCLES = 60;
	typedef enum int {LW, SW, ADDI, XORI, ORI, ANDI, SLTIU, ADD, SUB, SLTU, XOR_, OR_, AND_,
	                  BEQ_T, BEQ_NT, BNE_T, BNE_NT, NOPS} op_e;

	logic clk = 0, rst = 1;
	always #10 clk = ~clk;

	logic [31:0] y, Instr;
	logic [2:0] ALUControl;
	logic [1:0] ImmSrc;
	logic ResultSrc, RegWrite, Branch, ALUSrc, MemWrite;

	DataPath dp(y,Instr,ALUControl,Branch,RegWrite,ImmSrc,ResultSrc,ALUSrc,MemWrite,clk,rst);
	Controller ctl(Instr,ALUControl,ResultSrc,RegWrite,ImmSrc,Branch,ALUSrc,MemWrite);

	// reference model state
	logic [31:0] m_pc, m_reg [32], m_mem [32], imem [32];
	int hits [NOPS];
	int errors = 0, checks = 0;

	// instruction encoders
	function automatic logic [31:0] enc_r(logic [6:0] f7, logic [2:0] f3, int rd, int rs1, int rs2);
		return {f7, 5'(rs2), 5'(rs1), f3, 5'(rd), 7'b0110011};
	endfunction
	function automatic logic [31:0] enc_i(logic [6:0] op, logic [2:0] f3, int rd, int rs1, int imm);
		return {12'(imm), 5'(rs1), f3, 5'(rd), op};
	endfunction
	function automatic logic [31:0] enc_s(int rs2, int rs1, int imm);
		logic [11:0] i = 12'(imm);
		return {i[11:5], 5'(rs2), 5'(rs1), 3'b010, i[4:0], 7'b0100011};
	endfunction
	function automatic logic [31:0] enc_b(logic [2:0] f3, int rs1, int rs2, int off);
		logic [12:0] o = 13'(off);
		return {o[12], o[10:5], 5'(rs2), 5'(rs1), f3, o[4:1], o[11], 7'b1100011};
	endfunction

	function automatic logic [31:0] alu_ref(logic [2:0] f3, logic sub, logic [31:0] a, logic [31:0] b);
		case (f3)
			3'b000: return sub ? a - b : a + b;
			3'b011: return {31'b0, a < b};
			3'b100: return a ^ b;
			3'b110: return a | b;
			default: return a & b; // 3'b111
		endcase
	endfunction

	// execute one instruction in the reference model, straight from the RISC-V encoding
	task automatic model_step();
		logic [31:0] i, a, b, immI, immS, immB, res, next;
		logic [6:0] op;
		logic [2:0] f3;
		logic taken;
		int rd;
		i = imem[m_pc[6:2]];
		op = i[6:0]; f3 = i[14:12]; rd = int'(i[11:7]);
		a = m_reg[i[19:15]]; b = m_reg[i[24:20]];
		immI = {{20{i[31]}}, i[31:20]};
		immS = {{20{i[31]}}, i[31:25], i[11:7]};
		immB = {{20{i[31]}}, i[7], i[30:25], i[11:8], 1'b0};
		next = m_pc + 4;
		case (op)
			7'b0000011: begin res = a + immI; if (rd != 0) m_reg[rd] = m_mem[res[4:0]]; hits[LW]++; end
			7'b0100011: begin res = a + immS; m_mem[res[4:0]] = b; hits[SW]++; end
			7'b0010011: begin
				if (rd != 0) m_reg[rd] = alu_ref(f3, 1'b0, a, immI);
				case (f3) 3'b000: hits[ADDI]++; 3'b011: hits[SLTIU]++; 3'b100: hits[XORI]++; 3'b110: hits[ORI]++; default: hits[ANDI]++; endcase
			end
			7'b0110011: begin
				if (rd != 0) m_reg[rd] = alu_ref(f3, i[30], a, b);
				case (f3) 3'b000: if (i[30]) hits[SUB]++; else hits[ADD]++; 3'b011: hits[SLTU]++; 3'b100: hits[XOR_]++; 3'b110: hits[OR_]++; default: hits[AND_]++; endcase
			end
			7'b1100011: begin
				taken = (f3 == 3'b000) ? (a == b) : (a != b);
				if (taken) next = m_pc + immB;
				if (f3 == 3'b000) hits[taken ? BEQ_T : BEQ_NT]++; else hits[taken ? BNE_T : BNE_NT]++;
			end
			default: ; // empty memory word: nothing changes
		endcase
		m_pc = next;
	endtask

	task automatic compare(int prog, int cyc);
		checks++;
		if ($isunknown(dp.PC) || dp.PC !== m_pc) begin
			errors++; $display("FAIL program %0d cycle %0d: PC=%h expected %h", prog, cyc, dp.PC, m_pc);
		end
		for (int r = 1; r < 32; r++) if (dp.RF.memory[r] !== m_reg[r]) begin
			errors++; $display("FAIL program %0d cycle %0d: x%0d=%h expected %h", prog, cyc, r, dp.RF.memory[r], m_reg[r]);
		end
		for (int w = 0; w < 32; w++) if (dp.DM.DataMem[w] !== m_mem[w]) begin
			errors++; $display("FAIL program %0d cycle %0d: mem[%0d]=%h expected %h", prog, cyc, w, dp.DM.DataMem[w], m_mem[w]);
		end
		if (errors > 10) $fatal(1, "too many errors");
	endtask

	// load imem and m_mem into the core, reset it, then run in lockstep
	task automatic run(int prog, int cycles);
		@(negedge clk);
		rst = 1;
		for (int k = 0; k < 32; k++) begin dp.IM.InstrMem[k] = imem[k]; dp.DM.DataMem[k] = m_mem[k]; m_reg[k] = 0; end
		m_pc = 0;
		@(negedge clk);
		rst = 0;
		for (int c = 0; c < cycles; c++) begin
			model_step();
			@(negedge clk);
			compare(prog, c);
		end
	endtask

	function automatic logic [31:0] random_instr(int at);
		int rd = $urandom_range(0, 7), rs1 = $urandom_range(0, 7), rs2 = $urandom_range(0, 7);
		int imm = int'($urandom_range(0, 4095)) - 2048;
		logic [2:0] f3s [5] = '{3'b000, 3'b011, 3'b100, 3'b110, 3'b111};
		logic [2:0] f3 = f3s[$urandom_range(0, 4)];
		case ($urandom_range(0, 5))
			0: return enc_i(7'b0000011, 3'b010, rd, rs1, imm);
			1: return enc_s(rs2, rs1, imm);
			2: return enc_i(7'b0010011, f3, rd, rs1, imm);
			3: return enc_b(3'($urandom_range(0, 1)), rs1, $urandom_range(0, 1) ? rs1 : rs2, 4 * int'($urandom_range(1, 31 - at)));
			default: return enc_r((f3 == 3'b000 && $urandom_range(0, 1)) ? 7'b0100000 : 7'b0000000, f3, rd, rs1, rs2);
		endcase
	endfunction

	initial begin
		// 1. the program shipped with the core: greatest common divisor of the first two data words
		$readmemb("IM_Data.mem", imem);
		$readmemh("DM_Data.mem", m_mem);
		run(0, 300);
		if (dp.RF.memory[4] !== 32'd3) begin errors++; $display("FAIL gcd(9, 15): x4=%0d expected 3", dp.RF.memory[4]); end

		// 2. random programs over every supported instruction
		for (int p = 1; p <= PROGRAMS; p++) begin
			for (int k = 0; k < 32; k++) m_mem[k] = $urandom_range(0, 3) == 0 ? $urandom_range(0, 3) : $urandom();
			for (int k = 0; k < 7; k++) imem[k] = enc_i(7'b0000011, 3'b010, k + 1, 0, k);
			for (int k = 7; k < 31; k++) imem[k] = random_instr(k);
			imem[31] = enc_b(3'b000, 0, 0, 0); // stay here
			run(p, CYCLES);
		end

		// 3. every instruction and both branch outcomes must have been exercised
		for (int o = 0; o < NOPS; o++) begin
			op_e e; e = op_e'(o);
			$display("  %-7s %0d", e.name(), hits[o]);
			if (hits[o] == 0) begin errors++; $display("FAIL %s was never exercised", e.name()); end
		end

		if (errors != 0) $fatal(1, "FAILED with %0d errors", errors);
		$display("PASS: %0d instructions checked against the reference model", checks);
		$finish;
	end

endmodule
