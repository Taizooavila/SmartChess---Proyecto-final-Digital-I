# SmartChess---Proyecto-final-Digital-I

**SmartChess** es un tablero de ajedrez inteligente desarrollado para la asignatura de **Electrónica Digital I (UNAL)**. El sistema detecta físicamente el movimiento de las piezas mediante una matriz de *reed switches* bajo las casillas, valida las reglas del ajedrez en tiempo real sobre una **FPGA Cyclone IV (EP4CE6)**, ilumina los movimientos legales y errores mediante LEDs direccionables **WS2812B** y transmite el estado completo del tablero vía **Bluetooth (HC-05)**.

## Tabla de Contenidos

1. [Características Principales](#características-principales)
2. [Proceso de Desarrollo](#proceso-de-desarrollo)
   * [Diseño de la PCB](#1-diseño-de-la-pcb)
   * [Modelo 3D del Tablero](#2-modelo-3d-del-tablero)
   * [Módulos del Código (Verilog)](#3-módulos-del-código-verilog)
3. [Hardware Utilizado](#hardware-utilizado)
4. [Errores y Soluciones](#errores-y-soluciones)
5. [Resultado Final](#resultado-final)
6. [Autores](#autores)

## Características Principales

* **Detección física 8×8:** Matriz de 64 *reed switches* con diodos antiretorno `1N914` / `1N4148` para evitar el efecto fantasma (*ghosting*).
* **Validación en hardware:** Generación combinacional de movimientos legales en Verilog para cada pieza (Peón, Caballo, Alfil, Torre, Dama y Rey).
* **Retroalimentación visual:** Iluminación de la casilla de origen, destinos legales y alertas de error mediante una tira de 64 LEDs `WS2812B`.
* **Recuperación automática de errores:** La FSM utiliza una máscara de diferencias (`diff_mask`) para salir del estado de error cuando las piezas vuelven a coincidir con la memoria.
* **Conectividad inalámbrica:** Envío del estado completo del tablero (256 bits / 32 bytes) a través de UART/Bluetooth.
* **Alimentación portátil:** Sistema de batería Li-Ion 18650 con carga USB-C y elevación a 5 V.

## Proceso de Desarrollo

### 1. Diseño de la PCB

El diseño electrónico se realizó en **KiCad** como una placa de **una sola cara (B.Cu)** fabricada en fibra de vidrio **FR-4 (1.6 mm)** sin agujeros metalizados (NPTH), usando puentes físicos para la capa superior (`F.Cu`).

* **Subsistema de Sensores:** Matriz 8×8 multiplexada por filas (`/F0–/F7`) y columnas (`/C0–/C7`) con resistencias *pull-down* de `10 kΩ`.
* **Adaptación de Nivel y LEDs:** Buffer `74AHCT125` para convertir la señal lógica de 3.3 V de la FPGA a 5 V para las 8 secciones de tira `WS2812B`. Incluye capacitor de desacoplo cerámico (`0.1 µF`) y de reserva (`100 µF`).
* **Etapa de Potencia:** Batería `18650` (3.7 V) gestionada por un cargador/protección `TP4056` y un elevador *boost* `MT3608` regulado a `+5 V`.
* **Parámetros de diseño:** Ancho y separación mínima de pistas de `0.9 mm`, pads ampliados a `70 mils` y zona libre de cobre (*Keepout*) para la antena Bluetooth.

> **Imágenes sugeridas:**
> * Esquemático completo (`docs/images/esquematico.png`)
> * Vista de la PCB en KiCad y vista 3D (`docs/images/pcb_layout.png`)
> * PCB física ensamblada (`docs/images/pcb_fisica.jpg`)

### 2. Modelo 3D del Tablero

Diseño mecánico de la carcasa, base y distribución interna para alojar la PCB, la FPGA, las tiras LED y la batería manteniendo una superficie de juego plana.

* **Software CAD utilizado:** `[Ej. SolidWorks / Fusion 360 / Blender]`
* **Material y fabricación:** `[Ej. Impresión 3D en PLA / Corte láser en MDF o acrílico]`
* **Dimensiones del tablero:** `[Ej. 30 cm × 30 cm × 4 cm]`
* **Piezas:** Base con imanes de neodimio en su parte inferior para activar los *reed switches*.

> **Imágenes sugeridas:**
> * Render del modelo 3D y despiece (`docs/images/modelo_3d.png`)
> * Carcasa impresa / cortada antes del montaje (`docs/images/carcasa.jpg`)

### 3. Módulos del Código (Verilog)

El sistema digital está descrito en **Verilog** (compilado en **Quartus** para la FPGA Cyclone IV `EP4CE6`) operando con un reloj global de **50 MHz**.

#### Arquitectura de Módulos

| Módulo | Archivo | Descripción |
| :--- | :--- | :--- |
| **Top-Level** | `SmartChess.v` | Interconecta todos los subsistemas y sincroniza el botón físico de reset con 2 flip-flops. |
| **Escáner de Matriz** | `LecTablero.v` | Realiza el barrido de las 8 filas cada `100 µs` (0.8 ms por tablero completo) con sincronización de 2 etapas para las columnas. |
| **Antirrebote** | `Filtro.v` | *Debouncer* de 64 bits basado en registros de desplazamiento de 4 muestras cada `5 ms` (~20 ms de filtrado). |
| **Codificador** | `encoder.v` | Detecta flancos de cambio (`Change`), si la pieza fue levantada o colocada (`lift`) y su índice (`0..63`). |
| **FSM de Turnos** | `turn_fsm.v` | Controla el flujo del juego (`ESPERANDO`, `VERIFICAR_FICHA`, `FICHA_LEVANTADA`, `CAPTURA`, `VALIDANDO_MOVIMIENTO`, `ACTUALIZAR_TABLERO`, `ERROR`). |
| **Memoria** | `Memoria.v` | Almacena el estado de las 64 casillas (4 bits por casilla: color + tipo = 256 bits) y ejecuta la lectura/escritura síncrona. |
| **Generador de Movimientos** | `Move_gen.v` | Precalcula casillas ocupadas y enemigas e instancia en paralelo las reglas de cada pieza. |
| **Piezas** | `Pawn.v`, `Horse.v`, `Alfil.v`, `Torre.v`, `Rey.v` | Lógica combinacional de movimientos legales para cada pieza (la **Dama** se obtiene con `MovT | MovA`). |
| **Controlador LED** | `led_driver.v` | Genera la señal serial del protocolo `WS2812B` (GRB, 50 MHz) para iluminar jugadas legales en verde y errores en rojo parpadeante. |
| **Driver Bluetooth** | `bt_driver.v` / `UART.v` | Envía el estado completo del tablero (32 bytes en serie a 9600 baudios) hacia el módulo `HC-05` cada vez que cambia la memoria. |

#### Diagrama de Flujo de Señales

```text
[Matriz 8x8] -> LecTablero -> Filtro -> encoder -> turn_fsm <-> Memoria
                                                      |           |
                                                      v           v
                                                  led_driver   Move_gen
                                                                  |
                                                 bt_driver <--- Memoria
```

## Hardware Utilizado

* **FPGA:** Waveshare Cyclone IV `EP4CE6` (`CoreEP4CE6` + `DVK601`)
* **Sensores:** 64 × *Reed Switches* + 64 × Diodos `1N914` / `1N4148` + 8 × Resistencias `10 kΩ`
* **Iluminación:** 64 × LEDs RGB direccionables `WS2812B` + Buffer `74AHCT125`
* **Comunicación:** Módulo Bluetooth `HC-05`
* **Energía:** Batería Li-Ion `18650`, cargador `TP4056` (USB-C), elevador *boost* `MT3608`

## Errores y Soluciones

Durante el desarrollo del proyecto surgieron diversos inconvenientes tanto en hardware como en síntesis digital que fueron corregidos antes de la versión final:

### Hardware y PCB
* **Error en la línea de datos de los LEDs y capacitor `C100`:** Inicialmente el capacitor de `100 µF` quedó conectado a la señal digital `/LED5` (filtrándola a tierra) y las últimas tres filas de LEDs presentaban una cadena interrumpida/cortocircuitada. Se reubicó `C100` entre `+5V` y `GND` y se corrigió el encadenamiento en serie de `J4–J19`.
* **Polaridad y huellas de capacitores:** Los capacitores `C0.1` y `C100` usaban símbolos no polarizados con huellas electrolíticas radiales (`CP_Radial`), lo que generó riesgo de corto entre `VCC` y `GND` al soldar. Se verificó la polaridad en el montaje y se ajustaron las referencias.
* **Ajuste del elevador `MT3608`:** Al energizar por primera vez, el voltaje de salida no superaba los `3.72 V` de la batería. El potenciómetro multivuelta requería entre 10 y 20 vueltas para superar el umbral de encendido y regular exactamente a `5.0 V` antes de conectar la FPGA.

### Código Verilog y Síntesis
* **Exceso de celdas lógicas en la FPGA (`EP4CE6`):** La primera compilación arrojó entre `6,939` y `7,556` nodos combinacionales frente a los `6,272` disponibles debido a que cada módulo de pieza consultaba por separado los 256 bits de `Tab`. Se optimizó precalculando una sola vez las máscaras `occ` y `enemy` (64 bits) en `Move_gen.v` y extrayendo únicamente filas/columnas/diagonales (muxes 8:1) en `Torre.v` y `Alfil.v`.
* **Incompatibilidad de rangos y polaridad:** El bus `MovL` de `led_driver.v` usaba `[63:0]` mientras que los demás módulos usaban `[0:63]`, lo que habría invertido los movimientos en espejo; además, `led_driver.v` usa reset activo en bajo (`rst_n`). Se adaptó el orden de bits con un bloque `generate` en `SmartChess.v` y se invirtió la señal de reset (`~RST`).
* **Pines no usados del `HC-05` y archivo `.sdc`:** Se configuraron los pines no usados en Quartus como alta impedancia (*As input tri-stated*) para que `TXD`, `STATE` y `EN/KEY` del Bluetooth no interfieran, y se agregó `SmartChess.sdc` para definir el reloj real de 50 MHz y eliminar las advertencias críticas de temporización.

## Resultado Final

`[Breve descripción del funcionamiento final del prototipo, pruebas realizadas con partidas reales y comunicación con la app/interfaz Bluetooth.]`

> **Imágenes y videos sugeridos:**
> * Fotografía del tablero SmartChess completamente ensamblado (`docs/images/resultado_final.jpg`)
> * Demostración en video o GIF de un movimiento legal, una captura y un error (`docs/images/demo.gif`)

## Autores

* **Tu Nombre** - *Diseño PCB / Código Verilog / Modelo 3D* - [@tu-usuario](https://github.com/tu-usuario)
* **Compañero/a** - *Rol* - [@usuario](https://github.com/usuario)
