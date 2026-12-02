module Controller(
input logic [31:0] Instr,
output logic [3:0] ALUControl,
output logic [1:0] ResultSrc,
output logic RegWrite,
output logic [1:0] ImmSrc,
output logic Branch,ALUSrc,MemWrite,Jump,Jalr);

	logic [1:0] ALUOp;
	//Calling two modules into controller
	MainDecoder MD(Instr[6:0],RegWrite,ImmSrc,ResultSrc,Branch,ALUSrc,ALUOp,MemWrite,Jump,Jalr);
	ALUDecoder AD(ALUOp,Instr[5],Instr[30],Instr[14:12],ALUControl);

endmodule
