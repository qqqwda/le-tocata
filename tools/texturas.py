"""Generador de texturas pixel art para Le Tocata (estética PS1, Santiago 2006).

Uso:  python tools/texturas.py
Escribe PNGs en texturas/gen/. Deterministas (semilla fija): se pueden regenerar sin miedo.
Las texturas "tintables" son casi grises: el color real lo pone `color_base` del material.
Cuantiza a 5 bits por canal (color de 15 bits, como la PS1).
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SALIDA = os.path.join(RAIZ, "texturas", "gen")
FUENTES = "C:/Windows/Fonts/"
os.makedirs(SALIDA, exist_ok=True)

rng = np.random.default_rng(2006)


# ------------------------------------------------------------------ utilidades

def ruido(w, h, celdas=8, octavas=3, semilla=None):
    """Ruido de valor periódico (tilea perfecto) en [0, 1]."""
    r = np.random.default_rng(semilla) if semilla is not None else rng
    total = np.zeros((h, w))
    amp, suma = 1.0, 0.0
    for o in range(octavas):
        cx, cy = celdas * 2 ** o, max(1, round(celdas * 2 ** o * h / w))
        g = r.random((cy, cx))
        ys = np.arange(h) * cy / h
        xs = np.arange(w) * cx / w
        y0 = np.floor(ys).astype(int); x0 = np.floor(xs).astype(int)
        fy = (ys - y0)[:, None]; fx = (xs - x0)[None, :]
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        y1 = (y0 + 1) % cy; x1 = (x0 + 1) % cx
        a = g[y0][:, x0]; b = g[y0][:, x1]; c = g[y1][:, x0]; d = g[y1][:, x1]
        v = a * (1 - fx) * (1 - fy) + b * fx * (1 - fy) + c * (1 - fx) * fy + d * fx * fy
        total += v * amp
        suma += amp
        amp *= 0.5
    return total / suma


def gris(v):
    return np.stack([v, v, v], axis=-1)


def color(c, h, w):
    return np.ones((h, w, 3)) * np.array(c, dtype=float)


def grieta(img, n, largo, col, semilla=None, grosor=1):
    r = np.random.default_rng(semilla) if semilla is not None else rng
    h, w = img.shape[:2]
    for _ in range(n):
        x, y = r.integers(0, w), r.integers(0, h)
        ang = r.random() * math.tau
        for _ in range(largo):
            for g in range(grosor):
                img[int(y) % h, (int(x) + g) % w] = col
            ang += r.normal(0, 0.6)
            x += math.cos(ang); y += math.sin(ang)
    return img


def mancha(img, n, radio, col, fuerza, semilla=None):
    r = np.random.default_rng(semilla) if semilla is not None else rng
    h, w = img.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    col = np.array(col, dtype=float)
    for _ in range(n):
        cx, cy = r.integers(0, w), r.integers(0, h)
        rad = radio * (0.5 + r.random())
        dx = np.minimum(abs(xx - cx), w - abs(xx - cx))
        dy = np.minimum(abs(yy - cy), h - abs(yy - cy))
        d = np.sqrt(dx ** 2 + dy ** 2) / rad
        k = np.clip(1 - d, 0, 1) * fuerza * (0.6 + 0.4 * ruido(w, h, 6, 2))
        img[:] = img * (1 - k[..., None]) + col * k[..., None]
    return img


def cuantizar(arr):
    arr = np.clip(arr, 0, 1)
    return np.round(arr * 31) / 31


def guardar(nombre, arr, alfa=None):
    arr = cuantizar(arr)
    rgb = (arr * 255).astype(np.uint8)
    if alfa is not None:
        a = (np.clip(alfa, 0, 1) * 255).astype(np.uint8)
        im = Image.fromarray(np.dstack([rgb, a]), "RGBA")
    else:
        im = Image.fromarray(rgb, "RGB")
    im.save(os.path.join(SALIDA, nombre + ".png"))
    escribir_import(nombre)
    print("ok", nombre, im.size)


def escribir_import(nombre, borde_alfa=True):
    """Importa sin compresión VRAM (no difumina el pixel art) y con mipmaps (menos parpadeo de lejos).
    borde_alfa=False para las caras: ahí el alfa 0 es "color crudo" (ojos, dientes) y Godot, con
    fix_alpha_border, les pondría el color de los píxeles vecinos (los ojos quedaban en blanco)."""
    ruta = os.path.join(SALIDA, nombre + ".png.import")
    texto = ('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n'
             '[deps]\n\nsource_file="res://texturas/gen/%s.png"\n\n'
             '[params]\n\ncompress/mode=0\nmipmaps/generate=true\nmipmaps/limit=-1\n'
             'process/fix_alpha_border=%s\ndetect_3d/compress_to=0\n' % (nombre, "true" if borde_alfa else "false"))
    if os.path.exists(ruta):
        with open(ruta, encoding="utf-8") as f:
            actual = f.read()
        if borde_alfa or "process/fix_alpha_border=false" in actual:
            return
        # Ya importada por Godot con el borde: cambia solo ese parámetro.
        texto = actual.replace("process/fix_alpha_border=true", "process/fix_alpha_border=false")
    with open(ruta, "w", encoding="utf-8") as f:
        f.write(texto)


def lienzo(w, h, fondo=(0, 0, 0, 0)):
    im = Image.new("RGBA", (w, h), fondo)
    d = ImageDraw.Draw(im)
    d.fontmode = "1"  # sin antialias: pixel puro
    return im, d


def fuente(nombre, tam):
    return ImageFont.truetype(FUENTES + nombre, tam)


def texto_centrado(d, caja, txt, f, col):
    x0, y0, x1, y1 = caja
    bb = d.textbbox((0, 0), txt, font=f)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.text((x0 + (x1 - x0 - tw) // 2 - bb[0], y0 + (y1 - y0 - th) // 2 - bb[1]), txt, font=f, fill=col)


def guardar_pil(nombre, im, suciedad=0.25, semilla=1):
    """Ensucia un letrero dibujado con PIL (ruido + manchas) y lo cuantiza."""
    arr = np.asarray(im).astype(float) / 255.0
    h, w = arr.shape[:2]
    n = ruido(w, h, 6, 3, semilla)
    rgb = arr[..., :3] * (1 - suciedad * 0.6 + n[..., None] * suciedad * 0.6)
    rgb = rgb * (1 - 0.12 * (np.random.default_rng(semilla).random((h, w, 1)) < 0.04))
    guardar(nombre, rgb, arr[..., 3])


# ------------------------------------------------------------------ superficies tileables

def estuco():
    # Tile = 1 m. Sutil: se repite en todas las paredes, nada que llame la atención.
    w = h = 64
    n = ruido(w, h, 4, 4, 11)
    f = ruido(w, h, 32, 1, 12)
    v = 0.82 + n * 0.12 + (f - 0.5) * 0.05
    img = gris(v)
    r = np.random.default_rng(16)
    p = r.random((h, w))
    img[p < 0.03] *= 0.93
    mancha(img, 1, 4, (0.66, 0.5, 0.44), 0.35, 14)
    grieta(img, 1, 10, (0.66, 0.65, 0.63), 15)
    guardar("estuco", img)


def ladrillo():
    w = h = 64
    img = color((0.78, 0.76, 0.72), h, w)  # mortero
    r = np.random.default_rng(21)
    n = ruido(w, h, 16, 2, 22)
    for fila in range(16):
        y = fila * 4
        off = 8 if fila % 2 else 0
        for col in range(4):
            x = (col * 16 + off) % w
            base = np.array([0.62, 0.3, 0.2]) * (0.8 + r.random() * 0.35)
            if r.random() < 0.12:
                base = np.array([0.45, 0.22, 0.17])
            for yy in range(y, y + 3):
                for xx in range(x, x + 15):
                    img[yy % h, xx % w] = base * (0.85 + n[yy % h, xx % w] * 0.3)
    mancha(img, 2, 8, (0.4, 0.36, 0.33), 0.35, 23)
    guardar("ladrillo", img)


def concreto():
    w = h = 64
    n = ruido(w, h, 8, 4, 31)
    v = 0.84 + n * 0.12
    img = gris(v)
    r = np.random.default_rng(32)
    puntos = r.random((h, w))
    img[puntos < 0.05] *= 0.82
    img[puntos > 0.97] *= 1.08
    img[0, :] *= 0.6; img[:, 0] *= 0.6  # junta de paño
    img[1, :] *= 0.9; img[:, 1] *= 0.9
    grieta(img, 2, 20, (0.55, 0.55, 0.55), 33)
    mancha(img, 2, 6, (0.5, 0.48, 0.45), 0.45, 34)  # aceite / humedad
    for _ in range(5):  # chicles pegados
        img[r.integers(2, h), r.integers(2, w)] = (0.97, 0.95, 0.93)
    guardar("concreto", img)


def asfalto():
    w = h = 64
    n = ruido(w, h, 8, 3, 41)
    v = 0.78 + n * 0.12
    img = gris(v)
    r = np.random.default_rng(42)
    p = r.random((h, w))
    img[p < 0.08] *= 0.72
    img[p > 0.93] = np.clip(img[p > 0.93] * 1.35, 0, 1)
    # Parche de bacheo.
    img[20:38, 8:30] = img[20:38, 8:30] * 0.93
    img[20, 8:30] *= 0.85; img[37, 8:30] *= 0.85; img[20:38, 8] *= 0.85; img[20:38, 29] *= 0.85
    grieta(img, 4, 30, (0.45, 0.45, 0.47), 43)
    guardar("asfalto", img)


def baldosa():
    w = h = 64
    img = color((0.55, 0.53, 0.5), h, w)
    r = np.random.default_rng(51)
    n = ruido(w, h, 16, 2, 52)
    for ty in range(4):
        for tx in range(4):
            base = np.array([0.66, 0.32, 0.22]) * (0.82 + r.random() * 0.3)
            if r.random() < 0.08:
                base = np.array([0.55, 0.5, 0.42])  # baldosa cambiada
            y0, x0 = ty * 16, tx * 16
            blk = base * (0.85 + n[y0:y0 + 15, x0:x0 + 15, None] * 0.3)
            img[y0:y0 + 15, x0:x0 + 15] = blk
            if r.random() < 0.25:
                grieta(img[y0:y0 + 15, x0:x0 + 15], 1, 10, base * 0.6, int(r.integers(1000)))
    mancha(img, 2, 9, (0.3, 0.36, 0.22), 0.35, 53)  # musgo
    guardar("baldosa", img)


def teja():
    w = h = 64
    img = np.zeros((h, w, 3))
    r = np.random.default_rng(61)
    n = ruido(w, h, 8, 3, 62)
    for fila in range(4):
        for canal in range(8):
            base = np.array([0.66, 0.34, 0.2]) * (0.8 + r.random() * 0.35)
            off = 4 if fila % 2 else 0
            for yy in range(16):
                for xx in range(8):
                    x = (canal * 8 + xx + off) % w
                    y = fila * 16 + yy
                    curva = math.sin((xx + 0.5) / 8 * math.pi)
                    sombra = 0.55 + 0.45 * curva
                    if yy > 12:
                        sombra *= 0.6  # traslape
                    img[y, x] = base * sombra * (0.85 + n[y, x] * 0.3)
    mancha(img, 3, 7, (0.25, 0.27, 0.2), 0.4, 63)
    guardar("teja", img)


def zinc():
    w = h = 64
    n = ruido(w, h, 8, 3, 71)
    xs = np.arange(w)
    onda = 0.78 + 0.22 * np.sin(xs / 8 * math.tau)
    img = gris(np.ones((h, w)) * onda[None, :] * (0.88 + n * 0.12))
    mancha(img, 4, 6, (0.55, 0.32, 0.18), 0.65, 72)  # óxido
    # Chorreado de óxido desde los clavos.
    r = np.random.default_rng(73)
    for _ in range(6):
        x = r.integers(0, w)
        y0 = r.integers(0, h)
        for y in range(y0, y0 + r.integers(6, 20)):
            img[y % h, x] = img[y % h, x] * 0.7 + np.array([0.45, 0.25, 0.14]) * 0.3
    img[0:2, :] *= 0.75  # traslape de planchas
    guardar("zinc", img)


def madera():
    w = h = 64
    img = np.zeros((h, w, 3))
    r = np.random.default_rng(81)
    veta = ruido(w, h, 4, 3, 82)
    for t in range(8):
        base = np.array([0.55, 0.38, 0.24]) * (0.8 + r.random() * 0.3)
        for y in range(t * 8, t * 8 + 8):
            linea = 0.85 + 0.15 * np.sin(np.arange(w) * 0.35 + veta[y] * 12 + t)
            img[y] = base[None, :] * linea[:, None]
        img[t * 8 + 7] *= 0.45
        for clavo in (6, 38):
            img[t * 8 + 3, (clavo + t * 5) % w] = (0.25, 0.22, 0.2)
    guardar("madera", img)
    # Madera pintada y descascarada (tintable).
    g = gris(0.8 + veta * 0.15)
    for t in range(8):
        g[t * 8 + 7] *= 0.55
    pele = ruido(w, h, 8, 3, 83) > 0.68
    g[pele] = img[pele] * 1.1
    guardar("madera_pintada", g)


def pandereta():
    # Tile = 2 m x 2 m (4 placas de 50 cm entre pilares).
    w = h = 64
    n = ruido(w, h, 8, 4, 91)
    img = gris(0.8 + n * 0.14)
    r = np.random.default_rng(92)
    p = r.random((h, w))
    img[p < 0.06] *= 0.85
    for y in range(0, h, 16):
        img[y] *= 0.55
        img[(y + 1) % h] *= 0.92
    img[:, 0:3] *= 0.9  # pilar
    img[:, 3] *= 0.6
    mancha(img, 3, 8, (0.45, 0.47, 0.38), 0.35, 93)
    grieta(img, 2, 14, (0.5, 0.5, 0.5), 94)
    guardar("pandereta", img)


def tierra():
    w = h = 64
    n = ruido(w, h, 8, 4, 101)
    img = color((0.5, 0.38, 0.26), h, w) * (0.75 + n[..., None] * 0.4)
    r = np.random.default_rng(102)
    p = r.random((h, w))
    img[p < 0.05] = (0.62, 0.58, 0.52)
    img[(p > 0.05) & (p < 0.09)] *= 0.7
    mancha(img, 3, 7, (0.4, 0.45, 0.22), 0.4, 103)  # maleza
    guardar("tierra", img)


def pasto():
    w = h = 64
    n = ruido(w, h, 6, 3, 111)
    r = np.random.default_rng(112)
    img = np.zeros((h, w, 3))
    verde = np.array([0.42, 0.55, 0.25]); seco = np.array([0.62, 0.58, 0.32])
    mezcla = ruido(w, h, 4, 2, 113)
    img = verde * (1 - mezcla[..., None]) + seco * mezcla[..., None]
    img *= (0.7 + n[..., None] * 0.45)
    p = r.random((h, w))
    img[p < 0.15] *= 0.75
    img[p > 0.9] *= 1.2
    mancha(img, 2, 6, (0.45, 0.36, 0.25), 0.55, 114)  # peladeros de tierra
    guardar("pasto", img)


def hojas():
    # Copas de árbol: tintable (verde, morado de ciruelo, etc.). Tile = 1 m.
    w = h = 32
    n = ruido(w, h, 4, 3, 121)
    r = np.random.default_rng(122)
    v = 0.6 + n * 0.3
    p = r.random((h, w))
    v[p < 0.18] *= 0.45
    v[p > 0.88] *= 1.35
    guardar("hojas", gris(v))


def corteza():
    w, h = 32, 32
    n = ruido(w, h, 4, 3, 131)
    xs = np.arange(w)
    vetas = 0.8 + 0.2 * np.sin(xs * 1.3 + n * 6)
    img = color((0.42, 0.33, 0.25), h, w) * vetas[..., None]
    guardar("corteza", img)


# ------------------------------------------------------------------ con alfa (rejas, rayados, manchas)

def reja():
    # Barrotes: tile 1 m de ancho x 1.8 m de alto.
    w, h = 64, 112
    a = np.zeros((h, w))
    img = gris(np.ones((h, w)) * 0.9)
    for x in range(4, w, 8):
        a[6:h, x:x + 2] = 1
        a[2:6, x:x + 2] = 1
        a[1, x] = 1  # punta de lanza
        a[3, x - 1:x + 3] = 1
    for y in (8, 9, h - 10, h - 9, h // 2, h // 2 + 1):
        a[y, :] = 1
    oxido = ruido(w, h, 8, 3, 141) > 0.7
    img[oxido] = (0.5, 0.3, 0.18)
    img[:, :, :] *= (0.85 + 0.15 * ruido(w, h, 16, 1, 142))[..., None]
    guardar("reja", img, a)


def malla():
    # Malla Acma (rombos). Tile = 0.5 m.
    w = h = 32
    a = np.zeros((h, w))
    for y in range(h):
        for x in range(w):
            if (x + y) % 16 == 0 or (x - y) % 16 == 0:
                a[y, x] = 1
    img = gris(np.ones((h, w)) * 0.75)
    guardar("malla", img, a)


def reja_ventana():
    w, h = 64, 64
    im, d = lienzo(w, h)
    c = (230, 230, 230, 255)
    d.rectangle([0, 0, w - 1, h - 1], outline=c, width=3)
    for x in range(10, w - 4, 11):
        d.line([x, 0, x, h], fill=c, width=2)
    d.line([0, h // 2, w, h // 2], fill=c, width=2)
    # "Sol" típico de protección de ventana.
    d.arc([w // 2 - 18, h - 20, w // 2 + 18, h + 16], 180, 360, fill=c, width=2)
    d.arc([w // 2 - 9, h - 10, w // 2 + 9, h + 8], 180, 360, fill=c, width=2)
    for k in range(5):
        ang = math.pi + k * math.pi / 4
        d.line([w // 2, h, w // 2 + math.cos(ang) * 18, h + math.sin(ang) * 18], fill=c, width=1)
    guardar_pil("reja_ventana", im, 0.3, 151)


def puerta_reja():
    w, h = 32, 64
    im, d = lienzo(w, h)
    c = (230, 230, 230, 255)
    d.rectangle([0, 0, w - 1, h - 1], outline=c, width=2)
    for x in range(5, w - 2, 5):
        d.line([x, 0, x, h], fill=c, width=1)
    d.line([0, 30, w, 30], fill=c, width=2)
    d.rectangle([w - 8, 30, w - 3, 36], fill=c)  # chapa
    guardar_pil("puerta_reja", im, 0.3, 152)


def rayados():
    tags = ["KOTE", "PNK", "LOS\nWEONES", "ANKAP", "FLAITE", "NO+", "XOXO", "LTK"]
    colores = [(20, 20, 25), (200, 30, 40), (40, 60, 200), (230, 230, 230), (30, 150, 60), (240, 200, 30)]
    r = np.random.default_rng(161)
    for i in range(6):
        w, h = 96, 48
        im, d = lienzo(w, h)
        col = colores[i % len(colores)] + (255,)
        txt = tags[i]
        f = fuente(["impact.ttf", "comicbd.ttf", "segoeprb.ttf"][i % 3], 22 if "\n" not in txt else 16)
        # Trazo de "spray": dibuja varias veces desplazado.
        for k in range(3):
            d.multiline_text((6 + r.integers(0, 3), 6 + r.integers(0, 3)), txt, font=f, fill=col, spacing=0)
        if r.random() < 0.25:
            borde = colores[(i + 3) % len(colores)] + (255,)
            d.line([4, h - 8, w - 6, h - 10 - r.integers(0, 8)], fill=borde, width=2)
        # Chorreos.
        arr = np.asarray(im).copy()
        for _ in range(6):
            x = r.integers(6, w - 6)
            ys = np.where(arr[:, x, 3] > 0)[0]
            if len(ys):
                y0 = ys.max()
                arr[y0:min(h, y0 + r.integers(3, 12)), x] = col
        guardar_pil("rayado_%d" % i, Image.fromarray(arr), 0.15, 162 + i)


def mural():
    w, h = 128, 64
    im, d = lienzo(w, h, (60, 120, 170, 255))
    d.rectangle([0, 38, w, h], fill=(70, 130, 60, 255))
    # Cordillera.
    d.polygon([(0, 40), (20, 18), (34, 30), (55, 10), (75, 32), (96, 14), (128, 38), (128, 42), (0, 42)], fill=(110, 90, 140, 255))
    d.polygon([(48, 16), (55, 10), (62, 17)], fill=(240, 240, 240, 255))
    d.polygon([(90, 19), (96, 14), (102, 20)], fill=(240, 240, 240, 255))
    d.ellipse([96, 4, 116, 24], fill=(250, 200, 40, 255))
    f = fuente("impact.ttf", 15)
    d.text((6, 44), "VILLA LOS AROMOS", font=f, fill=(250, 240, 220, 255))
    d.rectangle([0, 0, w - 1, h - 1], outline=(30, 30, 30, 255), width=2)
    guardar_pil("mural", im, 0.35, 171)


def manchas():
    # Alfa suave: se usa con dither en el shader (psx_mancha).
    for i in range(4):
        w = h = 64
        n = ruido(w, h, 4, 4, 180 + i)
        yy, xx = np.mgrid[0:h, 0:w]
        d = np.sqrt((xx - w / 2) ** 2 + (yy - h / 2) ** 2) / (w / 2)
        a = np.clip((1 - d) * 1.6 - 0.25 + (n - 0.5) * 0.9, 0, 1)
        col = [(0.08, 0.07, 0.06), (0.18, 0.13, 0.08), (0.1, 0.1, 0.12), (0.22, 0.2, 0.17)][i]
        guardar("mancha_%d" % i, color(col, h, w), a * 0.85)


def hojarasca():
    w = h = 64
    a = np.zeros((h, w))
    img = np.zeros((h, w, 3))
    r = np.random.default_rng(191)
    for _ in range(60):
        x, y = r.integers(1, w - 2), r.integers(1, h - 2)
        c = [(0.55, 0.35, 0.12), (0.62, 0.48, 0.18), (0.4, 0.28, 0.12), (0.7, 0.62, 0.5)][r.integers(0, 4)]
        a[y:y + 2, x:x + 2] = 1
        img[y:y + 2, x:x + 2] = c
    for _ in range(4):  # papeles y colillas
        x, y = r.integers(2, w - 5), r.integers(2, h - 4)
        a[y:y + 2, x:x + 4] = 1
        img[y:y + 2, x:x + 4] = (0.85, 0.85, 0.8)
    guardar("hojarasca", img, a)


# ------------------------------------------------------------------ ventanas y puertas (UV de quad)

def ventanas():
    w, h = 48, 48
    r = np.random.default_rng(201)
    # Visillo iluminado (cortina de encaje), luz cálida.
    for nombre, fondo, tela, motivo in [
        ("ventana_visillo", (255, 196, 120), (255, 236, 200), True),
        ("ventana_cortina", (250, 170, 90), (200, 70, 50), False),
        ("ventana_cortina_verde", (245, 190, 110), (60, 110, 70), False),
    ]:
        im, d = lienzo(w, h, fondo + (255,))
        # Lámpara/cuarto al fondo.
        d.rectangle([18, 30, 30, 48], fill=(150, 90, 50, 255))
        d.ellipse([20, 10, 28, 16], fill=(255, 250, 220, 255))
        if motivo:
            for y in range(0, h, 4):
                for x in range((y // 4) % 2 * 2, w, 4):
                    d.point((x, y), fill=tela + (255,))
            d.rectangle([0, 0, w, 8], fill=tela + (255,))
        else:
            d.polygon([(0, 0), (16, 0), (12, 26), (8, h), (0, h)], fill=tela + (255,))
            d.polygon([(w, 0), (w - 16, 0), (w - 12, 26), (w - 8, h), (w, h)], fill=tela + (255,))
            for x in range(2, 14, 4):
                d.line([x, 0, x - 2, h], fill=tuple(int(c * 0.75) for c in tela) + (255,))
                d.line([w - x, 0, w - x + 2, h], fill=tuple(int(c * 0.75) for c in tela) + (255,))
        d.rectangle([0, 0, w - 1, h - 1], outline=(210, 210, 205, 255), width=2)
        d.line([w // 2, 0, w // 2, h], fill=(210, 210, 205, 255), width=2)
        guardar_pil(nombre, im, 0.12, int(r.integers(1000)))
    # TV: cuarto oscuro azul con silueta de sillón y tele.
    im, d = lienzo(w, h, (30, 45, 110, 255))
    d.rectangle([4, 28, 40, 48], fill=(14, 18, 40, 255))
    d.ellipse([10, 20, 20, 30], fill=(14, 18, 40, 255))
    d.rectangle([32, 14, 46, 26], fill=(150, 190, 255, 255))
    d.rectangle([0, 0, w - 1, h - 1], outline=(150, 150, 150, 255), width=2)
    d.line([w // 2, 0, w // 2, h], fill=(150, 150, 150, 255), width=2)
    guardar_pil("ventana_tv", im, 0.15, 202)
    # Oscura: vidrio con reflejo y cortina apenas visible.
    im, d = lienzo(w, h, (18, 20, 28, 255))
    d.polygon([(0, 0), (12, 0), (8, h), (0, h)], fill=(30, 26, 32, 255))
    d.line([6, h, 26, 0], fill=(48, 54, 70, 255), width=3)
    d.line([14, h, 34, 0], fill=(40, 44, 58, 255), width=1)
    d.rectangle([0, 0, w - 1, h - 1], outline=(170, 170, 165, 255), width=2)
    d.line([w // 2, 0, w // 2, h], fill=(170, 170, 165, 255), width=2)
    guardar_pil("ventana_oscura", im, 0.1, 203)
    # Fluorescente (cocina o almacén): luz fría.
    im, d = lienzo(w, h, (200, 230, 220, 255))
    d.rectangle([0, 30, w, h], fill=(150, 170, 160, 255))
    d.rectangle([6, 4, 42, 7], fill=(255, 255, 255, 255))
    d.rectangle([0, 0, w - 1, h - 1], outline=(170, 170, 165, 255), width=2)
    guardar_pil("ventana_fluorescente", im, 0.12, 204)


def puertas():
    w, h = 32, 64
    for nombre, base in [("puerta_madera", (110, 70, 40)), ("puerta_verde", (50, 90, 60)), ("puerta_azul", (50, 70, 110))]:
        im, d = lienzo(w, h, base + (255,))
        osc = tuple(int(c * 0.65) for c in base) + (255,)
        cla = tuple(min(255, int(c * 1.25)) for c in base) + (255,)
        for caja in ([4, 4, 27, 22], [4, 26, 14, 58], [17, 26, 27, 58]):
            d.rectangle(caja, outline=osc, width=1)
            d.line([caja[0] + 1, caja[3], caja[2], caja[3]], fill=cla)
        d.rectangle([7, 7, 24, 19], fill=(40, 40, 50, 255))  # vidrio
        d.rectangle([23, 34, 25, 37], fill=(200, 180, 90, 255))  # manilla
        d.rectangle([0, 0, w - 1, h - 1], outline=osc, width=1)
        guardar_pil(nombre, im, 0.35, hash(nombre) % 1000)


def cortina_metalica():
    w, h = 64, 64
    n = ruido(w, h, 8, 3, 211)
    img = np.zeros((h, w, 3))
    for y in range(h):
        k = 0.7 + 0.3 * math.sin(y / 4 * math.tau)
        img[y] = np.array([0.7, 0.72, 0.74]) * k
    img *= (0.85 + n[..., None] * 0.2)
    mancha(img, 3, 6, (0.5, 0.35, 0.22), 0.4, 212)
    guardar("cortina_metalica", img)


# ------------------------------------------------------------------ letreros

def letreros():
    # Botillería: letrero pintado a mano, rojo y blanco.
    im, d = lienzo(128, 32, (180, 30, 30, 255))
    d.rectangle([0, 0, 127, 31], outline=(240, 230, 210, 255), width=2)
    texto_centrado(d, (0, 0, 128, 24), "BOTILLERÍA", fuente("impact.ttf", 20), (250, 245, 230, 255))
    texto_centrado(d, (0, 22, 128, 32), "HIELO · CIGARROS · BEBIDAS", fuente("arialbd.ttf", 7), (250, 220, 90, 255))
    guardar_pil("letrero_botilleria", im, 0.35, 301)

    im, d = lienzo(128, 32, (235, 220, 160, 255))
    d.rectangle([0, 0, 127, 31], outline=(40, 80, 140, 255), width=2)
    texto_centrado(d, (0, 0, 128, 22), "ALMACÉN DON TITO", fuente("impact.ttf", 17), (40, 70, 140, 255))
    texto_centrado(d, (0, 21, 128, 32), "PAN AMASADO - ABARROTES", fuente("arialbd.ttf", 7), (170, 40, 40, 255))
    guardar_pil("letrero_almacen", im, 0.4, 302)

    im, d = lienzo(64, 32, (245, 240, 225, 255))
    texto_centrado(d, (0, 0, 64, 18), "SE VENDE", fuente("impact.ttf", 14), (200, 20, 20, 255))
    texto_centrado(d, (0, 17, 64, 30), "F: 5 559 2041", fuente("arialbd.ttf", 8), (20, 20, 20, 255))
    d.rectangle([0, 0, 63, 31], outline=(200, 20, 20, 255), width=1)
    guardar_pil("letrero_se_vende", im, 0.3, 303)

    im, d = lienzo(64, 32, (250, 210, 40, 255))
    texto_centrado(d, (0, 0, 64, 18), "FLETES", fuente("impact.ttf", 15), (20, 20, 20, 255))
    texto_centrado(d, (0, 17, 64, 30), "Y MUDANZAS", fuente("arialbd.ttf", 8), (20, 20, 20, 255))
    guardar_pil("letrero_fletes", im, 0.45, 304)

    im, d = lienzo(64, 24, (245, 245, 240, 255))
    texto_centrado(d, (0, 0, 64, 13), "CUIDADO", fuente("impact.ttf", 11), (20, 20, 20, 255))
    texto_centrado(d, (0, 12, 64, 24), "CON EL PERRO", fuente("arialbd.ttf", 8), (190, 20, 20, 255))
    guardar_pil("letrero_perro", im, 0.4, 305)

    im, d = lienzo(128, 20, (30, 70, 140, 255))
    d.rectangle([0, 0, 127, 19], outline=(240, 240, 240, 255), width=1)
    texto_centrado(d, (0, 0, 128, 20), "PSJE. LOS AROMOS", fuente("arialbd.ttf", 10), (245, 245, 245, 255))
    guardar_pil("letrero_calle", im, 0.25, 306)

    im, d = lienzo(32, 32)
    oct_ = [(10, 0), (22, 0), (32, 10), (32, 22), (22, 32), (10, 32), (0, 22), (0, 10)]
    d.polygon(oct_, fill=(240, 240, 240, 255))
    d.polygon([(x * 0.84 + 2.5, y * 0.84 + 2.5) for x, y in oct_], fill=(190, 20, 25, 255))
    texto_centrado(d, (0, 0, 32, 32), "PARE", fuente("arialbd.ttf", 9), (250, 250, 250, 255))
    guardar_pil("letrero_pare", im, 0.3, 307)

    im, d = lienzo(32, 48, (240, 240, 240, 255))
    d.rectangle([0, 0, 31, 13], fill=(20, 100, 60, 255))
    texto_centrado(d, (0, 0, 32, 13), "PARADA", fuente("arialbd.ttf", 7), (250, 250, 250, 255))
    for i, rec in enumerate(["317", "210", "348"]):
        texto_centrado(d, (0, 15 + i * 11, 32, 26 + i * 11), rec, fuente("arialbd.ttf", 9), (20, 20, 20, 255))
    guardar_pil("letrero_paradero", im, 0.3, 308)

    im, d = lienzo(64, 24, (250, 250, 245, 255))
    texto_centrado(d, (0, 0, 64, 24), "NO BOTAR\nBASURA", fuente("impact.ttf", 10), (30, 30, 30, 255))
    guardar_pil("letrero_basura", im, 0.5, 309)

    im, d = lienzo(48, 32, (250, 250, 240, 255))
    texto_centrado(d, (0, 0, 48, 14), "ARRIENDO", fuente("arialbd.ttf", 8), (20, 20, 120, 255))
    texto_centrado(d, (0, 12, 48, 24), "PIEZA", fuente("arialbd.ttf", 8), (20, 20, 120, 255))
    d.line([6, 27, 42, 27], fill=(60, 60, 60, 255))
    guardar_pil("letrero_pieza", im, 0.3, 310)

    # Recorrido de micro en el parabrisas.
    im, d = lienzo(128, 16, (245, 245, 235, 255))
    texto_centrado(d, (0, 0, 128, 16), "317  ESTACIÓN CENTRAL", fuente("arialbd.ttf", 9), (20, 20, 20, 255))
    guardar_pil("letrero_micro", im, 0.2, 311)

    # Teléfono público.
    im, d = lienzo(48, 16, (40, 70, 150, 255))
    texto_centrado(d, (0, 0, 48, 16), "TELÉFONO", fuente("arialbd.ttf", 8), (250, 250, 250, 255))
    guardar_pil("letrero_telefono", im, 0.2, 312)

    # Número de casa.
    for i, num in enumerate(["0412", "0418", "0426", "0433", "0441", "0457"]):
        im, d = lienzo(32, 12, (235, 235, 225, 255))
        d.rectangle([0, 0, 31, 11], outline=(40, 40, 40, 255), width=1)
        texto_centrado(d, (0, 0, 32, 12), num, fuente("arialbd.ttf", 8), (30, 30, 30, 255))
        guardar_pil("numero_%d" % i, im, 0.25, 320 + i)


def micro():
    # Costado de la micro amarilla: franja de ventanas, puerta y número.
    w, h = 128, 32
    im, d = lienzo(w, h, (238, 190, 30, 255))
    d.rectangle([0, 6, w, 17], fill=(30, 34, 40, 255))
    for x in range(6, w - 4, 14):
        d.line([x, 6, x, 17], fill=(200, 160, 25, 255), width=2)
    d.rectangle([0, 24, w, 25], fill=(190, 60, 30, 255))
    d.rectangle([8, 6, 18, 30], fill=(40, 40, 46, 255))  # puerta
    d.line([13, 6, 13, 30], fill=(200, 160, 25, 255))
    texto_centrado(d, (90, 19, 124, 31), "317", fuente("arialbd.ttf", 8), (30, 30, 30, 255))
    guardar_pil("micro_costado", im, 0.3, 401)
    # Frente.
    im, d = lienzo(64, 64, (238, 190, 30, 255))
    d.rectangle([4, 8, 60, 30], fill=(30, 34, 40, 255))
    d.line([32, 8, 32, 30], fill=(200, 160, 25, 255), width=2)
    d.rectangle([4, 0, 60, 8], fill=(245, 245, 235, 255))
    texto_centrado(d, (4, 0, 60, 9), "317", fuente("arialbd.ttf", 8), (20, 20, 20, 255))
    d.rectangle([4, 40, 60, 52], fill=(70, 70, 75, 255))
    for x in range(6, 58, 4):
        d.line([x, 40, x, 52], fill=(40, 40, 44, 255))
    d.ellipse([4, 54, 14, 62], fill=(255, 250, 210, 255))
    d.ellipse([50, 54, 60, 62], fill=(255, 250, 210, 255))
    guardar_pil("micro_frente", im, 0.3, 402)


# ------------------------------------------------------------------ personajes

def caras():
    """Caras de 16x16 con alfa (se pegan sobre la cabeza del color de la piel)."""
    N = (25, 18, 16, 255); B = (235, 235, 230, 255); M = (120, 45, 45, 255); S = (10, 10, 12, 255)
    for i, tipo in enumerate(["normal", "sonrisa", "aburrido", "lentes", "cerrados", "grito"]):
        im, d = lienzo(16, 16)
        if tipo == "lentes":
            d.rectangle([2, 5, 13, 7], fill=S)
            d.line([7, 6, 8, 6], fill=S)
        elif tipo == "cerrados":
            d.line([3, 7, 5, 7], fill=N); d.line([10, 7, 12, 7], fill=N)
        else:
            for x in (3, 10):
                d.rectangle([x, 5, x + 2, 7], fill=B)
                d.rectangle([x + 1, 6, x + 2, 7], fill=N)
        if tipo == "aburrido":
            d.line([3, 5, 5, 5], fill=N); d.line([10, 5, 12, 5], fill=N)
        else:
            d.line([3, 3, 5, 3], fill=N); d.line([10, 3, 12, 3], fill=N)
        if tipo == "sonrisa":
            d.line([5, 11, 10, 11], fill=M); d.point((4, 10), fill=M); d.point((11, 10), fill=M)
        elif tipo == "grito":
            d.rectangle([6, 10, 9, 13], fill=(60, 15, 15, 255))
        elif tipo == "aburrido":
            d.line([6, 12, 9, 12], fill=M)
        else:
            d.line([6, 11, 9, 11], fill=M)
        d.point((7, 9), fill=(0, 0, 0, 90))
        guardar_pil("cara_%d" % i, im, 0.0, 500 + i)


def estampados():
    """Estampados de polera: bandas inventadas (las mismas de los flyers)."""
    disenos = [("JAURÍA", (230, 230, 225)), ("CABLES\nPELAOS", (250, 210, 40)), ("RUIDO", (220, 40, 40)),
               ("Ⓐ", (230, 230, 225)), ("PATIO", (90, 200, 230)), ("☠", (230, 230, 225))]
    for i, (txt, col) in enumerate(disenos):
        im, d = lienzo(32, 32)
        f = fuente("impact.ttf", 10 if "\n" in txt else (11 if len(txt) > 4 else 13))
        if txt in ("Ⓐ", "☠"):
            f = fuente("seguisym.ttf", 24) if os.path.exists(FUENTES + "seguisym.ttf") else fuente("arialbd.ttf", 22)
        bb = d.multiline_textbbox((0, 0), txt, font=f, align="center", spacing=0)
        w, h = bb[2] - bb[0], bb[3] - bb[1]
        d.multiline_text(((32 - w) // 2 - bb[0], (32 - h) // 2 - bb[1]), txt, font=f, fill=col + (255,), align="center", spacing=0)
        guardar_pil("estampado_%d" % i, im, 0.25, 520 + i)


# ------------------------------------------------------------------ interior

def azulejo():
    # Tile = 1 m: 6 azulejos de ~16 cm, crema con uno decorado de vez en cuando.
    w = h = 60
    img = color((0.6, 0.6, 0.57), h, w)
    r = np.random.default_rng(601)
    for ty in range(6):
        for tx in range(6):
            base = np.array([0.93, 0.9, 0.8]) * (0.95 + r.random() * 0.06)
            y0, x0 = ty * 10, tx * 10
            img[y0:y0 + 9, x0:x0 + 9] = base
            img[y0, x0:x0 + 9] *= 1.05
            if r.random() < 0.05:
                img[y0 + 3:y0 + 6, x0 + 3:x0 + 6] = (0.3, 0.45, 0.65)
                img[y0 + 4, x0 + 1:x0 + 8] = (0.3, 0.45, 0.65)
                img[y0 + 1:y0 + 8, x0 + 4] = (0.3, 0.45, 0.65)
            if r.random() < 0.06:
                grieta(img[y0:y0 + 9, x0:x0 + 9], 1, 6, base * 0.6, int(r.integers(1000)))
    guardar("azulejo", img)


def hule():
    # Mantel de hule a cuadros con florcitas. Tile = 0.5 m.
    w = h = 32
    img = color((0.95, 0.94, 0.9), h, w)
    for y in range(h):
        for x in range(w):
            if (x // 8 + y // 8) % 2 == 0:
                img[y, x] = (0.78, 0.16, 0.16)
    r = np.random.default_rng(611)
    for _ in range(6):
        x, y = r.integers(1, w - 2), r.integers(1, h - 2)
        img[y, x] = (0.95, 0.8, 0.2)
        img[y - 1, x] = img[y + 1, x] = img[y, x - 1] = img[y, x + 1] = (0.3, 0.55, 0.3)
    guardar("hule", img)


def cuadros():
    # Calendario de la botillería (año 2006) y un cuadro religioso de la abuela.
    im, d = lienzo(32, 48, (245, 242, 230, 255))
    d.rectangle([0, 0, 31, 20], fill=(70, 110, 160, 255))
    d.polygon([(0, 20), (10, 8), (16, 14), (24, 6), (31, 18), (31, 20)], fill=(120, 100, 140, 255))
    d.polygon([(8, 10), (10, 8), (12, 10)], fill=(250, 250, 250, 255))
    texto_centrado(d, (0, 21, 32, 29), "JULIO 2006", fuente("arialbd.ttf", 6), (180, 20, 20, 255))
    for fila in range(4):
        for col in range(7):
            c = (40, 40, 40, 255) if col < 6 else (190, 30, 30, 255)
            d.point((2 + col * 4, 31 + fila * 4), fill=c)
            d.point((3 + col * 4, 31 + fila * 4), fill=c)
    d.ellipse([13, 34, 18, 39], outline=(200, 30, 30, 255))  # un día marcado
    guardar_pil("calendario", im, 0.25, 621)

    im, d = lienzo(32, 40, (90, 60, 30, 255))
    d.rectangle([3, 3, 28, 36], fill=(40, 70, 130, 255))
    d.ellipse([10, 5, 21, 16], fill=(230, 200, 80, 255))  # aureola
    d.ellipse([12, 7, 19, 14], fill=(220, 180, 150, 255))
    d.polygon([(9, 34), (15, 15), (16, 15), (22, 34)], fill=(70, 110, 190, 255))
    d.polygon([(12, 34), (15, 20), (16, 20), (19, 34)], fill=(235, 235, 240, 255))
    d.rectangle([0, 0, 31, 39], outline=(200, 160, 60, 255), width=2)
    guardar_pil("cuadro_virgen", im, 0.3, 622)

    im, d = lienzo(24, 24)
    d.ellipse([0, 0, 23, 23], fill=(240, 238, 228, 255), outline=(40, 40, 40, 255), width=2)
    for k in range(12):
        a = k / 12 * math.tau
        d.point((12 + math.cos(a) * 8.5, 12 + math.sin(a) * 8.5), fill=(30, 30, 30, 255))
    d.line([12, 12, 12, 5], fill=(20, 20, 20, 255), width=1)
    d.line([12, 12, 17, 14], fill=(20, 20, 20, 255), width=1)
    guardar_pil("reloj", im, 0.1, 623)


# ------------------------------------------------------------------ interior de la casa

def papel_mural():
    """Papel mural floreado y desteñido de casa de abuela. Tile = 0.5 m."""
    w = h = 32
    img = color((0.86, 0.8, 0.66), h, w)
    for x in range(w):
        if x % 8 in (0, 1):
            img[:, x] *= 0.94  # franjas
    r = np.random.default_rng(701)
    for cy, cx in [(6, 4), (22, 12), (14, 20), (30, 28)]:
        for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            img[(cy + dy) % h, (cx + dx) % w] = (0.7, 0.45, 0.42)
        img[cy % h, cx % w] = (0.85, 0.7, 0.35)
        img[(cy + 2) % h, cx % w] = (0.45, 0.55, 0.38)
        img[(cy + 3) % h, (cx + 1) % w] = (0.45, 0.55, 0.38)
    img *= (0.94 + ruido(w, h, 4, 2, 702) * 0.1)[..., None]
    mancha(img, 1, 3, (0.7, 0.6, 0.45), 0.2, 703)
    guardar("papel_mural", img)


def parquet():
    """Parquet de tablillas en espiga, encerado y gastado. Tile = 1 m."""
    w = h = 64
    img = np.zeros((h, w, 3))
    r = np.random.default_rng(711)
    for by in range(0, h, 8):
        for bx in range(0, w, 16):
            vertical = ((bx // 16) + (by // 8)) % 2 == 0
            base = np.array([0.58, 0.36, 0.2]) * (0.85 + r.random() * 0.25)
            for y in range(by, by + 8):
                for x in range(bx, bx + 16):
                    v = 1.0 + 0.06 * math.sin((x if vertical else y) * 1.7 + r.random())
                    img[y, x] = base * v
            img[by, bx:bx + 16] *= 0.7
            img[by:by + 8, bx] *= 0.7
    img *= (0.92 + ruido(w, h, 6, 2, 712) * 0.14)[..., None]
    guardar("parquet", img)


def alfombra():
    """Alfombra de living con borde y medallón. Tile = la alfombra entera (2 x 1.4 m)."""
    w, h = 64, 44
    img = color((0.45, 0.1, 0.1), h, w)
    img[2:-2, 2:-2] = (0.7, 0.55, 0.35)
    img[4:-4, 4:-4] = (0.5, 0.12, 0.12)
    ys, xs = np.mgrid[0:h, 0:w]
    d = np.abs(xs - w / 2) / (w / 2) + np.abs(ys - h / 2) / (h / 2)
    img[(d < 0.55) & (d > 0.45)] = (0.75, 0.6, 0.35)
    img[d < 0.2] = (0.2, 0.25, 0.4)
    img[0, ::2] = img[-1, ::2] = (0.9, 0.85, 0.75)  # flecos
    img *= (0.9 + ruido(w, h, 8, 2, 721) * 0.18)[..., None]
    guardar("alfombra", img)


def cubrecama():
    """Cubrecama de chenille con dibujos en relieve. Tile = 0.5 m."""
    w = h = 32
    img = color((0.88, 0.82, 0.78), h, w)
    for y in range(h):
        for x in range(w):
            if ((x + y) % 8 == 0) or ((x - y) % 8 == 0):
                img[y, x] = (0.8, 0.62, 0.65)
    img *= (0.95 + ruido(w, h, 16, 1, 731) * 0.08)[..., None]
    guardar("cubrecama", img)


def crochet():
    """Carpeta de crochet (alfa recortado)."""
    w = h = 32
    img = color((0.95, 0.93, 0.88), h, w)
    alfa = np.zeros((h, w))
    ys, xs = np.mgrid[0:h, 0:w]
    rr = np.hypot(xs - 15.5, ys - 15.5)
    ang = np.arctan2(ys - 15.5, xs - 15.5)
    alfa[(rr < 15) & ((rr.astype(int) % 3 == 0) | (np.abs(np.sin(ang * 8)) > 0.85))] = 1.0
    alfa[rr < 3] = 1.0
    guardar("crochet", img, alfa)


def azulejo_bano():
    w = h = 60
    img = color((0.55, 0.6, 0.62), h, w)
    r = np.random.default_rng(741)
    for ty in range(6):
        for tx in range(6):
            base = np.array([0.55, 0.72, 0.82]) * (0.94 + r.random() * 0.08)
            img[ty * 10:ty * 10 + 9, tx * 10:tx * 10 + 9] = base
    mancha(img, 1, 3, (0.45, 0.5, 0.45), 0.3, 742)
    guardar("azulejo_bano", img)


def pintadas():
    """Pintadas con texto fijo: guiños del 2006 (pingüinos, bandas de la época) y el Pato."""
    textos = {
        "pintada_lucro": ("NO + LUCRO", (200, 30, 40), "impact.ttf", 24),
        "pintada_pinguinos": ("PINGÜINOS\n2006", (30, 30, 35), "impact.ttf", 20),
        "pintada_bandas": ("TRONIC\nGUFI <3", (230, 60, 160), "comicbd.ttf", 18),
        "pintada_aromos": ("LOS AROMOS\nKONTROLA", (40, 60, 200), "segoeprb.ttf", 15),
        "pintada_pato": ("PATO\nVIVE", (235, 235, 230), "impact.ttf", 24),
        "pintada_micro": ("CHAO MICRO\nAMARILLA", (240, 200, 30), "impact.ttf", 16),
    }
    r = np.random.default_rng(171)
    for nombre, (txt, col, fnt, tam) in textos.items():
        w, h = 128, 64
        im, d = lienzo(w, h)
        f = fuente(fnt, tam)
        c = col + (255,)
        for k in range(3):
            d.multiline_text((6 + r.integers(0, 3), 4 + r.integers(0, 3)), txt, font=f, fill=c, spacing=0)
        arr = np.asarray(im).copy()
        for _ in range(8):
            x = r.integers(6, w - 6)
            ys = np.where(arr[:, x, 3] > 0)[0]
            if len(ys):
                y0 = ys.max()
                arr[y0:min(h, y0 + r.integers(3, 14)), x] = c
        guardar_pil(nombre, Image.fromarray(arr), 0.18, 180 + len(nombre))


if __name__ == "__main__":
    estuco(); ladrillo(); concreto(); asfalto(); baldosa(); teja(); zinc(); madera(); pandereta()
    tierra(); pasto(); hojas(); corteza()
    reja(); malla(); reja_ventana(); puerta_reja(); rayados(); mural(); manchas(); hojarasca()
    ventanas(); puertas(); cortina_metalica(); letreros(); micro()
    caras(); estampados()
    azulejo(); hule(); cuadros()
    pintadas()
    papel_mural(); parquet(); alfombra(); cubrecama(); crochet(); azulejo_bano()
    import texturas_personas; texturas_personas.todo()
