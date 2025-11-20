module sha256(

	input clk,
	input reset_n,
	input load_i,		///the signal to start the circuit
	output reg ready_o,	///the signal to indicate that the calculation is done.

	input [71:0] data_i,  ///input is an 9 bytes number
	output reg [255:0] data_o 
);	
localparam [2:0] S_MAIN_IDLE = 0, S_MAIN_PREPROCESS = 1,
			     S_MAIN_CALCULATE = 2 ,S_MAIN_DONE = 3, 
			     S_MAIN_output = 4;
  
reg [511:0]sha256;
reg pre;
reg [31:0] w[63:0];
reg [1:0] P, P_next;
reg [6:0] round;//進行64次運算
reg [31:0] h0,h1,h2,h3,h4,h5,h6,h7;
reg [31:0] k;
reg [31:0] a,b,c,d,e,f,g,h;
reg [31:0] T1,T2;
wire pre_flag;
reg[7:0]pre_cnt=0;
integer i,j;

assign pre_flag = (pre_cnt==64);


// ------------------------------------------------------------------------
// FSM 
always @(posedge clk) begin
  if (~reset_n) begin
    P <= S_MAIN_IDLE;
  end
  else begin
    P <= P_next;
  end
end

always @(*) begin // FSM next-state logic
  case (P)
    S_MAIN_IDLE:
      	if (load_i) P_next = S_MAIN_PREPROCESS;
      	else P_next = S_MAIN_IDLE;
    S_MAIN_PREPROCESS:
        if (pre_flag) P_next = S_MAIN_CALCULATE;
      	else P_next = S_MAIN_PREPROCESS;
	S_MAIN_CALCULATE:
		if(round >= 64) P_next = S_MAIN_DONE;
		else P_next = S_MAIN_CALCULATE;
    S_MAIN_DONE:
    	P_next = S_MAIN_IDLE;
    default:
      	P_next = S_MAIN_IDLE;
  endcase
end
// End of FSM
// ------------------------------------------------------------------------

always @(posedge clk) begin
	if(P == S_MAIN_DONE)
		ready_o <= 1;
	else
		ready_o <= 0;
end

always @(posedge clk) begin
	if(!reset_n)
		pre <= 0;
	else if(P == S_MAIN_IDLE)
		pre <= 0;
	else if(P == S_MAIN_CALCULATE && pre == 0)
		pre <= 1;
	else if(P == S_MAIN_CALCULATE && pre == 1)
		pre <= 0;
	else
		pre <= pre;
end

always @(posedge clk) begin
	if(!reset_n)
		round <= 0;
	else if(P == S_MAIN_IDLE)
		round <= 0;
	else if(P == S_MAIN_CALCULATE && pre == 1)
		round <= round + 1;
	else
		round <= round;
end

// ------------------------------------------------------------------------
// sha256 algorithm
always @ (posedge clk) begin
if(P==S_MAIN_IDLE) begin
   sha256[511:440] <= data_i;       

   sha256[439] <= 1'b1;              

   sha256[438:64] <= 375'b0;        

   sha256[63:0] <= 64'd72;
   end              
end


wire [31:0] s0 = {w[pre_cnt-15][6:0], w[pre_cnt-15][31:7]} ^
                 {w[pre_cnt-15][17:0], w[pre_cnt-15][31:18]} ^
                 (w[pre_cnt-15]>>3);


wire [31:0] s1 = {w[pre_cnt-2][16:0], w[pre_cnt-2][31:17]} ^
                 {w[pre_cnt-2][18:0], w[pre_cnt-2][31:19]} ^
                 (w[pre_cnt-2]>>10);
                 
always @(posedge clk) begin
    if (~reset_n) begin
        pre_cnt <= 0;
        for(i=0;i<64;i=i+1)
		  w[i] <= 0;
    end else if (P == S_MAIN_PREPROCESS && pre_cnt < 64) begin
        if (pre_cnt < 16) begin
            w[pre_cnt] <= sha256[(511 - pre_cnt * 32) -: 32];
        end else begin
            w[pre_cnt] <= w[pre_cnt-16] + s0 + w[pre_cnt-7] + s1;
        end
        pre_cnt <= pre_cnt + 1;
    end else if (P == S_MAIN_CALCULATE) begin
        pre_cnt <= 0;
    end
end

//循環運算

wire [31:0] sigma0 = {a[1:0], a[31:2]} ^ {a[12:0], a[31:13]} ^ {a[21:0], a[31:22]};

wire [31:0] sigma1 = {e[5:0], e[31:6]} ^ {e[10:0], e[31:11]} ^ {e[24:0], e[31:25]};

wire [31:0] ch = (e & f) ^ (~e & g);

wire [31:0] maj = (a & b) ^ (a & c) ^ (b & c);

always @(posedge clk) begin
	if (~reset_n)begin
			a <= 0;
			b <= 0;
			c <= 0;
			d <= 0;
			e <= 0;
			f <= 0;
			g <= 0;
			h <= 0;
	end
	else begin
		if(P == S_MAIN_IDLE) begin
			a <= 0;
			b <= 0;
			c <= 0;
			d <= 0;
			e <= 0;
			f <= 0;
			g <= 0; 
			h <= 0;
		end
		else if(P == S_MAIN_PREPROCESS)begin
			a <= h0;
			b <= h1;
			c <= h2;
			d <= h3;
			e <= h4;
			f <= h5;
			g <= h6;
			h <= h7;
		end
		else if(P == S_MAIN_CALCULATE && pre == 0 && round < 64)begin
				T1 <= h + sigma1 + ch + k + w[round];
				T2 <= sigma0 + maj;
		end else if(P == S_MAIN_CALCULATE && pre == 1 && round < 64)begin
			h <= g;
            g <= f;
            f <= e;
            e <= d + T1;
            d <= c;
            c <= b;
            b <= a;
            a <= T1 + T2;
		end
	end
end


always @(posedge clk) begin
		if(P == S_MAIN_IDLE) begin
			h0 <= 32'h6a09e667;
            h1 <= 32'hbb67ae85;
            h2 <= 32'h3c6ef372;
            h3 <= 32'ha54ff53a;
            h4 <= 32'h510e527f;
            h5 <= 32'h9b05688c;
            h6 <= 32'h1f83d9ab;
            h7 <= 32'h5be0cd19;
		end
		if(P==S_MAIN_CALCULATE && P_next==S_MAIN_DONE) begin
			h0 <=  h0+a;
			h1 <=  h1+b;
			h2 <=  h2+c;
			h3 <=  h3+d;
			h4 <=  h4+e;
			h5 <=  h5+f;
			h6 <=  h6+g;
			h7 <=  h7+h;
		end
end

always @(posedge clk) begin
	if (~reset_n)begin
		data_o <= 0;
	end
	else begin
//		if(P == S_MAIN_IDLE)
//			data_o <= 0;
//		else 
		if(P == S_MAIN_DONE) begin
		    data_o={h0,h1,h2,h3,h4,h5,h6,h7};
		end
	end
end


always @(round)
begin
   case(round)
         0:  k = 32'h428a2f98;
         1:  k = 32'h71374491;
         2:  k = 32'hb5c0fbcf;
         3:  k = 32'he9b5dba5;
         4:  k = 32'h3956c25b;
         5:  k = 32'h59f111f1;
         6:  k = 32'h923f82a4;
         7:  k = 32'hab1c5ed5;
         8:  k = 32'hd807aa98;
         9:  k = 32'h12835b01;
         10: k = 32'h243185be;
         11: k = 32'h550c7dc3;
         12: k = 32'h72be5d74;
         13: k = 32'h80deb1fe;
         14: k = 32'h9bdc06a7;
         15: k = 32'hc19bf174;
         16: k = 32'he49b69c1;
         17: k = 32'hefbe4786;
         18: k = 32'h0fc19dc6;
         19: k = 32'h240ca1cc;
         20: k = 32'h2de92c6f;
         21: k = 32'h4a7484aa;
         22: k = 32'h5cb0a9dc;
         23: k = 32'h76f988da;
         24: k = 32'h983e5152;
         25: k = 32'ha831c66d;
         26: k = 32'hb00327c8;
         27: k = 32'hbf597fc7;
         28: k = 32'hc6e00bf3;
         29: k = 32'hd5a79147;
         30: k = 32'h06ca6351;
         31: k = 32'h14292967;
         32: k = 32'h27b70a85;
         33: k = 32'h2e1b2138;
         34: k = 32'h4d2c6dfc;
         35: k = 32'h53380d13;
         36: k = 32'h650a7354;
         37: k = 32'h766a0abb;
         38: k = 32'h81c2c92e;
         39: k = 32'h92722c85;
         40: k = 32'ha2bfe8a1;
         41: k = 32'ha81a664b;
         42: k = 32'hc24b8b70;
         43: k = 32'hc76c51a3;
         44: k = 32'hd192e819;
         45: k = 32'hd6990624;
         46: k = 32'hf40e3585;
         47: k = 32'h106aa070;
         48: k = 32'h19a4c116;
         49: k = 32'h1e376c08;
         50: k = 32'h2748774c;
         51: k = 32'h34b0bcb5;
         52: k = 32'h391c0cb3;
         53: k = 32'h4ed8aa4a;
         54: k = 32'h5b9cca4f;
         55: k = 32'h682e6ff3;
         56: k = 32'h748f82ee;
         57: k = 32'h78a5636f;
         58: k = 32'h84c87814;
         59: k = 32'h8cc70208;
         60: k = 32'h90befffa;
         61: k = 32'ha4506ceb;
         62: k = 32'hbef9a3f7;
         63: k = 32'hc67178f2;
         default: k = 32'h428a2f98;
   endcase
end



// End of MD5 algorithm
// ------------------------------------------------------------------------
	

endmodule