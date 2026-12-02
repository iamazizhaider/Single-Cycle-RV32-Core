module DataMemory(
input logic clk, WE,
input logic [31:0] A, WD,
output logic [31:0] RD);

	logic [31:0] DataMem [31:0];  //2D Array

	//Instantiating the data memory
	initial begin
		$readmemh("DM_Data.mem",DataMem);
	end

	//The address selects a word (not a byte)
	always_comb begin
		RD = DataMem[A[4:0]]; //Reading Data from Data Memory
	end

	always_ff @(posedge clk) begin
		if (WE) DataMem[A[4:0]] <= #1 WD; //Store word
	end

endmodule
