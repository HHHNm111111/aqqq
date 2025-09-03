`timescale 1ns/1ns
`define Clk_period 20//时钟周期为20ns，延时为20ms，需要计数1000_000（10进制），对应16进制F4240，计数寄存器需要20位

module Block(Clk50M,Rst_n,key,key_flag,key_state);
	input Clk50M;
	input Rst_n;
	input key;
	
	output reg key_flag;
	output reg key_state;
	
	localparam 
		IDEL 				= 4'b0001,
		FILTER_UP_DOWN = 4'b0010,
		DOWN 				= 4'b0100,
		FILTER_DOWN_UP = 4'b1000;
	
	reg [3:0]state;//状态表示
	reg out0;//移位寄存器判断上升沿、下降沿
	reg out1;//移位寄存器判断上升沿、下降沿
	reg enable_cnt;//计数使能信号
	reg [19:0]cnt;//计数寄存器
	
	wire nedge;//下降沿判断信号
	wire ouedge;//上升沿判断信号
	reg cnt_full;//计数满输出信号
	
	//上升沿和下降沿判断
	always@(posedge Clk50M or negedge Rst_n) 
		if (!Rst_n) begin
			out0 <= 1'b0;
			out1 <= 1'b0;
		end
		else begin
			out1 <= out0;
			out0 <= key;
		end
		
	assign nedge = (!out0)&(out1);//assign连续赋值为网类型即wire
	assign ouedge = (out0)&(!out1);
	//注意逻辑取反（！:只有当所有位都为零，结果位1；其他情况结果位0）和按位取反（~:每一位取反）区别
	
	//计数器的计数信号产生，把enable_cnt当成一个外部信号
	always@(posedge Clk50M or negedge Rst_n) begin
		if (!Rst_n) begin
			cnt <= 20'd0;
		end
		else if (enable_cnt)begin
			cnt <= cnt + 1'd1;
		end
		else begin
			cnt <= 20'd0;
		end
	end
	
	//计数器的计数满信号产生
	always@(posedge Clk50M or negedge Rst_n) begin
		if (!Rst_n) begin
			cnt_full <= 1'b0;
		end
		else if(cnt == 20'd999_999) 
			cnt_full <= 1'b1;
		else
			cnt_full <= 1'b0;
	end
	
	//状态机产生按键状态信号
	always@(posedge Clk50M or negedge Rst_n) begin
		//key_flag  <= 1'b0;
		//key_state <= 1'b1;
		if (!Rst_n) begin
			key_flag  <= 1'b0;
			key_state <= 1'b1;
			enable_cnt <= 1'b0;//复位
			state <= IDEL;
		end
		else begin
			case (state)//
				IDEL:
				begin
					key_flag <=1'b0;
					if (nedge) begin
						enable_cnt <= 1'b1;//开始让计数器工作
						state <= FILTER_UP_DOWN;        
					end
					else begin
						state <= IDEL;
					end
				end
				
				FILTER_UP_DOWN:
				if (ouedge) begin
					enable_cnt <= 1'b0;
					state <= IDEL;
				end
				else if (cnt_full) begin
					key_flag <= 1'b1;
					key_state <= 1'b0;
					enable_cnt <= 1'b0;
					state <= DOWN;
				end
				else
					state <= FILTER_UP_DOWN;
				
				DOWN:
				begin
					key_flag <= 1'b0;//让key_flag为0
					if (ouedge) begin
						enable_cnt <= 1'b1;//开始让计数器工作
						state <= FILTER_DOWN_UP;
					end
					else begin
						state <= DOWN;
					end
				end
				
				FILTER_DOWN_UP:
				if (nedge) begin
					enable_cnt <= 1'b0;
					state <= DOWN;
				end
				else if (cnt_full) begin
					key_flag <= 1'b1;
					key_state <=1'b1;
					enable_cnt <= 1'b0;
					state <= IDEL;
				end
				else
					state <= FILTER_DOWN_UP;
				
				default:
					begin
						state <= IDEL;
						enable_cnt <= 1'b0;
						key_flag  <= 1'b0;
						key_state <= 1'b1;
					end
					
			endcase
		end
	end
	
endmodule 