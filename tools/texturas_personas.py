"""Texturas de personas: cabezas "realistas" PS1 (cara + cuero cabelludo envueltos en un cilindro),
telas para la ropa, el ícono de pedido y el flyer meme de la oveja.

Cabezas (128x64): u da la vuelta a la cabeza (u=0.5 es el frente) y v va de la coronilla (0) al
mentón (1). Codificación para shaders/psx_persona.gdshader:
  alfa 1.0       -> piel: rgb es un multiplicador gris (~0.62) del color de piel.
  alfa 0.25-1.0  -> mezcla de pelo (0.25) a piel (1.0): cejas, barba, chasquilla.
  alfa 0         -> color crudo: blanco de los ojos, iris, dientes, lentes.
Rostros (256x128, "rostro_NN_expr"): las mismas caras para la cabeza esculpida en Blender
(tools/personas_blender.py), con los rasgos movidos a donde están en la escultura (ojos en v=0.485,
nariz en 0.695, boca en 0.80) y multiplicadas por el sombreado horneado (normales + oclusión de
texturas/fuentes/personas/). Misma codificación.
Se corre solo o desde texturas.py. Es determinista.
"""
import os
import numpy as np
from PIL import Image

from texturas import ruido, cuantizar, escribir_import, SALIDA, RAIZ, lienzo, fuente, texto_centrado

W, H = 128, 64
CX = 64.0      # centro de la cara en x
MEDIO = 27.0   # media cara en píxeles (~75 grados)
GRIS = 0.62
GRIS_ROSTRO = 0.81  # ver cabeza()

# Identidades: (nombre, rasgos)
IDENTIDADES = [
    ("hombre_barba_dias", dict(barba="dias", cejas=2)),
    ("hombre_lampino", dict(cejas=1)),
    ("hombre_barba", dict(barba="completa", cejas=2)),
    ("hombre_lentes", dict(lentes=True, cejas=1, barba="dias")),
    ("mujer", dict(mujer=True, cejas=1)),
    ("mujer_delineado", dict(mujer=True, delineado=True, cejas=1)),
    ("mujer_pecas", dict(mujer=True, pecas=True, cejas=1)),
    ("viejo_bigote", dict(bigote=True, viejo=True, cejas=2)),
    ("vieja", dict(mujer=True, viejo=True, cejas=1)),
    ("cabro", dict(nino=True, cejas=1)),
    ("hombre_bigote", dict(bigote=True, cejas=1, barba="dias")),
    ("hombre_serio", dict(cejas=3, barba="dias", ceno=True)),
    ("mujer_morena", dict(mujer=True, cejas=2)),
    ("mujer_punk", dict(mujer=True, delineado=True, lunar=True, cejas=1)),
    ("mujer_lentes", dict(mujer=True, lentes=True, cejas=1)),
    ("chica_joven", dict(mujer=True, pecas=True, cejas=1, labial=True)),
]
EXPRESIONES = ["normal", "cerrados", "boca"]


def _malla(w=W, h=H):
    """fx: -1..1 = media cara (~75 grados) a cada lado; fy: 0 coronilla .. 1 mentón."""
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    fx = (xs + 0.5 - w * 0.5) / (MEDIO * w / W)
    fy = (ys + 0.5) / h
    return fx, fy


# Rostros para la cabeza de Blender: v de la escultura -> v donde el pintor de caras pone cada rasgo.
RW, RH = 256, 128
ANCLAS_ESCULTURA = [0.0, 0.41, 0.485, 0.695, 0.80, 0.93, 1.0]
ANCLAS_PINTOR = [0.0, 0.395, 0.47, 0.625, 0.725, 0.92, 1.0]
FUENTES_PERSONAS = os.path.join(RAIZ, "texturas", "fuentes", "personas")


def _sombreado_rostro():
    """Luz de frente y desde arriba sobre las normales de la escultura, por la oclusión."""
    nor = np.asarray(Image.open(os.path.join(FUENTES_PERSONAS, "cabeza_normal.png")).convert("RGB"), float) / 255.0
    ao = np.asarray(Image.open(os.path.join(FUENTES_PERSONAS, "cabeza_ao.png")).convert("L"), float) / 255.0
    n = nor * 2.0 - 1.0  # espacio de objeto de Blender: x derecha, y atrás, z arriba
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
    luz = np.array([0.25, -0.8, 0.55])
    luz /= np.linalg.norm(luz)
    lam = np.clip((n * luz).sum(axis=2), 0.0, 1.0)
    s = (0.55 + 0.5 * lam) * (0.35 + 0.65 * ao ** 2)
    # El frente de la cara queda en 1 (mismo tono que el cuello y las manos) y el contraste se
    # aplana: la luz del juego hace el resto. Antes la cara quedaba al 60-78 % de la piel.
    fx, fy = _malla(s.shape[1], s.shape[0])
    frente = (np.abs(fx) < 0.6) & (fy > 0.45) & (fy < 0.75)
    s = s / s[frente].mean()
    return np.clip(1.0 + (s - 1.0) * 0.6, 0.72, 1.12)


def lamina_rostro():
    fx, fy = _malla(RW, RH)
    fy = np.interp(fy, ANCLAS_ESCULTURA, ANCLAS_PINTOR)
    return dict(w=RW, h=RH, fx=fx, fy=fy, sombra=_sombreado_rostro(), prefijo="rostro")


def _elipse(fx, fy, cx, cy, rx, ry):
    return ((fx - cx) / rx) ** 2 + ((fy - cy) / ry) ** 2


def _suave(d, borde=1.0):
    """1 dentro de la elipse (d<1), cae suave hasta 0 en d=1+borde."""
    return np.clip(1.0 - (d - 1.0) / borde, 0.0, 1.0)


def cabeza(idx, nombre, r, expr, lamina=None):
    if lamina is None:
        fx, fy = _malla()
        W_, H_ = W, H
    else:
        fx, fy, W_, H_ = lamina["fx"], lamina["fy"], lamina["w"], lamina["h"]
    # Gris de la piel: psx_persona lee la textura como sRGB (la pasa a lineal) y la multiplica
    # por 1.6. Con 0.62 la cara quedaba al 55 % del color de piel y el cuello al 100 %; 0.81
    # da 1.0 (las cabezas viejas se quedan como estaban).
    gris = GRIS if lamina is None else GRIS_ROSTRO
    rgb = np.full((H_, W_, 3), gris)
    a = np.ones((H_, W_))
    rng = np.random.default_rng(900 + idx)
    n = ruido(W_, H_, 16 * W_ // W, 2, 910 + idx)
    viejo = r.get("viejo", False)
    mujer = r.get("mujer", False)
    nino = r.get("nino", False)

    def mult(mask, k):
        k = np.array(k if isinstance(k, (tuple, list)) else (k, k, k), dtype=float)
        rgb[:] = rgb * (1.0 + (k - 1.0) * mask[..., None])

    # Variación leve de la piel.
    mult(np.ones_like(fx), 1.0)
    rgb *= (0.98 + n * 0.04)[..., None]
    # Lados y nuca un poco más oscuros (la luz real hace el resto).
    horneado = lamina is not None  # la escultura ya trae lados, mandíbula y mentón
    lado = np.clip((np.abs(fx) - 0.7) / 0.8, 0, 1)
    if not horneado:
        mult(lado, 0.9)
    # Frente iluminada y cuencas de los ojos.
    ojo_y = 0.47 if not nino else 0.5
    for s in (-1, 1):
        mult(_suave(_elipse(fx, fy, 0.36 * s, ojo_y, 0.25, 0.075), 0.9), 0.8)
        # Mejillas: rubor y pómulo.
        mult(_suave(_elipse(fx, fy, 0.48 * s, 0.6, 0.2, 0.08), 1.2), (1.06, 0.95, 0.94) if not mujer else (1.1, 0.92, 0.92))
        mult(_suave(_elipse(fx, fy, 0.5 * s, 0.53, 0.14, 0.04), 1.0), 1.06)
    mult(_suave(_elipse(fx, fy, 0.0, 0.36, 0.55, 0.06), 1.0), 1.05)
    # Nariz: puente claro, costados y sombra de abajo, fosas.
    nariz_b = 0.625 if not nino else 0.63
    puente = (np.abs(fx) < 0.07) & (fy > ojo_y) & (fy < nariz_b - 0.02)
    mult(puente.astype(float), 1.1)
    for s in (-1, 1):
        costado = (np.abs(fx - 0.12 * s) < 0.05) & (fy > ojo_y + 0.03) & (fy < nariz_b)
        mult(costado.astype(float), 0.86)
        mult(_suave(_elipse(fx, fy, 0.075 * s, nariz_b, 0.05, 0.012), 0.3), 0.45)
    mult(((np.abs(fx) < 0.15) & (np.abs(fy - nariz_b - 0.02) < 0.012)).astype(float), 0.72)
    # Surco nasolabial y mandíbula.
    for s in (-1, 1):
        surco = np.abs((fx - s * (0.17 + (fy - 0.62) * 0.9))) < 0.035
        surco &= (fy > 0.63) & (fy < 0.74)
        mult(surco.astype(float), 0.88 if not viejo else 0.75)
    mandibula = np.clip((np.abs(fx) - 0.55) / 0.3, 0, 1) * np.clip((fy - 0.62) / 0.2, 0, 1)
    mult(mandibula, 0.82 if not horneado else 0.94)
    bajo_menton = np.clip((fy - 0.9) / 0.08, 0, 1)
    mult(bajo_menton, 0.72 if not horneado else 0.9)

    # Boca.
    boca_y = 0.725 if not nino else 0.71
    ancho = 0.2 if not mujer else 0.22
    if nino:
        ancho = 0.15
    if expr == "boca":
        dentro = _elipse(fx, fy, 0, boca_y + 0.015, ancho * 0.9, 0.045) < 1.0
        rgb[dentro] = (0.16, 0.05, 0.05)
        a[dentro] = 0.0
        dientes = dentro & (fy < boca_y - 0.005)
        rgb[dientes] = (0.8, 0.77, 0.7)
        labio = (_elipse(fx, fy, 0, boca_y + 0.015, ancho * 1.05, 0.065) < 1.0) & ~dentro
        mult(labio.astype(float), (0.82, 0.58, 0.56))
    else:
        sup = (np.abs(fx) < ancho) & (fy > boca_y - 0.03) & (fy <= boca_y)
        inf = (np.abs(fx) < ancho * 0.82) & (fy > boca_y) & (fy < boca_y + 0.035 + (0.008 if mujer else 0))
        tono_sup = (0.78, 0.56, 0.55) if not mujer else (0.85, 0.48, 0.5)
        tono_inf = (0.9, 0.68, 0.66) if not mujer else (0.95, 0.58, 0.6)
        mult(sup.astype(float), tono_sup)
        mult(inf.astype(float), tono_inf)
        linea = (np.abs(fx) < ancho * 1.05) & (np.abs(fy - boca_y) < 0.008)
        mult(linea.astype(float), 0.5)
        mult(((np.abs(fx) < ancho * 0.6) & (np.abs(fy - boca_y - 0.06) < 0.012)).astype(float), 0.85)

    # Ojos.
    ojo_w = 0.2 if not nino else 0.22
    ojo_h = 0.032 if not nino else 0.04
    for s in (-1, 1):
        cx = 0.36 * s
        if expr == "cerrados":
            parpado = (np.abs(fx - cx) < ojo_w * 0.55) & (np.abs(fy - (ojo_y + 0.008 + ((fx - cx) / ojo_w) ** 2 * 0.02)) < 0.009)
            mult(parpado.astype(float), 0.42)
        else:
            blanco = _elipse(fx, fy, cx, ojo_y, ojo_w * 0.5, ojo_h) < 1.0
            rgb[blanco] = (0.82, 0.79, 0.74) if lamina is None else (0.66, 0.62, 0.58)
            a[blanco] = 0.0
            ancho_iris = 0.07 if lamina is None else 0.085
            iris = (np.abs(fx - cx - 0.01 * s) < ancho_iris) & (np.abs(fy - ojo_y) < ojo_h * 1.1) & blanco
            col_iris = rng.choice([(0.2, 0.12, 0.07), (0.12, 0.08, 0.05), (0.25, 0.2, 0.12)])
            rgb[iris] = col_iris
            pupila = iris & (np.abs(fx - cx - 0.01 * s) < (0.035 if lamina is None else 0.045))
            rgb[pupila] = (0.04, 0.03, 0.03)
            sobre = (np.abs(fx - cx) < ojo_w * 0.6) & (np.abs(fy - (ojo_y - ojo_h - 0.012)) < 0.011)
            mult(sobre.astype(float), 0.4 if not (mujer or r.get("delineado")) else 0.22)
            bajo = (np.abs(fx - cx) < ojo_w * 0.45) & (np.abs(fy - (ojo_y + ojo_h + 0.012)) < 0.008)
            mult(bajo.astype(float), 0.8 if not viejo else 0.68)
        if r.get("delineado"):
            delin = (np.abs(fx - cx) < ojo_w * 0.75) & (np.abs(fy - ojo_y) < ojo_h * 1.9) & (a > 0.5)
            mult(delin.astype(float), 0.55)

    # Cejas (color de pelo).
    grosor = {1: 0.016, 2: 0.024, 3: 0.03}[r.get("cejas", 1)]
    for s in (-1, 1):
        for i in range(-12, 13):
            t = i / 12.0
            x = 0.36 * s + t * 0.2
            y = ojo_y - 0.075 - (1 - t * t) * 0.018
            if r.get("ceno"):
                y += (0.012 if t * s < 0 else 0)
            if mujer:
                y -= 0.006
            m = (np.abs(fx - x) < 0.025) & (np.abs(fy - y) < grosor)
            a[m] = 0.25
            rgb[m] = gris * 0.85

    # Barba, bigote.
    barba = r.get("barba")
    if barba:
        # Contorno de la barba: patillas que bajan por la mandíbula y rodean la boca.
        borde_sup = 0.66 - np.clip(np.abs(fx) - 0.45, 0, 1) * 0.5
        dentro = (fy > borde_sup) & (np.abs(fx) < 0.95) & (fy < 0.99)
        dist = np.minimum(fy - borde_sup, 0.95 - np.abs(fx))
        dentro &= ~((np.abs(fx) < 0.22) & (np.abs(fy - boca_y) < 0.03))
        dentro &= a > 0.5
        if barba == "dias":
            pts = dentro & (rng.random((H_, W_)) < 0.5)
            a[pts] = np.clip(0.84 - dist[pts] * 0.8, 0.74, 0.84)
        else:
            a[dentro] = np.clip(0.55 - dist[dentro] * 6.0, 0.25, 0.55) + rng.random(dentro.sum()) * 0.06
            rgb[dentro] = gris * (0.85 + n[dentro][..., None] * 0.2)
    if r.get("bigote") or barba == "completa":
        bg = (np.abs(fx) < 0.24) & (fy > nariz_b + 0.035) & (fy < boca_y - 0.02)
        a[bg] = 0.25
        rgb[bg] = gris * 0.8
    if r.get("pecas"):
        for _ in range(18):
            x = rng.uniform(-0.55, 0.55)
            y = rng.uniform(0.5, 0.62)
            d = (fx - x) ** 2 + ((fy - y) * 2.0) ** 2
            py, px = np.unravel_index(np.argmin(d), d.shape)
            rgb[py, px] *= 0.82
    if r.get("lunar"):
        d = (fx - 0.3) ** 2 + ((fy - 0.69) * 2.0) ** 2
        py, px = np.unravel_index(np.argmin(d), d.shape)
        rgb[py, px] *= 0.45
    if r.get("labial") and expr != "boca":
        lab = (np.abs(fx) < 0.2) & (np.abs(fy - 0.725) < 0.03)
        rgb[lab] *= np.array((1.08, 0.7, 0.75))
    if viejo:
        for k in range(3):
            frente = (np.abs(fy - (0.3 + k * 0.03)) < 0.006) & (np.abs(fx) < 0.4 - k * 0.05)
            mult(frente.astype(float), 0.85)
        for s in (-1, 1):
            for k in range(2):
                pata = (np.abs(fx - s * (0.6 + k * 0.04)) < 0.02) & (np.abs(fy - (ojo_y + 0.01 + k * 0.02)) < 0.006)
                mult(pata.astype(float), 0.8)
    if r.get("lentes"):
        for s in (-1, 1):
            cx = 0.36 * s
            marco = (np.abs(np.abs(fx - cx) - 0.24) < 0.03) & (np.abs(fy - ojo_y) < 0.055)
            marco |= (np.abs(fx - cx) < 0.24) & (np.abs(np.abs(fy - ojo_y) - 0.055) < 0.012)
            rgb[marco] = (0.08, 0.07, 0.07)
            a[marco] = 0.0
        puente_l = (np.abs(fx) < 0.12) & (np.abs(fy - ojo_y + 0.02) < 0.01)
        rgb[puente_l] = (0.08, 0.07, 0.07)
        a[puente_l] = 0.0

    if lamina is not None:
        # Sombreado horneado: fuerte en la piel, suave en lo pintado crudo (ojos, dientes).
        sm = lamina["sombra"][..., None]
        crudo = (a < 0.12)[..., None]
        rgb = rgb * np.where(crudo, 0.75 + 0.25 * sm, sm)
    rgb = cuantizar(np.clip(rgb, 0, 1))
    im = Image.fromarray(np.dstack([(rgb * 255).astype(np.uint8), (np.clip(a, 0, 1) * 255).astype(np.uint8)]), "RGBA")
    nombre_png = "%s_%02d_%s" % (lamina["prefijo"] if lamina else "cabeza", idx, expr)
    im.save(os.path.join(SALIDA, nombre_png + ".png"))
    escribir_import(nombre_png, borde_alfa=False)


def cabezas():
    for idx, (nombre, r) in enumerate(IDENTIDADES):
        for e in EXPRESIONES:
            cabeza(idx, nombre, r, e)
    print("ok cabezas", len(IDENTIDADES), "x", len(EXPRESIONES))
    if os.path.exists(os.path.join(FUENTES_PERSONAS, "cabeza_normal.png")):
        lam = lamina_rostro()
        for idx, (nombre, r) in enumerate(IDENTIDADES):
            for e in EXPRESIONES:
                cabeza(idx, nombre, r, e, lam)
        print("ok rostros", len(IDENTIDADES), "x", len(EXPRESIONES))


# ------------------------------------------------------------------ telas

def _guardar_gris(nombre, v):
    v = cuantizar(np.clip(np.dstack([v, v, v]), 0, 1))
    Image.fromarray((v * 255).astype(np.uint8), "RGB").save(os.path.join(SALIDA, nombre + ".png"))
    escribir_import(nombre)


def telas():
    w = h = 32
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    # Algodón: pliegues verticales suaves y arrugas horizontales en la cintura (abajo).
    n = ruido(w, h, 4, 3, 1201)
    pliegue = 0.5 + 0.5 * np.sin(xs / w * np.pi * 6 + n * 3.0)
    arruga = (ys > h * 0.78) * (0.5 + 0.5 * np.sin(ys * 1.9 + xs * 0.3))
    v = 0.84 + (pliegue - 0.5) * 0.12 - arruga * 0.08 + (ruido(w, h, 16, 1, 1202) - 0.5) * 0.05
    v[-2:, :] *= 0.8  # basta
    _guardar_gris("tela_algodon", v)
    # Mezclilla: diagonal, costura lateral y rodilla gastada.
    diag = ((xs + ys) % 3 == 0) * 0.06
    v = 0.82 - diag + (ruido(w, h, 8, 2, 1203) - 0.5) * 0.12
    v[:, 0:1] *= 0.75
    v[:, 16:17] *= 0.82
    rod = np.exp(-(((ys - 14) / 4) ** 2)) * 0.1
    v = v + rod
    _guardar_gris("tela_jeans", v)
    # Lana / polerón: puntos y canelones.
    v = 0.82 + ((xs % 2) == 0) * 0.04 + (ruido(w, h, 16, 1, 1204) - 0.5) * 0.08
    v[-4:, :] = 0.7 + ((xs[-4:, :] % 2) == 0) * 0.08  # puño/elástico
    _guardar_gris("tela_lana", v)
    # Cuero / chaqueta: grietas y brillo irregular.
    n = ruido(w, h, 6, 3, 1205)
    v = 0.7 + n * 0.25
    v[(ruido(w, h, 24, 1, 1206) > 0.82)] *= 0.75
    _guardar_gris("tela_cuero", v)
    # Pelo: mechones verticales.
    r = np.random.default_rng(1207)
    v = np.zeros((h, w))
    for x in range(w):
        v[:, x] = 0.7 + r.random() * 0.35
    v += (ruido(w, h, 4, 2, 1208) - 0.5) * 0.2
    v[(r.random((h, w)) < 0.08)] *= 0.7
    _guardar_gris("pelo", v)
    print("ok telas")


# ------------------------------------------------------------------ flyer de la oveja

def flyer_oveja():
    """Flyer meme ("hi... im new"): la imagen original pixelada y con un pie de tocata."""
    src = Image.open(os.path.join(RAIZ, "texturas", "fuente", "oveja.jpg")).convert("RGB")
    lado = min(src.size)
    src = src.crop(((src.width - lado) // 2, 0, (src.width - lado) // 2 + lado, lado))
    arriba = src.resize((64, 64), Image.BILINEAR).resize((128, 128), Image.NEAREST)
    im, d = lienzo(128, 176, (118, 222, 126, 255))
    im.paste(arriba, (0, 0))
    f = fuente("comicbd.ttf", 13)
    texto_centrado(d, (0, 128, 128, 146), "TOCATA EN EL PATIO", f, (150, 110, 230, 255))
    texto_centrado(d, (0, 145, 128, 160), "sábado 22:00 · una luca", fuente("arialbd.ttf", 10), (60, 60, 70, 255))
    texto_centrado(d, (0, 159, 128, 174), "(la oveja va igual)", fuente("arial.ttf", 9), (90, 90, 100, 255))
    arr = np.asarray(im).astype(float) / 255.0
    arr[..., :3] = cuantizar(arr[..., :3])
    out = Image.fromarray((arr * 255).astype(np.uint8), "RGBA")
    ruta = os.path.join(RAIZ, "texturas", "flyers", "flyer_11_oveja.png")
    out.save(ruta)
    imp = ruta + ".import"
    if not os.path.exists(imp):
        with open(imp, "w", encoding="utf-8") as fh:
            fh.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n'
                     '[deps]\n\nsource_file="res://texturas/flyers/flyer_11_oveja.png"\n\n'
                     '[params]\n\ncompress/mode=0\nmipmaps/generate=true\nmipmaps/limit=-1\n'
                     'process/fix_alpha_border=true\ndetect_3d/compress_to=0\n')
    print("ok flyer_11_oveja")


def todo():
    cabezas()
    telas()
    flyer_oveja()


if __name__ == "__main__":
    todo()
