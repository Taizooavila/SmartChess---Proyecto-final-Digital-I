module Rey(
input color,
input [5:0] pos,
input [0:255] Tab,
output reg [0:63] Mov_leg
);

wire [2:0] col = pos[2:0];
wire [2:0] fila = pos[5:3];

wire flagU = ~(fila[0] & fila[1] & fila[2]);
wire flagD = ~(~fila[0] & ~fila[1] & ~fila[2]);
wire flagR = ~(col[0] & col[1] & col[2]);
wire flagL = ~(~col[0] & ~col[1] & ~col[2]);

wire [5:0] posU = {(fila + 3'd1), col};
wire [5:0] posUR = {(fila + 3'd1), (col + 3'd1)};
wire [5:0] posR = {fila, (col + 3'd1)};
wire [5:0] posDR = {(fila - 3'd1), (col + 3'd1)};
wire [5:0] posD = {(fila - 3'd1), col};
wire [5:0] posDL = {(fila - 3'd1), (col - 3'd1)};
wire [5:0] posL = {fila, (col - 3'd1)};
wire [5:0] posUL = {(fila + 3'd1), (col - 3'd1)};


always @(*)
begin

Mov_leg = 64'd0;

//Mov Arriba

if (flagU)
	begin
	if (~(Tab[(posU * 4)] || Tab[(posU * 4) + 1] || Tab[(posU * 4) + 2])
		|| Tab[(posU * 4) + 3] != color)
		Mov_leg[posU] = 1;
	end

//Mov Arriba Derecha
	
if (flagU && flagR)
	begin
	if (~(Tab[(posUR * 4)] || Tab[(posUR * 4) + 1] || Tab[(posUR * 4) + 2])
		|| Tab[(posUR * 4) + 3] != color)
		Mov_leg[posUR] = 1;
	end
	
//Mov Derecha

if (flagR)
	begin
	if (~(Tab[(posR * 4)] || Tab[(posR * 4) + 1] || Tab[(posR * 4) + 2])
		|| Tab[(posR * 4) + 3] != color)
		Mov_leg[posR] = 1;
	end

//Mov Abajo Derecha
	
if (flagD && flagR)
	begin
	if (~(Tab[(posDR * 4)] || Tab[(posDR * 4) + 1] || Tab[(posDR * 4) + 2])
		|| Tab[(posDR * 4) + 3] != color)
		Mov_leg[posDR] = 1;
	end

//Mov Abajo

if (flagD)
	begin
	if (~(Tab[(posD * 4)] || Tab[(posD * 4) + 1] || Tab[(posD * 4) + 2])
		|| Tab[(posD * 4) + 3] != color)
		Mov_leg[posD] = 1;
	end

//Mov Abajo Izquierda
	
if (flagD && flagL)
	begin
	if (~(Tab[(posDL * 4)] || Tab[(posDL * 4) + 1] || Tab[(posDL * 4) + 2])
		|| Tab[(posDL * 4) + 3] != color)
		Mov_leg[posDL] = 1;
	end
	
//Mov Izquierda

if (flagL)
	begin
	if (~(Tab[(posL * 4)] || Tab[(posL * 4) + 1] || Tab[(posL * 4) + 2])
		|| Tab[(posL * 4) + 3] != color)
		Mov_leg[posL] = 1;
	end

//Mov Arriba Izquierda
	
if (flagU && flagL)
	begin
	if (~(Tab[(posUL * 4)] || Tab[(posUL * 4) + 1] || Tab[(posUL * 4) + 2])
		|| Tab[(posUL * 4) + 3] != color)
		Mov_leg[posUL] = 1;
	end
	
end
endmodule