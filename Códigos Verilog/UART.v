module UART(
input clk, start, reset,
input [7:0] In,
output TXD, busy
);

reg [4:0] S;

wire [4:0] Sn;

assign Sn[4] = (~S[4] & S[3] & S[2] & S[1]);
assign Sn[3] = (~S[4] & ~S[3] & S[2] & S[1]) | (~S[4] & S[3] & ~(S[2] & S[1]));
assign Sn[2] = (~S[4] & (S[2] ^ S[1]));
assign Sn[1] = (~S[4] & ~S[1] & (S[3] | S[2] | S[0]));
assign Sn[0] = (In[7] & ~S[4] & S[3] & S[2] & S[1]) |
					(In[6] & ~S[4] & S[3] & S[2] & ~S[1]) |
					(In[5] & ~S[4] & S[3] & ~S[2] & S[1]) |
					(In[4] & ~S[4] & S[3] & ~S[2] & ~S[1]) |
					(In[3] & ~S[4] & ~S[3] & S[2] & S[1]) |
					(In[2] & ~S[4] & ~S[3] & S[2] & ~S[1]) |
					(In[1] & ~S[4] & ~S[3] & ~S[2] & S[1]) |
					(In[0] & ~S[4] & ~S[3] & ~S[2] & ~S[1] & S[0]) |
					(start & ~S[4] & ~S[3] & ~S[2] & ~S[1] & ~S[0]);
					
assign TXD = (S[4] & ~S[3] & ~S[2] & ~S[1] & S[0]) |
				 (~S[4] & S[3] & S[0]) | (~S[4] & S[1] & S[0]) |
				 (~S[4] & ~S[3] & ~S[1] & ~(S[2] ^ S[0]));

assign busy = |S;
				 
always @(posedge clk)
begin

if (reset)
S <= 5'd0;

else
S <= Sn;

end
endmodule