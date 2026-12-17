module Move_gen (
input color,
input [5:0] pos,
input [0:255] Tab,
output [0:63] Mov_leg
);

wire [0:63] ocupada;
wire [0:63] enemiga;

genvar k;
generate
    for (k = 0; k < 64; k = k + 1) begin : precalc
        assign ocupada[k]   = Tab[k*4] | Tab[k*4 + 1] | Tab[k*4 + 2];
        assign enemiga[k] = ocupada[k] & (Tab[k*4 + 3] ^ color);
    end
endgenerate

wire [2:0] Pieza = {(Tab[pos * 4]), (Tab[(pos * 4) + 1]), (Tab[(pos * 4) + 2])};
wire [0:63] MovP, MovT, MovC, MovA, MovR, MovK;

Pawn peon (color, pos, Tab, MovP);
Torre tower (pos, ocupada, enemiga, MovT);
Horse juan (color, pos, Tab, MovC);
Alfil bishop (pos, ocupada, enemiga, MovA);
assign MovR = (MovT | MovA);
Rey king (color, pos, Tab, MovK);

assign Mov_leg = (({64{(~Pieza[2] & ~Pieza[1] & Pieza[0])}} & MovP)
					| ({64{(~Pieza[2] & Pieza[1] & ~Pieza[0])}} & MovK)
					| ({64{(~Pieza[2] & Pieza[1] & Pieza[0])}} & MovR)
					| ({64{(Pieza[2] & ~Pieza[1] & ~Pieza[0])}} & MovA)
					| ({64{(Pieza[2] & ~Pieza[1] & Pieza[0])}} & MovC)
					| ({64{(Pieza[2] & Pieza[1] & ~Pieza[0])}} & MovT));
			
endmodule