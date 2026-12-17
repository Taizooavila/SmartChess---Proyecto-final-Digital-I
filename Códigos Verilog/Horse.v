module Horse (
input color,
input [5:0] pos,
input [0:255] Tab,
output reg [0:63] Mov_leg
);

wire [2:0] col = pos[2:0];
wire [2:0] fila = pos[5:3];
wire fila78 = pos[5] & pos [4];
wire col01 = ~pos[2] & ~pos[1];
wire col67 = pos[2] & pos[1];
wire fila01 = ~pos[5] & ~pos [4];

always @(*)
begin

Mov_leg = 64'd0;

//Casillas +17 y +15:
if (fila78 == 0)
	begin
	if ((col != 3'b111)
		&& (~(Tab[((pos + 17)*4)] || Tab[(((pos + 17)*4) + 1)] || Tab[(((pos + 17)*4) + 2)]) //Vacia
		|| (Tab[(((pos + 17)*4) + 3)] != color))) //Llena + ficha enemiga
		
		Mov_leg[pos + 17] = 1;
		
	if ((col != 3'b000)
		&& (~(Tab[((pos + 15)*4)] || Tab[(((pos + 15)*4) + 1)] || Tab[(((pos + 15)*4) + 2)]) //Vacia
		|| (Tab[(((pos + 15)*4) + 3)] != color))) //Llena + ficha enemiga
		 
		Mov_leg[pos + 15] = 1;
		
	end

//Casillas +6 y -10
if (col01 == 0)
	begin
	if ((fila != 3'b111)
		&& (~(Tab[((pos + 6)*4)] || Tab[(((pos + 6)*4) + 1)] || Tab[(((pos + 6)*4) + 2)]) //Vacia
		|| (Tab[(((pos + 6)*4) + 3)] != color))) //Llena + ficha enemiga
		
		Mov_leg[pos + 6] = 1;
		
	if ((fila != 3'b000)
		&& (~(Tab[((pos - 10)*4)] || Tab[(((pos - 10)*4) + 1)] || Tab[(((pos - 10)*4) + 2)]) //Vacia
		|| (Tab[(((pos - 10)*4) + 3)] != color))) //Llena + ficha enemiga
		
		Mov_leg[pos - 10] = 1;
	
	end
	
//Casillas +10 y -6

if (col67 == 0)
	begin
	if ((fila != 3'b000)
		&& (~(Tab[((pos - 6)*4)] || Tab[(((pos - 6)*4) + 1)] || Tab[(((pos - 6)*4) + 2)]) //Vacia
		|| (Tab[(((pos - 6)*4) + 3)] != color))) //Llena + ficha enemiga
		
		Mov_leg[pos - 6] = 1;

	if ((fila != 3'b111)
		&& (~(Tab[((pos + 10)*4)] || Tab[(((pos + 10)*4) + 1)] || Tab[(((pos + 10)*4) + 2)]) //Vacia
		|| (Tab[(((pos + 10)*4) + 3)] != color))) //Llena + ficha enemiga
		
		Mov_leg[pos + 10] = 1;
	
	end

//Casillas -17 y -15

if (fila01 == 0)
	begin
	if ((col != 3'b000) //En rango
		&& (~(Tab[((pos - 17)*4)] || Tab[(((pos -17)*4) + 1)] || Tab[(((pos - 17)*4) + 2)]) //Vacia
		|| (Tab[(((pos - 17)*4) + 3)] != color))) //Llena + ficha enemiga
		
		Mov_leg[pos - 17] = 1;
		
	if ((col != 3'b111) //En rango
		&& (~(Tab[((pos - 15)*4)] || Tab[(((pos - 15)*4) + 1)] || Tab[(((pos - 15)*4) + 2)]) //Vacia
		|| (Tab[(((pos - 15)*4) + 3)] != color))) //Llena + ficha enemiga

		Mov_leg[pos - 15] = 1;
		
	end
end

endmodule

