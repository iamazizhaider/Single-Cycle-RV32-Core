module RiscV_SS_Processor(input logic clk,rst,
output logic [7:0] seg,
output logic [6:0] display);

	logic [31:0] Instr,outz;
	logic RegWrite, ALUSrc, Branch, MemWrite, Jump, Jalr;
	logic [1:0] ImmSrc, ResultSrc;
	logic [3:0] ALUControl;
	logic clk_25MHz;

	//we need 25MHz clock for our single cycle processor
	FrequencyDivider FD(clk,clk_25MHz);

	DataPath SCDP(outz,Instr,ALUControl,Branch,RegWrite,ImmSrc,ResultSrc,ALUSrc,MemWrite,Jump,Jalr,clk_25MHz,rst);
	Controller SCC(Instr,ALUControl,ResultSrc,RegWrite,ImmSrc,Branch,ALUSrc,MemWrite,Jump,Jalr);

	//Character display on the FPGA board
	SevenSegDecoder SSD(outz,display);

	//Assigning seg like this because we need to use only one character on FPGA
	assign seg = 8'b11111110;

endmodule
