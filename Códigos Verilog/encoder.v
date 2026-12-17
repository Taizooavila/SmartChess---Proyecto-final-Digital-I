// encoder: reporta UN cambio por pulso (que casilla cambio y si se levanto o se puso)
// - Si cambian varias casillas a la vez, salen en pulsos separados: primero las
//   fichas levantadas y despues las puestas.
// - Change, pos y lift son registros; pos y lift se mantienen despues del pulso.
// - Tras el reset copia el tablero durante ARRANQUE ciclos sin reportar nada.
module encoder #(
parameter [23:0] ARRANQUE = 24'd15_000_000,  // 300 ms (mas que Filtro)
parameter [7:0]  ESPACIO  = 8'd100           // ciclos entre pulsos: da tiempo a Move_gen
)(
input clk, reset,
input [0:63] Tab,
output reg Change,
output reg lift,
output reg [5:0] pos
);

reg [0:63] LTab = 64'd0;                 // ultimo tablero reportado
reg [23:0] arranque = ARRANQUE;
reg [7:0]  espera = 8'd0;

wire [0:63] subio = LTab & ~Tab;         // se levanto
wire [0:63] bajo  = ~LTab & Tab;         // se puso
wire [0:63] T = (|subio) ? subio : bajo; // primero las levantadas
wire [0:63] U = T & (~T + 64'd1);        // deja un solo 1: una casilla a la vez
wire [5:0] p;

 assign p[0] = U[1]  | U[3]  | U[5]  | U[7]  | U[9]  | U[11] | U[13] | U[15] | 
					  U[17] | U[19] | U[21] | U[23] | U[25] | U[27] | U[29] | U[31] | 
					  U[33] | U[35] | U[37] | U[39] | U[41] | U[43] | U[45] | U[47] | 
					  U[49] | U[51] | U[53] | U[55] | U[57] | U[59] | U[61] | U[63];


 assign p[1] = U[2]  | U[3]  | U[6]  | U[7]  | U[10] | U[11] | U[14] | U[15] | 
					  U[18] | U[19] | U[22] | U[23] | U[26] | U[27] | U[30] | U[31] | 
					  U[34] | U[35] | U[38] | U[39] | U[42] | U[43] | U[46] | U[47] | 
					  U[50] | U[51] | U[54] | U[55] | U[58] | U[59] | U[62] | U[63];


 assign p[2] = U[4]  | U[5]  | U[6]  | U[7]  | U[12] | U[13] | U[14] | U[15] | 
					  U[20] | U[21] | U[22] | U[23] | U[28] | U[29] | U[30] | U[31] | 
					  U[36] | U[37] | U[38] | U[39] | U[44] | U[45] | U[46] | U[47] | 
					  U[52] | U[53] | U[54] | U[55] | U[60] | U[61] | U[62] | U[63];


 assign p[3] = U[8]  | U[9]  | U[10] | U[11] | U[12] | U[13] | U[14] | U[15] | 
					  U[24] | U[25] | U[26] | U[27] | U[28] | U[29] | U[30] | U[31] | 
					  U[40] | U[41] | U[42] | U[43] | U[44] | U[45] | U[46] | U[47] | 
					  U[56] | U[57] | U[58] | U[59] | U[60] | U[61] | U[62] | U[63];


 assign p[4] = U[16] | U[17] | U[18] | U[19] | U[20] | U[21] | U[22] | U[23] | 
					  U[24] | U[25] | U[26] | U[27] | U[28] | U[29] | U[30] | U[31] | 
					  U[48] | U[49] | U[50] | U[51] | U[52] | U[53] | U[54] | U[55] | 
					  U[56] | U[57] | U[58] | U[59] | U[60] | U[61] | U[62] | U[63];


 assign p[5] = U[32] | U[33] | U[34] | U[35] | U[36] | U[37] | U[38] | U[39] | 
					  U[40] | U[41] | U[42] | U[43] | U[44] | U[45] | U[46] | U[47] | 
					  U[48] | U[49] | U[50] | U[51] | U[52] | U[53] | U[54] | U[55] | 
					  U[56] | U[57] | U[58] | U[59] | U[60] | U[61] | U[62] | U[63];

always @(posedge clk)
begin
Change <= 1'b0;

if (reset)
begin
	LTab <= Tab;
	arranque <= ARRANQUE;
	espera <= 8'd0;
	pos <= 6'd0;
	lift <= 1'b0;
end

else if (arranque != 0)
begin
	arranque <= arranque - 24'd1;
	LTab <= Tab;                          // copia sin reportar
end

else if (espera != 0)
	espera <= espera - 8'd1;

else if (|T)
begin
	Change <= 1'b1;
	pos <= p;
	lift <= |subio;
	LTab <= LTab ^ U;                     // solo se consume este cambio
	espera <= ESPACIO;
end

end

endmodule