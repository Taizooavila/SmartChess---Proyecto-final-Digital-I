module Memoria (
input clk, reset, write,
input [5:0] PosI, PosF,
output reg [0:255] Tab,
output [3:0] Pieza
);

assign Pieza = {Tab[PosI*4 + 3], Tab[PosI*4], Tab[PosI*4 + 1], Tab[PosI*4 + 2]};

always @(posedge clk)
begin
if (reset)
begin
Tab <= {4'd13, 4'd11, 4'd9, 4'd7, 4'd5, 4'd9, 4'd11, 4'd13,
		4'd3, 4'd3, 4'd3, 4'd3, 4'd3, 4'd3, 4'd3, 4'd3,
		128'd0,
		4'd2, 4'd2, 4'd2, 4'd2, 4'd2, 4'd2, 4'd2, 4'd2,
		4'd12, 4'd10, 4'd8, 4'd6, 4'd4, 4'd8, 4'd10, 4'd12};
end
else if (write)
begin
	Tab[PosF * 4 +: 4] <= Tab[PosI * 4 +: 4];
	Tab[PosI * 4 +: 4] <= 4'b0000;
end
end
endmodule