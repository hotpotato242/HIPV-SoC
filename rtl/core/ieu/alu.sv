///////////////////////////////////////////////////////////////////////
// alu
//
// Purpose: Arithmetic-logic unit for the HIPV core. Implements the
//          ten RV32I integer operations selected by ALUControl
//          (encoding in hipv_pkg). Shift amount is B[4:0].
// Author:  Ratko Pilipovic, Lovro Petric, Matevz Kovacic
// Date:    10 August 2026, 5 December 2026
///////////////////////////////////////////////////////////////////////

module alu (input  logic [31:0] A, B,
            input  logic [4:0]  ALUControl,
            output logic [31:0] Y);

  import hipv_pkg::*;

  // HW1 Task 1: add the Zba/Zbb operations. Look for hardware you can
  // reuse (adder, comparator, logic ops) before adding new blocks.
  
  logic [31:0] AddA;

  always_comb begin
    case (ALUControl)
      ALU_SH1ADD: AddA=A<<1;
      ALU_SH2ADD: AddA=A<<2;
      ALU_SH3ADD: AddA=A<<3;
      default: AddA=A;
    endcase
  end
  
  logic [31:0]  BitwiseB;

  always_comb begin 
    case (ALUControl) 
      ALU_ANDN: BitwiseB=~B;
      ALU_ORN: BitwiseB=~B;
      default: BitwiseB=B;
    endcase
  end

  logic [31:0] Xor;
  assign Xor=A^B;
  
  logic Sltu, Slt;
  assign Slt= $signed(A) < $signed(B);
  assign Sltu=A<B;

//še clz in cpop
logic [5:0] Clz, Cpop;

always_comb begin
    Cpop = 6'b0;

    for (int i=0; i<32; i++) begin
        Cpop = Cpop+A[i];
    end
end

logic found;

always_comb begin
    Clz = 0;
    found = 0;

    for (int i=31; i>=0; i--) begin
        if (!found) begin
            if (A[i])
                found = 1;
            else
                Clz = Clz+1;
        end
    end
end

  always_comb
    case (ALUControl)
      ALU_ADD, ALU_SH1ADD, ALU_SH2ADD, ALU_SH3ADD:  Y = AddA + B;
      ALU_SUB:  Y = A - B;
      ALU_SLL:  Y = A << B[4:0];
      ALU_SLT:  Y = {31'b0, Slt};
      ALU_SLTU: Y = {31'b0, Sltu};
      ALU_XOR:  Y = Xor;
      ALU_XNOR: Y = ~Xor;
      ALU_SRL:  Y = A >> B[4:0];
      ALU_SRA:  Y = $unsigned($signed(A) >>> B[4:0]);
      ALU_OR, ALU_ORN:   Y = A | BitwiseB;
      ALU_AND, ALU_ANDN:  Y = A & BitwiseB;
      ALU_MIN: Y = Slt?A:B;
      ALU_MINU: Y = Sltu?A:B;
      ALU_MAX: Y = Slt?B:A;
      ALU_MAXU: Y = Sltu?B:A;
      ALU_CLZ: Y = {26'b0, Clz};
      ALU_CPOP: Y = {26'b0, Cpop};
      default:  Y = 32'b0;
    endcase

endmodule
