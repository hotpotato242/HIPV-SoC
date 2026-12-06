///////////////////////////////////////////////////////////////////////
// idudec
//
// Purpose: Control decoder for the Decode stage. The main decoder
//          maps the opcode to a control word; the ALU decoder refines
//          ALUControlD from funct3/funct7 for R-type and I-type ALU
//          instructions. jalr computes its target on the ALU
//          (rs1 + imm); branch and jal targets use the dedicated
//          PC + imm adder in Execute.
//          Unimplemented opcodes (fence, system, ...) decode to an
//          all-zero control word and pass through as a nop.
// Author:  Ratko Pilipovic, Lovro Petric, Matevz Kovacic
// Date:    10 August 2026, 5 December 2026
///////////////////////////////////////////////////////////////////////

module idudec (input  logic [6:0] OpD,
               input  logic [2:0] Funct3D,
               // HW1 Task 1: funct7[5] alone cannot tell the new instructions
               // apart. Which instruction bits does the decoder need?
               input  logic [6:0] Funct7b,
               input  logic [4:0] Rs2D,
               output logic       RegWriteD,
               output logic [2:0] ImmSrcD,
               output logic [1:0] ALUSrcAD,
               output logic       ALUSrcBD,
               output logic       MemWriteD,
               output logic [1:0] ResultSrcD,
               // HW1 Task 2: a control output that marks a multiply
               output logic       BranchD, JumpD, JalrD,
               output logic [4:0] ALUControlD,
               output logic MulD);

  import hipv_pkg::*;

  logic [14:0] ControlsD;
  logic [1:0]  ALUOpD;
  logic        RtypeSubD;

  logic        RegWriteBaseD, DivD;

  assign {RegWriteBaseD, ImmSrcD, ALUSrcAD, ALUSrcBD, MemWriteD, ResultSrcD,
          BranchD, JumpD, JalrD, ALUOpD} = ControlsD;

  // main decoder
  // HW1 Task 2: mul* must reach the multiplier; div/divu/rem/remu (also
  // OP_RTYPE) must not write a register.
  //                        RegWrite ImmSrc SrcA       SrcB  MemWrite ResultSrc   Branch Jump  Jalr  ALUOp
  always_comb
    case (OpD)
      OP_RTYPE:  ControlsD = {1'b1, IMM_I, SRCA_RF,   1'b0, 1'b0, RESULT_ALU, 1'b0, 1'b0, 1'b0, 2'b10};
      OP_IALU:   ControlsD = {1'b1, IMM_I, SRCA_RF,   1'b1, 1'b0, RESULT_ALU, 1'b0, 1'b0, 1'b0, 2'b10};
      OP_LOAD:   ControlsD = {1'b1, IMM_I, SRCA_RF,   1'b1, 1'b0, RESULT_MEM, 1'b0, 1'b0, 1'b0, 2'b00};
      OP_STORE:  ControlsD = {1'b0, IMM_S, SRCA_RF,   1'b1, 1'b1, RESULT_ALU, 1'b0, 1'b0, 1'b0, 2'b00};
      OP_BRANCH: ControlsD = {1'b0, IMM_B, SRCA_RF,   1'b0, 1'b0, RESULT_ALU, 1'b1, 1'b0, 1'b0, 2'b01};
      OP_JAL:    ControlsD = {1'b1, IMM_J, SRCA_RF,   1'b0, 1'b0, RESULT_PC4, 1'b0, 1'b1, 1'b0, 2'b00};
      OP_JALR:   ControlsD = {1'b1, IMM_I, SRCA_RF,   1'b1, 1'b0, RESULT_PC4, 1'b0, 1'b0, 1'b1, 2'b00};
      OP_LUI:    ControlsD = {1'b1, IMM_U, SRCA_ZERO, 1'b1, 1'b0, RESULT_ALU, 1'b0, 1'b0, 1'b0, 2'b00};
      OP_AUIPC:  ControlsD = {1'b1, IMM_U, SRCA_PC,   1'b1, 1'b0, RESULT_ALU, 1'b0, 1'b0, 1'b0, 2'b00};
      default:   ControlsD = 15'b0;  // unimplemented opcode: nop
    endcase

  assign MulD = OpD == OP_RTYPE && Funct7b == 7'b0000001 && Funct3D[2] == 1'b0;

  assign DivD = OpD == OP_RTYPE && Funct7b == 7'b0000001 && Funct3D[2] == 1'b1;
  assign RegWriteD = RegWriteBaseD & ~DivD;

  // sub only exists as an R-type encoding (addi has no subi)
  assign RtypeSubD = Funct7b[5] & OpD[5];

  // ALU decoder
  // HW1 Task 1: decode the Zba/Zbb instructions here, without changing
  // what the RV32I encodings that share their funct3 decode to.
  logic [4:0] ALUBaseD;
  //tukaj je shranjena default vrednost decoda, torej funct3D case statement
  always_comb
    if (ALUOpD == 2'b10)
      case (Funct3D)
        3'b000:  ALUBaseD = RtypeSubD ? ALU_SUB : ALU_ADD;
        3'b001:  ALUBaseD = ALU_SLL;
        3'b010:  ALUBaseD = ALU_SLT;
        3'b011:  ALUBaseD = ALU_SLTU;
        3'b100:  ALUBaseD = ALU_XOR;
        3'b101:  ALUBaseD = Funct7b[5] ? ALU_SRA : ALU_SRL;
        3'b110:  ALUBaseD = ALU_OR;
        default: ALUBaseD = ALU_AND;
      endcase
    else ALUBaseD = ALU_ADD;  // address / target computation

    always_comb begin 
      if (ALUOpD==2'b10) begin
        if (OpD==OP_RTYPE) begin  
          case (Funct7b)
            7'b0010000: case (Funct3D)
                    3'b010: ALUControlD=ALU_SH1ADD;
                    3'b100: ALUControlD=ALU_SH2ADD;
                    3'b110: ALUControlD=ALU_SH3ADD;
                    default: ALUControlD=ALUBaseD;
                  endcase
            7'b0100000: case (Funct3D) 
                    3'b111: ALUControlD=ALU_ANDN;
                    3'b110: ALUControlD=ALU_ORN;
                    3'b100: ALUControlD=ALU_XNOR;
                    default: ALUControlD=ALUBaseD;
                  endcase

            7'b0000101: case (Funct3D)
                    3'b100: ALUControlD=ALU_MIN;
                    3'b101: ALUControlD=ALU_MINU;
                    3'b110: ALUControlD=ALU_MAX;
                    3'b111: ALUControlD=ALU_MAXU;
                    default: ALUControlD=ALUBaseD;
                  endcase
            default: ALUControlD=ALUBaseD;
          endcase 
        end else if (OpD==OP_IALU && Funct3D==3'b001) begin
          if (Funct7b==7'b0110000) begin
            case (Rs2D)
              5'b00000: ALUControlD=ALU_CLZ;
              5'b00010: ALUControlD=ALU_CPOP;
              default: ALUControlD=ALUBaseD;
            endcase
          end  else ALUControlD=ALUBaseD;
        end else ALUControlD=ALUBaseD;

      end else ALUControlD=ALU_ADD;
      
    end

endmodule
