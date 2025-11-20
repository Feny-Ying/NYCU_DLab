`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Dept. of Computer Science, National Chiao Tung University
// Engineer: Chun-Jen Tsai
// 
// Create Date: 2017/05/08 15:29:41
// Design Name: 
// Module Name: lab6
// Project Name: 
// Target Devices: 
// Tool Versions:
// Description: The sample top module of lab 6: sd card reader. The behavior of
//              this module is as follows
//              1. When the SD card is initialized, display a message on the LCD.
//                 If the initialization fails, an error message will be shown.
//              2. The user can then press usr_btn[2] to trigger the sd card
//                 controller to read the super block of the sd card (located at
//                 block # 8192) into the SRAM memory.
//              3. During SD card reading time, the four LED lights will be turned on.
//                 They will be turned off when the reading is done.
//              4. The LCD will then displayer the sector just been read, and the
//                 first byte of the sector.
//              5. Everytime you press usr_btn[2], the next byte will be displayed.
// 
// Dependencies: clk_divider, LCD_module, debounce, sd_card
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module lab8(
  // General system I/O ports
  input  clk,
  input  reset_n,
  input  [3:0] usr_btn,
  output [3:0] usr_led,

  // SD card specific I/O ports
  output spi_ss,
  output spi_sck,
  output spi_mosi,
  input  spi_miso,

  // 1602 LCD Module Interface
  output LCD_RS,
  output LCD_RW,
  output LCD_E,
  output [3:0] LCD_D,
  
  // tri-state LED
  output [3:0] rgb_led_r,
  output [3:0] rgb_led_g,
  output [3:0] rgb_led_b
);

localparam [2:0] S_MAIN_INIT = 3'b000, S_MAIN_IDLE = 3'b001,
                 S_MAIN_WAIT1 = 3'b010, S_MAIN_READ1 = 3'b011,
                 S_MAIN_DONE = 3'b100,S_MAIN_SHOW = 3'b101,
                 S_MAIN_WAIT2 = 3'b110, S_MAIN_READ2 = 3'b111;

// Declare system variables
wire btn_level, btn_pressed;
reg  prev_btn_level;
reg  [5:0] send_counter;
reg  [2:0] P, P_next;
reg  [9:0] sd_counter;
reg  [7:0] data_byte;
reg  [31:0] blk_addr;

//自訂變數
reg [3:0]red;
reg [3:0]blue;
reg [3:0]green;
reg [31:0] chunk;
reg [71:0] str_start;
reg [55:0] str_end;
reg [55:0] str_calc;
reg [3:0] r_ans_cnt=0;
reg [3:0] g_ans_cnt=0;
reg [3:0] b_ans_cnt=0;
reg [3:0] p_ans_cnt=0;
reg [3:0] y_ans_cnt=0;
reg [3:0] x_ans_cnt=0;
wire PWM_out;
reg[27:0] cnt;
reg [2:0] tmp=0;

reg  [127:0] row_A = "SD card cannot  ";
reg  [127:0] row_B = "be initialized! ";
reg  done_flag; // Signals the completion of reading one SD sector.

// Declare SD card interface signals
wire clk_sel;
wire clk_500k;
reg  rd_req;
reg  [31:0] rd_addr;
wire init_finished;
wire [7:0] sd_dout;
wire sd_valid;

// Declare the control/data signals of an SRAM memory block
wire [7:0] data_in;
wire [7:0] data_out;
wire [8:0] sram_addr;
wire       sram_we, sram_en;

assign clk_sel = (init_finished)? clk : clk_500k; // clock for the SD controller
assign usr_led = 4'h00;

PWM p(.clk(clk),.reset_n(reset_n),.PWM_out(PWM_out));

assign rgb_led_r= red & {4{PWM_out}};
assign rgb_led_b= blue & {4{PWM_out}};
assign rgb_led_g= green & {4{PWM_out}};



clk_divider#(200) clk_divider0(
  .clk(clk),
  .reset(~reset_n),
  .clk_out(clk_500k)
);

debounce btn_db0(
  .clk(clk),
  .btn_input(usr_btn[2]),
  .btn_output(btn_level)
);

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

sd_card sd_card0(
  .cs(spi_ss),
  .sclk(spi_sck),
  .mosi(spi_mosi),
  .miso(spi_miso),

  .clk(clk_sel),
  .rst(~reset_n),
  .rd_req(rd_req),
  .block_addr(rd_addr),
  .init_finished(init_finished),
  .dout(sd_dout),
  .sd_valid(sd_valid)
);

sram ram0(
  .clk(clk),
  .we(sram_we),
  .en(sram_en),
  .addr(sram_addr),
  .data_i(data_in),
  .data_o(data_out)
);

//
// Enable one cycle of btn_pressed per each button hit
//
always @(posedge clk) begin
  if (~reset_n)
    prev_btn_level <= 0;
  else
    prev_btn_level <= btn_level;
end

assign btn_pressed = (btn_level == 1 && prev_btn_level == 0)? 1 : 0;

// ------------------------------------------------------------------------
// The following code sets the control signals of an SRAM memory block
// that is connected to the data output port of the SD controller.
// Once the read request is made to the SD controller, 512 bytes of data
// will be sequentially read into the SRAM memory block, one byte per
// clock cycle (as long as the sd_valid signal is high).
assign sram_we = (P == S_MAIN_READ2);      //把原本的valid刪掉    // Write data into SRAM when sd_valid is high.
assign sram_en = 1;                 // Always enable the SRAM block.
assign data_in = sd_dout;           // Input data always comes from the SD controller.
assign sram_addr = sd_counter[8:0]; // Set the driver of the SRAM address signal.
// End of the SRAM memory block
// ------------------------------------------------------------------------

// ------------------------------------------------------------------------
// FSM of the SD card reader that reads the super block (512 bytes)
always @(posedge clk) begin
  if (~reset_n) begin
    P <= S_MAIN_INIT;
    done_flag <= 0;
   // r_ans_cnt<=3;
   // g_ans_cnt<=0;
   // b_ans_cnt<=0;
   // p_ans_cnt<=0;
    //y_ans_cnt<=0;
   // x_ans_cnt<=0;
  end else begin
    P <= P_next;
    if (P == S_MAIN_SHOW)
      done_flag <= 1;
    else if ( P == S_MAIN_IDLE)
      done_flag <= 0;
    else
      done_flag <= done_flag;
  end
end

always @(*) begin // FSM next-state logic
  case (P)
    S_MAIN_INIT: // wait for SD card initialization
      if (init_finished == 1) P_next = S_MAIN_IDLE;
      else P_next = S_MAIN_INIT;
    S_MAIN_IDLE: // wait for button click
      if (btn_pressed == 1) P_next = S_MAIN_WAIT1;
      else P_next = S_MAIN_IDLE;
    S_MAIN_WAIT1: // issue a rd_req to the SD controller until it's ready
      P_next = S_MAIN_READ1;
    S_MAIN_READ1: // wait for the input data to enter the SRAM buffer
      if(str_start == "DCL_START") P_next = S_MAIN_READ2;
      else if (sd_counter == 512) P_next = S_MAIN_WAIT1;
      else P_next = S_MAIN_READ1;
    S_MAIN_READ2:
      if(str_end == "DCL_END") P_next = S_MAIN_DONE;
      else if(sd_counter == 512) P_next = S_MAIN_WAIT2;
      else P_next = S_MAIN_READ2;
    S_MAIN_WAIT2:
      P_next = S_MAIN_READ2;
    S_MAIN_DONE:
        if(str_calc == "DCL_END") P_next = S_MAIN_SHOW;
     // else if(sd_counter == 512) P_next = S_MAIN_WAIT2;
      else P_next = S_MAIN_DONE;
    S_MAIN_SHOW:
      if (btn_pressed == 1) P_next = S_MAIN_IDLE;
    else P_next = S_MAIN_SHOW;
    default:
      P_next = S_MAIN_IDLE;
  endcase
end

// FSM output logic: controls the 'rd_req' and 'rd_addr' signals.
always @(*) begin
  rd_req = (P == S_MAIN_WAIT1) || (P == S_MAIN_WAIT2);
  rd_addr = blk_addr;
end




// FSM output logic: controls the 'sd_counter' signal.
// SD card read address incrementer
/*
always @(posedge clk) begin
  if (~reset_n || P == S_MAIN_WAIT1 || P == S_MAIN_WAIT2)begin
    sd_counter <= 0;
    cnt <= 0; 
  end else if (sd_valid == 1 && P == S_MAIN_READ1)
    sd_counter <= sd_counter + 1;
  else if (P == S_MAIN_DONE)begin
        if(cnt == 27'd100000000)begin
            sd_counter <= sd_counter + 1;
            cnt<=0;
        end else begin
            cnt<=cnt+1;
        end
  end
end
*/
always @(posedge clk) begin
  if (~reset_n) blk_addr <= 32'h2000;
  else if (P_next == S_MAIN_WAIT1 || P_next == S_MAIN_WAIT2) blk_addr <= blk_addr + 1; // In lab 6, change this line to scan all blocks
end


always @(posedge clk) begin
  if (~reset_n || P == S_MAIN_WAIT1 || P_next == S_MAIN_WAIT2 || (P == S_MAIN_READ2 && P_next == S_MAIN_DONE)||(P == S_MAIN_READ1 && P_next == S_MAIN_READ2))begin
    sd_counter <= 0;
    cnt <= 0; 
  end else if ((P == S_MAIN_READ1 || P == S_MAIN_READ2) && sd_valid )
    sd_counter <= sd_counter + 1;
  else if (P == S_MAIN_DONE)begin
        if(cnt == 28'd200000000)begin
            sd_counter <= sd_counter + 1;
            cnt<=0;
        end else begin
            cnt<=cnt+1;
        end
  end
end


//偵測start and end 更新chunk
always@(posedge clk) begin
    if(~reset_n)begin
        str_start <= 72'h0;
        str_end <= 56'h0;
        str_calc <= 56'h0;
    end else if(sd_valid && P == S_MAIN_READ1) begin
        str_start <= {str_start[63:0],sd_dout};
    end else if(sd_valid && P == S_MAIN_READ2) begin
        str_end <= {str_end[47:0],sd_dout};
    end else if( P == S_MAIN_DONE && cnt == 0) begin
        str_calc <= {str_calc[47:0],data_byte};
        chunk<={chunk[23:0],data_byte};
    end 
end



always @(posedge clk) begin
    if (~reset_n || P == S_MAIN_WAIT1)
        chunk <= 32'h00000000;  // -1 for DLAB_TAG(find TAG)
    else if (P == S_MAIN_DONE && sd_counter>3) begin
    
            if(str_calc[31:24]== "R" ||str_calc[31:24]== "r")begin
                red[3]<=1;
                green[3]<=0;
                blue[3]<=0;
            end else if (str_calc[31:24]== "G" ||str_calc[31:24]== "g")begin
                red[3]<=0;
                green[3]<=1;
                blue[3]<=0;
            end else if(str_calc[31:24]== "B" ||str_calc[31:24]== "b")begin
                red[3]<=0;
                green[3]<=0;
                blue[3]<=1;
            end else if(str_calc[31:24]== "Y" ||str_calc[31:24]== "y") begin
                red[3]  <=1;
                green[3]<=1;
                blue[3]<=0;
            end else if(str_calc[31:24]== "P" ||str_calc[31:24]== "p")begin
                red[3]  <=1;
                green[3]<=0;
                blue[3] <=1;
            end else begin
                red[3]  <=0;
                green[3]<=0;
                blue[3] <=0;
            end
            
            if(str_calc[23:16]== "R" ||str_calc[23:16]== "r")begin
                red[2]<=1;
                green[2]<=0;
                blue[2]<=0;
            end else if (str_calc[23:16]== "G" ||str_calc[23:16]== "g")begin
                red[2]<=0;
                green[2]<=1;
                blue[2]<=0;
            end else if(str_calc[23:16]== "B" ||str_calc[23:16]== "b")begin
                red[2]<=0;
                green[2]<=0;
                blue[2]<=1;
            end else if(str_calc[23:16]== "Y" ||str_calc[23:16]== "y") begin
                red[2]  <=1;
                green[2]<=1;
                blue[2]<=0;
            end else if(str_calc[23:16]== "P" ||str_calc[23:16]== "p")begin
                red[2]  <=1;
                green[2]<=0;
                blue[2] <=1;
            end else begin
                red[2]  <=0;
                green[2]<=0;
                blue[2] <=0;
            end
            
            if(str_calc[15:8]== "R" ||str_calc[15:8]== "r")begin
                red[1]<=1;
                green[1]<=0;
                blue[1]<=0;
            end else if (str_calc[15:8]== "G" ||str_calc[15:8]== "g")begin
                red[1]<=0;
                green[1]<=1;
                blue[1]<=0;
            end else if(str_calc[15:8]== "B" ||str_calc[15:8]== "b")begin
                red[1]<=0;
                green[1]<=0;
                blue[1]<=1;
            end else if(str_calc[15:8]== "Y" ||str_calc[15:8]== "y") begin
                red[1]  <=1;
                green[1]<=1;
                blue[1]<=0;
            end else if(str_calc[15:8]== "P" ||str_calc[15:8]== "p")begin
                red[1]  <=1;
                green[1]<=0;
                blue[1] <=1;
            end else begin
                red[1]  <=0;
                green[1]<=0;
                blue[1] <=0;
            end
            
            if(str_calc[7:0]=="R" ||str_calc[7:0]=="r")begin
                red[0]<=1;
                green[0]<=0;
                blue[0]<=0;
            end else if (str_calc[7:0]== "G" ||str_calc[7:0]== "g")begin
                red[0]<=0;
                green[0]<=1;
                blue[0]<=0;
            end else if(str_calc[7:0]== "B" ||str_calc[7:0]== "b")begin
                red[0]<=0;
                green[0]<=0;
                blue[0]<=1;
            end else if(str_calc[7:0]== "Y" ||str_calc[7:0]== "y") begin
                red[0]  <=1;
                green[0]<=1;
                blue[0]<=0;
            end else if(str_calc[7:0]== "P" ||str_calc[7:0]== "p")begin
                red[0]  <=1;
                green[0]<=0;
                blue[0] <=1;
            end else begin
                red[0]  <=0;
                green[0]<=0;
                blue[0] <=0;
            end
    end
end


always @(posedge clk)begin
    if(sd_valid && P == S_MAIN_READ2)begin
            if(sd_dout== 8'h52 ||sd_dout==8'h72)begin
                r_ans_cnt<=r_ans_cnt+1;
            end else if (sd_dout==8'h47 ||sd_dout==8'h67)begin
                g_ans_cnt<=g_ans_cnt+1;
            end else if(sd_dout==8'h42 ||sd_dout==8'h62)begin
                b_ans_cnt<=b_ans_cnt+1;
            end else if(sd_dout==8'h50 ||sd_dout==8'h70) begin
                p_ans_cnt<=p_ans_cnt+1;
            end else if(sd_dout ==8'h59 ||sd_dout==8'h79)begin
                y_ans_cnt<=y_ans_cnt+1;
            end else begin
                x_ans_cnt<=x_ans_cnt+1;
            end

    end
    
    if(tmp!=7 && P==S_MAIN_DONE)begin
        tmp <= tmp +1;
        x_ans_cnt<=x_ans_cnt-1;
    end
end



// FSM ouput logic: Retrieves the content of sram[] for display

//原本用來傳送儲存資料到lcd的code
always @(posedge clk) begin
  if (~reset_n) data_byte <= 8'b0;
  else if (sram_en &&  P == S_MAIN_DONE ) data_byte <= data_out;
end

// End of the FSM of the SD card reader
// ------------------------------------------------------------------------

// ------------------------------------------------------------------------
// LCD Display function.
always @(posedge clk) begin
  if (~reset_n) begin
    row_A = "SD card cannot  ";
    row_B = "be initialized! ";
  end else if (done_flag) begin
    row_A <= "RGBPYX          ";
  /*  row_B <= {
               ((r_ans_cnt > 9)? "7" : "0") + r_ans_cnt,
               ((g_ans_cnt > 9)? "7" : "0") + g_ans_cnt,
               ((b_ans_cnt > 9)? "7" : "0") + b_ans_cnt,
               ((p_ans_cnt > 9)? "7" : "0") + p_ans_cnt,
               ((y_ans_cnt > 9)? "7" : "0") + y_ans_cnt,
               ((x_ans_cnt > 9)? "7" : "0") + 1,
                "          " 
             };*/
    row_B[127:120]<= ((r_ans_cnt > 9)? "7" : "0") + r_ans_cnt;
    row_B[119:112]<= ((g_ans_cnt > 9)? "7" : "0") + g_ans_cnt;
    row_B[111:104]<= ((b_ans_cnt > 9)? "7" : "0") + b_ans_cnt;
    row_B[103:96]<= ((p_ans_cnt > 9)? "7" : "0") + p_ans_cnt;
    row_B[95:88]<= ((y_ans_cnt > 9)? "7" : "0") + y_ans_cnt;
    row_B[87:80]<= ((x_ans_cnt > 9)? "7" : "0") + x_ans_cnt;
    row_B[79:0]<="          ";        
  end
  else if (P == S_MAIN_IDLE) begin
    row_A <= "Hit BTN2 to read";
    row_B <= "the SD card ... ";
  end
  else if (P == S_MAIN_READ1) begin
    row_A <= "searching for   ";
    row_B <= "title           ";
  end
  else if (P == S_MAIN_DONE) begin
    row_A <= "calculating...  ";
    row_B <= "                ";
  end
end
// End of the LCD display function
// ------------------------------------------------------------------------

endmodule

module PWM(
    input clk,
    input reset_n,
    output wire PWM_out
);
    reg [23:0] duty; 
    reg [23:0] cycle;      
       

    always @(posedge clk) begin
        if (~reset_n) begin
            duty <= 24'd50_000;    
        end else begin
            if (cycle < 1_000_000 - 1) begin  
                cycle <= cycle + 1;
            end else begin
                cycle <= 0;  
            end
        end
    end
    
    assign PWM_out = (duty > cycle) ? 1 : 0; 
    
endmodule
/*
integer cnt

always @(posedge clk) begin
        if (~reset_n) begin
            cnt <= 0;    
        end else if(sd_valid && P == S_MAIN_READ2)begin
            if (cnt < 100_000_000+1) begin  
                cnt <= cnt + 1;
            end else begin
                cnt <= 0;  
            end
        end
    end
    
always @(posedge clk) begin
    if (sd_valid == 1 && P == S_MAIN_READ2)
        if(cnt==100_000_000)    sd_counter <= sd_counter + 1;
    end
end
*/
