`timescale 1ns / 1ps 
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2019/12/06 13:38:05
// Design Name: 
// Module Name: lab5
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

module lab9(
  // General system I/O ports
  input  clk,
  input  reset_n,
  input  [3:0] usr_btn,
  output [3:0] usr_led,

  // 1602 LCD Module Interface
  output LCD_RS,
  output LCD_RW,
  output LCD_E,
  output [3:0] LCD_D
  );

localparam [2:0] S_MAIN_IDLE = 3'b001, S_MAIN_CRACK = 3'b010,
			   S_MAIN_REST = 3'b011 ,S_MAIN_DISP = 3'b100,
			   S_MAIN_PREPARE = 3'b101,S_MAIN_CRACK2 = 3'b110;
//localparam PARALLEL_NUM = 10;
// Declare system variables
wire btn_level, btn_pressed;
reg  prev_btn_level;
reg [2:0] P, P_next;
reg [71:0] number;
reg [255:0] passwd_hash = 256'hbb421fa35db885ce507b0ef5c3f23cb09c62eb378fae3641c165bdf4c0272949;
reg [127:0] row_A = "Press button3 to";
reg [127:0] row_B = "start the crack!";
reg [71:0] ans;
reg [55:0] timer;
reg [26:0] sub_timer;

reg  load_i;
wire  out_en;
wire [255:0] out_hash;
wire [71:0] in_data;
wire done;

assign done =(out_hash == passwd_hash);

integer i, j;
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



debounce btn_db0(
  .clk(clk),
  .btn_input(usr_btn[3]),
  .btn_output(btn_level)
);

sha256 crack_core00(.clk(clk),.reset_n(reset_n),.load_i(load_i),.ready_o(out_en),.data_i(number),.data_o(out_hash));
//sha256 crack_core01(.clk(clk),.reset_n(reset_n),.load_i(load_i[1]),.ready_o(out_en[1]),.data_i(in_data[1]),.data_o(out_hash[1]));
//sha256 crack_core02(.clk(clk),.reset_n(reset_n),.load_i(load_i[2]),.ready_o(out_en[2]),.data_i(in_data[2]),.data_o(out_hash[2]));
//sha256 crack_core03(.clk(clk),.reset_n(reset_n),.load_i(load_i[3]),.ready_o(out_en[3]),.data_i(in_data[3]),.data_o(out_hash[3]));
//sha256 crack_core04(.clk(clk),.reset_n(reset_n),.load_i(load_i[4]),.ready_o(out_en[4]),.data_i(in_data[4]),.data_o(out_hash[4]));
//sha256 crack_core05(.clk(clk),.reset_n(reset_n),.load_i(load_i[5]),.ready_o(out_en[5]),.data_i(in_data[5]),.data_o(out_hash[5]));
//sha256 crack_core06(.clk(clk),.reset_n(reset_n),.load_i(load_i[6]),.ready_o(out_en[6]),.data_i(in_data[6]),.data_o(out_hash[6]));
//sha256 crack_core07(.clk(clk),.reset_n(reset_n),.load_i(load_i[7]),.ready_o(out_en[7]),.data_i(in_data[7]),.data_o(out_hash[7]));
//sha256 crack_core08(.clk(clk),.reset_n(reset_n),.load_i(load_i[8]),.ready_o(out_en[8]),.data_i(in_data[8]),.data_o(out_hash[8]));
//sha256 crack_core09(.clk(clk),.reset_n(reset_n),.load_i(load_i[9]),.ready_o(out_en[9]),.data_i(in_data[9]),.data_o(out_hash[9]));

//assign in_data =number;
//assign in_data[1] =  {number[63: 0], "1"};
//assign in_data[2] =  {number[63: 0], "2"};
//assign in_data[3] =  {number[63: 0], "3"};
//assign in_data[4] =  {number[63: 0], "4"};
//assign in_data[5] =  {number[63: 0], "5"};
//assign in_data[6] =  {number[63: 0], "6"};
//assign in_data[7] =  {number[63: 0], "7"};
// in_data[8] =  {number[63: 0], "8"};
//assign in_data[9] =  {number[63: 0], "9"};

reg carry;
reg [6:0] prepare_cnt;
always @(posedge clk) begin
  if (~reset_n) begin
    number <= 72'h303030303030303030;
    prepare_cnt<=0;
    carry <= 1;  
  end
  else if (P == S_MAIN_PREPARE && prepare_cnt<9 && number!="999999999") begin
      if (carry) begin
      
        if (number[prepare_cnt*8 +: 8] == 8'h39) begin
          number[prepare_cnt*8 +: 8] <= 8'h30;  
          carry <= 1;  
        end else begin
          number[prepare_cnt*8 +: 8] <= number[prepare_cnt*8 +: 8] + 1;  
          carry <= 0; 
        end
        
      end
        prepare_cnt <= prepare_cnt +1;
  end else if(P == S_MAIN_CRACK)begin
    carry <= 1;
    prepare_cnt<=0;
  end else if(P == S_MAIN_REST && number!="000000000" && number!="99999999") begin
  
    for (i = 0; i < 64; i = i + 8) begin
      if (carry) begin
        if (number[i +: 8] == 8'h30) begin  // 检查是否为 '0'
          number[i +: 8] <= 8'h39;  // 如果是 '0'，变为 '9'
          carry = 1;  // 继续借位
        end else begin
          number[i +: 8] <= number[i +: 8] - 1;  // 否则减 1
          carry = 0;  // 停止借位
        end
      end
    end
  end
end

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
assign usr_led = {out_en,P};

// ------------------------------------------------------------------------
// FSM 
always @(posedge clk) begin
  if (~reset_n)
    P <= S_MAIN_IDLE;
  else
    P <= P_next;
end

always @(*) begin // FSM next-state logic
  case (P)
    S_MAIN_IDLE:
      if (btn_pressed == 1) P_next = S_MAIN_CRACK;
      else P_next = S_MAIN_IDLE;
    S_MAIN_CRACK:
		 if(out_en && done)
		 	P_next = S_MAIN_REST;
		 else if(out_en && !done)
		 	P_next = S_MAIN_PREPARE;
		 else
		 	P_next = S_MAIN_CRACK;
	S_MAIN_PREPARE:
         if(prepare_cnt>=9)
	        P_next = S_MAIN_CRACK;//
	    else
	        P_next = S_MAIN_PREPARE;
	S_MAIN_REST:
		 P_next = S_MAIN_DISP;
    S_MAIN_DISP:
    	 P_next = S_MAIN_DISP;
    default:
      P_next = S_MAIN_IDLE;
  endcase
end
// End of FSM
// ------------------------------------------------------------------------

// ------------------------------------------------------------------------
// Timer logic
always @(posedge clk) begin
    if(~reset_n) begin
        timer<= 0;
        sub_timer<=0;
    end else if(sub_timer >= 100000000 && P!= S_MAIN_DISP)begin
        sub_timer<=0;
        timer<=timer+1;
    end else begin
        sub_timer<=sub_timer+1;
    end
end

// End of Timer logic
// ------------------------------------------------------------------------


always @(posedge clk) begin
	if (~reset_n)
		ans <= 0;
	else begin
		if(P == S_MAIN_IDLE)
			ans <= 0;
		else if(done)begin//
					ans <= number;
		end
	end
end


always @(posedge clk) begin
  if (~reset_n)
    load_i <= 0;
  else begin
  	if(P == S_MAIN_CRACK)
  		load_i <= 1'b1;
    else
        load_i <= 0;
  end  
end

// ------------------------------------------------------------------------
// LCD Display function.
always @(posedge clk) begin
  	if (~reset_n)begin
  		row_A <= "Press button3 to";
		row_B <= "start the crack!";
	end
  	else begin
  		if(P == S_MAIN_CRACK) begin
            row_A <= {"Pwd:", number,"   "}; 
			row_B[127:112] <= "T:";
			row_B[111:104] <= (timer[55:52]>9?"7":"0")+timer[55:52];
			row_B[103:96] <= (timer[51:48]>9?"7":"0")+timer[51:48];
			row_B[95:88] <= (timer[47:44]>9?"7":"0")+timer[47:44];
			row_B[87:80] <= (timer[43:40]>9?"7":"0")+timer[43:40];
			row_B[79:72] <= (timer[39:36]>9?"7":"0")+timer[39:36];
			row_B[71:64] <= (timer[35:32]>9?"7":"0")+timer[35:32];
			row_B[63:56] <= (timer[31:28]>9?"7":"0")+timer[31:28];
			row_B[55:48] <= (timer[27:24]>9?"7":"0")+timer[27:24];
			row_B[47:40] <= (timer[23:20]>9?"7":"0")+timer[23:20];
			row_B[39:32] <= (timer[19:16]>9?"7":"0")+timer[19:16];
			row_B[31:24] <= (timer[15:12]>9?"7":"0")+timer[15:12];
			row_B[23:16] <= (timer[11:8]>9?"7":"0")+timer[11:8];
			row_B[15:8] <= (timer[7:4]>9?"7":"0")+timer[7:4];
			row_B[7:0] <= (timer[3:0]>9?"7":"0")+timer[3:0];
			
  		end
  		else if(P == S_MAIN_DISP) begin
  		    row_A <= {"Pwd:", number,"   "};

		end
  	end
end
// End of the LCD display function
// ------------------------------------------------------------------------

endmodule

module debounce(
    input clk,
    input btn_input,
    output reg btn_output
    );
    reg [19:0] timer = 0;
    always@(posedge clk)begin
    if(btn_input == 1)
        timer <= timer + 1;
    else begin
        timer <= 0;
        btn_output = 0;
    end
    if(timer == 1_000_000)
        btn_output = 1;
    end
endmodule