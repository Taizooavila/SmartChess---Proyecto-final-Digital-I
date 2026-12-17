# SmartChess---Proyecto-final-Digital-I

**SmartChess** es un tablero de ajedrez inteligente desarrollado para la asignatura de **Electrónica Digital I (UNAL)**. La idea de este proyecto es detectar físicamente el movimiento de las piezas mediante una matriz de *reed switches* bajo las casillas, valida las reglas del ajedrez en tiempo real sobre una **FPGA Cyclone IV (EP4CE6)**, ilumina los movimientos legales y errores mediante LEDs direccionables **WS2812B** y transmite el estado completo del tablero vía **Bluetooth (HC-05)**.

## Tabla de Contenidos

1. [Proceso de Desarrollo](#proceso-de-desarrollo)
   * [Diseño de la PCB](#1-diseño-de-la-pcb)
   * [Modelo 3D del Tablero](#2-modelo-3d-del-tablero)
   * [Módulos del Código (Verilog)](#3-módulos-del-código-verilog)
2. [Hardware Utilizado](#hardware-utilizado)
3. [Errores y Soluciones](#errores-y-soluciones)
4. [Resultado Final](#resultado-final)

## Proceso de Desarrollo

### 1. Diseño de la PCB

El diseño electrónico se realizó en **KiCad** como una placa de una sola cara de 27cm x 35cm.

* **Subsistema de Sensores:** Matriz 8×8 multiplexada por filas (`/F0–/F7`) y columnas (`/C0–/C7`) con resistencias *pull-down* de `15 kΩ`.
* **Adaptación de Nivel y LEDs:** Buffer `74AHCT125` para convertir la señal lógica de 3.3 V de la FPGA a 5 V para las 8 secciones de tira `WS2812B`. Incluye capacitor de desacoplo cerámico (`0.1 µF`) y de reserva (`100 µF`).
* **Alimentación:** Batería `18650` (3.7 V) gestionada por un cargador/protección `TP4056` y un elevador *boost* `MT3608` regulado a `+5 V`.

**Esquemático completo:**

<img src="Imgs/KCW.jpeg" alt="Esquemático completo en KiCad" width="800" />

**Vista de la PCB en KiCad:**

<img src="Imgs/KCB.jpeg" alt="Diseño de la PCB en KiCad" width="600" />

**PCB física ensamblada:**

<img src="Imgs/PCB.jpeg" alt="PCB física ensamblada con las tiras LED conectadas" width="350" />

### 2. Modelo 3D del Tablero y piezas

Se diseñó un tablero en OnShape de 28cm x 34cm en el que se pudiera insertar la pcb y se pudiera acceder fácilmente al interruptor, botón de reset, puerto micro usb de carga y se pudieran añadir unas arandelas de 1 cm de diametro a cada casilla para asegurar el posicionamiento correcto de las piezas.
El diseño de las piezas fue descargado de [Thingiverse](https://www.printables.com/model/1723282-twisted-elegance-chess-set-premium-sculptural-3d-p).

**Modelo 3D, vista superior:**

<img src="Imgs/3DA.jpeg" alt="Modelo 3D del tablero, vista superior" width="600" />

**Modelo 3D, vista inferior:**

<img src="Imgs/3DU.jpeg" alt="Modelo 3D del tablero, vista inferior" width="600" />

### 3. Módulos del Código (Verilog)

El sistema digital está descrito en **Verilog** (compilado en **Quartus** para la FPGA Cyclone IV `EP4CE6E22C8N`) operando con un reloj global de **50 MHz**.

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

Para la interfaz gráfica del ajedrez que se recibia por bluetooth, se utilizó un código en Python que se encuentra en **smartchess_gui.py**

#### Diagrama de Flujo de Señales

**Diagrama general del sistema (versión completa, con validación de movimientos y LEDs):**

<img src="Imgs/Flujogeneral.jpeg" alt="Diagrama general de módulos y señales" width="800" />

**FSM del Bluetooth (transmisor UART):**

<img src="Imgs/Diagrama_BT.jpeg" alt="FSM del transmisor UART, tabla de transición de estados y ecuaciones" width="700" />

## Hardware Utilizado

* **FPGA:** Waveshare Cyclone IV `EP4CE6E22C8N`
* **Sensores:** 64 × *Reed Switches* + 64 × Diodos `1N5819` + 8 × Resistencias `15 kΩ`
* **Iluminación:** 128 × LEDs RGB direccionables `WS2812B` + Buffer `74AHCT125` (2 leds por casilla)
* **Comunicación:** Módulo Bluetooth `BK3231S`
* **Energía:** Batería Li-Ion `18650`, cargador `TP4056` (USB-C), elevador *boost* `MT3608` con switch y salida para alimentar la FPGA

  
## Errores y Soluciones

Durante el desarrollo del proyecto surgieron diversos inconvenientes tanto en hardware como en síntesis digital que fueron corregidos (o no).

### Código Verilog y Síntesis
* **Exceso de celdas lógicas en la FPGA (`EP4CE6`):** La primera compilación de todo el proyecto arrojó entre `6,939` y `7,556` nodos combinacionales frente a los `6,272` disponibles debido a que cada módulo de pieza consultaba por separado los 256 bits de `Tab` y no se tuvo en cuenta la cantidad de recursos que esto consumia. Se optimizó precalculando una sola vez los indicadores de ficha ocupada y ficha enemiga en `Move_gen.v` y extrayendo únicamente filas/columnas/diagonales (muxes 8:1) en `Torre.v` y `Alfil.v`.
  
* **Pines no usados del `BK3231S`:** Se diseñó la pcb con conexiones a los 6 pines del módulo bluetooth, sin embargo, no todos los pines se utilizaban, por lo que se configuraron los pines no usados en Quartus como alta impedancia (*As input tri-stated*) para que `TXD`, `STATE` y `EN/KEY` del Bluetooth no interfieran.

### Hardware y PCB

* **Huella incorrecta:** La huella que se colocó en el archivo de la PCB del `MT3608` no era la correcta, por lo que hubo que corregir físicamente las conexiones con cable utp.
* **Bornera incorrecta:** Se había comprado una bornera para conectar los cables de 5v que salían del sistema de alimentación a la FPGA, pero no verificamos el tamaño, por lo que no nos servía (menos mal).
* **Conexiones de LEDs:** Se utilizaron unos conectores para conectar la pcb a las tiras LED, sin embargo, los cables eran muy gruesos, por lo que hizo dificil soldar los cables a la PCB y creemos que esto fue la razón de que al encender el circuito (FPGA alimentada al computador), se creó en algún punto un corto entre los 5v que salían del sistema de alimentación y el GND, lo que causó que el conversor lógico `74AHCT125` se quemara.

## Resultado Final

Se cortaron los cables de las conexiones a los LEDs, debido a que estaban muy largos y no cabian los LEDs en el tablero por la altura y por lo anterior mencionado con el conversor lógico. Por lo que decidimos utilizar solamente la comunicación bluetooth y que este envíe la información a la interfaz gráfica de python. Sin embargo, al pasar a la interfaz, y sin los leds, no teníamos una buena retroalimentación de cuando el código se ponía en estado de error (ya sea por mal movimiento o lectura falsa de algún reed), por lo que decidimos remover los códigos de verificación de movimientos y de turno y los reemplazamos por dos códigos nuevos: `Registro.v` y `Smartchess.v`
<img src="Imgs/Funciona26.gif" alt="Funcionamiento chess" width="600" />
<img src="Imgs/3DR.jpeg" alt="ensamble final" width="600"/>
<img src="Imgs/PCC.jpeg" alt="Tablero junto a la interfaz gráfica en el computador" width="600" />

