// Registro: anota los movimientos tal como pasan en el tablero.
// No revisa turnos ni jugadas legales y no tiene estado de error.
//
//  - Guarda las dos ultimas casillas donde se levanto una ficha (A = la ultima,
//    B = la anterior).
//  - Al poner una ficha:
//      en una casilla libre            -> movimiento A -> casilla
//      en A o B, si son de otro color  -> captura (no importa cual se levanto antes)
//      en A o B, si no hay captura     -> la devolvio, no pasa nada
module Registro (
input clk, reset,
input Change, lift,            // del encoder
input [5:0] pos,
input [0:255] Tab,             // de la memoria
output reg Write,
output reg [5:0] PosI, PosF
);

reg [5:0] A, B;
reg hayA, hayB;

// Hay ficha en pos segun la memoria
wire ocupada = Tab[pos*4] | Tab[pos*4 + 1] | Tab[pos*4 + 2];

// A y B son de distinto color: puede ser una captura
wire captura = hayA & hayB & (Tab[A*4 + 3] ^ Tab[B*4 + 3]);

always @(posedge clk)
begin
Write <= 1'b0;

if (reset)
begin
	hayA <= 1'b0;
	hayB <= 1'b0;
	A <= 6'd0;
	B <= 6'd0;
	PosI <= 6'd0;
	PosF <= 6'd0;
end

else if (Change && lift)
begin
	if (ocupada)
	begin
		B <= A;
		hayB <= hayA & (A != pos);
		A <= pos;
		hayA <= 1'b1;
	end
end

else if (Change)               // se puso una ficha en pos
begin
	if (hayA && (pos == A) && !captura)          // devolvio A
	begin
		A <= B;
		hayA <= hayB;
		hayB <= 1'b0;
	end

	else if (hayB && (pos == B) && !captura)     // devolvio B
		hayB <= 1'b0;

	else if (hayA)                               // movimiento o captura
	begin
		PosI <= (pos == A) ? B : A;
		PosF <= pos;
		Write <= 1'b1;
		hayA <= 1'b0;
		hayB <= 1'b0;
	end
end

end

endmodule
