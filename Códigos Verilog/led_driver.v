// ============================================================
//  SmartChess - LED_DRIVER  (version binaria)
//  Controlador de tira WS2812B de 64 LEDs (8x8) sobre
//  FPGA Waveshare Cyclone IV EP4CE6 (CoreEP4CE6 + DVK601)
//
//  Cada casilla solo tiene dos estados: encendida o apagada.
//  Se enciende la casilla de origen (PosL) y todas las casillas
//  marcadas como movimiento legal en MovL.
//
//  Reloj asumido: 50 MHz  (20 ns por ciclo)
//  Protocolo WS2812B: 1 hilo, 24 bits por LED, orden GRB, MSB primero
// ============================================================

module led_driver #(
    parameter integer N_LEDS  = 64,
    // --- Temporizacion WS2812B a 50 MHz ---
    parameter integer T_BIT   = 63,     // 1.26 us  (spec 1.25 us +-600ns)
    parameter integer T0H     = 20,     // 0.40 us  (spec 0.40 us +-150ns)
    parameter integer T1H     = 40,     // 0.80 us  (spec 0.80 us +-150ns)
    parameter integer T_RST   = 15000,  // 300 us   (spec > 50 us; V5 pide > 280 us)
    parameter integer BLINK_BIT = 24,   // bit del contador de parpadeo (~1.5 Hz a 50 MHz)
    // --- Colores en formato GRB, brillo bajo para limitar corriente ---
    parameter [23:0]  C_ON    = 24'h40_00_00,  // verde -> casilla habilitada ("1")
    parameter [23:0]  C_ERROR = 24'h00_40_00,  // rojo  -> movimiento invalido
    parameter [23:0]  C_OFF   = 24'h00_00_00   // apagada ("0")
)(
    input  wire        clk,          // 50 MHz
    input  wire        rst_n,        // reset asincrono activo en bajo
    input  wire [5:0]  PosL,         // casilla de la ficha levantada (0..63)
    input  wire [0:63] MovL,         // mapa de bits de movimientos legales
    input  wire        mostrar_mov,  // habilita el despliegue
    input  wire        error,        // movimiento ilegal -> parpadeo rojo
    output reg         Dout          // linea serial hacia DIN de la tira
);

    // ------------------------------------------------------------
    //  Estados
    // ------------------------------------------------------------
    localparam [1:0] S_RESET = 2'd0,
                     S_LOAD  = 2'd1,
                     S_HIGH  = 2'd2,
                     S_LOW   = 2'd3;

    reg [1:0]  estado;
    reg [13:0] cnt;        // contador de ciclos (hasta 15000)
    reg [4:0]  bit_i;      // bit actual dentro del color (23..0)
    reg [5:0]  led_i;      // LED actual (0..63)
    reg [23:0] shift_reg;  // color del LED actual, se desplaza a la izquierda

    // ------------------------------------------------------------
    //  Registro de entradas al inicio de cada trama
    //  Evita que un cambio a mitad de trama parta el frame (tearing)
    //  y sincroniza senales que vienen de otro dominio.
    // ------------------------------------------------------------
    reg [5:0]  posl_q;
    reg [0:63] movl_q;
    reg        mostrar_q, error_q, blink_q;

    // ------------------------------------------------------------
    //  Contador de parpadeo para el estado de error
    // ------------------------------------------------------------
    reg [BLINK_BIT:0] blink_cnt;
    wire              blink = blink_cnt[BLINK_BIT];

    always @(posedge clk or negedge rst_n)
        if (!rst_n) blink_cnt <= 'd0;
        else        blink_cnt <= blink_cnt + 1'b1;

    // ------------------------------------------------------------
    //  MUX de color: solo decide entre encendido y apagado.
    // ------------------------------------------------------------
    reg [23:0] color_sel;

	 always @(*) begin
	 	  if (error_q)
			   color_sel = blink_q ? C_ERROR : C_OFF;
		  else if (mostrar_q && (movl_q[led_i] || (led_i == posl_q)))
			   color_sel = C_ON;
		  else
			   color_sel = C_OFF;
	 end

    // Duracion del pulso alto segun el bit que se esta enviando
    wire [13:0] t_high = shift_reg[23] ? T1H[13:0] : T0H[13:0];

    // ------------------------------------------------------------
    //  FSM  (identica a la version anterior)
    // ------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            estado    <= S_RESET;
            cnt       <= 14'd0;
            bit_i     <= 5'd0;
            led_i     <= 6'd0;
            shift_reg <= 24'd0;
            Dout      <= 1'b0;
            posl_q    <= 6'd0;
            movl_q    <= 64'd0;
            mostrar_q <= 1'b0;
            error_q   <= 1'b0;
            blink_q   <= 1'b0;
        end
        else begin
            case (estado)

                // --- Pulso de latch: linea en bajo > 280 us ---
                S_RESET: begin
                    Dout <= 1'b0;
                    if (cnt >= T_RST[13:0]) begin
                        cnt       <= 14'd0;
                        led_i     <= 6'd0;
                        // captura de entradas para toda la trama
                        posl_q    <= PosL;
                        movl_q    <= MovL;
                        mostrar_q <= mostrar_mov;
                        error_q   <= error;
                        blink_q   <= blink;   // congela el parpadeo durante toda la trama
                        estado    <= S_LOAD;
                    end
                    else
                        cnt <= cnt + 14'd1;
                end

                // --- Carga del color del LED actual ---
                S_LOAD: begin
                    Dout      <= 1'b0;
                    shift_reg <= color_sel;
                    bit_i     <= 5'd23;
                    cnt       <= 14'd0;
                    estado    <= S_HIGH;
                end

                // --- Parte alta del bit ---
                S_HIGH: begin
                    Dout <= 1'b1;
                    cnt  <= cnt + 14'd1;
                    if (cnt >= t_high - 14'd1)
                        estado <= S_LOW;
                end

                // --- Parte baja del bit, completa el periodo T_BIT ---
                S_LOW: begin
                    Dout <= 1'b0;
                    if (cnt >= T_BIT[13:0] - 14'd1) begin
                        cnt <= 14'd0;
                        if (bit_i != 5'd0) begin
                            bit_i     <= bit_i - 5'd1;
                            shift_reg <= {shift_reg[22:0], 1'b0};
                            estado    <= S_HIGH;
                        end
                        else if (led_i != N_LEDS[5:0] - 6'd1) begin
                            led_i  <= led_i + 6'd1;
                            estado <= S_LOAD;
                        end
                        else begin
                            estado <= S_RESET;
                        end
                    end
                    else
                        cnt <= cnt + 14'd1;
                end

                default: estado <= S_RESET;
            endcase
        end
    end

endmodule
