module Filtro #(
parameter TICK_DIV = 2_500_000   // 50 ms: un cambio debe durar ~200 ms para contar
)(
input clk,
input [0:63] raw_Tab,
output reg [0:63] clean_Tab = 64'd0
);

reg [21:0] tick_cnt = 22'd0;
reg [3:0] shreg [0:63];
integer i;

always @(posedge clk)
begin

if (tick_cnt == TICK_DIV - 1)
begin
	tick_cnt <= 22'd0;

	for (i = 0; i < 64; i = i + 1)
	begin
		shreg[i] <= {shreg[i][2:0], raw_Tab[i]};

		if ({shreg[i][2:0], raw_Tab[i]} == 4'b1111)
			clean_Tab[i] <= 1'b1;
			
		else if ({shreg[i][2:0], raw_Tab[i]} == 4'b0000)
			clean_Tab[i] <= 1'b0;
	end
end

else
	tick_cnt <= tick_cnt + 22'd1;
	
end

endmodule