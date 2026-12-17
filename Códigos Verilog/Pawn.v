module Pawn (
input color,
input [5:0] pos,
input [0:255] Tab,
output reg [0:63] Mov_leg
);
	
wire fila2b = (~pos[5] & ~pos[4] & pos[3]);
wire fila2n = (pos[5] & pos[4] & ~pos[3]);
reg [5:0] pos7;
reg [5:0] pos9;

always @(*)
begin

Mov_leg = 64'd0;
pos7 = 6'd0;
pos9 = 6'd0;

//Fichas blancas

if ((color == 1) && (pos <= 55))
begin

	if (~(Tab[((pos + 8)*4)] || Tab[((pos + 8)*4)+1] || Tab[((pos + 8)*4)+2]))
	begin
		Mov_leg[pos+8] = 1;

		if (fila2b == 1 && ~(Tab[((pos + 16)*4)] || Tab[((pos + 16)*4)+1] || Tab[((pos + 16)*4)+2])) 
			Mov_leg[pos+16] = 1;
	end
	
		//capturar:
	
	if ((Tab[((pos + 7)*4)] || Tab[((pos + 7)*4)+1] || Tab[((pos + 7)*4)+2]) && (Tab[((pos + 7)*4)+3] != color)) begin
		pos7 = pos + 7;
		if (pos7[5:3] == (pos[5:3] + 1))
			Mov_leg[pos7] = 1;
	end
	
	if ((Tab[((pos + 9)*4)] || Tab[((pos + 9)*4)+1] || Tab[((pos + 9)*4)+2]) && (Tab[((pos + 9)*4)+3] != color)) begin
		pos9 = pos + 9;
		if (pos9[5:3] == (pos[5:3] + 1))
			Mov_leg[pos9] = 1;
	end
end

//Fichas negras:

else
begin
if (pos >= 8) begin
	if (~(Tab[((pos - 8)*4)] || Tab[((pos - 8)*4)+1] || Tab[((pos - 8)*4)+2]))
	begin
		Mov_leg[pos-8] = 1;

		if (fila2n == 1 && (Tab[((pos - 16)*4)] || Tab[((pos - 16)*4)+1] || Tab[((pos - 16)*4)+2])) 
			Mov_leg[pos-16] = 1;
	end
	
		//capturar:
	
	if ((Tab[((pos - 7)*4)] || Tab[((pos - 7)*4)+1] || Tab[((pos - 7)*4)+2]) && (Tab[((pos - 7)*4)+3] != color)) begin
	
		pos7 = pos - 7;
		
		if (pos7[5:3] == (pos[5:3] - 1))
			Mov_leg[pos - 7] = 1;
	end
	
	if ((Tab[((pos - 9)*4)] || Tab[((pos - 9)*4)+1] || Tab[((pos - 9)*4)+2]) && (Tab[((pos - 9)*4)+3] != color)) begin
		
		pos9 = pos-9;
		
		if (pos9[5:3]  == (pos[5:3] - 1))
			Mov_leg[pos - 9] = 1;
	end
end
end

end

endmodule