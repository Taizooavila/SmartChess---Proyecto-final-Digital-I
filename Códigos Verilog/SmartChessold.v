module SmartChess(
input clk, reset,
input [0:7] C,
output TXD, LEDs,
output [7:0] F
);

reg rst1 = 1'b1;   // arranca en 1: reset automatico al encender
reg RST = 1'b1;

always @(posedge clk)
begin
rst1 <= reset;
RST <= rst1;
end

wire Cambio, Levantada, Write, Turno, Mostrar, Error;
wire [3:0] Pieza;
wire [5:0] Pos, PosI, PosF;
wire [0:63] Tab, TabLimpio, MovLegales;
wire [0:255] PiezasTab;


LecTablero LT (clk, C, F, Tab);
Filtro FA (clk, Tab, TabLimpio);
encoder E (clk, RST, TabLimpio, Cambio, Levantada, Pos);
turn_fsm TFSM (clk, RST, Cambio, Pos, Levantada, Pieza, MovLegales, PosI, PosF, Write, Turno, Mostrar, Error);
Memoria M (clk, RST, Write, PosI, PosF, PiezasTab, Pieza);
Move_gen Mg (Turno, PosI, PiezasTab, MovLegales);
bt_driver BT (clk, RST, PiezasTab, TXD);
led_driver LD (clk, ~RST, PosI, MovLegales, Mostrar, Error, LEDs);

endmodule