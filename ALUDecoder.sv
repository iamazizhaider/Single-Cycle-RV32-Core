module ALUDecoder(input logic [1:0] ALUOp,
input logic opb5,funct7b5,input logic [2:0] funct3,
output logic [2:0] ALUControl);

 logic RtypeSub;
 assign RtypeSub = funct7b5 & opb5; // TRUE for R–type subtract
 
 always_comb
	 case(ALUOp)
		 2'b00: ALUControl = 3'b000; // addition (lw, sw)
		 2'b01: ALUControl = 3'b001; // subtraction (branches)
		 default: case(funct3) // R-type or I-type ALU
				 3'b000: if (RtypeSub)
				 ALUControl = 3'b001; // sub
				 else ALUControl = 3'b000; // add, addi
				 3'b011: ALUControl = 3'b101; // sltu, sltiu
				 3'b100: ALUControl = 3'b011; // xor, xori
				 3'b110: ALUControl = 3'b010; // or, ori
				 3'b111: ALUControl = 3'b100; // and, andi
				 default: ALUControl = 3'bxxx; // not supported
				 endcase
	 endcase
	
endmodule