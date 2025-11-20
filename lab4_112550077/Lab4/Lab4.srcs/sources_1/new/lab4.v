`timescale 1ns / 1ps
module lab4(
  input  clk,            // System clock at 100 MHz
  input  reset_n,        // System reset signal, in negative logic
  input  [3:0] usr_btn,  // Four user pushbuttons
  output [3:0] usr_led   // Four yellow LEDs
);

assign usr_led = graycode & {4{PWM_out}};
wire [3:0]graycode;
wire PWM_out;
wire [3:0]de_btn;

debounce U0(.clk(clk),.reset_n(reset_n),.btn(usr_btn[0]),.btn_out(de_btn[0]));
debounce U1(.clk(clk),.reset_n(reset_n),.btn(usr_btn[1]),.btn_out(de_btn[1]));
debounce U2(.clk(clk),.reset_n(reset_n),.btn(usr_btn[2]),.btn_out(de_btn[2]));
debounce U3(.clk(clk),.reset_n(reset_n),.btn(usr_btn[3]),.btn_out(de_btn[3]));

PWM p(.clk(clk),.reset_n(reset_n),.inc(de_btn[2]),.dec(de_btn[3]),.PWM_out(PWM_out));
graycod_cycle gc(.clk(clk),.reset_n(reset_n),.inc(de_btn[1]),.dec(de_btn[0]),.graycode(graycode));

endmodule



module PWM(
    input clk,
    input reset_n,
    input inc,
    input dec,
    output wire PWM_out
);
    reg [23:0] duty [0:4]; 
    reg [23:0] cycle;      
    reg [2:0] count;       
    reg inc_locked;        
    reg dec_locked;       

    always @(posedge clk) begin
        if (~reset_n) begin
            duty[0] <= 24'd50_000;    
            duty[1] <= 24'd250_000;   
            duty[2] <= 24'd500_000;   
            duty[3] <= 24'd750_000;    
            duty[4] <= 24'd1_000_000;   
            inc_locked <= 0;
            dec_locked <= 0;
            cycle <= 0;
            count <= 0;
        end else begin
            if (cycle < 1_000_000 - 1) begin  
                cycle <= cycle + 1;
            end else begin
                cycle <= 0;  
            end
            
            if (inc && !inc_locked && count < 4) begin
                count <= count + 1;  
                inc_locked <= 1;      
            end
            if (dec && !dec_locked && count > 0) begin
                count <= count - 1;  
                dec_locked <= 1;      
            end
            
            
            if (!inc) inc_locked <= 0;
            if (!dec) dec_locked <= 0;
        end
    end
    
    assign PWM_out = (duty[count] > cycle) ? 1 : 0; 
endmodule


module graycod_cycle(
    input clk,
    input reset_n,
    input inc,
    input dec,
    output wire [3:0] graycode
);
    reg [3:0] gc_count;
    reg inc_locked;
    reg dec_locked;

    always @(posedge clk) begin
        if(~reset_n) begin
            gc_count <= 0;
            inc_locked <= 0;
            dec_locked <= 0;
        end else begin
           
            if(inc && !inc_locked && gc_count < 15) begin
                gc_count <= gc_count + 1;
                inc_locked <= 1;  
            end
           
            if(dec && !dec_locked && gc_count > 0) begin
                gc_count <= gc_count - 1;
                dec_locked <= 1;  
            end

            if(!inc) inc_locked <= 0;
            if(!dec) dec_locked <= 0;
        end
    end

    
    assign graycode[3] = gc_count[3];
    assign graycode[2] = gc_count[3] ^ gc_count[2];
    assign graycode[1] = gc_count[2] ^ gc_count[1];
    assign graycode[0] = gc_count[1] ^ gc_count[0];

endmodule

module debounce(input clk, input reset_n, input btn, output reg btn_out);

    reg signal;
    reg pre_signal;
    reg [22:0] count;  

    always @(posedge clk) begin
        if (~reset_n) begin
            signal <= 0;
            pre_signal <= 0;
            count <= 0;
            btn_out <= 0;  
        end else begin
            signal <= btn;
            pre_signal <= signal;

            if (signal == pre_signal) begin
                if (count < 23'd2_000_000) begin  
                    count <= count + 1;
                end
            end else begin
                count <= 0;  
            end

            if (count == 23'd2_000_000) begin
                btn_out <= signal;  
            end
        end
    end
endmodule


