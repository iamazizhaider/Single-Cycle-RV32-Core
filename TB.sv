`timescale 1ns/1ps
// Self-checking testbench: the core runs in lockstep with a reference model.
// After every instruction the PC, all registers and all data memory are compared.
module TB();

	localparam int PROGRAMS = 2000, CYCLES = 60;
	typedef enum int {LW, SW, ADDI, SLLI, SLTI, SLTIU, XORI, SRLI, SRAI, ORI, ANDI,
	                  ADD, SUB, SLL, SLT, SLTU, XOR_, SRL, SRA, OR_, AND_,
	                  BEQ_T, BEQ_NT, BNE_T, BNE_NT, JAL, JALR, NOPS} op_e;

	logic clk = 0, rst = 1;
	always #10 clk = ~clk;

	logic [31:0] y, Instr;
	logic [3:0] ALUControl;
	logic [1:0] ImmSrc, ResultSrc;
	logic RegWrite, Branch, ALUSrc, MemWrite, Jump, Jalr;

	DataPath dp(y,Instr,ALUControl,Branch,RegWrite,ImmSrc,ResultSrc,ALUSrc,MemWrite,Jump,Jalr,clk,rst);
	Controller ctl(Instr,ALUControl,ResultSrc,RegWrite,ImmSrc,Branch,ALUSrc,MemWrite,Jump,Jalr);

	logic [31:0] seg_value;
	logic [6:0] seg_out;
	SevenSegDecoder ssd(seg_value,seg_out);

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

	function automatic logic [31:0] enc_j(int rd, int off);
		logic [20:0] o = 21'(off);
		return {o[20], o[10:1], o[11], o[19:12], 5'(rd), 7'b1101111};
	endfunction

	function automatic logic [31:0] alu_ref(logic [2:0] f3, logic alt, logic [31:0] a, logic [31:0] b);
		logic [31:0] r;
		case (f3)
			3'b000: r = alt ? a - b : a + b;
			3'b001: r = a << b[4:0];
			3'b010: r = {31'b0, $signed(a) < $signed(b)};
			3'b011: r = {31'b0, a < b};
			3'b100: r = a ^ b;
			3'b101: if (alt) r = $signed(a) >>> b[4:0]; else r = a >> b[4:0];
			3'b110: r = a | b;
			default: r = a & b;
		endcase
		return r;
	endfunction

	// execute one instruction in the reference model, straight from the RISC-V encoding
	task automatic model_step();
		logic [31:0] i, a, b, immI, immS, immB, immJ, res, next;
		logic [6:0] op;
		logic [2:0] f3;
		logic taken, alt;
		int rd;
		op_e e;
		i = imem[m_pc[6:2]];
		op = i[6:0]; f3 = i[14:12]; rd = int'(i[11:7]);
		a = m_reg[i[19:15]]; b = m_reg[i[24:20]];
		immI = {{20{i[31]}}, i[31:20]};
		immS = {{20{i[31]}}, i[31:25], i[11:7]};
		immB = {{20{i[31]}}, i[7], i[30:25], i[11:8], 1'b0};
		immJ = {{12{i[31]}}, i[19:12], i[20], i[30:21], 1'b0};
		next = m_pc + 4;
		case (op)
			7'b0000011: begin res = a + immI; if (rd != 0) m_reg[rd] = m_mem[res[6:2]]; hits[LW]++; end
			7'b0100011: begin res = a + immS; m_mem[res[6:2]] = b; hits[SW]++; end
			7'b0010011: begin
				alt = (f3 == 3'b101) && i[30];
				if (rd != 0) m_reg[rd] = alu_ref(f3, alt, a, immI);
				case (f3) 3'b000: e = ADDI; 3'b001: e = SLLI; 3'b010: e = SLTI; 3'b011: e = SLTIU; 3'b100: e = XORI;
				          3'b101: e = alt ? SRAI : SRLI; 3'b110: e = ORI; default: e = ANDI; endcase
				hits[e]++;
			end
			7'b0110011: begin
				if (rd != 0) m_reg[rd] = alu_ref(f3, i[30], a, b);
				case (f3) 3'b000: e = i[30] ? SUB : ADD; 3'b001: e = SLL; 3'b010: e = SLT; 3'b011: e = SLTU; 3'b100: e = XOR_;
				          3'b101: e = i[30] ? SRA : SRL; 3'b110: e = OR_; default: e = AND_; endcase
				hits[e]++;
			end
			7'b1100011: begin
				taken = (f3 == 3'b000) ? (a == b) : (a != b);
				if (taken) next = m_pc + immB;
				if (f3 == 3'b000) hits[taken ? BEQ_T : BEQ_NT]++; else hits[taken ? BNE_T : BNE_NT]++;
			end
			7'b1101111: begin if (rd != 0) m_reg[rd] = m_pc + 4; next = m_pc + immJ; hits[JAL]++; end
			7'b1100111: begin res = (a + immI) & ~32'd1; if (rd != 0) m_reg[rd] = m_pc + 4; next = res; hits[JALR]++; end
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

	// x8 is set to 64 and never written again, so it serves as a second aligned base register
	function automatic logic [31:0] random_instr(int at);
		int rd = $urandom_range(0, 7), rs1 = $urandom_range(0, 7), rs2 = $urandom_range(0, 7);
		int imm = int'($urandom_range(0, 4095)) - 2048;
		int word = $urandom_range(0, 31), target = $urandom_range(at + 1, 31);
		int base = $urandom_range(0, 1) ? 8 : 0;
		int off = 4 * word - (base == 8 ? 64 : 0);
		logic [2:0] f3 = 3'($urandom_range(0, 7));
		logic alt = (f3 == 3'b000 || f3 == 3'b101) && $urandom_range(0, 1) == 1;
		case ($urandom_range(0, 8))
			0: return enc_i(7'b0000011, 3'b010, rd, base, off);
			1: return enc_s(rs2, base, off);
			2, 3: begin
				if (f3 == 3'b001) imm = $urandom_range(0, 31);
				if (f3 == 3'b101) imm = $urandom_range(0, 31) + (alt ? 1024 : 0);
				return enc_i(7'b0010011, f3, rd, rs1, imm);
			end
			4: return enc_b(3'($urandom_range(0, 1)), rs1, $urandom_range(0, 1) ? rs1 : rs2, 4 * (target - at));
			5: return $urandom_range(0, 1) ? enc_j(rd, 4 * (target - at))
			        : enc_i(7'b1100111, 3'b000, rd, base, 4 * target - (base == 8 ? 64 : 0) + $urandom_range(0, 1));
			default: return enc_r(alt ? 7'b0100000 : 7'b0000000, f3, rd, rs1, rs2);
		endcase
	endfunction

	// which segments (a..g) are lit for each digit
	task automatic check_display();
		string lit [10] = '{"abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg"};
		for (int v = 0; v < 12; v++) begin
			logic [6:0] want = 7'b1111111;
			want = 7'b1111111;
			if (v < 10) for (int c = 0; c < lit[v].len(); c++) want[3'(lit[v].getc(c) - "a")] = 1'b0;
			seg_value = v;
			#1;
			if (seg_out !== want) begin errors++; $display("FAIL display %0d: %b expected %b", v, seg_out, want); end
		end
	endtask

	initial begin
		// 0. seven segment digits
		check_display();

		// 1. the program shipped with the core: greatest common divisor of the first two data words
		$readmemb("IM_Data.mem", imem);
		$readmemh("DM_Data.mem", m_mem);
		run(0, 300);
		if (dp.RF.memory[4] !== 32'd3) begin errors++; $display("FAIL gcd(9, 15): x4=%0d expected 3", dp.RF.memory[4]); end

		// 2. random programs over every supported instruction
		for (int p = 1; p <= PROGRAMS; p++) begin
			for (int k = 0; k < 32; k++) m_mem[k] = $urandom_range(0, 3) == 0 ? $urandom_range(0, 3) : $urandom();
			for (int k = 0; k < 7; k++) imem[k] = enc_i(7'b0000011, 3'b010, k + 1, 0, k);
			imem[7] = enc_i(7'b0010011, 3'b000, 8, 0, 64);
			for (int k = 8; k < 31; k++) imem[k] = random_instr(k);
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
