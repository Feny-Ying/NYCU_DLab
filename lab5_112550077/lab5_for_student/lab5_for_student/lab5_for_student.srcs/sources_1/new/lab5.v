module lab5(
  input clk,
  input reset_n,
  input [3:0] usr_btn,      // button 
  input [3:0] usr_sw,       // switches
  output [3:0] usr_led,     // led
  output LCD_RS,
  output LCD_RW,
  output LCD_E,
  output [3:0] LCD_D
);

// Assign LED to off
assign usr_led = 4'b0000; 


reg [127:0] row_A = "  2  |  8  |  2 "; 
reg [127:0] row_B = "  1  |  9  |  1 "; 


reg [26:0] cnt_column1;
reg [27:0] cnt_column2;
reg [26:0] cnt_column3;
reg [7:0] num_column1;
reg [7:0] num_column2;
reg [7:0] num_column3;
reg endgame = 0;
wire [3:0] de_sw;

wire logicflag;


check check_inst(
  .clk(clk),
  .reset_n(reset_n),
  .usr_sw(de_sw),
  .logic_flag(logicflag)
);
debounce sw1(.clk(clk), .reset_n(reset_n), .sw(usr_sw[0]),.sw_out(de_sw[0]));
debounce sw2(.clk(clk), .reset_n(reset_n), .sw(usr_sw[1]),.sw_out(de_sw[1]));
debounce sw3(.clk(clk), .reset_n(reset_n), .sw(usr_sw[2]),.sw_out(de_sw[2]));
debounce sw4(.clk(clk), .reset_n(reset_n), .sw(usr_sw[3]),.sw_out(de_sw[3]));

LCD_module lcd0(
  .clk(clk),
  .reset(~reset_n),
  .row_A(row_A),
  .row_B(row_B),
  .LCD_E(LCD_E),
  .LCD_RS(LCD_RS),
  .LCD_RW(LCD_RW),
  .LCD_D(LCD_D)
);


always @(posedge clk or negedge reset_n) begin
  if (~reset_n) begin
    row_A <= "  2  |  8  |  2 ";
    row_B <= "  1  |  9  |  1 ";
    cnt_column1 <= 0;
    cnt_column2 <= 0;
    cnt_column3 <= 0;
    num_column1 <= 49; 
    num_column2 <= 57; 
    num_column3 <= 49;
    endgame <= 0;
  end 
  else if (~logicflag && ~endgame) begin
    
    endgame <= 1;
    row_A <= "     ERROR      ";
    row_B <= "  game stopped  ";
  end 
  else if (~endgame) begin
    
    if (~de_sw[0] && ~(~de_sw[3] && ~de_sw[2] && ~de_sw[1])) begin
      
      if (de_sw[3]) begin
        
        if (cnt_column1 == 27'd100000000 - 1) begin
          num_column1 <= (num_column1 == 57) ? 49 : num_column1 + 1; 
          cnt_column1 <= 0;
        end else begin
          cnt_column1 <= cnt_column1 + 1;
          row_A[111:104] <= (num_column1 == 57) ? 49 : num_column1 + 1;
          row_B[111:104] <= num_column1;
        end
      end

      if (de_sw[2]) begin
       
        if (cnt_column2 == 28'd200000000 - 1) begin
          num_column2 <= (num_column2 == 49) ? 57 : num_column2 - 1; 
          cnt_column2 <= 0;
        end else begin
          cnt_column2 <= cnt_column2 + 1;
          row_A[63:56] <= (num_column2 == 49) ? 57 : num_column2 - 1;
          row_B[63:56] <= num_column2;
        end
      end

      if (de_sw[1]) begin
        
        if (cnt_column3 == 27'd100000000 - 1) begin
          num_column3 <= (num_column3 == 57) ? 49 : num_column3 + 1; 
          cnt_column3 <= 0;
        end else begin
          cnt_column3 <= cnt_column3 + 1;
          row_A[15:8] <= (num_column3 == 57) ? 49 : num_column3 + 1;
          row_B[15:8] <= num_column3;
        end
      end
    end
    
    
    if (~de_sw[3] && ~de_sw[2] && ~de_sw[1] && ~endgame) begin
      if (num_column1 == num_column3 && num_column1 == num_column2) begin
        row_A <= "    Jackpots!   ";
        row_B <= "    Game over   ";
        endgame <= 1;
      end else if (num_column1 != num_column3 && num_column1 != num_column2 && num_column2 != num_column3) begin
        row_A <= "    Loser!      ";
        row_B <= "    Game over   ";
        endgame <= 1;
      end else begin
        row_A <= "    Free Game!  ";
        row_B <= "    Game over   ";
        endgame <= 1;
      end
    end
  end
end

endmodule


module check(input clk, input reset_n, input [3:0] usr_sw, output logic_flag);

    reg error;
    reg pre_sw0;
    reg pre_sw1;
    reg pre_sw2;
    reg pre_sw3;

    always @(posedge clk) begin
        if (~reset_n) begin
            error <= 1;
            pre_sw0<=0;
            pre_sw1 <= 0;
            pre_sw2 <= 0;
            pre_sw3 <= 0;
        end else begin
            error <= 1; 
            
            if (usr_sw[0] && (~usr_sw[3] || ~usr_sw[2] || ~usr_sw[1])) begin
                error <= 0; 
            end 
            
            if (~usr_sw[0]) pre_sw0 <= 1;
            if (~usr_sw[1]) pre_sw1 <= 1;
            if (~usr_sw[2]) pre_sw2 <= 1;
            if (~usr_sw[3]) pre_sw3 <= 1;
            if (pre_sw0 && usr_sw[0]) error <= 0;
            if (pre_sw1 && usr_sw[1]) error <= 0;
            if (pre_sw2 && usr_sw[2]) error <= 0;
            if (pre_sw3 && usr_sw[3]) error <= 0;
        end
    end 
    assign logic_flag = error;
endmodule

module debounce(input clk, input reset_n, input sw, output reg sw_out);

    reg signal;
    reg pre_signal;
    reg [22:0] count;  

    always @(posedge clk) begin
        if (~reset_n) begin
            signal <= 0;
            pre_signal <= 0;
            count <= 0;
            sw_out <= 1;  
        end else begin
            signal <= sw;
            pre_signal <= signal;

            if (signal == pre_signal) begin
                if (count < 23'd2_000_000) begin  
                    count <= count + 1;
                end
            end else begin
                count <= 0;  
            end

            if (count == 23'd2_000_000) begin
                sw_out <= signal;  
            end
        end
    end
endmodule