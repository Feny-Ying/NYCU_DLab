`timescale 1ns / 1ps 
//////////////////////////////////////////////////////////////////////////////////
// Company: Dept. of Computer Science, National Chiao Tung University
// Engineer: Chun-Jen Tsai 
// 
// Create Date: 2018/12/11 16:04:41
// Design Name: 
// Module Name: lab9
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: A circuit that show the animation of a fish swimming in a seabed
//              scene on a screen through the VGA interface of the Arty I/O card.
// 
// Dependencies: vga_sync, clk_divider, sram 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module lab10( 
    input  clk,
    input  reset_n,
    input  [3:0] usr_btn,
    input  [3:0] usr_sw,
    output [3:0] usr_led,
    
    // VGA specific I/O ports
    output VGA_HSYNC,
    output VGA_VSYNC,
    output [3:0] VGA_RED,
    output [3:0] VGA_GREEN,
    output [3:0] VGA_BLUE
    );

// Declare system variables
reg  [31:0] fish1_clock;
reg  [31:0] fish1_vclock;
reg  [31:0] fish2_clock;
reg  [31:0] fish3_clock;
reg  [31:0] fish3_vclock;
wire [9:0]  pos_1;
wire [9:0]  posv_1;
wire [9:0]  pos_2;
wire [9:0]  pos_3;
wire [9:0]  posv_3;
wire        fish1_region;
wire        fish2_region;
wire        fish3_region;

// declare SRAM control signals
//background
wire [16:0] sram_addr;
wire [11:0] data_in;
wire [11:0] data_out;
wire        sram_we, sram_en;
//fish1
wire [16:0] sram_addr_1;
wire [11:0] data_in_1;
wire [11:0] data_out_1;
wire        sram_we_1, sram_en_1;
//fish2
wire [16:0] sram_addr_2;
wire [11:0] data_in_2;
wire [11:0] data_out_2;
wire        sram_we_2, sram_en_2;
//fish3
wire [16:0] sram_addr_3;
wire [11:0] data_in_3;
wire [11:0] data_out_3;
wire        sram_we_3, sram_en_3;

// General VGA control signals
wire vga_clk;         // 50MHz clock for VGA control
wire video_on;        // when video_on is 0, the VGA controller is sending
                      // synchronization signals to the display device.
  
wire pixel_tick;      // when pixel tick is 1, we must update the RGB value
                      // based for the new coordinate (pixel_x, pixel_y)
  
wire [9:0] pixel_x;   // x coordinate of the next pixel (between 0 ~ 639) 
wire [9:0] pixel_y;   // y coordinate of the next pixel (between 0 ~ 479)
  
reg  [11:0] rgb_reg;  // RGB value for the current pixel
reg  [11:0] rgb_next; // RGB value for the next pixel
  
// Application-specific VGA signals
reg  [17:0] pixel_addr;   //for backgroud
reg  [17:0] pixel_addr_f1;
reg  [17:0] pixel_addr_f2;
reg  [17:0] pixel_addr_f3;


// Declare the video buffer size
localparam VBUF_W = 320; // video buffer width
localparam VBUF_H = 240; // video buffer height

// Set parameters for the fish images
localparam FISH1_VPOS   = 32; // Vertical location of the fish_1 in the sea image.
localparam FISH2_VPOS   = 80; // Vertical location of the fish_2 in the sea image.

localparam FISH3_VPOS   = 150; // Vertical location of the fish_3 in the sea image.


localparam FISH1_W      = 64; // Width of the fish1.
localparam FISH1_H      = 32; // Height of the fish1.

localparam FISH2_W      = 64; // Width of the  fish2.
localparam FISH2_H      = 44; // Height of the fish2.

localparam FISH3_W      = 64; // Width of the fish3.
localparam FISH3_H      = 72; // Height of the fish3.

reg [17:0] fish1_addr[0:7];   // Address array for up to 8 fish1 images.
reg [17:0] fish2_addr[0:7];   // Address array for up to 8 fish2 images.
reg [17:0] fish3_addr[0:3];   // Address array for up to 8 fish3 images.

// Initializes the fish images starting addresses.
// Note: System Verilog has an easier way to initialize an array,
//       but we are using Verilog 2001 :(
initial begin
  fish1_addr[0] = 0;
  fish1_addr[1] = FISH1_W*FISH1_H;
  fish1_addr[2] = FISH1_W*FISH1_H*2;
  fish1_addr[3] = FISH1_W*FISH1_H*3;
  fish1_addr[4] = FISH1_W*FISH1_H*4;
  fish1_addr[5] = FISH1_W*FISH1_H*5;
  fish1_addr[6] = FISH1_W*FISH1_H*6;
  fish1_addr[7] = FISH1_W*FISH1_H*7;

  fish2_addr[0] = 0;
  fish2_addr[1] = FISH2_W*FISH2_H;
  fish2_addr[2] = FISH2_W*FISH2_H*2;
  fish2_addr[3] = FISH2_W*FISH2_H*3;
  fish2_addr[4] = FISH2_W*FISH2_H*4;
  fish2_addr[5] = FISH2_W*FISH2_H*5;
  fish2_addr[6] = FISH2_W*FISH2_H*6;
  fish2_addr[7] = FISH2_W*FISH2_H*7;

  fish3_addr[0] =  0;
  fish3_addr[1] =  FISH3_W*FISH3_H;
  fish3_addr[2] =  FISH3_W*FISH3_H*2;
  fish3_addr[3] =  FISH3_W*FISH3_H*3;
 // fish3_addr[4] =  FISH3_W*FISH3_H*4;
 // fish3_addr[5] =  FISH3_W*FISH3_H*5;
//  fish3_addr[6] =  FISH3_W*FISH3_H*6;
//  fish3_addr[7] =  FISH3_W*FISH3_H*7;
end


// Instiantiate the VGA sync signal generator
vga_sync vs0(
  .clk(vga_clk), .reset(~reset_n), .oHS(VGA_HSYNC), .oVS(VGA_VSYNC),
  .visible(video_on), .p_tick(pixel_tick),
  .pixel_x(pixel_x), .pixel_y(pixel_y)
);

clk_divider#(2) clk_divider0(
  .clk(clk),
  .reset(~reset_n),
  .clk_out(vga_clk)
);

// ------------------------------------------------------------------------
// The following code describes an initialized SRAM memory block that
// stores a 320x240 12-bit seabed image, plus two 64x32 fish images.
sram #(.DATA_WIDTH(12), .ADDR_WIDTH(18), .RAM_SIZE(VBUF_W*VBUF_H))
  ram0 (.clk(clk), .we(sram_we), .en(sram_en),
          .addr(sram_addr), .data_i(data_in), .data_o(data_out));

assign sram_we = usr_btn[3]; // In this demo, we do not write the SRAM. However, if
                             // you set 'sram_we' to 0, Vivado fails to synthesize
                             // ram0 as a BRAM -- this is a bug in Vivado.
assign sram_en = 1;          // Here, we always enable the SRAM block.
assign sram_addr = pixel_addr;
assign data_in = 12'h000; // SRAM is read-only so we tie inputs to zeros.

//fish1
sramfish1 #(.DATA_WIDTH(12), .ADDR_WIDTH(18), .RAM_SIZE(8*FISH1_W*FISH1_H))
  ram1 (.clk(clk), .we(sram_we_1), .en(sram_en_1),
          .addr(sram_addr_1), .data_i(data_in_1), .data_o(data_out_1));
          
assign sram_we_1 = usr_btn[3]; // In this demo, we do not write the SRAM. However, if
                             // you set 'sram_we' to 0, Vivado fails to synthesize
                             // ram0 as a BRAM -- this is a bug in Vivado.
assign sram_en_1 = 1;          // Here, we always enable the SRAM block.
assign sram_addr_1 = pixel_addr_f1;
assign data_in_1 = 12'h000; // SRAM is read-only so we tie inputs to zeros.

//fish2

sramfish2 #(.DATA_WIDTH(12), .ADDR_WIDTH(18), .RAM_SIZE(8*FISH2_W*FISH2_H))
  ram2 (.clk(clk), .we(sram_we_2), .en(sram_en_2),
          .addr1(sram_addr_2), .data_i1(data_in_2), .data_o1(data_out_2));
       
/*
sramfish2 #(.DATA_WIDTH(12), .ADDR_WIDTH(18), .RAM_SIZE(8*FISH2_W*FISH2_H+8*FISH3_W*FISH3_H))
  ram2 (.clk(clk), .en(sram_en), .we1(sram_we), .we2(sram_we),
          .addr1(sram_addr_f2), .data_i1(data_in), .data_o1(data_out_f2),
          .addr2(sram_addr_f3), .data_i2(data_in), .data_o2(data_out_f3));
    */      
assign sram_we_2 = usr_btn[3]; // In this demo, we do not write the SRAM. However, if
                             // you set 'sram_we' to 0, Vivado fails to synthesize
                             // ram0 as a BRAM -- this is a bug in Vivado.
assign sram_en_2 = 1;          // Here, we always enable the SRAM block.
assign sram_addr_2 = pixel_addr_f2;
assign data_in_2 = 12'h000; // SRAM is read-only so we tie inputs to zeros.



//fish3

sramfish3 #(.DATA_WIDTH(12), .ADDR_WIDTH(18), .RAM_SIZE(4*FISH3_W*FISH3_H))
  ram3 (.clk(clk), .we(sram_we_3), .en(sram_en_3),
          .addr(sram_addr_3), .data_i(data_in_3), .data_o(data_out_3));
          
          
assign sram_we_3 = usr_btn[3]; // In this demo, we do not write the SRAM. However, if
                             // you set 'sram_we' to 0, Vivado fails to synthesize
                             // ram0 as a BRAM -- this is a bug in Vivado.
assign sram_en_3 = 1;          // Here, we always enable the SRAM block.
assign sram_addr_3 = pixel_addr_f3;
assign data_in_3 = 12'h000; // SRAM is read-only so we tie inputs to zeros.
// End of the SRAM memory block.
// ------------------------------------------------------------------------


// VGA color pixel generator
assign {VGA_RED, VGA_GREEN, VGA_BLUE} = rgb_reg;

// ------------------------------------------------------------------------
// An animation clock for the motion of the fish, upper bits of the
// fish clock is the x position of the fish on the VGA screen.
// Note that the fish will move one screen pixel every 2^20 clock cycles,
// or 10.49 msec
//速度控制
assign pos_1 = fish1_clock[31:20]; // the x position of the right edge of the fish1 image
                                   // in the 640x480 VGA screen
assign posv_1 = fish1_vclock[31:22]; // the y position of the up edge of the fish3 image
                                    // in the 640x480 VGA screen
assign pos_2 = fish2_clock[31:20]; // the x position of the right edge of the fish2 image
                                    // in the 640x480 VGA screen
assign pos_3 = fish3_clock[31:20]; // the x position of the right edge of the fish3 image
                                    // in the 640x480 VGA screen
                                    
assign posv_3 = fish3_vclock[31:22]; // the y position of the up edge of the fish3 image
                                    // in the 640x480 VGA screen
                                    
reg face;
reg facev;
reg face2;
reg face3;
reg face3v;
/*
always @(posedge clk) begin

  if (~reset_n ) begin
    fish1_clock <= {FISH1_W+1,21'b111111111111111111111};
    face <= 1;
  end else if(face==1 )
    fish1_clock <= fish1_clock + 2;
  else if(face==0)
    fish1_clock <= fish1_clock - 2;
    
  if (fish1_clock[31:21] > VBUF_W  || fish1_clock[31:21]-FISH1_W <= 0) begin
        if(face==1)begin
         face<=0 ;
         fish1_clock <= {VBUF_W -1,21'b111111111111111111111};
        end else begin
         face<=1;
         fish1_clock <= {FISH1_W+1,21'b111111111111111111111};
         end
    end
    
    
end*/

wire mod;
assign  mod=usr_sw[0];



always @(posedge clk) begin

  if (~reset_n ) begin
    fish1_clock <= {FISH1_W+1,21'b111111111111111111111};
    face <= 1;
  end else if(face==1 && ~(fish1_clock[31:21] > VBUF_W) && usr_btn[0]==1)
    fish1_clock <= fish1_clock + 2;
  else if(face==0 && ~(fish1_clock[31:21]-FISH1_W <= 0) && usr_btn[2]==1)
    fish1_clock <= fish1_clock - 2;
    
  if (usr_btn[0]==1) begin
     face<=1 ;
  end else if(usr_btn[2]==1) begin
     face<=0;
  end
    
end


always @(posedge clk) begin

  if (~reset_n ) begin
    fish1_vclock[31:22] <= 1;
    facev <= 1;
  end else if(facev==1 && ~(fish1_vclock[31:22]+FISH1_H > VBUF_H) && usr_btn[1]==1)
    fish1_vclock <= fish1_vclock + 2;
  else if(facev==0 && ~(fish1_vclock[31:22] <= 0) && usr_btn[1]==1)
    fish1_vclock <= fish1_vclock - 2;
    
  if(mod) begin
    if (usr_btn[1]==1) begin
        facev<=0 ;
    end 
   end else begin
    if (usr_btn[1]==1) begin
        facev<=1 ;
    end 
   end 
   
end



always @(posedge clk) begin

  if (~reset_n ) begin
    fish2_clock <= {FISH2_W+1,21'b111111111111111111111};
    face2 <= 1;
  end else if(face2==1 )
    fish2_clock <= fish2_clock + 1;
  else if(face2==0)
    fish2_clock <= fish2_clock - 1;
    
  if (fish2_clock[31:21] > VBUF_W  || fish2_clock[31:21]-FISH2_W <= 0) begin
        if(face2==1)begin
         face2<=0 ;
         fish2_clock <= {VBUF_W -1,21'b111111111111111111111};
        end else begin
         face2<=1;
         fish2_clock <= {FISH2_W+1,21'b111111111111111111111};
         end
    end
end

/*
always @(posedge clk) begin
  if (~reset_n || fish2_clock[31:21] > VBUF_W + FISH2_W)
    fish2_clock <= 0;
  else
    fish2_clock <= fish2_clock + 1;
end
*/


always @(posedge clk) begin

  if (~reset_n ) begin
    fish3_clock <= {FISH3_W+1,21'b111111111111111111111};
    face3 <= 1;
  end else if(face3==1 )
    fish3_clock <= fish3_clock + 3;
  else if(face3==0)
    fish3_clock <= fish3_clock - 3;
    
  if (fish3_clock[31:21] > VBUF_W  || fish3_clock[31:21]-FISH3_W <= 0) begin
        if(face3==1)begin
         face3<=0 ;
         fish3_clock <= {VBUF_W -1,21'b111111111111111111111};
        end else begin
         face3<=1;
         fish3_clock <= {FISH3_W+1,21'b111111111111111111111};
         end
    end
    
    
end
/*
always @(posedge clk) begin
  if (~reset_n || fish3_clock[31:21] <= 0)
    fish3_clock <= {VBUF_W + FISH3_W,21'b111111111111111111111};
  else
    fish3_clock <= fish3_clock - 1;
end
*/


always @(posedge clk) begin

  if (~reset_n ) begin
    fish3_vclock[31:22] <= 1;
    face3v <= 1;
  end else if(face3v==1 )
    fish3_vclock <= fish3_vclock + 1;
  else if(face3v==0)
    fish3_vclock <= fish3_vclock - 1;
    
  if (fish3_vclock[31:22]+FISH3_H > VBUF_H  || fish3_vclock[31:22] <= 0) begin
        if(face3v==1)begin
         face3v<=0 ;
         fish3_vclock <= {VBUF_H - FISH3_H -1,22'b1111111111111111111111};
        end else begin
         face3v<=1;
         fish3_vclock[31:22] <= 1;
         end
    end
    
    
end


/*
always @(posedge clk) begin
  if (~reset_n || fish3_vclock[31:22] > VBUF_H + FISH3_H)
    fish3_vclock <= 0;
  else
    fish3_vclock <= fish3_vclock + 1;
end*/
// End of the animation clock code.
// ------------------------------------------------------------------------

// ------------------------------------------------------------------------
// Video frame buffer address generation unit (AGU) with scaling control
// Note that the width x height of the fish image is 64x32, when scaled-up
// on the screen, it becomes 128x64. 'pos' specifies the right edge of the
// fish image.
assign fish1_region =
           pixel_y >= (posv_1<<1) && pixel_y < (posv_1+FISH1_H)<<1 &&
           (pixel_x + 127) >= pos_1 && pixel_x < pos_1 + 1;
assign fish2_region =
           pixel_y >= (FISH2_VPOS<<1) && pixel_y < (FISH2_VPOS+FISH2_H)<<1 &&
           (pixel_x + 127) >= pos_2 && pixel_x < pos_2 + 1;
assign fish3_region =
           pixel_y >= (posv_3<<1) && pixel_y < (posv_3+FISH3_H)<<1 &&
           (pixel_x + 127) >= pos_3 && pixel_x < pos_3 + 1;
           
/*
assign fish_region_2 =
           pixel_y >= (pos_y_2<<1) && pixel_y < (pos_y_2+FISH_H_2)<<1 &&
           (pixel_x + 127) >= pos_2 && pixel_x < pos_2 + 1 ;
*/

always @ (posedge clk) begin
  if (~reset_n) begin
    pixel_addr  <= 0;
    pixel_addr_f1 <= 0;
    pixel_addr_f2 <= 0;
    pixel_addr_f3 <= 0;
  end else begin
  
    pixel_addr <= (pixel_y >> 1) * VBUF_W + (pixel_x >> 1);
    
    if (fish1_region && face==1)
        pixel_addr_f1 <= fish1_addr[fish1_clock[25:23]] +
                      ((pixel_y>>1)-posv_1)*FISH1_W +
                      ((pixel_x +(FISH1_W*2-1)-pos_1)>>1);
    else if(fish1_region && face==0)
        pixel_addr_f1 <= fish1_addr[fish1_clock[25:23]] +
                      ((pixel_y>>1)-posv_1)*(FISH1_W) +
                      ((-pixel_x +pos_1)>>1);
    else pixel_addr_f1 <= fish1_addr[0];  // top-left of frame 0, should be 0x0F0

    if (fish2_region && face2==1)
        pixel_addr_f2 <= fish2_addr[fish2_clock[25:23]] +
                      ((pixel_y>>1)-FISH2_VPOS)*FISH2_W +
                      ((pixel_x +(FISH2_W*2-1)-pos_2)>>1);
    else if(fish2_region && face2==0)
        pixel_addr_f2 <= fish2_addr[fish2_clock[25:23]] +
                      ((pixel_y>>1)-FISH2_VPOS)*FISH2_W +
                      ((-pixel_x + pos_2)>>1);
    else pixel_addr_f2 <= fish2_addr[0];
                          
 //   else pixel_addr_f2 <= fish2_addr[0];
    if (fish3_region && face3==1)
        pixel_addr_f3 <= fish3_addr[fish3_clock[25:23]] +
                      ((pixel_y>>1)-posv_3)*FISH3_W +
                      ((-pixel_x + pos_3)>>1);
    else if(fish3_region && face3==0)
        pixel_addr_f3 <= fish3_addr[fish3_clock[25:23]] +
                      ((pixel_y>>1)-posv_3)*FISH3_W +
                      ((pixel_x +(FISH3_W*2-1)-pos_3)>>1);
    else pixel_addr_f3 <= fish3_addr[0];
    /*
    pixel_addr <= fish_addr_2[fish_clock[25:23]]  +
                  ((pixel_y>>1)-pos_y_2)*FISH_W +
                  ((pixel_x +(FISH_W*2-1)-pos_2)>>1);
    */
    
 
  end
end
// End of the AGU code.
// ------------------------------------------------------------------------

// ------------------------------------------------------------------------
// Send the video data in the sram to the VGA controller
always @(posedge clk) begin
  if (pixel_tick) rgb_reg <= rgb_next;
end

//去背+顯示
always @(*) begin
  if (~video_on)
    rgb_next <= 12'h000; // Synchronization period, must set RGB values to zero.
  else if (data_out_1 != 12'h0f0)
    rgb_next <= data_out_1; 
  else if (data_out_2 != 12'h0f0)
    rgb_next <= data_out_2;
  else if (data_out_3 != 12'h0f0 && data_out_3 != 12'h000)
   rgb_next <= data_out_3;
  else
    rgb_next <= data_out;   // RGB value at (pixel_x, pixel_y)
end
// End of the video data display code.
// ------------------------------------------------------------------------


endmodule
