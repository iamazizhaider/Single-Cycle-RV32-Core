module ImmediateGen(
input logic [1:0] ImmSrc,
input logic [31:0] Instr,
output logic [31:0] Imm);

	always_comb begin
		case(ImmSrc)
			2'b00: Imm = {{20{Instr[31]}}, Instr[31:20]}; //I type
			2'b01: Imm = {{20{Instr[31]}}, Instr[7], Instr[30:25], Instr[11:8], 1'b0}; //B type
			2'b10: Imm = {{20{Instr[31]}}, Instr[31:25], Instr[11:7]}; //S type
			default: Imm = 32'bx; // undefined
		endcase
	end

endmodule
