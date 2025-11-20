`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2024/09/15 02:18:27
// Design Name: 
// Module Name: mmult
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module mmult(
  input  clk,                 // Clock signal.
  input  reset_n,             // Reset signal (negative logic).
  input  enable,              // Activation signal for matrix                              //   multiplication (tells the circuit                              //   that A and B are ready for use).
  input  [0:9*8-1] A_mat,     // A matrix.
  input  [0:9*8-1] B_mat,     // B matrix.

  output valid,               // Signals that the output is valid
                              //   to read.
  output reg [0:9*18-1] C_mat // The result of A x B.
);

reg temp;
reg [0:9*8-1]A;
reg [0:9*8-1]B;
reg [0:9*18-1] C;
integer count=0,sp=0;

assign valid=temp;

always @(posedge clk)begin

    if(~reset_n)begin
        A<=A_mat;
        B<=B_mat;
        temp<=0;
        count<=0;
        end
    else if(enable&&~valid)begin

        if (sp == 1) begin
         
            A <= A << 24;
            C_mat <= C_mat << 54;
            sp<=0;
            
        end
        
        if (sp == 0) begin
            
            C_mat[108:125] <= A[0:7] * B[0:7] + A[8:15] * B[24:31] + A[16:23] * B[48:55];
            C_mat[126:143] <= A[0:7] * B[8:15] + A[8:15] * B[32:39] + A[16:23] * B[56:63];
            C_mat[144:161] <= A[0:7] * B[16:23] + A[8:15] * B[40:47] + A[16:23] * B[64:71];
            sp<=1;
            count<=count+1;
            temp<= |(count==2);
        end
       
    end
end 

endmodule
