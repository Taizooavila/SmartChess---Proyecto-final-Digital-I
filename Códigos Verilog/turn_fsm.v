// =============================================================================
//  turn_fsm.v  -  SmartChess (Electronica Digital I, UNAL)
//
//  FSM de control del turno.
//  - Guarda la casilla de origen (src_pos) y de destino (dst_pos).
//  - Verifica que la ficha levantada sea del color del turno.
//  - Con valid_moves decide si la jugada es legal.
//  - Da un pulso de "we" para que board_memory mueva la ficha y alterna el turno.
//
//  Supuestos sobre los otros modulos:
//  - change_detected es un pulso de 1 ciclo por cada cambio YA filtrado
//    (antirrebote) de un reed. pos_changed e is_lifted son validos en ese ciclo.
//  - board_memory tiene lectura asincrona:  assign query_piece = board[src_pos];
//    o board[pos del encoder], que encoder.v mantiene despues del pulso.
//    (si la lectura fuera sincrona, hay que esperar 1 ciclo mas en VERIFICAR_FICHA).
//  - Codificacion de pieza (igual que en Pawn.v):
//        query_piece[3]   = color   (1 = blancas, 0 = negras)
//        query_piece[2:0] = tipo    (000 = casilla vacia)
//  - Cuando we = 1, board_memory hace:
//        board[dst_pos] <= board[src_pos];  board[src_pos] <= 4'b0000;
//
//  Como se juega (lo que la FSM espera del jugador):
//  - Movimiento normal: levantar ficha propia -> ponerla en el destino.
//  - Captura: levantar ficha propia -> levantar la ficha rival -> poner la
//    propia en la casilla del rival.
//  - Cancelar: volver a poner la ficha en su casilla de origen.
//  - En ERROR: devolver todas las fichas a como estaban. La FSM sale sola de
//    ERROR cuando el tablero fisico vuelve a coincidir con la memoria.
// =============================================================================
`timescale 1ns/1ps
module turn_fsm #(
    parameter BLANCAS = 1'b1               // turno inicial / color de las blancas
)(
    input  wire        clk,
    input  wire        rst,                // reset sincrono, activo en alto
    input  wire        change_detected,    // pulso: algun reed cambio
    input  wire [5:0]  pos_changed,        // casilla que cambio (0..63)
    input  wire        is_lifted,          // 1 = se levanto una ficha, 0 = se puso
    input  wire [3:0]  query_piece,        // ficha en src_pos segun board_memory
    input  wire [0:63] valid_moves,        // destinos legales de la ficha en src_pos
                                           // ([0:63] como Pawn.v y encoder.v)

    output reg  [5:0]  src_pos,            // casilla de origen
    output reg  [5:0]  dst_pos,            // casilla de destino
    output wire        we,                 // pulso de escritura a board_memory
    output reg         turn,               // 1 = blancas, 0 = negras
    output wire        show_moves,         // al driver de LEDs: mostrar valid_moves
    output wire        error_flag          // jugada ilegal o ficha del color equivocado
);

    // -------------------------------------------------------------------------
    // Estados
    // -------------------------------------------------------------------------
    localparam [2:0] ESPERANDO            = 3'd0,
                     VERIFICAR_FICHA      = 3'd1,  // 1 ciclo: leer query_piece
                     FICHA_LEVANTADA      = 3'd2,
                     CAPTURA              = 3'd3,  // se levanto tambien la ficha rival
                     VALIDANDO_MOVIMIENTO = 3'd4,
                     ACTUALIZAR_TABLERO   = 3'd5,
                     ERROR                = 3'd6;

    reg [2:0] state, next_state;

    // -------------------------------------------------------------------------
    // Mascara de diferencias: bit en 1 = esa casilla fisicamente NO coincide
    // con board_memory. Cada cambio de reed invierte su bit. Sirve para saber
    // cuando el jugador ya arreglo el tablero y se puede salir de ERROR.
    // -------------------------------------------------------------------------
    reg  [63:0] diff_mask;
    wire        hay_diferencias = |diff_mask;

    // Ficha valida para mover: no vacia y del color del turno
    wire ficha_vacia  = (query_piece[2:0] == 3'b000);
    wire ficha_propia = !ficha_vacia && (query_piece[3] == turn);

    // -------------------------------------------------------------------------
    // Logica de estado siguiente (combinacional)
    // -------------------------------------------------------------------------
    always @(*) begin
        next_state = state;
        case (state)
            ESPERANDO:
                if (change_detected)
                    // levantar -> revisar la ficha; poner una ficha de la nada -> error
                    next_state = is_lifted ? VERIFICAR_FICHA : ERROR;
                else if (hay_diferencias)
                    next_state = ERROR;            // se perdio algun evento

            VERIFICAR_FICHA:
                next_state = ficha_propia ? FICHA_LEVANTADA : ERROR;

            FICHA_LEVANTADA:
                if (change_detected) begin
                    if (!is_lifted)
                        // la puso de vuelta en el origen = cancelar
                        next_state = (pos_changed == src_pos) ? ESPERANDO
                                                              : VALIDANDO_MOVIMIENTO;
                    else
                        // levanto otra ficha: solo vale si es una captura legal
                        next_state = valid_moves[pos_changed] ? CAPTURA : ERROR;
                end

            CAPTURA:
                if (change_detected)
                    next_state = (!is_lifted && pos_changed == dst_pos)
                                 ? VALIDANDO_MOVIMIENTO : ERROR;

            VALIDANDO_MOVIMIENTO:
                next_state = valid_moves[dst_pos] ? ACTUALIZAR_TABLERO : ERROR;

            ACTUALIZAR_TABLERO:
                next_state = ESPERANDO;

            ERROR:
                if (!hay_diferencias)
                    next_state = ESPERANDO;        // tablero restaurado

            default:
                next_state = ESPERANDO;
        endcase
    end

    // -------------------------------------------------------------------------
    // Registros: estado, origen, destino, turno y mascara
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            state     <= ESPERANDO;
            src_pos   <= 6'd0;
            dst_pos   <= 6'd0;
            turn      <= BLANCAS;
            diff_mask <= 64'd0;
        end else begin
            state <= next_state;

            // Origen: casilla de la que se levanta la ficha
            if (state == ESPERANDO && change_detected && is_lifted)
                src_pos <= pos_changed;

            // Destino: donde se pone la ficha, o la ficha rival que se levanta
            if (state == FICHA_LEVANTADA && change_detected && pos_changed != src_pos)
                dst_pos <= pos_changed;

            // Cambio de turno al confirmar la jugada
            if (state == ACTUALIZAR_TABLERO)
                turn <= ~turn;

            // Al actualizar la memoria, tablero y memoria vuelven a coincidir
            diff_mask <= ((state == ACTUALIZAR_TABLERO) ? 64'd0 : diff_mask)
                       ^ (change_detected ? (64'd1 << pos_changed) : 64'd0);
        end
    end

    // -------------------------------------------------------------------------
    // Salidas (Moore: dependen solo del estado)
    // -------------------------------------------------------------------------
    assign we         = (state == ACTUALIZAR_TABLERO);
    assign show_moves = (state == FICHA_LEVANTADA) ||
                        (state == CAPTURA)         ||
                        (state == VALIDANDO_MOVIMIENTO);
    assign error_flag = (state == ERROR);

endmodule