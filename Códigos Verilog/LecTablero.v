module LecTablero (
    input              clk,
    input      [0:7]   C0,
    output reg [7:0]   F   = 8'd0,
    output reg [0:63]  Tab = 64'd0
);

reg [2:0]  count   = 3'b000;
reg [15:0] div_cnt = 16'd0;
reg [0:7]  C1      = 8'd0;
reg [0:7]  C       = 8'd0;

always @(posedge clk)
begin

C1 <= C0;
C  <= C1;

if (div_cnt == 16'd4999)
begin
	div_cnt <= 16'd0;

	F[0] <= ~count[2] & ~count[1] & ~count[0];
	F[1] <= ~count[2] & ~count[1] &  count[0];
	F[2] <= ~count[2] &  count[1] & ~count[0];
	F[3] <= ~count[2] &  count[1] &  count[0];
	F[4] <=  count[2] & ~count[1] & ~count[0];
	F[5] <=  count[2] & ~count[1] &  count[0];
	F[6] <=  count[2] &  count[1] & ~count[0];
	F[7] <=  count[2] &  count[1] &  count[0];

	Tab[0:7]   <= (C & {8{F[0]}}) | (Tab[0:7]   & ~{8{F[0]}});
	Tab[8:15]  <= (C & {8{F[1]}}) | (Tab[8:15]  & ~{8{F[1]}});
	Tab[16:23] <= (C & {8{F[2]}}) | (Tab[16:23] & ~{8{F[2]}});
	Tab[24:31] <= (C & {8{F[3]}}) | (Tab[24:31] & ~{8{F[3]}});
	Tab[32:39] <= (C & {8{F[4]}}) | (Tab[32:39] & ~{8{F[4]}});
	Tab[40:47] <= (C & {8{F[5]}}) | (Tab[40:47] & ~{8{F[5]}});
	Tab[48:55] <= (C & {8{F[6]}}) | (Tab[48:55] & ~{8{F[6]}});
	Tab[56:63] <= (C & {8{F[7]}}) | (Tab[56:63] & ~{8{F[7]}});

	count <= count + 3'd1;
	
end
else
	div_cnt <= div_cnt + 16'd1;

end

endmodule