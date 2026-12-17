// SmartChess, version simple: solo registra los movimientos y los envia por Bluetooth.
// Usa: LecTablero, Filtro, encoder, Registro, Memoria, bt_driver y UART.
module SmartChess(
input clk, reset,
input [0:7] C,
output TXD,
output [7:0] F
);

reg rst1 = 1'b1;   // arranca en 1: reset automatico al encender
reg RST = 1'b1;

always @(posedge clk)
begin
rst1 <= reset;
RST <= rst1;
end

wire Cambio, Levantada, Write;
wire [3:0] Pieza;              // no se usa en esta version
wire [5:0] Pos, PosI, PosF;
wire [0:63] Tab, TabLimpio;
wire [0:255] PiezasTab;

LecTablero LT (clk, C, F, Tab);
Filtro FA (clk, Tab, TabLimpio);
encoder E (clk, RST, TabLimpio, Cambio, Levantada, Pos);
Registro R (clk, RST, Cambio, Levantada, Pos, PiezasTab, Write, PosI, PosF);
Memoria M (clk, RST, Write, PosI, PosF, PiezasTab, Pieza);
bt_driver BT (clk, RST, PiezasTab, TXD);

endmodule
