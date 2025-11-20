`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Dept. of Computer Science, National Chiao Tung University
// Engineer: Chun-Jen Tsai
// 
// Create Date: 2018/11/01 11:16:50
// Design Name: 
// Module Name: lab6
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: This is a sample circuit to show you how to initialize an SRAM
//              with a pre-defined data file. Hit BTN0/BTN1 let you browse
//              through the data.
// 
// Dependencies: LCD_module, debounce
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module lab6(
  // General system I/O ports
  input  clk,
  input  reset_n,
  input  [3:0] usr_btn,
  output [3:0] usr_led,
  input  uart_rx,
  output uart_tx,

  // 1602 LCD Module Interface
  output LCD_RS,
  output LCD_RW,
  output LCD_E,
  output [3:0] LCD_D
);

localparam [3:0] S_MAIN_ADDR = 3'b000,
                 S_MAIN_READ = 3'b001,
                 S_MAIN_COMPUTE = 3'b010,
                 S_MAIN_POOL_A = 3'b011,
                 S_MAIN_POOL_B = 3'b100,
                 S_MAIN_TRANSPOSE_B = 3'b101,
                 S_MAIN_MULTIPLY = 3'b110,
                 S_MAIN_SHOW = 3'b111,
                 S_MAIN_WAIT = 4'b1000;
localparam [1:0] S_UART_IDLE = 0, S_UART_WAIT = 1,
                 S_UART_SEND = 2, S_UART_INCR = 3;
localparam INIT_DELAY = 100_000; // 1 msec @ 100 MHz
localparam PROMPT_STR = 0;  // starting index of the prompt message
localparam PROMPT_LEN_A = 199; // length of the prompt message
localparam MEM_SIZE   = PROMPT_LEN_A;
// declare system variables
wire [1:0]  btn_level, btn_pressed;
reg  [1:0]  prev_btn_level;
reg  [2:0]  P, P_next;
reg  [1:0] Q, Q_next;
reg  [11:0] user_addr;
reg  [7:0]  user_data;
reg  [11:0] m_user_addr;
reg  [7:0]  m_user_data;
reg  [19:0] data_ans[0:24];
reg  [7:0]  A[0:48];
reg  [7:0]  B[0:48];
reg  [127:0] row_A, row_B;
reg [$clog2(MEM_SIZE):0] send_counter;
reg  [7:0] data[0:MEM_SIZE-1];
reg  [0:PROMPT_LEN_A*8-1] msg0 = {"The matrix operation result is:\015\012",
                                  "[00000,00000,00000,00000,00000]\015\012",
                                  "[00000,00000,00000,00000,00000]\015\012",
                                  "[00000,00000,00000,00000,00000]\015\012",
                                  "[00000,00000,00000,00000,00000]\015\012",
                                  "[00000,00000,00000,00000,00000]\015\012",8'h0 };
// declare SRAM control signals
wire [10:0] sram_addr;
wire [7:0]  data_in;
wire [7:0]  data_out;
wire        sram_we, sram_en;
wire [10:0] m_addr;
wire [7:0]  m_in;
wire [7:0]  m_out;
assign usr_led = 4'h00;
wire transmit;
wire received;
wire [7:0] rx_byte;
reg  [7:0] rx_temp;  // if recevied is true, rx_temp latches rx_byte for ONLY ONE CLOCK CYCLE!
wire [7:0] tx_byte;
wire [7:0] echo_key; // keystrokes to be echoed to the terminal
wire is_num_key;
wire is_receiving;
wire is_transmitting;
wire recv_error;
uart uart(
  .clk(clk),
  .rst(~reset_n),
  .rx(uart_rx),
  .tx(uart_tx),
  .transmit(transmit),
  .tx_byte(tx_byte),
  .received(received),
  .rx_byte(rx_byte),
  .is_receiving(is_receiving),
  .is_transmitting(is_transmitting),
  .recv_error(recv_error)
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
  
debounce btn_db0(
  .clk(clk),
  .btn_input(usr_btn[0]),
  .btn_output(btn_level[0])
);

debounce btn_db1(
  .clk(clk),
  .btn_input(usr_btn[1]),
  .btn_output(btn_level[1])
);

//
// Enable one cycle of btn_pressed per each button hit
//
always @(posedge clk) begin
  if (~reset_n)
    prev_btn_level <= 2'b00;
  else
    prev_btn_level <= btn_level;
end

assign btn_pressed = (btn_level & ~prev_btn_level);

// ------------------------------------------------------------------------
// The following code creates an initialized SRAM memory block that
// stores an 1024x8-bit unsigned numbers.
sram ram0(.clk(clk), .we(sram_we), .en(sram_en),
          .addr(sram_addr), .data_i(data_in), .data_o(data_out));

assign sram_we = usr_btn[3]; // In this demo, we do not write the SRAM. However,
                             // if you set 'we' to 0, Vivado fails to synthesize
                             // ram0 as a BRAM -- this is a bug in Vivado.
assign sram_en = (P == S_MAIN_ADDR || P == S_MAIN_READ); // Enable the SRAM block.
assign sram_addr = user_addr[11:0];
assign data_in = 8'b0; // SRAM is read-only so we tie inputs to zeros.
// End of the SRAM memory block.
// ------------------------------------------------------------------------
sram ram1(.clk(clk), .we(sram_we), .en(sram_en),
          .addr(m_addr), .data_i(m_in), .data_o(m_out));
assign m_in = 8'b0;
assign m_addr = m_user_addr[11:0];
// ------------------------------------------------------------------------
integer idx;
integer j;
reg [7:0] max_val;
reg [7:0] ans_val;
reg [7:0] ans_valB;
integer i, k, t; 
reg calc_check=0;
reg pooling_check_A=0;
reg pooling_check_B=0;
reg transform_check=0;
always @(posedge clk) begin
  if (~reset_n) begin
    for (idx = 0; idx < PROMPT_LEN_A; idx = idx + 1) data[idx] = msg0[idx*8 +: 8];
  end
  else if (P == S_MAIN_SHOW) begin
        
for(idx = 0; idx < 5; idx = idx + 1) begin
    for(j = 0; j < 5; j = j + 1) begin
        data[34 + j * 6 + idx * 33] <= ((data_ans[idx + 5 * j][19:16] > 9) ? "7" : "0") + data_ans[idx + 5 * j][19:16];
        data[35 + j * 6 + idx * 33] <= ((data_ans[idx + 5 * j][15:12] > 9) ? "7" : "0") + data_ans[idx + 5 * j][15:12];
        data[36 + j * 6 + idx * 33] <= ((data_ans[idx + 5 * j][11:8] > 9) ? "7" : "0") + data_ans[idx + 5 * j][11:8];
        data[37 + j * 6 + idx * 33] <= ((data_ans[idx + 5 * j][7:4] > 9) ? "7" : "0") + data_ans[idx + 5 * j][7:4];
        data[38 + j * 6 + idx * 33] <= ((data_ans[idx + 5 * j][3:0] > 9) ? "7" : "0") + data_ans[idx + 5 * j][3:0];
    end
end

    end
end


/////////////
// FSM of the main controller
always @(posedge clk) begin
  if (~reset_n) begin
    P <= S_MAIN_ADDR; // read samples at 000 first
  end
  else begin
    P <= P_next;
  end
end
wire read_finished;
wire com_finished;
reg [7:0] A_pooled[0:24]; // 存储池化后的矩阵 A' (5x5)
reg [7:0] B_pooled[0:24]; // 存储池化后的矩阵 B' (5x5)
reg [7:0] transform_B[0:24]; // 存储转置后的矩阵 B'

// 状态转移逻辑
always @(*) begin
    case (P)
        S_MAIN_ADDR: // 发送地址到 SRAM 
            P_next = S_MAIN_READ;

         S_MAIN_READ: // 从 SRAM 读取样本
            if (read_finished) 
                P_next = S_MAIN_POOL_A; // 改为先池化矩阵 A
            else 
                P_next = S_MAIN_READ;

        S_MAIN_POOL_A: // 对矩阵 A 进行 3x3 最大池化
            if(pooling_check_A) P_next = S_MAIN_POOL_B; // 转到池化矩阵 B
            else P_next = S_MAIN_POOL_A;

        S_MAIN_POOL_B: // 对矩阵 B 进行 3x3 最大池化
            if(pooling_check_B) P_next = S_MAIN_TRANSPOSE_B; // 转置矩阵 A
            else P_next = S_MAIN_POOL_B;
        S_MAIN_TRANSPOSE_B: // 转置池化后的矩阵 B
            if(transform_check) P_next = S_MAIN_COMPUTE; // 进入矩阵乘法
            else P_next = S_MAIN_TRANSPOSE_B;
        S_MAIN_COMPUTE: // 进行矩阵操作
            if (com_finished) 
                P_next = S_MAIN_SHOW; // 开始对矩阵 A 进行池化
            else 
                P_next = S_MAIN_COMPUTE;
        S_MAIN_SHOW: // 显示矩阵 C 的结果
            if (print_done) 
                P_next = S_MAIN_WAIT;
            else 
                P_next = S_MAIN_SHOW;

        S_MAIN_WAIT: // 等待按钮点击
            if (|btn_pressed == 1) 
                P_next = S_MAIN_ADDR; // 返回发送地址状态
            else 
                P_next = S_MAIN_WAIT;
    endcase
end

// 状态更新逻辑
always @(posedge clk) begin
    if (~reset_n) 
        P <= S_MAIN_ADDR; // 初始化状态
    else 
        P <= P_next;
end

// 3x3 最大池化逻辑对矩阵 A
always @(posedge clk) begin
    if (P == S_MAIN_POOL_A) begin
        for (i = 0; i < 25; i = i + 1) begin
            ans_val = 0; 
            // 确保每次池化都重置 max_val
            max_val = 0; 
            
            if (i < 5) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (A[i + j * 7] > max_val) ? A[i + j * 7] : max_val;
                    max_val = (A[i + j * 7 + 1] > max_val) ? A[i + j * 7 + 1] : max_val;
                    max_val = (A[i + j * 7 + 2] > max_val) ? A[i + j * 7 + 2] : max_val;                    
                    if (ans_val < max_val) ans_val = max_val;
                end
                A_pooled[i] = ans_val;
            end else if (i >= 5 && i < 10) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (A[i + j * 7 + 2] > max_val) ? A[i + j * 7 + 2] : max_val;
                    max_val = (A[i + j * 7 + 3] > max_val) ? A[i + j * 7 + 3] : max_val;
                    max_val = (A[i + j * 7 + 4] > max_val) ? A[i + j * 7 + 4] : max_val;
                    if (ans_val < max_val) ans_val = max_val;
                end
                A_pooled[i] = ans_val;
            end else if (i >= 10 && i < 15) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (A[i + j * 7 + 4] > max_val) ? A[i + j * 7 + 4] : max_val;
                    max_val = (A[i + j * 7 + 5] > max_val) ? A[i + j * 7 + 5] : max_val;
                    max_val = (A[i + j * 7 + 6] > max_val) ? A[i + j * 7 + 6] : max_val;
                    if (ans_val < max_val) ans_val = max_val;
                end
                A_pooled[i] = ans_val;
            end else if (i >= 15 && i < 20) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (A[i + j * 7 + 6] > max_val) ? A[i + j * 7 + 6] : max_val;
                    max_val = (A[i + j * 7 + 7] > max_val) ? A[i + j * 7 + 7] : max_val;
                    max_val = (A[i + j * 7 + 8] > max_val) ? A[i + j * 7 + 8] : max_val;
                    if (ans_val < max_val) ans_val = max_val;
                end
                A_pooled[i] = ans_val;
            end else if (i >= 20 && i < 25) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (A[i + j * 7 + 8] > max_val) ? A[i + j * 7 + 8] : max_val;
                    max_val = (A[i + j * 7 + 9] > max_val) ? A[i + j * 7 + 9] : max_val;
                    max_val = (A[i + j * 7 + 10] > max_val) ? A[i + j * 7 + 10] : max_val;
                    if (ans_val < max_val) ans_val = max_val;
                end
                A_pooled[i] = ans_val;
            end
        end
        pooling_check_A <= 1; // 标记矩阵 A 已完成池化
    end else begin
        pooling_check_A <= 0;  // 其他状态重置 pooling_check_A
    end
end

// 3x3 最大池化逻辑对矩阵 B
always @(posedge clk) begin
    if (P == S_MAIN_POOL_B) begin
        for (i = 0; i < 25; i = i + 1) begin
            ans_valB = 0; 
            max_val = 0; // 确保每次池化都重置 max_val
            
            if (i < 5) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (B[i + j * 7] > max_val) ? B[i + j * 7] : max_val;
                    max_val = (B[i + j * 7 + 1] > max_val) ? B[i + j * 7 + 1] : max_val;
                    max_val = (B[i + j * 7 + 2] > max_val) ? B[i + j * 7 + 2] : max_val;                    
                    if (ans_valB < max_val) ans_valB = max_val;
                end
                B_pooled[i] = ans_valB;
            end else if (i >= 5 && i < 10) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (B[i + j * 7 + 2] > max_val) ? B[i + j * 7 + 2] : max_val;
                    max_val = (B[i + j * 7 + 3] > max_val) ? B[i + j * 7 + 3] : max_val;
                    max_val = (B[i + j * 7 + 4] > max_val) ? B[i + j * 7 + 4] : max_val;
                    if (ans_valB < max_val) ans_valB = max_val;
                end
                B_pooled[i] = ans_valB;
            end else if (i >= 10 && i < 15) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (B[i + j * 7 + 4] > max_val) ? B[i + j * 7 + 4] : max_val;
                    max_val = (B[i + j * 7 + 5] > max_val) ? B[i + j * 7 + 5] : max_val;
                    max_val = (B[i + j * 7 + 6] > max_val) ? B[i + j * 7 + 6] : max_val;
                    if (ans_valB < max_val) ans_valB = max_val;
                end
                B_pooled[i] = ans_valB;
            end else if (i >= 15 && i < 20) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (B[i + j * 7 + 6] > max_val) ? B[i + j * 7 + 6] : max_val;
                    max_val = (B[i + j * 7 + 7] > max_val) ? B[i + j * 7 + 7] : max_val;
                    max_val = (B[i + j * 7 + 8] > max_val) ? B[i + j * 7 + 8] : max_val;
                    if (ans_valB < max_val) ans_valB = max_val;
                end
                B_pooled[i] = ans_valB;
            end else if (i >= 20 && i < 25) begin
                for (j = 0; j < 3; j = j + 1) begin
                    max_val = (B[i + j * 7 + 8] > max_val) ? B[i + j * 7 + 8] : max_val;
                    max_val = (B[i + j * 7 + 9] > max_val) ? B[i + j * 7 + 9] : max_val;
                    max_val = (B[i + j * 7 + 10] > max_val) ? B[i + j * 7 + 10] : max_val;
                    if (ans_valB < max_val) ans_valB = max_val;
                end
                B_pooled[i] = ans_valB;
            end
        end
        pooling_check_B <= 1; // 标记矩阵 B 已完成池化
    end else begin
        pooling_check_B <= 0; // 其他状态重置 pooling_check_B
    end
end

//轉至矩陣
always @(posedge clk) begin
    if (P == S_MAIN_TRANSPOSE_B) begin
        for (t = 0; t < 5; t = t + 1) begin
            transform_B[5 * t] <= B_pooled[t];
            transform_B[5 * t + 1] <= B_pooled[5 + t];
            transform_B[5 * t + 2] <= B_pooled[10 + t];
            transform_B[5 * t + 3] <= B_pooled[15 + t];
            transform_B[5 * t + 4] <= B_pooled[20 + t];
        end
        
        transform_check <= 1; 
    end else begin
        transform_check <= 0;  // 其他状态重置 transform_check
    end
end




// FSM ouput logic: Fetch the data bus of sram[] for display
always @(posedge clk) begin
  if (~reset_n) user_data <= 8'b0;
  else if (sram_en && !sram_we) user_data <= data_out;
end
always @(posedge clk) begin
  if (~reset_n) m_user_data <= 8'b0;
  else if (sram_en && !sram_we) m_user_data <= m_out;
end
// End of the main controller
// ------------------------------------------------------------------------
reg [7:0]read_counter;
//reg [4:0]com;
wire [8:0]com;
reg [5:0]com_counter;

assign com = com_counter*7;
always @(posedge clk) begin
    if(~reset_n)begin
        m_user_addr <=0;
        read_counter<=0;
       // com<=0;
        com_counter<=0;
    end
    if(P==S_MAIN_READ)begin
    if (read_counter%2==1) m_user_addr = (m_user_addr < 2048)? m_user_addr + 1 : m_user_addr; 
    else begin//這裡有改33->99  -17 -> -50
        if(read_counter<99) A[m_user_addr-1] = m_user_data;
        else B[m_user_addr-50] = m_user_data;
    end
    read_counter<=read_counter+1;
    end
    if(P==S_MAIN_COMPUTE)begin
        m_user_addr<=0;
        read_counter <=0;
      if (com_counter < 5) begin // 处理 5*5 矩阵
        data_ans[com]     <= A[com]     * transform_B[0]   + A[com + 1] * transform_B[5]   + A[com + 2] * transform_B[10] + A[com + 3] * transform_B[15] + A[com + 4] * transform_B[20]; 
        data_ans[com + 1] <= A[com]     * transform_B[1]   + A[com + 1] * transform_B[6]   + A[com + 2] * transform_B[11] + A[com + 3] * transform_B[16] + A[com + 4] * transform_B[21];
        data_ans[com + 2] <= A[com]     * transform_B[2]   + A[com + 1] * transform_B[7]   + A[com + 2] * transform_B[12] + A[com + 3] * transform_B[17] + A[com + 4] * transform_B[22];
        data_ans[com + 3] <= A[com]     * transform_B[3]   + A[com + 1] * transform_B[8]   + A[com + 2] * transform_B[13] + A[com + 3] * transform_B[18] + A[com + 4] * transform_B[23];
        data_ans[com + 4] <= A[com]     * transform_B[4]   + A[com + 1] * transform_B[9]   + A[com + 2] * transform_B[14] + A[com + 3] * transform_B[19] + A[com + 4] * transform_B[24];
         
        end
       com_counter <= com_counter+1;
    end
    if(P==S_MAIN_SHOW) com_counter<=0;
end
assign com_finished = (com_counter==5)? 1:0;
//assign read_finished = 1;
assign read_finished = (read_counter>=196)? 1:0;
// ------------------------------------------------------------------------
// The following code updates the 1602 LCD text messages.
always @(posedge clk) begin
  if (~reset_n) begin
    row_A <= "Data at [0x---] ";
  end
  else if (P == S_MAIN_SHOW) begin
    row_A[39:32] <= ((user_addr[11:08] > 9)? "7" : "0") + user_addr[11:08];
    row_A[31:24] <= ((user_addr[07:04] > 9)? "7" : "0") + user_addr[07:04];
    row_A[23:16] <= ((user_addr[03:00] > 9)? "7" : "0") + user_addr[03:00];
  end
end
reg [6:0]temp_counter=0;
always @(posedge clk) begin
  if (~reset_n) begin
    row_B <= "is equal to 0x--";
  end
  else if (P == S_MAIN_SHOW) begin
    row_B[15:08] <= ((user_data[7:4] > 9)? "7" : "0") + user_data[7:4];
    row_B[07: 0] <= ((user_data[3:0] > 9)? "7" : "0") + user_data[3:0];
  end
end
// End of the 1602 LCD text-updating code.
// ------------------------------------------------------------------------

// ------------------------------------------------------------------------
// The circuit block that processes the user's button event.
always @(posedge clk) begin
  if (~reset_n)begin
    user_addr <= 12'h000;
 
  end
  else if (btn_pressed[1])
    user_addr <= (user_addr < 2048)? user_addr + 1 : user_addr;

  else if (btn_pressed[0])
    user_addr <= (user_addr > 0)? user_addr - 1 : user_addr;
end
// End of the user's button control.
// ------------------------------------------------------------------------
assign print_enable = (P == S_MAIN_COMPUTE && P_next == S_MAIN_SHOW) ;//«Ý½T»{
assign print_done = (tx_byte == 8'h0 || send_counter==197);

always @(posedge clk) begin
  if (~reset_n) Q <= S_UART_IDLE;
  else Q <= Q_next;
end

always @(*) begin // FSM next-state logic
  case (Q)
    S_UART_IDLE: // wait for the print_string flag
      if (print_enable) Q_next = S_UART_WAIT;
      else Q_next = S_UART_IDLE;
    S_UART_WAIT: // wait for the transmission of current data byte begins
      if (is_transmitting == 1) Q_next = S_UART_SEND;
      else Q_next = S_UART_WAIT;
    S_UART_SEND: // wait for the transmission of current data byte finishes
      if (is_transmitting == 0) Q_next = S_UART_INCR; // transmit next character
      else Q_next = S_UART_SEND;
    S_UART_INCR:
      if (tx_byte == 8'h0) Q_next = S_UART_IDLE; // string transmission ends
      else Q_next = S_UART_WAIT;
  endcase
end

assign transmit = (Q_next == S_UART_WAIT || print_enable);
assign tx_byte  =  data[send_counter];
always @(posedge clk) begin
  case (P_next)
    S_MAIN_ADDR: send_counter <= PROMPT_STR;
    default: send_counter <= send_counter + (Q_next == S_UART_INCR);
  endcase
end
always @(posedge clk) begin
  rx_temp <= (received)? rx_byte : 8'h0;
end
endmodule