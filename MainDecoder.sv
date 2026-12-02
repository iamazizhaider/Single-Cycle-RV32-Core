module MainDecoder(input logic [6:0] op,
output logic RegWrite,
output logic [1:0] ImmSrc,ResultSrc,
output logic Branch,ALUSrc,
output logic [1:0] ALUOp,
output logic MemWrite,Jump,Jalr);

	logic [11:0] control;
	assign {RegWrite,ImmSrc,ResultSrc,ALUSrc,ALUOp,Branch,MemWrite,Jump,Jalr} = control; //Concatenate the output to make coding easy

	always_comb begin
		case(op)
		7'b0000011: control = 12'b1_00_01_1_00_0_0_0_0; //lw
		7'b0010011: control = 12'b1_00_00_1_10_0_0_0_0; //I-type ALU
		7'b0110011: control = 12'b1_00_00_0_10_0_0_0_0; //R-type
		7'b0100011: control = 12'b0_10_00_1_00_0_1_0_0; //sw
		7'b1100011: control = 12'b0_01_00_0_01_1_0_0_0; //beq, bne
		7'b1101111: control = 12'b1_11_10_0_00_0_0_1_0; //jal
		7'b1100111: control = 12'b1_00_10_1_00_0_0_0_1; //jalr
		//Unknown opcode: no register write, no memory write, no branch or jump
		default: control = 12'b0_00_00_0_00_0_0_0_0;
		endcase
	end

endmodule
