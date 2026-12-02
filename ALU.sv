module ALU(
input logic [31:0] A,B,
input logic [3:0] sel,
output logic [31:0] result);

    always_comb begin
        case (sel)
        4'b0000: result = A + B; //ADD
        4'b0001: result = A - B; //SUB
        4'b0010: result = A | B; //OR
        4'b0011: result = A ^ B; //XOR
        4'b0100: result = A & B; //AND
        4'b0101: result = {31'b0, A < B}; //SLTU
        4'b0110: result = {31'b0, $signed(A) < $signed(B)}; //SLT
        4'b0111: result = A << B[4:0]; //SLL
        4'b1000: result = A >> B[4:0]; //SRL
        4'b1001: result = $signed(A) >>> B[4:0]; //SRA
        default: result = A + B;
        endcase
    end

endmodule
