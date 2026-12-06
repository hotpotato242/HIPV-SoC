///////////////////////////////////////////////////////////////////////
// mulctrl
//
// Purpose: Control unit for mul: sequences the four partial products
//          (IDLE -> BUSY -> DONE) and drives the datapath enables
//          and the step counter.
//
//          HW1 Task 2: define the ports you need and implement the
//          state machine, then instantiate this module inside mul.
//          The file is already listed in every testbench Makefile and
//          in scripts/anvil_flow.py.
// Author:  Matevz Kovacic, Lovro Petric
// Date:    5 December 2026
///////////////////////////////////////////////////////////////////////
module mulctrl (input  logic clk, reset, Start, Ack,
                output logic Busy, Done, AccEn, 
                output logic [1:0] Step);

  typedef enum logic [1:0] { IDLE, BUSY, DONE } statetype;
  
  statetype State, NextState;

  logic [1:0] StepCounter;

  always_ff @( posedge clk ) begin : mulctrl_fsm
    NextState <= State;
    if (reset) begin
      NextState <= IDLE;
    end else if (State == IDLE && Start) begin
      NextState <= BUSY;
      StepCounter <= 2'b00;
    end else if(State == BUSY) begin
      if (StepCounter != 2'b11) begin
        StepCounter <= StepCounter + 1'b1;  
      end else begin
        NextState <= DONE;
      end
    end else if(State == DONE) begin
      if (Ack) begin
        NextState <= IDLE;
      end
    end
  end

  always_comb begin
    State = NextState;
  end

  assign Busy = State == BUSY || State == DONE;
  assign Done = State == DONE;
  assign AccEn = State == BUSY;
  assign Step = StepCounter;

endmodule
