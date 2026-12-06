///////////////////////////////////////////////////////////////////////
// mul
//
// Purpose: Multi-cycle multiplier for the Zmmul extension (mul, mulh,
//          mulhsu, mulhu), built around a single 16x16 unsigned
//          multiplier that computes one partial product per cycle.
//          Datapath only; the sequencing lives in mulctrl.
//
//          Interface contract (checked by tb/unit/mul):
//          - Start is a one-cycle pulse, asserted only while Busy = 0.
//            A, B and Funct3 are valid ONLY in the Start cycle; the
//            unit must capture whatever it needs from them.
//          - Busy is 1 from the cycle after Start until the result
//            has been acknowledged.
//          - Done = 1 means Result holds the final value. Done and
//            Result stay stable until Ack.
//          - Ack is asserted together with Done in the cycle the
//            result is consumed; the unit is idle again (Busy = 0)
//            in the next cycle.
//          - Done must rise at most 8 cycles after Start.
//
//          HW1 Task 2: replace the placeholder below with your
//          implementation. See docs/LectureNotes/HW1.md.
// Author:  Matevz Kovacic, Lovro Petric
// Date:    5 December 2026
///////////////////////////////////////////////////////////////////////
module mul (input  logic        clk, reset,
            input  logic        Start, Ack,
            input  logic [31:0] A, B,
            input  logic [2:0]  Funct3,
            output logic        Busy, Done,
            output logic [31:0] Result);

  logic [31:0] AReg, BReg;
  logic HighWord;
  logic [63:0] Acc;

  logic AccEn;
  logic [1:0] Step;

  logic [31:0] CorrectionA, CorrectionB;
  logic [63:0] AccInit;
  logic [15:0] AHalf, BHalf;
  logic [31:0] Product;
  logic [63:0] Shifted;

  mulctrl ctrl(
    .clk(clk), 
    .reset(reset), 
    .Start(Start), 
    .Ack(Ack),
    .Busy(Busy), 
    .Done(Done), 
    .AccEn(AccEn), 
    .Step(Step)
  );

  // signed correction
  assign CorrectionA   = (A[31] & ((Funct3 == 3'b001) | (Funct3 == 3'b010))) ? B : 32'b0;
  assign CorrectionB   = (B[31] &  (Funct3 == 3'b001))                       ? A : 32'b0;
  assign AccInit = {32'b0 - CorrectionA - CorrectionB, 32'b0};

  // one partial product per step
  assign AHalf   = Step[1] ? AReg[31:16] : AReg[15:0];
  assign BHalf   = Step[0] ? BReg[31:16] : BReg[15:0];
  assign Product = AHalf * BHalf;

  always_comb
    case (Step)
      2'b00: Shifted = {32'b0, Product};
      2'b11: Shifted = {Product, 32'b0};
      default: Shifted = {16'b0, Product, 16'b0};
    endcase

  always_ff @(posedge clk) begin
    if (reset) begin
      Acc <= '0;
    end else if (Start) begin
      // loaded on the cycle where Start is high
      AReg <= A;
      BReg <= B;
      HighWord <= (Funct3 != 3'b000);
      Acc <= AccInit;
    end else if (AccEn) begin
      // State == BUSY
      Acc <= Acc + Shifted;
    end
  end

  assign Result = HighWord ? Acc[63:32] : Acc[31:0];

endmodule
