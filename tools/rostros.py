"""Rostros para la cabeza esculpida en Blender (tools/personas_blender.py): rostro_<id>_<expr>.png,
256x128, en la UV de esa cabeza (u da la vuelta, 0.5 al frente; v de la coronilla al mentón).

Se pinta en milímetros sobre la escultura (X: hacia la izquierda de la persona, Y: desde la
coronilla), con supermuestreo x4 y bajado a 256x128, así los ojos, cejas y labios salen con
bordes limpios. Debajo va el sombreado horneado (normales + oclusión) de la escultura de hombre
o de mujer. Codificación de shaders/psx_persona.gdshader:
  alfa 1         piel: rgb multiplica el color de piel (gris GRIS = la piel tal cual)
  alfa 0.25..1   mezcla de pelo (cejas, barba) a piel
  alfa 0         color crudo (ojos, dientes, labial, lentes)
Cada cara es un diccionario de rasgos (ver RASGOS_BASE); las de los personajes con nombre están
en CARAS, las genéricas (0..15) en GENERICAS. Es determinista.
"""
import math
import os

import numpy as np
from PIL import Image, ImageFilter

from texturas import cuantizar, escribir_import, ruido, SALIDA, RAIZ

W, H = 256, 128
SS = 4
# psx_persona pasa la textura a lineal y la multiplica por 1.6: 0.81 da la piel tal cual.
GRIS = 0.81
FUENTES = os.path.join(RAIZ, "texturas", "fuentes", "personas")

# Forma de la cabeza (mismos números que personas_blender.py / asistente.gd).
CAB_ALTO, CAB_RX = 235.0, 76.0  # mm
PERFIL_V = [0.0, 0.06, 0.16, 0.3, 0.45, 0.58, 0.7, 0.8, 0.9, 0.97, 1.0]
PERFIL_R = [0.0, 0.5, 0.8, 0.96, 1.0, 0.98, 0.9, 0.8, 0.62, 0.42, 0.25]

# Dónde está cada rasgo en la escultura (mm desde la coronilla; X desde el centro).
OJO_Y, OJO_X = 114.0, 32.0
CEJA_Y = 99.0
NARIZ_Y = 163.0   # fosas
BOCA_Y = 188.0    # línea de la boca

IRIS = {
    "cafe_oscuro": (0.2, 0.11, 0.06), "cafe": (0.33, 0.19, 0.09), "avellana": (0.42, 0.31, 0.14),
    "verde": (0.3, 0.4, 0.22), "azul": (0.34, 0.45, 0.58), "gris": (0.42, 0.45, 0.48), "negro": (0.09, 0.06, 0.05),
}

RASGOS_BASE = dict(
    mujer=False, edad="joven",           # nino, joven, adulto, viejo
    ojo_ancho=1.0, ojo_alto=1.0, ojo_inclina=0.6, parpado=0.0,  # parpado: 0..1 cae el párpado
    iris="cafe", mirada=0.0,             # mirada: corre el iris (mm, + hacia su izquierda)
    ceja_grosor=1.0, ceja_arco=1.0, ceja_angulo=0.0, ceja_alto=0.0,  # angulo: + interior baja (ceño)
    ceja_corte=False,
    boca_ancho=1.0, labio_sup=1.0, labio_inf=1.0, sonrisa=0.0,  # sonrisa: -1..1
    labial=None, brillo_labios=True,
    delineado=0.0, cola_delineado=0.0, sombra_ojos=None,  # sombra_ojos: (r,g,b) multiplicador
    pestanas=None,                        # None = según mujer
    rubor=0.0, pecas=0, lunares=(), nariz_roja=0.0,
    barba=None,                           # dias, sombra, candado, completa, bigote, bigote_grande, ralo
    barba_fuerza=1.0,
    ojeras=0.0, arrugas=0.0, cicatriz=False,
    lentes=None,                          # None o (r,g,b)
    piercing=(),                          # "nariz", "ceja", "labio"
    borroso=False,
)


def R(**k):
    r = dict(RASGOS_BASE)
    r.update(k)
    return r


# ------------------------------------------------------------------ caras con nombre (fichas.gd)
CARAS = {
    # Nico, 22: cansado, carga la culpa.
    "nico": R(iris="cafe_oscuro", ojo_alto=0.92, parpado=0.25, ceja_grosor=1.15, ceja_arco=0.6, ceja_angulo=-0.4,
              sonrisa=-0.15, barba="dias", barba_fuerza=0.9, ojeras=0.8, labio_inf=1.05),
    # El Pato, 19 (2001): guitarrista grunge; dulce, medio ido. El juego lo pinta gris.
    "pato": R(iris="avellana", ojo_ancho=1.05, parpado=0.35, ceja_grosor=0.9, ceja_arco=0.8, sonrisa=0.25,
              barba="ralo", barba_fuerza=0.7, labio_inf=1.1, ojo_inclina=0.2),
    # La abuela (señora Elena), 75: cálida, lúcida, firme.
    "abuela": R(mujer=True, edad="viejo", iris="cafe", ojo_alto=0.85, parpado=0.3, ceja_grosor=0.7, ceja_arco=1.1,
                sonrisa=0.45, labio_sup=0.7, labio_inf=0.75, rubor=0.35, arrugas=1.0, lunares=((-24, 171),),
                pestanas=0.3),
    # La Vale, 22: serena, emo sobria.
    "vale": R(mujer=True, iris="cafe_oscuro", ojo_ancho=1.06, ojo_alto=1.05, ceja_grosor=0.85, ceja_arco=1.15,
              delineado=0.7, cola_delineado=0.4, sombra_ojos=(0.86, 0.84, 0.9), labio_sup=1.05, labio_inf=1.15,
              sonrisa=0.08, rubor=0.25, labial=(0.62, 0.3, 0.33)),
    # El Feña, 23: vocalista ansioso y entusiasta.
    "fena": R(iris="cafe", ojo_ancho=1.04, ojo_alto=1.12, ceja_grosor=1.05, ceja_arco=1.5, ceja_alto=-1.5,
              ceja_angulo=-0.6, sonrisa=0.55, boca_ancho=1.08, barba="sombra", barba_fuerza=0.7, ojeras=0.3),
    # El Mono, 24: parco y flaco.
    "mono": R(iris="cafe_oscuro", ojo_ancho=0.95, parpado=0.55, ceja_grosor=1.35, ceja_arco=0.35, ceja_alto=1.0,
              sonrisa=-0.05, barba="candado", boca_ancho=0.95, labio_sup=0.85),
    # La Coca, 20: rara, dibujó la oveja de los flyers.
    "coca": R(mujer=True, iris="verde", ojo_ancho=1.1, ojo_alto=1.1, ojo_inclina=0.2, ceja_grosor=0.75,
              ceja_arco=1.3, delineado=1.0, cola_delineado=1.0, pecas=40, labial=(0.42, 0.16, 0.28),
              sonrisa=0.15, rubor=0.2, piercing=("nariz",), lunares=((14, 176),)),
    # La Jota, 20: baterista punk, grita al micrófono.
    "jota": R(mujer=True, iris="cafe", ojo_ancho=1.02, ojo_inclina=1.2, ceja_grosor=1.0, ceja_arco=0.8,
              ceja_angulo=0.5, delineado=1.2, cola_delineado=1.2, sombra_ojos=(0.7, 0.66, 0.72),
              labial=(0.24, 0.07, 0.1), sonrisa=0.4, piercing=("ceja", "labio")),
    # El Kevin, 19: el colado. Pícaro.
    "kevin": R(iris="cafe_oscuro", ojo_ancho=0.92, ojo_alto=0.9, ceja_grosor=1.3, ceja_arco=0.9, ceja_angulo=0.2,
               sonrisa=0.7, boca_ancho=1.12, barba="bigote", barba_fuerza=0.5, mirada=1.2),
    # La Rata, 25: flaite, amigo del Pato.
    "rata": R(iris="cafe_oscuro", ojo_ancho=0.9, parpado=0.5, ceja_grosor=1.1, ceja_arco=0.5, ceja_angulo=0.5,
              ceja_corte=True, cicatriz=True, sonrisa=0.25, barba="bigote", barba_fuerza=0.6, boca_ancho=1.0),
    # La Cata, 17: la del fotolog, flogger y colorida.
    "cata": R(mujer=True, iris="cafe", ojo_ancho=1.12, ojo_alto=1.15, ceja_grosor=0.7, ceja_arco=1.4,
              delineado=0.9, cola_delineado=0.7, sombra_ojos=(1.05, 0.62, 0.95), labial=(0.86, 0.38, 0.55),
              sonrisa=0.55, rubor=0.6, mirada=-0.8),
    # La Fran, 17: punk, celosa.
    "fran": R(mujer=True, iris="avellana", ojo_ancho=1.04, ojo_inclina=1.0, ceja_grosor=0.9, ceja_arco=0.9,
              ceja_angulo=0.9, delineado=1.3, cola_delineado=0.9, sombra_ojos=(0.62, 0.58, 0.62),
              labial=(0.45, 0.06, 0.1), sonrisa=-0.25, lunares=((-12, 180),)),
    # El Bastián, 17: emo llorón.
    "bastian": R(iris="cafe", ojo_ancho=1.06, ojo_alto=1.05, ceja_grosor=0.85, ceja_arco=1.0, ceja_angulo=-1.3,
                 delineado=0.5, ojeras=0.9, sonrisa=-0.45, labio_sup=0.9, rubor=0.3),
    # El cabro del polerón noventero: nadie se acuerda de su cara.
    "cabro_borroso": R(edad="nino", iris="cafe_oscuro", sonrisa=0.0, borroso=True),
    # La señora Carmen, 72: la vecina gruñona.
    "carmen": R(mujer=True, edad="viejo", iris="cafe_oscuro", ojo_ancho=0.92, ojo_alto=0.8, parpado=0.3,
                ceja_grosor=0.65, ceja_arco=0.6, ceja_angulo=1.2, sonrisa=-0.8, labio_sup=0.6, labio_inf=0.7,
                labial=(0.55, 0.12, 0.16), arrugas=1.0, ojeras=0.4, pestanas=0.3),
    # Don Tito, 60: almacenero copuchento.
    "don_tito": R(edad="viejo", iris="cafe", ojo_alto=0.95, ceja_grosor=1.2, ceja_arco=1.4, ceja_alto=-1.0,
                  sonrisa=0.5, barba="bigote", barba_fuerza=1.0, rubor=0.5, arrugas=0.6, mirada=1.5),
    # Don Lucho, 65: botillero, bigote canoso grande.
    "don_lucho": R(edad="viejo", iris="cafe_oscuro", ojo_alto=0.85, parpado=0.35, ceja_grosor=1.6, ceja_arco=0.5,
                   ceja_angulo=0.4, sonrisa=-0.1, barba="bigote_grande", arrugas=0.8),
    # Don Enrique, 70: el curao del pasaje, nariz roja.
    "don_enrique": R(edad="viejo", iris="gris", ojo_alto=0.85, parpado=0.55, ceja_grosor=1.0, ceja_arco=0.9,
                     ceja_angulo=-0.5, sonrisa=0.2, barba="dias", barba_fuerza=1.0, nariz_roja=1.0, rubor=0.6,
                     arrugas=1.0, ojeras=0.7),
    # El sopaipillero: 20 años en la esquina, amable.
    "sopaipillero": R(edad="adulto", iris="cafe_oscuro", ojo_alto=0.9, ceja_grosor=1.1, ceja_arco=1.0,
                      sonrisa=0.6, barba="bigote", arrugas=0.45, rubor=0.3),
    # La niña de la pelota, unos 9 años.
    "nina": R(mujer=True, edad="nino", iris="cafe", ojo_ancho=1.08, ojo_alto=1.15, ceja_grosor=0.7,
              sonrisa=0.5, rubor=0.55, pecas=18, pestanas=0.4),
}

# ------------------------------------------------------------------ genéricas (receta.gd: cara 0..15)
GENERICAS = [
    R(barba="dias", ceja_grosor=1.2, sonrisa=0.1),                                       # 0 hombre barba de días
    R(ceja_grosor=0.95, sonrisa=0.2, iris="cafe_oscuro"),                                # 1 hombre lampiño
    R(barba="completa", ceja_grosor=1.25, iris="cafe"),                                  # 2 hombre barba
    R(lentes=(0.08, 0.07, 0.07), barba="dias", barba_fuerza=0.6, sonrisa=0.15),          # 3 hombre lentes
    R(mujer=True, delineado=0.4, rubor=0.35, sonrisa=0.25, labial=(0.72, 0.36, 0.4)),    # 4 mujer
    R(mujer=True, delineado=1.0, cola_delineado=0.8, labial=(0.5, 0.22, 0.27), iris="cafe_oscuro"),  # 5 delineado
    R(mujer=True, pecas=30, rubor=0.4, sonrisa=0.35, iris="avellana"),                   # 6 pecas
    R(edad="viejo", barba="bigote", arrugas=0.9, ceja_grosor=1.2, sonrisa=0.1),          # 7 viejo bigote
    R(mujer=True, edad="viejo", arrugas=1.0, sonrisa=0.3, labio_sup=0.7, rubor=0.3, pestanas=0.3),  # 8 vieja
    R(edad="nino", sonrisa=0.4, rubor=0.4, ojo_alto=1.1),                                # 9 cabro
    R(barba="bigote", barba_fuerza=0.9, sonrisa=0.2, iris="cafe"),                       # 10 hombre bigote
    R(barba="dias", ceja_grosor=1.4, ceja_angulo=0.8, sonrisa=-0.3, parpado=0.3),        # 11 hombre serio
    R(mujer=True, iris="negro", ceja_grosor=1.05, rubor=0.25, labial=(0.55, 0.25, 0.25), sonrisa=0.2),  # 12 morena
    R(mujer=True, delineado=1.2, cola_delineado=1.0, labial=(0.2, 0.06, 0.1), lunares=((15, 177),),
      piercing=("nariz",)),                                                              # 13 punk
    R(mujer=True, lentes=(0.15, 0.08, 0.1), rubor=0.3, sonrisa=0.3),                     # 14 mujer lentes
    R(mujer=True, edad="joven", pecas=14, labial=(0.85, 0.4, 0.5), rubor=0.5, sonrisa=0.45,
      ojo_ancho=1.08, ojo_alto=1.1),                                                     # 15 chica joven
]

EXPRESIONES = ["normal", "cerrados", "boca"]


# ================================================================== geometría


def _perfil(v):
    return np.interp(v, PERFIL_V, PERFIL_R)


def malla():
    """X, Y en mm sobre la escultura (supermuestreada) y el ángulo, para los rasgos laterales."""
    ys, xs = np.mgrid[0:H * SS, 0:W * SS].astype(float)
    u = (xs + 0.5) / (W * SS)
    v = (ys + 0.5) / (H * SS)
    th = (u - 0.5) * 2.0 * math.pi
    X = np.sin(th) * CAB_RX * _perfil(v)
    Y = v * CAB_ALTO
    return X, Y, th


def suave(d, borde=0.6):
    """1 donde d <= 0, baja a 0 en d = borde (d en mm)."""
    return np.clip(0.5 - d / max(borde, 1e-6), 0.0, 1.0)


def campana(x, c, w):
    return np.exp(-((x - c) / w) ** 2)


def elipse(X, Y, cx, cy, rx, ry):
    """Distancia aproximada (mm) al borde de una elipse; negativa dentro."""
    k = np.sqrt(((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2)
    return (k - 1.0) * min(rx, ry)


def sombreado(mujer):
    suf = "_mujer" if mujer else ""
    nor = np.asarray(Image.open(os.path.join(FUENTES, "cabeza_normal%s.png" % suf)).convert("RGB"), float) / 255.0
    ao = np.asarray(Image.open(os.path.join(FUENTES, "cabeza_ao%s.png" % suf)).convert("L"), float) / 255.0
    n = nor * 2.0 - 1.0
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
    luz = np.array([0.25, -0.8, 0.55])
    luz /= np.linalg.norm(luz)
    lam = np.clip((n * luz).sum(axis=2), 0.0, 1.0)
    s = (0.55 + 0.5 * lam) * (0.35 + 0.65 * ao ** 2)
    ys, xs = np.mgrid[0:H, 0:W].astype(float)
    frente = (np.abs(xs - W / 2) < 20) & (ys > H * 0.45) & (ys < H * 0.75)
    s = s / s[frente].mean()
    s = np.asarray(Image.fromarray(((np.clip(s, 0, 2) / 2) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)), float) / 255 * 2
    s = np.clip(1.0 + (s - 1.0) * 0.5, 0.76, 1.1)
    # Al tamaño supermuestreado.
    return np.kron(s, np.ones((SS, SS)))


# ================================================================== pintor


class Lienzo:
    def __init__(self, r, semilla):
        self.r = r
        self.X, self.Y, self.th = malla()
        h, w = self.X.shape
        self.piel = np.ones((h, w, 3))      # multiplicador de la piel (sRGB, 1 = GRIS)
        self.pelo = np.zeros((h, w))         # 0..1 cuánto pelo (cejas, barba)
        self.crudo = np.zeros((h, w))        # 0..1 cobertura de color crudo
        self.col = np.zeros((h, w, 3))       # color crudo
        self.rng = np.random.default_rng(semilla)

    # -- capas
    def mult(self, m, k):
        k = np.array(k if isinstance(k, (tuple, list, np.ndarray)) else (k, k, k), float)
        self.piel *= 1.0 + (k - 1.0) * m[..., None]

    def crudo_pintar(self, m, c):
        c = np.array(c, float)
        self.col = self.col * (1 - m[..., None]) + c * m[..., None]
        self.crudo = self.crudo * (1 - m) + m  # lo nuevo tapa a lo anterior

    def pelo_pintar(self, m):
        self.pelo = np.maximum(self.pelo, np.clip(m, 0, 1))

    def tapar_crudo(self, m):
        """Piel encima de lo crudo (párpados cerrados)."""
        self.crudo *= 1.0 - m


def ruido_ss(w, h, celdas, oct, semilla):
    n = ruido(w, h, celdas, oct, semilla)
    return np.kron(n, np.ones((SS, SS)))


def pintar_piel(L, r, semilla):
    X, Y = L.X, L.Y
    n = ruido_ss(W, H, 32, 3, semilla)
    L.mult(np.ones_like(X), 1.0)
    L.piel *= (0.975 + n * 0.05)[..., None]
    # Zona T algo más clara, contorno de la mandíbula algo más frío.
    L.mult(campana(X, 0, 10) * campana(Y, 120, 40), 1.025)
    rubor = r["rubor"] + (0.15 if r["mujer"] else 0.0) + (0.2 if r["edad"] == "nino" else 0.0)
    if rubor > 0:
        for s in (-1, 1):
            m = suave(elipse(X, Y, 37 * s, 150, 16, 10), 9.0) * rubor
            L.mult(m, (1.10, 0.94, 0.95))
    if r["nariz_roja"] > 0:
        L.mult(suave(elipse(X, Y, 0, 153, 7, 8), 4.0) * r["nariz_roja"], (1.18, 0.82, 0.84))
    if r["ojeras"] > 0:
        for s in (-1, 1):
            m = suave(elipse(X, Y, OJO_X * s + 2 * s, OJO_Y + 9, 12, 4.5), 4.0) * r["ojeras"]
            L.mult(m, (0.84, 0.8, 0.88))


def pintar_arrugas(L, r):
    a = r["arrugas"] + (0.25 if r["edad"] == "adulto" else 0.0)
    if a <= 0:
        return
    X, Y = L.X, L.Y
    # Frente: líneas onduladas.
    for k, y0 in enumerate((70, 78, 86)):
        y = y0 + np.sin(X * 0.12 + k) * 1.2
        m = suave(np.abs(Y - y) - 0.5, 0.8) * suave(np.abs(X) - (34 - k * 5), 6.0)
        L.mult(m * a, 0.86)
    # Patas de gallo.
    for s in (-1, 1):
        for k in range(3):
            ang = (k - 1) * 0.45
            cx, cy = (OJO_X + 18) * s, OJO_Y + 1
            dx, dy = X - cx, Y - cy
            along = dx * s * math.cos(ang) + dy * math.sin(ang)
            perp = -dx * s * math.sin(ang) + dy * math.cos(ang)
            m = suave(np.abs(perp) - 0.35, 0.6) * suave(np.abs(along - 3) - 3, 1.5)
            L.mult(m * a, 0.84)
        # Surco nasolabial: de la aleta a la comisura.
        t = np.clip((Y - 158) / 34, 0, 1)
        x_s = (12 + 10 * np.sin(t * math.pi * 0.5)) * s
        m = suave(np.abs(X - x_s) - 0.3, 2.2) * np.sin(np.clip(t, 0, 1) * math.pi) * ((Y > 158) & (Y < 192))
        L.mult(m * a, 0.86)
        # Bolsas bajo los ojos.
        m = suave(np.abs(Y - (OJO_Y + 10 + 0.04 * (X - OJO_X * s) ** 2)) - 0.4, 0.8) * suave(np.abs(X - OJO_X * s) - 10, 2)
        L.mult(m * a, 0.86)


# -- ojos ---------------------------------------------------------------


def curvas_ojo(X, r, s):
    """Para el ojo del lado s: t (-1..1, interior->exterior), alto del párpado de arriba y de abajo."""
    w = 15.0 * r["ojo_ancho"] * (1.08 if r["edad"] == "nino" else 1.0)
    cx = OJO_X * s
    t = (X - cx) * s / w  # + hacia afuera
    t_c = np.clip(t, -1, 1)
    base = np.clip(1 - t_c ** 2, 0, 1)
    alto = r["ojo_alto"] * (1.15 if r["edad"] == "nino" else 1.0) * (0.85 if r["edad"] == "viejo" else 1.0)
    inclina = r["ojo_inclina"] + (0.4 if r["mujer"] else 0.0)
    # El punto más alto del párpado queda un poco hacia adentro; el borde exterior sube.
    sup = OJO_Y - 6.0 * alto * (base ** 0.6) * (1 - 0.12 * t_c) - inclina * t_c
    sup = sup + r["parpado"] * 2.4 * base ** 0.5
    inf = OJO_Y + 3.6 * alto * base ** 0.9 - inclina * t_c * 0.6
    return t, w, sup, inf


def pintar_ojos(L, r, expr):
    X, Y = L.X, L.Y
    iris_c = np.array(IRIS[r["iris"]])
    pest = r["pestanas"] if r["pestanas"] is not None else (1.0 if r["mujer"] else 0.45)
    for s in (-1, 1):
        t, w, sup, inf = curvas_ojo(X, r, s)
        dentro_x = np.abs(t) < 1.0
        cx = OJO_X * s
        # Pliegue del párpado y sombra del párpado.
        pliegue = sup - 3.3 - r["parpado"] * 0.8
        m = suave(np.abs(Y - pliegue) - 0.35, 0.9) * suave(np.abs(t) - 0.85, 0.15)
        L.mult(m, 0.82)
        lid = suave(Y - sup, 0.5) * suave(pliegue - Y, 0.5) * suave(np.abs(t) - 1.05, 0.15)
        if r["sombra_ojos"] is not None:
            som = suave(Y - sup, 0.6) * suave((pliegue - 2.5) - Y, 2.0) * suave(np.abs(t) - 1.2, 0.25)
            L.mult(som, r["sombra_ojos"])
        else:
            L.mult(lid, 0.94)
        # Sombra bajo el ojo (suave).
        L.mult(suave(np.abs(Y - (inf + 1.6)) - 0.5, 1.2) * suave(np.abs(t) - 0.8, 0.3), 0.93)

        if expr == "cerrados":
            # Párpado cerrado: piel encima y la línea de pestañas curvada hacia abajo.
            linea = OJO_Y + 1.0 + 1.3 * np.clip(1 - np.clip(t, -1, 1) ** 2, 0, 1)
            m = suave(np.abs(Y - linea) - (0.8 + 0.5 * pest), 0.5) * suave(np.abs(t) - 1.0, 0.05)
            L.crudo_pintar(m * 0.95, (0.07, 0.05, 0.05))
            continue

        ojo = suave(Y - inf, 0.4) * suave(sup - Y, 0.4) * dentro_x
        # Esclerótica: algo gris, más oscura en las puntas y bajo el párpado.
        escl = np.ones(X.shape + (3,)) * np.array((0.74, 0.71, 0.67))
        oscuro = 0.72 + 0.28 * np.clip(1 - np.abs(t) ** 3, 0, 1)
        oscuro = oscuro * (0.75 + 0.25 * np.clip((Y - sup) / 2.0, 0, 1))
        escl *= oscuro[..., None]
        L.col = L.col * (1 - ojo[..., None]) + escl * ojo[..., None]
        L.crudo = np.maximum(L.crudo, ojo)
        # Carúncula (rosada, en la punta de adentro).
        car = suave(elipse(X, Y, cx - (w - 1.2) * s, (sup + inf) * 0.5, 1.4, 1.1), 0.4) * ojo
        L.col = L.col * (1 - car[..., None]) + np.array((0.62, 0.38, 0.38)) * car[..., None]
        # Iris: anillo oscuro, textura radial, pupila y brillo.
        ix = cx + r["mirada"]
        iy = OJO_Y - 0.2
        ri = 5.8 * (1.08 if r["edad"] == "nino" else 1.0)
        d = np.sqrt((X - ix) ** 2 + (Y - iy) ** 2)
        en_iris = suave(d - ri, 0.5) * ojo
        ang = np.arctan2(Y - iy, X - ix)
        rayos = 0.85 + 0.15 * np.sin(ang * 9 + d) * np.clip(d / ri, 0, 1)
        borde = 1.0 - 0.45 * np.clip((d - ri * 0.65) / (ri * 0.35), 0, 1)
        arriba = 0.7 + 0.3 * np.clip((Y - (sup + 0.5)) / 3.0, 0, 1)  # sombra del párpado
        c_iris = iris_c[None, None, :] * (rayos * borde * arriba)[..., None] * 1.25
        L.col = L.col * (1 - en_iris[..., None]) + c_iris * en_iris[..., None]
        pup = suave(d - 2.2, 0.4) * ojo
        L.col = L.col * (1 - pup[..., None]) + np.array((0.03, 0.02, 0.02)) * pup[..., None]
        bri = suave(elipse(X, Y, ix - 1.6, iy - 1.7, 1.0, 1.0), 0.35) * ojo
        L.col = L.col * (1 - bri[..., None]) + np.array((0.95, 0.94, 0.9)) * bri[..., None]

        # Línea de pestañas de arriba: más gruesa hacia afuera, con cola si es mujer o delineado.
        grosor = 0.55 + 0.7 * pest + 0.9 * r["delineado"] + 0.6 * np.clip(t, 0, 1) * (pest + r["delineado"])
        m = suave(np.abs(Y - (sup - grosor * 0.35)) - grosor * 0.5, 0.45) * suave(np.abs(t) - 1.02, 0.06)
        cola = r["cola_delineado"] + (0.35 * pest if r["mujer"] else 0.0)
        if cola > 0:
            # Cola: sigue la curva del párpado hacia afuera y arriba.
            tt = (X - cx) * s / w
            yc = sup - (tt - 1.0) * 2.2 * cola
            mc = suave(np.abs(Y - yc) - (0.9 - (tt - 1.0) * 0.8) * 0.6 * (0.7 + cola * 0.4), 0.4)
            mc *= (tt > 0.85) & (tt < 1.0 + 0.45 * cola)
            m = np.maximum(m, mc)
        L.crudo_pintar(m, (0.06, 0.045, 0.045))
        # Pestañas de abajo: una línea tenue en la mitad de afuera.
        m = suave(np.abs(Y - (inf + 0.35)) - 0.25 - 0.35 * r["delineado"], 0.5) * np.clip((t + 0.2) / 0.6, 0, 1) * (np.abs(t) < 1.0)
        L.mult(m, 0.55 if r["delineado"] < 0.5 else 0.3)
        if r["delineado"] >= 0.5:
            L.crudo_pintar(m * min(1.0, r["delineado"] - 0.3), (0.07, 0.05, 0.06))


def pintar_cejas(L, r):
    X, Y = L.X, L.Y
    hombre = not r["mujer"]
    grosor = r["ceja_grosor"] * (5.6 if hombre else 4.0) * (0.85 if r["edad"] == "viejo" else 1.0)
    n = ruido_ss(W, H, 64, 2, 77)
    for s in (-1, 1):
        x_in = (11.5 if hombre else 12.5) * s
        x_out = 47.0 * s
        u = (X - x_in) / (x_out - x_in)  # 0 adentro, 1 afuera
        uc = np.clip(u, 0, 1)
        y0 = CEJA_Y + r["ceja_alto"] - (1.0 if not hombre else 0.0)
        pico = 0.62
        arco = r["ceja_arco"] * (3.2 if not hombre else 2.2)
        y = y0 - arco * np.clip(1 - ((uc - pico) / pico) ** 2, 0, 1) + r["ceja_angulo"] * 3.4 * (1 - uc) ** 1.5
        y += 2.0 * np.clip((uc - pico) / (1 - pico), 0, 1) ** 2  # la cola baja
        th = grosor * (1.0 - 0.55 * uc ** 1.3) * (0.8 + 0.2 * np.clip(u * 6, 0, 1))
        largo = abs(x_out - x_in)
        m = suave(np.abs(Y - y) - th * 0.5, 0.5) * suave(-u * largo, 1.0) * suave((u - 1.0) * largo, 1.0)
        if r["ceja_corte"] and s == 1:
            m *= 1 - suave(np.abs(u - 0.55) - 0.05, 0.03)
        m *= 0.75 + 0.25 * n
        L.pelo_pintar(m * 0.95)


def pintar_nariz(L, r):
    X, Y = L.X, L.Y
    mujer = r["mujer"]
    ancho = 5.0 if mujer else 6.0
    for s in (-1, 1):
        L.mult(suave(elipse(X, Y, ancho * s, NARIZ_Y, 2.4, 1.2), 0.8), 0.5)       # fosas
        # Pliegue de la aleta.
        d = np.abs(np.sqrt(((X - (ancho + 1.5) * s) / 3.5) ** 2 + ((Y - (NARIZ_Y - 2.5)) / 4.5) ** 2) - 1.0)
        L.mult(suave(d - 0.12, 0.15) * (Y > NARIZ_Y - 7) * (Y < NARIZ_Y + 1), 0.86)
    L.mult(suave(elipse(X, Y, 0, NARIZ_Y - 8, 3.0, 4.0), 2.5), 1.07)              # punta
    L.mult(suave(np.abs(X) - 2.0, 1.0) * ((Y > 124) & (Y < NARIZ_Y - 12)), 1.035)  # puente
    L.mult(suave(np.abs(Y - (NARIZ_Y + 2.3)) - 0.6, 1.0) * suave(np.abs(X) - 5, 1.5), 0.86)  # bajo la nariz
    # Surco del labio (filtrum).
    for s in (-1, 1):
        L.mult(suave(np.abs(X - 3.2 * s) - 0.4, 0.8) * ((Y > NARIZ_Y + 3) & (Y < BOCA_Y - 5)), 0.95)


def pintar_boca(L, r, expr):
    X, Y = L.X, L.Y
    mujer = r["mujer"]
    nino = r["edad"] == "nino"
    wm = (19.0 if not mujer else 18.5) * r["boca_ancho"] * (0.82 if nino else 1.0)
    t = X / wm
    tc = np.clip(t, -1, 1)
    base = np.clip(1 - tc ** 2, 0, 1)
    son = r["sonrisa"]
    linea = BOCA_Y + 0.5 * base - son * 2.6 * tc ** 2
    ls = r["labio_sup"] * (4.6 if mujer else 3.6) * (0.8 if r["edad"] == "viejo" else 1.0)
    li = r["labio_inf"] * (6.2 if mujer else 5.0) * (0.75 if r["edad"] == "viejo" else 1.0)
    # Arco de cupido: dos picos y la V del medio.
    arco = 1 + 0.28 * campana(np.abs(X), 4.5, 2.8) - 0.22 * campana(X, 0, 1.6)
    y_sup = linea - ls * base ** 0.55 * arco
    y_inf = linea + li * base ** 0.75
    dentro = np.abs(t) < 1.0
    labio_s = suave(Y - linea, 0.35) * suave(y_sup - Y, 0.45) * dentro
    labio_i = suave(linea - Y, 0.35) * suave(Y - y_inf, 0.55) * dentro

    abierta = expr == "boca"
    if abierta:
        # Boca abierta: el labio de abajo baja; adentro oscuro, dientes de arriba, lengua.
        alto = 6.0 if not nino else 5.0
        y_ab = linea + alto * base ** 0.7
        hueco = suave(Y - y_ab, 0.4) * suave(linea - 0.4 - Y, 0.4) * (np.abs(t) < 0.88)
        labio_i = suave(y_ab - Y, 0.35) * suave(Y - (y_ab + li * 0.85 * base ** 0.75), 0.5) * dentro
        interior = np.ones(X.shape + (3,)) * np.array((0.2, 0.06, 0.06))
        dientes = suave(Y - (linea + 2.0), 0.4) * (np.abs(t) < 0.7)
        interior = interior * (1 - dientes[..., None]) + np.array((0.82, 0.79, 0.72)) * dientes[..., None]
        lengua = suave(elipse(X, Y, 0, y_ab - 0.3, wm * 0.45, 2.2), 0.6)
        interior = interior * (1 - lengua[..., None]) + np.array((0.5, 0.18, 0.18)) * lengua[..., None]
        L.col = L.col * (1 - hueco[..., None]) + interior * hueco[..., None]
        L.crudo = np.maximum(L.crudo, hueco)

    tono_s = (0.84, 0.64, 0.64) if not mujer else (0.86, 0.56, 0.6)
    tono_i = (0.93, 0.74, 0.73) if not mujer else (0.96, 0.66, 0.69)
    if r["labial"] is not None:
        lab = np.array(r["labial"])
        for m, k in ((labio_s, 0.85), (labio_i, 1.0)):
            L.crudo_pintar(m * 0.95, lab * k)
        if r["brillo_labios"]:
            bri = suave(elipse(X, Y, -2.5, (linea + y_inf) * 0.5 - 0.6, 3.2, 0.9), 0.6) * labio_i
            L.col = L.col * (1 - bri[..., None] * 0.5) + np.array((1, 1, 1)) * bri[..., None] * 0.5 * lab.max()
    else:
        L.mult(labio_s, tono_s)
        L.mult(labio_i, tono_i)
        if r["brillo_labios"]:
            L.mult(suave(elipse(X, Y, -2, (linea + y_inf) * 0.5 - 0.5, 3.5, 1.0), 1.0) * labio_i, 1.1)
    if not abierta:
        # Línea de la boca y comisuras.
        m = suave(np.abs(Y - linea) - 0.45, 0.5) * suave(np.abs(t) - 1.05, 0.05)
        L.mult(m, 0.5)
        for s in (-1, 1):
            L.mult(suave(elipse(X, Y, wm * 1.02 * s, BOCA_Y - son * 2.6, 1.3, 1.0), 0.6), 0.7)
    # Sombra bajo el labio y hoyuelos de la sonrisa.
    L.mult(suave(np.abs(Y - (BOCA_Y + li + 2.2)) - 0.8, 1.6) * suave(np.abs(X) - wm * 0.55, 2.0), 0.88)
    if son > 0.3:
        for s in (-1, 1):
            L.mult(suave(elipse(X, Y, (wm + 3.5) * s, BOCA_Y - 1, 0.9, 3.0), 1.0) * (son - 0.3), 0.75)


def pintar_barba(L, r):
    tipo = r["barba"]
    if not tipo:
        return
    X, Y0 = L.X, L.Y
    f = r["barba_fuerza"]
    wm = 19.0 * r["boca_ancho"]
    n = ruido_ss(W, H, 64, 2, 31)
    n2 = ruido_ss(W, H, 128, 1, 32)
    puntos = L.rng.random(X.shape)
    # Bordes deshilachados: se mueve la Y con ruido, así ningún borde es una línea recta.
    Y = Y0 + (n - 0.5) * 3.0 + (n2 - 0.5) * 2.0
    # Hebras: rayas finas que caen en diagonal desde el centro.
    hebras = 0.76 + 0.12 * np.sin(X * 1.3 + np.sign(X) * Y0 * 0.3 + n * 9.0) + 0.1 * (puntos - 0.5)
    ax = np.abs(X)
    # Contorno: de las patillas (cerca de la oreja) por la mandíbula hasta bajo el mentón.
    borde_sup = 172 - 22 * np.clip((ax - 24) / 34, 0, 1) ** 1.5
    region = np.clip((Y - borde_sup) / 10.0, 0, 1) * suave(Y - 232, 4.0) * suave(ax - 64, 6.0)
    patilla = suave(np.abs(ax - 61) - 3, 3.0) * np.clip((Y - 125) / 15, 0, 1) * suave(Y - 156, 6)
    # Bigote: sigue la curva del labio, grueso al centro, fino y caído en las puntas, con la
    # V del surco bajo la nariz.
    tb = np.clip(ax / (wm + 2.0), 0, 1)
    abajo_b = BOCA_Y - 3.2 + 2.6 * tb ** 2
    arriba_b = NARIZ_Y + 3.0 + 2.0 * tb + 9.0 * tb ** 2.5 + 1.2 * campana(X, 0, 2.5)
    bigote = suave(Y - abajo_b, 0.9) * suave(arriba_b - Y, 1.0) * suave(ax - (wm + 2.0), 2.0)
    boca = suave(elipse(X, Y0, 0, BOCA_Y + 1.5, wm + 1.0, 6.0), 0.8)
    if tipo == "dias":
        m = np.maximum(region, patilla * 0.8) * (1 - boca * 0.9)
        m = np.maximum(m, bigote * 0.85)
        L.pelo_pintar(m * (puntos < 0.5) * 0.3 * f)
        L.mult(m * f, (0.93, 0.93, 0.96))
    elif tipo == "sombra":
        m = np.maximum(region, bigote) * (1 - boca)
        L.pelo_pintar(m * (puntos < 0.35) * 0.3 * f)
    elif tipo == "ralo":
        m = np.maximum(region * suave(ax - 30, 8), bigote * 0.7) * (1 - boca)
        L.pelo_pintar(m * (puntos < 0.3) * 0.45 * f)
    elif tipo == "completa":
        m = np.maximum(np.maximum(region, patilla), bigote) * (1 - boca * 0.95)
        L.pelo_pintar(m * hebras * 0.95 * f)
    elif tipo == "candado":
        # Perilla: una gota bajo el labio que baja al mentón, unida al bigote por las comisuras.
        menton = suave(elipse(X, Y, 0, BOCA_Y + 18, wm * 0.55, 12), 2.5) * np.clip((Y0 - (BOCA_Y + 5)) / 3, 0, 1)
        lados = suave(np.abs(ax - (wm + 0.5)) - 1.3, 1.0) * (Y > BOCA_Y - 3) * suave(Y - (BOCA_Y + 14), 2)
        m = np.maximum(np.maximum(menton, bigote), lados) * (1 - boca * 0.95)
        L.pelo_pintar(m * hebras * 0.9 * f)
        L.pelo_pintar(region * (puntos < 0.3) * 0.22)
    elif tipo in ("bigote", "bigote_grande"):
        m = bigote
        if tipo == "bigote_grande":
            # Más tupido y con las puntas cayendo por los lados de la boca (de morsa).
            tg = np.clip(ax / (wm + 5.0), 0, 1)
            abajo_g = BOCA_Y - 1.0 + 8.0 * np.clip((ax - wm * 0.75) / 7, 0, 1) ** 0.8
            arriba_g = NARIZ_Y + 2.0 + 4.0 * tg ** 2 + 6.0 * np.clip((ax - wm) / 5, 0, 1)
            caido = suave(Y - abajo_g, 1.2) * suave(arriba_g - Y, 1.0) * suave(ax - (wm + 4.5), 2.0)
            m = np.maximum(bigote, caido * (1 - boca * (ax < wm - 1)))
        if f < 0.75:  # bigote ralo de cabro: pelos sueltos
            m = m * (puntos < 0.3 + f * 0.6)
        L.pelo_pintar(m * hebras * min(1.0, f + 0.25))


def pintar_extras(L, r):
    X, Y = L.X, L.Y
    if r["pecas"]:
        for _ in range(r["pecas"]):
            x = L.rng.uniform(-44, 44)
            y = L.rng.uniform(135, 162) if abs(x) > 8 else L.rng.uniform(128, 152)
            L.mult(suave(elipse(X, Y, x, y, 0.75, 0.75), 0.3), (0.8, 0.7, 0.66))
    for (x, y) in r["lunares"]:
        L.mult(suave(elipse(X, Y, x, y, 0.9, 0.9), 0.3), (0.45, 0.36, 0.32))
    if r["cicatriz"]:
        # Corte en la ceja izquierda y una cicatriz clara en la mejilla.
        m = suave(np.abs((X - 28) * 0.8 + (Y - 145) * 0.6) - 0.4, 0.4) * suave(np.abs(Y - 145) - 5, 1)
        L.mult(m, 1.12)
    for p in r["piercing"]:
        pos = {"nariz": (6.5, NARIZ_Y - 2.5, 1.0), "ceja": (40, CEJA_Y + 1, 1.0), "labio": (-7, BOCA_Y + 6.5, 1.1)}[p]
        m = suave(elipse(X, Y, pos[0], pos[1], pos[2], pos[2]), 0.3)
        L.crudo_pintar(m, (0.78, 0.78, 0.8))
    if r["lentes"] is not None:
        c = r["lentes"]
        for s in (-1, 1):
            cx = (OJO_X + 1) * s
            dx = np.abs(X - cx) - 15.0
            dy = np.abs(Y - (OJO_Y + 1)) - 9.5
            d = np.sqrt(np.maximum(dx + 3, 0) ** 2 + np.maximum(dy + 3, 0) ** 2) - 3 + np.minimum(np.maximum(dx + 3, dy + 3), 0)
            L.crudo_pintar(suave(np.abs(d) - 0.8, 0.4), c)
            # Patilla hacia la oreja.
            L.crudo_pintar(suave(np.abs(Y - (OJO_Y - 4)) - 0.8, 0.4) * ((np.abs(X) > OJO_X + 15.5) & (np.abs(X) < 68)) * (X * s > 0), c)
        L.crudo_pintar(suave(np.abs(Y - (OJO_Y - 2)) - 0.8, 0.4) * (np.abs(X) < 3.5), c)


def pintar(identidad, r, expr):
    semilla = sum(ord(ch) for ch in str(identidad)) * 7 + 3
    L = Lienzo(r, semilla)
    pintar_piel(L, r, semilla)
    pintar_arrugas(L, r)
    pintar_nariz(L, r)
    pintar_boca(L, r, expr)
    pintar_ojos(L, r, expr)
    pintar_cejas(L, r)
    pintar_barba(L, r)
    pintar_extras(L, r)

    # Juntar: piel (con su sombreado) / pelo (alfa) / crudo (alfa 0).
    sm = sombreado(r["mujer"])
    piel = GRIS * L.piel * sm[..., None]
    alfa = 1.0 - 0.75 * L.pelo
    rgb_piel = piel * (1 - L.pelo[..., None]) + (GRIS * 0.85 * sm)[..., None] * L.pelo[..., None]
    crudo = L.col * (0.8 + 0.2 * sm)[..., None]

    def bajar(a):
        sh = a.shape
        if a.ndim == 2:
            return a.reshape(H, SS, W, SS).mean(axis=(1, 3))
        return a.reshape(H, SS, W, SS, sh[2]).mean(axis=(1, 3))

    cob = bajar(L.crudo)
    col = bajar(crudo * L.crudo[..., None]) / np.maximum(cob, 1e-6)[..., None]
    rgb_p = bajar(rgb_piel * (1 - L.crudo[..., None])) / np.maximum(1 - cob, 1e-6)[..., None]
    alfa = bajar(alfa)
    es_crudo = cob > 0.45
    rgb = np.where(es_crudo[..., None], col, rgb_p)
    a = np.where(es_crudo, 0.0, np.clip(alfa, 0.25, 1.0))
    if r["borroso"]:
        # Nadie se acuerda de su cara: todo lo de la cara se deshace.
        im = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8), "RGB").filter(ImageFilter.GaussianBlur(3.2))
        rgb = np.asarray(im, float) / 255.0
        a = np.ones_like(a)
    rgb = cuantizar(np.clip(rgb, 0, 1))
    im = Image.fromarray(np.dstack([(rgb * 255).astype(np.uint8), (a * 255).astype(np.uint8)]), "RGBA")
    nombre = ("rostro_%02d_%s" % (identidad, expr)) if isinstance(identidad, int) else ("rostro_%s_%s" % (identidad, expr))
    im.save(os.path.join(SALIDA, nombre + ".png"))
    escribir_import(nombre, borde_alfa=False)


def todos(solo=None):
    lista = [(i, r) for i, r in enumerate(GENERICAS)] + list(CARAS.items())
    for ident, r in lista:
        if solo and str(ident) not in solo:
            continue
        for e in EXPRESIONES:
            pintar(ident, r, e)
    print("ok rostros", len(lista), "x", len(EXPRESIONES))


if __name__ == "__main__":
    import sys
    todos(sys.argv[1:] or None)
