module BranchComparator(input logic [31:0] A,B,
input logic Branch,
input logic [2:0]func3,
output logic PCSrc);

	always_comb begin
		PCSrc = 1'b0;
		if (Branch) begin
			case(func3)
			3'b000: PCSrc = (A == B); //beq
			3'b001: PCSrc = (A != B); //bne
			default: PCSrc = 1'b0; //other branches are not supported
			endcase
		end
	end

endmodule
