module ALUDecoder(input logic [1:0] ALUOp,
input logic opb5,funct7b5,input logic [2:0] funct3,
output logic [3:0] ALUControl);

 logic RtypeSub;
 assign RtypeSub = funct7b5 & opb5; // TRUE for R-type subtract

 always_comb
	 case(ALUOp)
		 2'b00: ALUControl = 4'b0000; // addition (lw, sw, jalr)
		 2'b01: ALUControl = 4'b0001; // subtraction (branches)
		 default: case(funct3) // R-type or I-type ALU
				 3'b000: if (RtypeSub)
				 ALUControl = 4'b0001; // sub
				 else ALUControl = 4'b0000; // add, addi
				 3'b001: ALUControl = 4'b0111; // sll, slli
				 3'b010: ALUControl = 4'b0110; // slt, slti
				 3'b011: ALUControl = 4'b0101; // sltu, sltiu
				 3'b100: ALUControl = 4'b0011; // xor, xori
				 3'b101: if (funct7b5)
				 ALUControl = 4'b1001; // sra, srai
				 else ALUControl = 4'b1000; // srl, srli
				 3'b110: ALUControl = 4'b0010; // or, ori
				 default: ALUControl = 4'b0100; // and, andi
				 endcase
	 endcase

endmodule
