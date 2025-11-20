`timescale 1ns / 1ps

`define PASSA    3'b000
`define ADD      3'b001
`define SUB      3'b010
`define SHIFT    3'b011
`define XOR      3'b100
`define ABS      3'b101
`define MUL      3'b110
`define FLIPSIGN 3'b111


module alu(
    // DO NOT modify the interface!
    // input signal
    input [7:0] accum,
    input [7:0] data,
    input [2:0] opcode,
    input reset,
    
    // result
    output   [7:0] alu_out,
    
    // PSW
    output zero,
    output overflow,
    output parity,
    output sign
    );
   reg [7:0] alu;
   reg temp;
   reg [7:0]tempdata;
   assign alu_out=alu;
    always @(*) begin
        if (reset) begin
            alu = 8'b0;  
        end else begin
            case (opcode)
                `PASSA: begin
                    alu = accum;
                    temp =0;
                end

                `ADD: begin
                    alu = accum + data;
                    
                   if ((accum[7] == data[7]) && (alu[7] != accum[7])) begin
                        temp = 1;        
                        if (accum[7] == 1) begin
                            alu = 8'b10000000;
                        end else begin
                            alu = 8'b01111111;
                        end
                    end else begin
                        temp =0;
                    end 
                end

                `SUB: begin
                    tempdata =(~data+1);
                    alu = accum +(~data+1);
                   
                   if ((accum[7] == tempdata[7]) && (alu[7] != accum[7])) begin
                        temp = 1;        
                        if (accum[7] == 1) begin
                            alu = 8'b10000000;
                        end else begin
                            alu = 8'b01111111;
                        end
                    end else begin
                        temp =0;
                    end

                end

                `SHIFT: begin
                    alu = $signed(accum) >>> data; 
                    temp =0;
                end

                `XOR: begin
                    alu = accum ^ data;  
                    temp =0;
                end

                `ABS: begin
                    if(accum == 8'b10000000) begin
                        alu = 8'b01111111;
                        temp =1;
                    end else if (accum[7] == 1) begin
                        alu = (~accum + 1);  
                        temp =0;
                    end else begin
                        alu = accum;  
                        temp =0;
                    end

                end

                `MUL: begin
                    alu ={{4{accum[3]}}, accum[3:0]}*{{4{data[3]}}, data[3:0]};        
                end

                `FLIPSIGN: begin
                    alu = (~accum + 1); 
                    temp =0;
                end

                default: begin
                    alu = 8'b0; 
                     temp =0;
                end
            endcase
        end
    end


    assign zero = (alu_out == 0);
    assign overflow = temp;
    assign parity = ^alu_out;  
    assign sign = alu_out[7];  


endmodule
