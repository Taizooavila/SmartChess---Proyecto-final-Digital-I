# =============================================================================
#  smartchess_gui.py  -  SmartChess (Electronica Digital I, UNAL)
#
#  Recibe por Bluetooth (puerto serie) los mensajes del tablero y muestra la
#  partida en el PC.
#
#  Instalar:  pip install pyserial
#  Ejecutar:  python smartchess_gui.py
#
#  Que recibe (lo que envia bt_driver.v):
#     32 bytes cada vez que cambia el tablero: 64 casillas x 4 bits, de a1 a h8
#     (pos = fila*8 + columna). Primero va la casilla par, en los 4 bits altos.
#        bits 3..1  tipo de pieza (ver CODIGOS; 000 = casilla vacia)
#        bit 0      color: 1 = blancas, 0 = negras
#     La jugada se deduce comparando con el tablero anterior.
#
#  Tambien acepta mensajes de texto terminados en '\n' (los usa la demo):
#     MV e2e4 | ER e5 | CK | CM W | CM B | BD <64 caracteres>
# =============================================================================
import queue
import re
import sys
import threading
import time
import tkinter as tk
from tkinter import messagebox, ttk

try:
    import serial
    from serial.tools import list_ports
except ImportError:
    sys.exit("Falta pyserial. Instalalo con:  pip install pyserial")

BAUDIOS = 9600
SILENCIO = 0.15           # s sin recibir nada = fin de la trama (los 32 bytes tardan 36 ms)
DEMO = "Demo (sin tablero)"

# Tipo de pieza (bits 3..1): peon, rey, dama, alfil, caballo, torre
CODIGOS = {1: "P", 2: "K", 3: "Q", 4: "B", 5: "N", 6: "R"}
INICIAL = "RNBQKBNR" + "P" * 8 + "." * 32 + "p" * 8 + "rnbqkbnr"   # a1 ... h8


# -----------------------------------------------------------------------------
#  Partida: interpreta los mensajes y guarda el tablero (no depende de la ventana)
# -----------------------------------------------------------------------------
def a_pos(casilla):
    """'e2' -> 12   (pos = fila*8 + columna, igual que en Verilog)"""
    return (int(casilla[1]) - 1) * 8 + "abcdefgh".index(casilla[0])


def a_casilla(pos):
    """12 -> 'e2'"""
    return "abcdefgh"[pos % 8] + str(pos // 8 + 1)


class Partida:
    def __init__(self):
        self.reiniciar()

    def reiniciar(self):
        self.tablero = list(INICIAL)
        self.turno_blancas = True
        self.jugadas = []          # lista de (es_blanca, texto)
        self.ultima = ()           # (origen, destino) de la ultima jugada
        self.error = None          # casilla con error
        self.jaque = False
        self.estado = "Turno de las blancas"

    def _texto_turno(self):
        return "Turno de las " + ("blancas" if self.turno_blancas else "negras")

    def procesar(self, msg):
        """Aplica un mensaje del tablero. Devuelve False si no lo reconoce."""
        if m := re.fullmatch(r"MV ([a-h][1-8])([a-h][1-8])([qrbn]?)", msg, re.I):
            origen, destino = m[1].lower(), m[2].lower()
            o, d = a_pos(origen), a_pos(destino)
            ficha = self.tablero[o]
            if ficha == "." or o == d:
                self.estado = f"{origen}{destino} no coincide con la pantalla"
                return True
            captura = self.tablero[d] != "."
            es_blanca = ficha.isupper()
            if m[3]:                                   # coronacion
                ficha = m[3].upper() if es_blanca else m[3].lower()
            self.tablero[o], self.tablero[d] = ".", ficha
            texto = f"{origen}{'x' if captura else '-'}{destino}"
            if m[3]:
                texto += "=" + m[3].upper()
            self.jugadas.append((es_blanca, texto))
            self.ultima, self.error, self.jaque = (o, d), None, False
            self.turno_blancas = not es_blanca
            self.estado = self._texto_turno()
        elif m := re.fullmatch(r"ER ([a-h][1-8])", msg, re.I):
            self.error = a_pos(m[1].lower())
            self.estado = f"Jugada ilegal en {m[1].lower()}: devuelve la ficha"
        elif msg.upper() == "CK":
            self.jaque = True
            self.estado = "Jaque. " + self._texto_turno()
        elif m := re.fullmatch(r"CM ([WB])", msg, re.I):
            self.jaque = True
            self.estado = "Jaque mate: ganan las " + ("blancas" if m[1].upper() == "W" else "negras")
        elif m := re.fullmatch(r"BD ?([PNBRQK.]{64})", msg, re.I):
            self.tablero = list(m[1])
            self.ultima, self.error, self.jaque = (), None, False
            self.estado = "Tablero sincronizado"
        else:
            return False
        return True

    def procesar_trama(self, datos):
        """Aplica los 32 bytes del tablero. Devuelve un texto con lo que paso."""
        nibbles = [x for b in datos for x in (b >> 4, b & 15)]
        nuevo = []
        for n in nibbles:
            letra = CODIGOS.get(n >> 1, "?") if n >> 1 else "."
            nuevo.append(letra if n & 1 else letra.lower())
        if "?" in nuevo:
            return f"codigo de pieza desconocido en {a_casilla(nuevo.index('?'))}"
        if nuevo == list(INICIAL):
            self.reiniciar()                               # reset de la FPGA = partida nueva
            return "posicion inicial"
        cambios = [i for i in range(64) if nuevo[i] != self.tablero[i]]
        if not cambios:
            return "sin cambios"
        if len(cambios) == 2:
            o, d = cambios if nuevo[cambios[0]] == "." else cambios[::-1]
            ficha = self.tablero[o]
            if nuevo[o] == "." and ficha != "." and ficha.isupper() == nuevo[d].isupper():
                corona = nuevo[d] if ficha in "Pp" and nuevo[d] in "QRBNqrbn" and d // 8 in (0, 7) else ""
                if nuevo[d] == ficha or corona:
                    self.procesar(f"MV {a_casilla(o)}{a_casilla(d)}{corona}")
                    return self.jugadas[-1][1]
        self.tablero, self.ultima, self.error, self.jaque = nuevo, (), None, False
        self.estado = "Tablero sincronizado"
        return "tablero sincronizado"


# -----------------------------------------------------------------------------
#  Enlace: hilo que lee el puerto. Deja los eventos en una cola para la ventana
# -----------------------------------------------------------------------------
class Enlace(threading.Thread):
    def __init__(self, puerto, cola):
        super().__init__(daemon=True)
        self.puerto, self.cola = puerto, cola
        self.parar = threading.Event()
        self.ser = None

    def run(self):
        fallo = None
        try:
            # Abrir un puerto Bluetooth puede tardar varios segundos
            self.ser = serial.Serial(self.puerto, BAUDIOS, timeout=SILENCIO, write_timeout=2)
            self.cola.put(("conectado", None))
            self._leer()
        except (serial.SerialException, OSError) as e:
            fallo = str(e)
        finally:
            if self.ser:
                self.ser.close()
            self.cola.put(("cerrado", fallo))

    def _leer(self):
        buf = b""
        while not self.parar.is_set():
            datos = self.ser.read(self.ser.in_waiting or 1)
            buf += datos
            if datos or not buf:
                continue
            # Hubo silencio: termino la trama. Texto o tablero en binario?
            if all(32 <= b < 127 or b in b"\r\n" for b in buf):
                for linea in buf.decode("ascii").split("\n"):
                    if linea.strip():
                        self.cola.put(("mensaje", linea.strip()))
            elif len(buf) % 32 == 0:
                for i in range(0, len(buf), 32):
                    self.cola.put(("trama", buf[i:i + 32]))
            else:
                self.cola.put(("rota", buf))
            buf = b""


class EnlaceDemo(Enlace):
    """Reproduce una partida corta para probar la ventana sin el tablero."""
    GUION = ["MV e2e4", "MV e7e5", "MV d1h5", "MV b8c6", "MV f1c4", "ER f5",
             "MV g8f6", "MV h5f7", "CM W"]

    def run(self):
        self.cola.put(("conectado", None))
        for msg in self.GUION:
            if self.parar.wait(1.2):
                break
            self.cola.put(("mensaje", msg))
        self.parar.wait()
        self.cola.put(("cerrado", None))


# -----------------------------------------------------------------------------
#  Ventana
# -----------------------------------------------------------------------------
LADO, MARGEN = 60, 24                      # pixeles
CLARA, OSCURA = "#eeeed2", "#769656"
ULTIMA_CLARA, ULTIMA_OSCURA = "#f6f27a", "#bbca44"
ROJO = "#e05a4f"
FUENTE_FICHAS = {"win32": "Segoe UI Symbol", "darwin": "Apple Symbols"}.get(sys.platform, "DejaVu Sans")
RELLENO = dict(zip("kqrbnp", "♚♛♜♝♞♟"))
BORDE = dict(zip("kqrbnp", "♔♕♖♗♘♙"))


class Ventana(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("SmartChess")
        self.resizable(False, False)
        self.partida = Partida()
        self.cola = queue.Queue()
        self.enlace = None
        self.conectado = False
        self._crear_widgets()
        self.actualizar_puertos()
        self.refrescar()
        self.protocol("WM_DELETE_WINDOW", self.cerrar)
        self.after(50, self.revisar_cola)

    def _crear_widgets(self):
        barra = ttk.Frame(self, padding=(10, 10, 10, 4))
        barra.grid(row=0, column=0, columnspan=2, sticky="ew")
        ttk.Label(barra, text="Puerto:").pack(side="left")
        self.cb_puerto = ttk.Combobox(barra, width=44, state="readonly")
        self.cb_puerto.pack(side="left", padx=6)
        self.bt_puertos = ttk.Button(barra, text="Buscar puertos", command=self.actualizar_puertos)
        self.bt_puertos.pack(side="left")
        self.bt_conectar = ttk.Button(barra, text="Conectar", command=self.alternar_conexion)
        self.bt_conectar.pack(side="left", padx=6)
        self.lb_conexion = ttk.Label(barra, text="Desconectado", foreground="#a33")
        self.lb_conexion.pack(side="left", padx=6)

        tam = 8 * LADO + 2 * MARGEN
        self.lienzo = tk.Canvas(self, width=tam, height=tam, highlightthickness=0)
        self.lienzo.grid(row=1, column=0, padx=(10, 4))

        lado = ttk.Frame(self, padding=(4, MARGEN, 10, 0))
        lado.grid(row=1, column=1, sticky="ns")
        self.tabla = ttk.Treeview(lado, columns=("n", "b", "g"), show="headings", height=11)
        for col, titulo, ancho in (("n", "N.º", 40), ("b", "Blancas", 100), ("g", "Negras", 100)):
            self.tabla.heading(col, text=titulo)
            self.tabla.column(col, width=ancho, anchor="center", stretch=False)
        self.tabla.pack()
        ttk.Button(lado, text="Reiniciar pantalla", command=self.reiniciar_pantalla).pack(fill="x", pady=8)
        ttk.Label(lado, text="Mensajes").pack(anchor="w")
        self.registro = tk.Text(lado, width=32, height=10, state="disabled", font="TkFixedFont")
        self.registro.pack(fill="both", expand=True)

        self.lb_estado = ttk.Label(self, padding=(10 + MARGEN, 0, 10, 12), font=("TkDefaultFont", 13, "bold"))
        self.lb_estado.grid(row=2, column=0, columnspan=2, sticky="w")

    # --- Conexion ---
    def actualizar_puertos(self):
        self.puertos = {f"{p.device} - {p.description}": p.device for p in list_ports.comports()}
        self.cb_puerto["values"] = [*self.puertos, DEMO]
        if self.cb_puerto.get() not in self.cb_puerto["values"]:
            self.cb_puerto.current(0)

    def alternar_conexion(self):
        self.bt_conectar["state"] = "disabled"      # se habilita al llegar el evento
        if self.enlace:
            self.enlace.parar.set()
            return
        eleccion = self.cb_puerto.get()
        if eleccion == DEMO:
            self.partida.reiniciar()
            self.refrescar()
            self.enlace = EnlaceDemo(None, self.cola)
        else:
            self.enlace = Enlace(self.puertos[eleccion], self.cola)
        self.cb_puerto["state"] = self.bt_puertos["state"] = "disabled"
        self.lb_conexion.config(text="Conectando...", foreground="#a60")
        self.enlace.start()

    def revisar_cola(self):
        """Corre cada 50 ms en el hilo de la ventana: tkinter no admite otros hilos."""
        while not self.cola.empty():
            tipo, dato = self.cola.get()
            if tipo == "conectado":
                self.conectado = True
                self.lb_conexion.config(text="Conectado", foreground="#283")
                self.bt_conectar.config(text="Desconectar", state="normal")
            elif tipo == "cerrado":
                self.enlace, self.conectado = None, False
                self.lb_conexion.config(text="Desconectado", foreground="#a33")
                self.bt_conectar.config(text="Conectar", state="normal")
                self.cb_puerto["state"], self.bt_puertos["state"] = "readonly", "normal"
                if dato:
                    self.anotar("Conexion cerrada")
                    messagebox.showerror("SmartChess", f"Se cerro la conexion:\n{dato}")
            elif tipo == "trama":
                self.anotar("FPGA> " + self.partida.procesar_trama(dato))
                self.refrescar()
            elif tipo == "rota":
                self.anotar(f"FPGA> {len(dato)} bytes, no 32: {dato[:8].hex(' ')}")
            else:
                conocido = self.partida.procesar(dato)
                self.anotar("FPGA> " + dato + ("" if conocido else "   (no reconocido)"))
                self.refrescar()
        self.after(50, self.revisar_cola)

    def reiniciar_pantalla(self):
        """Solo limpia la pantalla. Con el reset de la FPGA se reinicia sola."""
        self.partida.reiniciar()
        self.refrescar()

    def cerrar(self):
        if self.enlace:
            self.enlace.parar.set()
            self.enlace.join(timeout=1)
        self.destroy()

    # --- Dibujo ---
    def anotar(self, texto):
        self.registro["state"] = "normal"
        self.registro.insert("end", f"{time.strftime('%H:%M:%S')} {texto}\n")
        self.registro.see("end")
        self.registro["state"] = "disabled"

    def refrescar(self):
        self.lb_estado["text"] = self.partida.estado
        self._dibujar_tablero()
        self._llenar_tabla()

    def _dibujar_tablero(self):
        p, c = self.partida, self.lienzo
        c.delete("all")
        rey_en_jaque = "K" if p.turno_blancas else "k"
        for pos, ficha in enumerate(p.tablero):
            fila, col = divmod(pos, 8)
            x, y = MARGEN + col * LADO, MARGEN + (7 - fila) * LADO
            es_clara = (fila + col) % 2 == 1
            if pos == p.error or (p.jaque and ficha == rey_en_jaque):
                color = ROJO
            elif pos in p.ultima:
                color = ULTIMA_CLARA if es_clara else ULTIMA_OSCURA
            else:
                color = CLARA if es_clara else OSCURA
            c.create_rectangle(x, y, x + LADO, y + LADO, fill=color, width=0)
            if ficha != ".":
                centro, fuente = (x + LADO / 2, y + LADO / 2), (FUENTE_FICHAS, -int(LADO * 0.75))
                tipo = ficha.lower()
                c.create_text(*centro, text=RELLENO[tipo], font=fuente, fill="white" if ficha.isupper() else "#222")
                if ficha.isupper():
                    c.create_text(*centro, text=BORDE[tipo], font=fuente, fill="#222")
        for i in range(8):
            c.create_text(MARGEN + (i + 0.5) * LADO, MARGEN * 1.5 + 8 * LADO, text="abcdefgh"[i])
            c.create_text(MARGEN / 2, MARGEN + (7.5 - i) * LADO, text=str(i + 1))

    def _llenar_tabla(self):
        self.tabla.delete(*self.tabla.get_children())
        filas = []
        for es_blanca, texto in self.partida.jugadas:
            if es_blanca:
                filas.append([texto, ""])
            elif filas and not filas[-1][1]:
                filas[-1][1] = texto
            else:
                filas.append(["...", texto])
        for n, (blancas, negras) in enumerate(filas, 1):
            ultima = self.tabla.insert("", "end", values=(n, blancas, negras))
            self.tabla.see(ultima)


if __name__ == "__main__":
    Ventana().mainloop()
