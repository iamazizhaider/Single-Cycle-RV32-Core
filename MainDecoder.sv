module MainDecoder(input logic [6:0] op,
output logic RegWrite,
output logic [1:0] ImmSrc,
output logic ResultSrc,Branch,ALUSrc,
output logic [1:0] ALUOp,
output logic MemWrite);

	logic [8:0] control;
	assign {RegWrite,ImmSrc,ResultSrc,ALUSrc,ALUOp,Branch,MemWrite} = control; //Concatenate the output to make coding easy

	always_comb begin
		case(op)
		//I-type lw instruction
		7'b0000011: control = 9'b1_00_1_1_00_0_0;
		//I-type ALU instructions
		7'b0010011: control = 9'b1_00_0_1_10_0_0;
		//R-type
		7'b0110011: control = 9'b1_00_0_0_10_0_0;
		//S-type sw instruction
		7'b0100011: control = 9'b0_10_0_1_00_0_1;
		//B-type
		7'b1100011: control = 9'b0_01_0_0_01_1_0;
		//Unknown opcode: no register write, no memory write, no branch
		default: control = 9'b0_00_0_0_00_0_0;
		endcase
	end

endmodule
