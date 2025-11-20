/*********************************************************************
 * Stimulus for the ALU design - Verilog Training Course
 *********************************************************************/
 
`timescale 1ns / 1ns
module alu_test;
  wire [7:0] alu_out;
  wire zero;
  wire overflow;
  wire parity;
  wire sign;
  
  reg  [7:0] data, accum;
  reg  [2:0] opcode;
  
  wire [7:0] mask;
  
  reg reset;
  
  
// Instantiate the ALU.  Named mapping allows the designer to have freedom
//    with the order of port declarations

  alu   alu1 (.alu_out(alu_out), .zero(zero), .overflow(overflow), .parity(parity), .sign(sign),               //outputs from ALU
	      .opcode(opcode), .data(data & mask), .accum(accum & mask), .reset(reset)); //inputs to ALU

  //define mnemonics to represent opcodes
  `define PASSA    3'b000
  `define ADD      3'b001
  `define SUB      3'b010
  `define SHIFT    3'b011
  `define XOR      3'b100
  `define ABS      3'b101
  `define MUL      3'b110
  `define FLIPSIGN 3'b111
  
// define strobe
  `define strobe 10
  
// To perform a 4-bit multiplication, set the first 4 bits of the input to 4'b0000 when opcode is 3'b110 (Multiplication)
assign mask = (opcode == 3'b110)? 8'h0f: 8'hff;


// pattern generate
initial
begin
  reset = 0;
  # `strobe;
  reset = 1;
  # `strobe;
  reset = 0;

// testcase 1
# `strobe;
opcode = 3'b001;     // ADD
accum = 8'h80;       // accum = -128
data = 8'hff;        // data = -1
# 1
check_outputs;

// testcase 2
# `strobe;
opcode = 3'b010;     // SUB
accum = 8'h80;       // accum = -128 (2's complement)
data = 8'h01;        // data = 1 (2's complement)
# 1
check_outputs;

// testcase 3
# `strobe;
opcode = 3'b110;     // MUL
accum = 8'h07;       // accum = 7
data = 8'hFC;        // data = -4 (2's complement)
# 1
check_outputs;

// testcase 4
# `strobe;
opcode = 3'b011;     // SHIFT
accum = 8'h45;       // accum = 69
data = 8'h02;        // data = 2 (shift by 2)
# 1
check_outputs;

// testcase 5
# `strobe;
opcode = 3'b100;     // XOR
accum = 8'hA3;       // accum = -93 (2's complement)
data = 8'h5C;        // data = 92
# 1
check_outputs;

// testcase 6
# `strobe;
opcode = 3'b101;     // ABS
accum = 8'hF3;       // accum = -13 (2's complement)
data = 8'h00;        // data irrelevant
# 1
check_outputs;

// testcase 7
# `strobe;
opcode = 3'b111;     // FLIPSIGN
accum = 8'h06;       // accum = 6
data = 8'h00;        // data irrelevant
# 1
check_outputs;

// testcase 8
# `strobe;
opcode = 3'b000;     // PASSA
accum = 8'h9C;       // accum = -100 (2's complement)
data = 8'hFF;        // data irrelevant
# 1
check_outputs;

// testcase 9
# `strobe;
opcode = 3'b001;     // ADD
accum = 8'h33;       // accum = 51
data = 8'hCC;        // data = -52 (2's complement)
# 1
check_outputs;

// testcase 10
# `strobe;
opcode = 3'b010;     // SUB
accum = 8'h10;       // accum = 16
data = 8'h20;        // data = 32
# 1
check_outputs;

// testcase 11
# `strobe;
opcode = 3'b110;     // MUL
accum = 8'h0F;       // accum = 15
data = 8'h04;        // data = 4
# 1
check_outputs;

// testcase 12
# `strobe;
opcode = 3'b011;     // SHIFT
accum = 8'hF0;       // accum = -16 (2's complement)
data = 8'h02;        // shift by 2
# 1
check_outputs;

// testcase 13
# `strobe;
opcode = 3'b100;     // XOR
accum = 8'h5A;       // accum = 90
data = 8'hA5;        // data = -91 (2's complement)
# 1
check_outputs;

// testcase 14
# `strobe;
opcode = 3'b101;     // ABS
accum = 8'h80;       // accum = -128 (2's complement)
data = 8'h00;        // data irrelevant
# 1
check_outputs;

// testcase 15
# `strobe;
opcode = 3'b111;     // FLIPSIGN
accum = 8'h8F;       // accum = -113 (2's complement)
data = 8'h00;        // data irrelevant
# 1
check_outputs;

// testcase 16
# `strobe;
opcode = 3'b000;     // PASSA
accum = 8'h24;       // accum = 36
data = 8'h00;        // data irrelevant
# 1
check_outputs;

// testcase 17
# `strobe;
opcode = 3'b001;     // ADD
accum = 8'h7F;       // accum = 127
data = 8'h81;        // data = -127 (2's complement)
# 1
check_outputs;

// testcase 18
# `strobe;
opcode = 3'b010;     // SUB
accum = 8'h3F;       // accum = 63
data = 8'h40;        // data = 64
# 1
check_outputs;

// testcase 19
# `strobe;
opcode = 3'b110;     // MUL
accum = 8'h02;       // accum = 2
data = 8'h02;        // data = 2
# 1
check_outputs;

// testcase 20
# `strobe;
opcode = 3'b011;     // SHIFT
accum = 8'h7F;       // accum = 127
data = 8'h01;        // shift by 1
# 1
check_outputs;

//// testcase 21
//# `strobe;
//opcode = 3'b100;     // XOR
//accum = 8'hFF;       // accum = -1 (2's complement)
//data = 8'h01;        // data = 1
//# 1
//check_outputs;

//// testcase 22
//# `strobe;
//opcode = 3'b101;     // ABS
//accum = 8'h01;       // accum = 1
//data = 8'h00;        // data irrelevant
//# 1
//check_outputs;

//// testcase 23
//# `strobe;
//opcode = 3'b111;     // FLIPSIGN
//accum = 8'h01;       // accum = 1
//data = 8'h00;        // data irrelevant
//# 1
//check_outputs;

//// testcase 24
//# `strobe;
//opcode = 3'b000;     // PASSA
//accum = 8'hF0;       // accum = -16 (2's complement)
//data = 8'h00;        // data irrelevant
//# 1
//check_outputs;

//// testcase 25
//# `strobe;
//opcode = 3'b001;     // ADD
//accum = 8'h7E;       // accum = 126
//data = 8'h02;        // data = 2
//# 1
//check_outputs;

//// testcase 26
//# `strobe;
//opcode = 3'b010;     // SUB
//accum = 8'h01;       // accum = 1
//data = 8'h02;        // data = 2
//# 1
//check_outputs;

//// testcase 27
//# `strobe;
//opcode = 3'b110;     // MUL
//accum = 8'h0A;       // accum = 10
//data = 8'h0A;        // data = 10
//# 1
//check_outputs;

//// testcase 28
//# `strobe;
//opcode = 3'b011;     // SHIFT
//accum = 8'hFF;       // accum = -1 (2's complement)
//data = 8'h02;        // shift by 2
//# 1
//check_outputs;

//// testcase 29
//# `strobe;
//opcode = 3'b100;     // XOR
//accum = 8'hAA;       // accum = -86 (2's complement)
//data = 8'h55;        // data = 85
//# 1
//check_outputs;

//// testcase 30
//# `strobe;
//opcode = 3'b101;     // ABS
//accum = 8'h55;       // accum = 85
//data = 8'h00;        // data irrelevant
//# 1
//check_outputs;

//// testcase 31
//# `strobe;
//opcode = 3'b111;     // FLIPSIGN
//accum = 8'h88;       // accum = -120 (2's complement)
//data = 8'h00;        // data irrelevant
//# 1
//check_outputs;

//// testcase 32
//# `strobe;
//opcode = 3'b000;     // PASSA
//accum = 8'h00;       // accum = 0
//data = 8'h00;        // data irrelevant
//# 1
//check_outputs;

//// testcase 33
//# `strobe;
//opcode = 3'b001;     // ADD
//accum = 8'hFF;       // accum = -1 (2's complement)
//data = 8'h01;        // data = 1
//# 1
//check_outputs;

//// testcase 34
//# `strobe;
//opcode = 3'b010;     // SUB
//accum = 8'h00;       // accum = 0
//data = 8'hFF;        // data = -1 (2's complement)
//# 1
//check_outputs;

//// testcase 35
//# `strobe;
//opcode = 3'b110;     // MUL
//accum = 8'h03

  
end

task check_outputs ;
  begin
    $display("                           OPCODE     DATA      ACCUM  |  ALU_OUT         ZERO      OVERFLOW      PARITY      SIGN");
    $display("===============================================================================================================================");
    casez (opcode)
        `PASSA  : begin
                   $display("PASS ACCUM OPERATION:",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
        `ADD    : begin
                   $display("ADD OPERATION       :",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
        `SUB    : begin
                   $display("SUB OPERATION       :",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
        `SHIFT  : begin
                   $display("SHIFT OPERATION       :",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
        `XOR   :  begin
                   $display("XOR OPERATION       :",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
		`ABS    : begin
                   $display("ABS OPERATION       :",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
		`MUL    : begin
                   $display("MUL OPERATION       :",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
        `FLIPSIGN: begin
                   $display("FLIPSIGN OPERATION :",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
        default : begin
                   $display("UNKNOWN OPERATION   :",
                            "      %b     %b   %b  |   %b          %b          %b          %b          %b",
                            opcode, data, accum, alu_out, zero, overflow, parity, sign);
                  end
    endcase
    $display("");
  end
  endtask
  
  
  

endmodule
 
 

