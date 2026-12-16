"""Genera los modelos de las personas en Blender y los exporta a modelos/personas/<cuerpo>.glb.

Cada glb trae un esqueleto, el cuerpo (una malla con una superficie por zona) y la cabeza, más los
clips de animación. asistente.gd tiñe cada zona según la receta. Además hornea, para
tools/texturas_personas.py:
  texturas/fuentes/personas/<cuerpo>_sombra.png   oclusión del cuerpo (en la UV del cuerpo)
  texturas/fuentes/personas/cabeza_ao.png         oclusión de la cabeza esculpida (UV de la cabeza)
  texturas/fuentes/personas/cabeza_normal.png     normales de la cabeza esculpida (espacio objeto)
  (y cabeza_ao_mujer.png, cabeza_normal_mujer.png para la escultura de mujer)

Uso, sin abrir Blender:
    blender -b -P tools/personas_blender.py -- [solo=hombre] [sin_horneado]
O en un Blender abierto, para mirarlo (no exporta si se pasa EXPORTAR = False antes):
    exec(open(r"<repo>/tools/personas_blender.py", encoding="utf-8").read())

Ejes: se modela con Z arriba y la persona mirando hacia -Y; el exportador glTF lo deja en Godot con
Y arriba y la persona mirando hacia +Z, como espera asistente.gd. La izquierda de la persona es +X
(sufijo _i), la derecha -X (_d). Es determinista: no usa azar.

Esqueleto (nombres = pivotes de asistente.gd): cadera > torso > pecho > cuello > cabeza;
pecho > brazo_i > codo_i > mano_i; cadera > muslo_i > rodilla_i > pie_i (y los _d).
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

if "__file__" in globals() and __file__.endswith(".py"):
    REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
else:
    REPO = globals().get("REPO", r"C:\Users\X__Da\OneDrive\Desktop\le tocata")

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
EXPORTAR = globals().get("EXPORTAR", True)
HORNEAR = globals().get("HORNEAR", "sin_horneado" not in ARGS)
SOLO = next((a.split("=", 1)[1] for a in ARGS if a.startswith("solo=")), globals().get("SOLO", ""))

SALIDA_GLB = os.path.join(REPO, "modelos", "personas")
SALIDA_TEX = os.path.join(REPO, "texturas", "fuentes", "personas")

# Zonas del cuerpo. Godot recibe una superficie por zona, con el material del mismo nombre.
ZONAS = ["cabeza", "cuello", "torso", "hombro", "brazo", "antebrazo", "mano", "pelvis", "muslo", "pierna", "pie"]
COLORES_VISTA = {
    "cabeza": (0.78, 0.6, 0.47), "cuello": (0.78, 0.6, 0.47), "mano": (0.78, 0.6, 0.47),
    "torso": (0.7, 0.1, 0.1), "hombro": (0.7, 0.1, 0.1), "brazo": (0.78, 0.6, 0.47),
    "antebrazo": (0.78, 0.6, 0.47), "pelvis": (0.15, 0.2, 0.35), "muslo": (0.15, 0.2, 0.35),
    "pierna": (0.13, 0.18, 0.32), "pie": (0.08, 0.08, 0.08),
}

# Cabeza: mismas medidas que asistente.gd (CAB_ALTO, CAB_RX, CAB_RZ), así el pelo de pelo.gd le
# calza. La base de la cabeza (z=0 de la malla) es el pivote/hueso "cabeza".
CAB_ALTO, CAB_RX, CAB_RY = 0.235, 0.076, 0.097
PERFIL_V = [0.0, 0.06, 0.16, 0.3, 0.45, 0.58, 0.7, 0.8, 0.9, 0.97, 1.0]
PERFIL_R = [0.0, 0.5, 0.8, 0.96, 1.0, 0.98, 0.9, 0.8, 0.62, 0.42, 0.25]


# ================================================================== proporciones


def nodos_cuerpo(mujer):
    """Esqueleto del modificador Skin: nombre -> (posición, (radio x, radio y))."""
    k = 0.965 if mujer else 1.0       # alto
    hc = 1.04 if mujer else 1.0       # ancho de cadera
    hs = 0.86 if mujer else 1.0       # ancho de hombros
    g = 1.25                          # el subsurf encoge: radios algo más grandes
    fl = 0.88 if mujer else 1.0       # brazos y piernas más finos
    n = {
        "pelvis": ((0, 0.005, 0.95), (0.155 * hc, 0.105)),
        "cintura": ((0, 0.0, 1.07), (0.135 * (0.82 if mujer else 1.0), 0.082 if mujer else 0.092)),
        "pecho": ((0, -0.005, 1.24), (0.165 * hs * (0.95 if mujer else 1.0), 0.104 if mujer else 0.108)),
        "hombros": ((0, 0.005, 1.40), (0.15 * hs, 0.085)),
        "base_cuello": ((0, 0.01, 1.43), (0.052 if mujer else 0.058, 0.046 if mujer else 0.05)),
        "cuello": ((0, 0.012, 1.475), (0.038 if mujer else 0.042, 0.04 if mujer else 0.045)),
        "cuello2": ((0, 0.015, 1.56), (0.035 if mujer else 0.039, 0.037 if mujer else 0.041)),
    }
    for s, l in ((1, "i"), (-1, "d")):
        n["cadera_" + l] = ((0.088 * s * hc, 0.005, 0.86), (0.088 * hc * fl, 0.09 * fl))
        n["muslo_" + l] = ((0.09 * s * hc, 0.0, 0.70), (0.074 * fl, 0.078 * fl))
        n["rodilla_" + l] = ((0.092 * s, -0.005, 0.50), (0.054 * fl, 0.058 * fl))
        n["pantorrilla_" + l] = ((0.094 * s, 0.012, 0.36), (0.054 * fl, 0.06 * fl))
        n["tobillo_" + l] = ((0.097 * s, 0.01, 0.09), (0.035 * fl, 0.04 * fl))
        n["pie_" + l] = ((0.097 * s, -0.14, 0.04), (0.043 * fl, 0.031))
        # Brazos más pegados al cuerpo: antes colgaban abiertos y ensanchaban la silueta.
        n["hombro_" + l] = ((0.19 * s * hs, 0.005, 1.385), (0.058 * fl, 0.06 * fl))
        n["bicep_" + l] = ((0.2 * s * hs, 0.01, 1.27), (0.047 * fl, 0.05 * fl))
        n["codo_" + l] = ((0.213 * s * hs, 0.015, 1.12), (0.039 * fl, 0.04 * fl))
        n["antebrazo_" + l] = ((0.222 * s * hs, 0.005, 1.03), (0.039 * fl, 0.037 * fl))
        n["muneca_" + l] = ((0.232 * s * hs, -0.005, 0.88), (0.028 * fl, 0.022 * fl))
        n["mano_" + l] = ((0.238 * s * hs, -0.01, 0.77), (0.036 * fl, 0.016 * fl))
    out = {}
    for nombre, (p, r) in n.items():
        out[nombre] = (Vector((p[0], p[1], p[2] * k)), (r[0] * g, r[1] * g))
    return out


# Aristas del esqueleto Skin y la zona que pinta cada una (None = según altura, ver zona_de()).
ARISTAS = [("pelvis", "cintura", None), ("cintura", "pecho", "torso"), ("pecho", "hombros", "torso"),
           ("hombros", "base_cuello", None), ("base_cuello", "cuello", None), ("cuello", "cuello2", "cuello")]
for _l in ("i", "d"):
    ARISTAS += [
        ("pelvis", "cadera_" + _l, "pelvis"), ("cadera_" + _l, "muslo_" + _l, "muslo"),
        ("muslo_" + _l, "rodilla_" + _l, "muslo"), ("rodilla_" + _l, "pantorrilla_" + _l, "pierna"),
        ("pantorrilla_" + _l, "tobillo_" + _l, "pierna"), ("tobillo_" + _l, "pie_" + _l, "pie"),
        ("hombros", "hombro_" + _l, "torso"), ("hombro_" + _l, "bicep_" + _l, "hombro"),
        ("bicep_" + _l, "codo_" + _l, "brazo"), ("codo_" + _l, "antebrazo_" + _l, "antebrazo"),
        ("antebrazo_" + _l, "muneca_" + _l, "antebrazo"), ("muneca_" + _l, "mano_" + _l, "mano"),
    ]


def huesos(nodos):
    """Huesos: nombre -> (cabeza, cola, padre). Las cabezas son los pivotes de asistente.gd."""
    p = {k: v[0] for k, v in nodos.items()}
    z_cab = p["cuello2"].z - 0.03
    h = {
        "cadera": (Vector((0, 0, p["pelvis"].z)), Vector((0, 0, p["pelvis"].z + 0.08)), None),
        "torso": (Vector((0, 0, p["pelvis"].z + 0.05)), Vector((0, 0, p["pecho"].z)), "cadera"),
        "pecho": (Vector((0, 0, p["pecho"].z)), Vector((0, 0, p["hombros"].z + 0.03)), "torso"),
        "cuello": (Vector((0, 0.01, p["hombros"].z + 0.04)), Vector((0, 0.01, z_cab)), "pecho"),
        "cabeza": (Vector((0, 0.0, z_cab)), Vector((0, 0.0, z_cab + CAB_ALTO)), "cuello"),
    }
    for l in ("i", "d"):
        h["muslo_" + l] = (p["cadera_" + l] + Vector((0, 0, 0.04)), p["rodilla_" + l], "cadera")
        h["rodilla_" + l] = (p["rodilla_" + l], p["tobillo_" + l], "muslo_" + l)
        h["pie_" + l] = (p["tobillo_" + l], p["pie_" + l] + Vector((0, -0.02, -0.01)), "rodilla_" + l)
        h["brazo_" + l] = (p["hombro_" + l], p["codo_" + l], "pecho")
        h["codo_" + l] = (p["codo_" + l], p["muneca_" + l], "brazo_" + l)
        h["mano_" + l] = (p["muneca_" + l], p["mano_" + l] + Vector((0, 0, -0.03)), "codo_" + l)
    return h


# ================================================================== utilidades


def limpiar_escena():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for col in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions, bpy.data.images):
        for d in list(col):
            if getattr(d, "users", 0) == 0 or col is not bpy.data.images:
                col.remove(d)


def material_zona(nombre):
    m = bpy.data.materials.get(nombre)
    if m is None:
        m = bpy.data.materials.new(nombre)
        c = (*COLORES_VISTA.get(nombre, (0.5, 0.5, 0.5)), 1.0)
        m.diffuse_color = c
        m.use_nodes = True
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = c
        bsdf.inputs["Roughness"].default_value = 0.95
    return m


def enlazar(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


def activar(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def dist_segmento(p, a, b, ra=1.0, rb=1.0):
    """Distancia de p al segmento ab, dividida por el grosor del segmento en ese punto."""
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (a + ab * t - p).length / (ra + (rb - ra) * t)


# ================================================================== cabeza


def _campana(x, c, w):
    return math.exp(-((x - c) / w) ** 2)


# Rasgos esculpidos: hombre y mujer (arco de cejas y mentón más suaves, nariz más fina, labios
# y pómulos más llenos). La forma base es la misma, así el pelo de pelo.gd calza en las dos.
RASGOS = {
    False: dict(ceja=0.009, cuenca=0.010, nariz=0.020, nariz_ancho=0.065, aletas=0.005, pomulo=0.006,
                labio_sup=0.005, labio_inf=0.004, menton=0.007),
    True: dict(ceja=0.004, cuenca=0.009, nariz=0.015, nariz_ancho=0.052, aletas=0.0035, pomulo=0.0075,
               labio_sup=0.0065, labio_inf=0.006, menton=0.0045),
}


def punto_cabeza(th, v, detalle=True, mujer=False):
    """th: ángulo (0 = al frente, -Y; positivo hacia +X); v: 0 coronilla .. 1 mentón.
    Misma forma base que asistente.gd (_punto_cabeza) más los rasgos esculpidos."""
    r = PERFIL_R[-1]
    for i in range(len(PERFIL_V) - 1):
        if v <= PERFIL_V[i + 1]:
            t = (v - PERFIL_V[i]) / (PERFIL_V[i + 1] - PERFIL_V[i])
            r = PERFIL_R[i] + (PERFIL_R[i + 1] - PERFIL_R[i]) * t
            break
    s, c = math.sin(th), math.cos(th)
    frente = max(c, 0.0)
    x = s * CAB_RX * r
    y = -c * CAB_RY * r
    z = CAB_ALTO * (1.0 - v)
    # Cara algo más plana y mentón adelante (igual que en asistente.gd).
    y += frente * frente * 0.006 * r
    if v > 0.78:
        y -= frente * 0.012 * (v - 0.78) / 0.22
    if not detalle:
        return Vector((x, y, z))
    f = frente ** 3
    ax = abs(s)
    g = _campana
    R = RASGOS[bool(mujer)]
    d = 0.0
    d += R["ceja"] * g(v, 0.41, 0.05) * g(ax, 0.3, 0.25) * f           # arco de las cejas
    d -= R["cuenca"] * g(v, 0.485, 0.035) * g(ax, 0.43, 0.12) * f      # cuencas de los ojos
    d += 0.004 * g(v, 0.49, 0.02) * g(ax, 0.43, 0.07) * f              # globo del ojo
    if v > 0.45:
        d += R["nariz"] * g(v, 0.63, 0.085) * g(ax, 0.0, R["nariz_ancho"]) * f  # nariz
    d += R["aletas"] * g(v, 0.695, 0.02) * g(ax, 0.0, 0.11) * f        # aletas
    d += R["pomulo"] * g(v, 0.59, 0.05) * g(ax, 0.58, 0.10) * f        # pómulos
    d -= 0.005 * g(v, 0.70, 0.10) * g(ax, 0.72, 0.12) * f              # mejilla bajo el pómulo
    d += R["labio_sup"] * g(v, 0.775, 0.018) * g(ax, 0.0, 0.16) * f    # labio superior
    d += R["labio_inf"] * g(v, 0.825, 0.018) * g(ax, 0.0, 0.14) * f    # labio inferior
    d -= 0.004 * g(v, 0.80, 0.008) * g(ax, 0.0, 0.18) * f              # línea de la boca
    d -= 0.004 * g(v, 0.865, 0.02) * g(ax, 0.0, 0.12) * f              # bajo el labio
    d += R["menton"] * g(v, 0.93, 0.04) * g(ax, 0.0, 0.18) * f         # mentón
    y -= d
    # Orejas: un bulto a cada lado.
    x += math.copysign(0.014 * g(v, 0.52, 0.07) * g(c, 0.05, 0.13), s)
    return Vector((x, y, z))


def angulos_cabeza(lados):
    """Columnas más juntas al frente (donde está la cara)."""
    out = []
    for j in range(lados):
        t = 2.0 * j / lados - 1.0  # -1..1, 0 al frente... la costura queda atrás (t=±1)
        out.append(math.pi * math.copysign(abs(t) ** 1.25, t))
    return out


def malla_cabeza(nombre, lados, anillos, detalle=True, mujer=False):
    """Anillos de la coronilla al mentón. UV: u da la vuelta (0.5 al frente), v baja (0 arriba)."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    ths = angulos_cabeza(lados) + [math.pi]
    filas = []
    for i in range(anillos + 1):
        v = i / anillos
        fila = []
        for j in range(lados + 1):
            th = ths[j] if j < lados else math.pi
            fila.append(bm.verts.new(punto_cabeza(th, v, detalle, mujer)))
        filas.append(fila)
    for i in range(anillos):
        for j in range(lados):
            q = (filas[i][j], filas[i + 1][j], filas[i + 1][j + 1], filas[i][j + 1])
            f = bm.faces.new(q)
            for lp, (jj, ii) in zip(f.loops, ((j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i))):
                th = ths[jj] if jj < lados else math.pi
                lp[uv].uv = ((th + math.pi) / (2 * math.pi), 1.0 - ii / anillos)
    # Junta la costura de atrás y los polos (la UV queda partida, que es lo que queremos).
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    me = bpy.data.meshes.new(nombre)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    return enlazar(bpy.data.objects.new(nombre, me))


# ================================================================== cuerpo


def zona_de(centro, nodos, normal):
    mejor, zona = 1e9, "torso"
    p = {k: v[0] for k, v in nodos.items()}
    r = {k: (v[1][0] + v[1][1]) * 0.5 for k, v in nodos.items()}
    for a, b, z in ARISTAS:
        d = dist_segmento(centro, p[a], p[b], r[a], r[b])
        if d < mejor:
            mejor, zona = d, z if z else ("pelvis" if a == "pelvis" else "cuello")
    if zona in ("pelvis", "torso", "cuello"):
        # Ruedo de la polera / pretina y cuello redondo: los cortes horizontales de malla_cuerpo().
        if centro.z < altura_ruedo(nodos):
            zona = "pelvis"
        elif centro.z > altura_escote(nodos) and Vector((centro.x, centro.y - p["cuello"].y)).length < 0.095:
            zona = "cuello"
        else:
            zona = "torso"
    return zona


def altura_ruedo(nodos):
    return nodos["cintura"][0].z - 0.075


def altura_escote(nodos):
    return nodos["base_cuello"][0].z + 0.012


def malla_cuerpo(nombre, mujer):
    nodos = nodos_cuerpo(mujer)
    nombres = list(nodos)
    idx = {n: i for i, n in enumerate(nombres)}
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([nodos[n][0] for n in nombres], [(idx[a], idx[b]) for a, b, _ in ARISTAS], [])
    ob = enlazar(bpy.data.objects.new(nombre, me))
    ob.modifiers.new("skin", "SKIN")
    for i, n in enumerate(nombres):
        me.skin_vertices[0].data[i].radius = nodos[n][1]
    me.skin_vertices[0].data[idx["pelvis"]].use_root = True
    sub = ob.modifiers.new("sub", "SUBSURF")
    sub.levels = 1
    activar(ob)
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    # Corte recto a la altura del ruedo (solo el tronco, no los brazos).
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    z = altura_ruedo(nodos)
    ancho = nodos["pelvis"][1][0] * 1.1
    geo = [e for e in bm.edges if all(abs(v.co.x) < ancho for v in e.verts)]
    geo += list({v for e in geo for v in e.verts}) + [f for f in bm.faces if all(abs(v.co.x) < ancho for v in f.verts)]
    bmesh.ops.bisect_plane(bm, geom=geo, plane_co=(0, 0, z), plane_no=(0, 0, 1))
    # Y otro en la base del cuello (solo cerca del cuello).
    z = altura_escote(nodos)
    cerca = lambda v: abs(v.co.x) < 0.11 and v.co.z > z - 0.12
    geo = [e for e in bm.edges if all(cerca(v) for v in e.verts)]
    geo += list({v for e in geo for v in e.verts}) + [f for f in bm.faces if all(cerca(v) for v in f.verts)]
    bmesh.ops.bisect_plane(bm, geom=geo, plane_co=(0, 0, z), plane_no=(0, 0, 1))
    bm.to_mesh(ob.data)
    bm.free()
    # Zonas -> materiales.
    for z in ZONAS:
        ob.data.materials.append(material_zona(z))
    for poly in ob.data.polygons:
        z = zona_de(Vector(poly.center), nodos, poly.normal)
        poly.material_index = ZONAS.index(z)
        poly.use_smooth = True
    return ob, nodos


def uv_cuerpo(ob):
    activar(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    # Costuras entre zonas: así cada zona queda en sus propias islas.
    bm = bmesh.from_edit_mesh(ob.data)
    for e in bm.edges:
        fs = e.link_faces
        e.seam = len(fs) == 2 and fs[0].material_index != fs[1].material_index
    bmesh.update_edit_mesh(ob.data)
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0.02, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.uv.pack_islands(margin=0.015, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    unir_zonas(ob)


def unir_zonas(ob):
    """Una sola superficie para todo el cuerpo (un draw call, también en las sombras): la zona
    queda en la segunda UV, u = (zona + 0.5) / 16, y psx_cuerpo.gdshader elige color y tela."""
    me = ob.data
    uv2 = me.uv_layers.new(name="zona")
    for poly in me.polygons:
        u = (poly.material_index + 0.5) / 16.0
        for li in poly.loop_indices:
            uv2.data[li].uv = (u, 0.5)
    me.uv_layers.active_index = 0
    for i, uvl in enumerate(me.uv_layers):
        uvl.active_render = i == 0
    me.materials.clear()
    me.materials.append(material_zona("cuerpo"))
    for poly in me.polygons:
        poly.material_index = 0


# ================================================================== esqueleto y pesos


def armar_esqueleto(nombre, nodos):
    arm = bpy.data.armatures.new(nombre)
    ob = enlazar(bpy.data.objects.new(nombre, arm))
    activar(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    hs = huesos(nodos)
    for n, (cab, cola, _) in hs.items():
        b = arm.edit_bones.new(n)
        b.head, b.tail = cab, cola
        # Roll 0 con el eje X del hueso hacia +X del mundo (como los pivotes de Godot).
        b.align_roll(Vector((0, -1, 0)) if abs((cola - cab).normalized().z) > 0.5 else Vector((0, 0, 1)))
    for n, (_, _, padre) in hs.items():
        if padre:
            arm.edit_bones[n].parent = arm.edit_bones[padre]
            arm.edit_bones[n].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def pesar(cuerpo, cabeza, esq):
    # Cuerpo: pesos automáticos (calor). Cabeza: entera al hueso cabeza.
    activar(cuerpo)
    esq.select_set(True)
    bpy.context.view_layer.objects.active = esq
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    # Nada del cuerpo sigue a la cabeza (el cuello lo dobla el hueso cuello).
    vg = cuerpo.vertex_groups.get("cabeza")
    if vg:
        cuerpo.vertex_groups.remove(vg)
    cabeza.parent = esq
    vg = cabeza.vertex_groups.new(name="cabeza")
    vg.add(list(range(len(cabeza.data.vertices))), 1.0, "REPLACE")
    mod = cabeza.modifiers.new("esqueleto", "ARMATURE")
    mod.object = esq


# ================================================================== animación
#
# Las poses se escriben como en asistente.gd: rotaciones (x, y, z) de cada pivote en ejes de
# Godot (x lateral, y arriba, z adelante), aplicadas en el marco del padre. pose_godot() las
# convierte al espacio local de cada hueso de Blender.

# Godot (x, y, z) -> Blender (x, -z, y)
G2B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def rot_godot(e):
    """Basis.from_euler(e) de Godot (orden YXZ), en ejes de Blender."""
    rx = Matrix.Rotation(e[0], 3, "X")
    ry = Matrix.Rotation(e[1], 3, "Y")
    rz = Matrix.Rotation(e[2], 3, "Z")
    rg = ry @ rx @ rz
    return G2B @ rg @ G2B.transposed()


class Clip:
    def __init__(self, esq, nombre, cuadros, ciclo=True):
        self.esq = esq
        self.accion = bpy.data.actions.new(nombre)
        self.accion.use_fake_user = True
        self.cuadros = cuadros
        self.ciclo = ciclo
        self.nombre = nombre

    def clave(self, cuadro, poses, alto=None, lado=0.0, adelante=0.0):
        """poses: {hueso: (x, y, z)} en convención de asistente.gd. alto: altura de la cadera."""
        esq = self.esq
        for pb in esq.pose.bones:
            e = poses.get(pb.name, (0.0, 0.0, 0.0))
            rest = pb.bone.matrix_local.to_3x3()
            q = (rest.transposed() @ rot_godot(e) @ rest).to_quaternion()
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=cuadro, group=pb.name)
            if pb.name == "cadera":
                base = pb.bone.head_local.z
                d = Vector((lado, -adelante, (alto - base) if alto is not None else 0.0))
                pb.location = pb.bone.matrix_local.to_3x3().transposed() @ d
                pb.keyframe_insert("location", frame=cuadro, group=pb.name)


def asignar(esq, accion):
    if esq.animation_data is None:
        esq.animation_data_create()
    esq.animation_data.action = accion
    # Blender 4.4+: las acciones tienen slots.
    if hasattr(esq.animation_data, "action_slot") and accion.slots:
        esq.animation_data.action_slot = accion.slots[0]


def clips(esq, mujer=False):
    base = esq.pose.bones["cadera"].bone.head_local.z
    fps = 30
    out = []

    # --- caminar: un ciclo (dos pasos) en 1 s. asistente.gd ajusta la velocidad del clip.
    # Pierna izquierda adelante con s = 1 (apoya el talón); la izquierda va en el aire con cos > 0.
    # La cadera gira con la pierna que avanza y los hombros al revés; la pelvis cae del lado de la
    # pierna en el aire y el peso se carga sobre la que apoya. Ella: más vaivén de cadera, pasos
    # que cruzan hacia la línea del medio y brazos más pegados.
    c = Clip(esq, "caminar", 30)
    asignar(esq, c.accion)
    k_cad = 1.6 if mujer else 1.0
    for f in range(0, 31, 2):
        p = 2 * math.pi * f / 30.0
        s, co = math.sin(p), math.cos(p)
        aire_i, aire_d = max(0.0, co), max(0.0, -co)
        carga_i = max(0.0, s) * max(0.0, -co)  # recién apoyó la izquierda: amortigua
        carga_d = max(0.0, -s) * max(0.0, co)
        cruza = 0.035 if mujer else 0.0
        abre = 0.05 if mujer else 0.08
        poses = {
            "muslo_i": (-s * 0.45, 0, -cruza), "muslo_d": (s * 0.45, 0, cruza),
            "rodilla_i": (aire_i * 0.9 + 0.06 + carga_i * 0.22, 0, 0),
            "rodilla_d": (aire_d * 0.9 + 0.06 + carga_d * 0.22, 0, 0),
            # El pie despega con la punta y apoya con el talón.
            "pie_i": (-0.3 * aire_i * max(0.0, -s) + 0.25 * max(0.0, s) * (1 - aire_i) - 0.15 * aire_i, 0, 0),
            "pie_d": (-0.3 * aire_d * max(0.0, s) + 0.25 * max(0.0, -s) * (1 - aire_d) - 0.15 * aire_d, 0, 0),
            "brazo_i": (s * 0.36 * (0.8 if mujer else 1.0) + 0.04, -s * 0.06, abre),
            "brazo_d": (-s * 0.36 * (0.8 if mujer else 1.0) + 0.04, -s * 0.06, -abre),
            "codo_i": (-0.22 - max(0.0, -s) * 0.45, 0, 0), "codo_d": (-0.22 - max(0.0, s) * 0.45, 0, 0),
            "mano_i": (-0.12, 0, 0.05 * s), "mano_d": (-0.12, 0, 0.05 * s),
            "cadera": (0.03, -s * 0.10 * k_cad, -co * 0.05 * k_cad),
            "torso": (0.05, s * 0.07, co * 0.035 * k_cad),
            "pecho": (0.02 + abs(s) * 0.01, s * 0.1, co * 0.015),
            "cuello": (-0.03, -s * 0.03, -co * 0.01), "cabeza": (0.0, -s * 0.03, -co * 0.02),
        }
        alto = base - 0.012 - abs(s) * 0.028
        c.clave(f, poses, alto=alto, lado=-co * (0.024 if mujer else 0.015))
    out.append(c)

    # --- esperar: respira, cambia el peso de pierna (y lo deja ahí un rato), se mece un poco (6 s).
    def peso_en(t):
        """-1..1 con mesetas: el peso queda en una pierna y cambia de golpe, como la gente."""
        return math.tanh(3.0 * math.sin(t)) / math.tanh(3.0)

    def piernas_quieto(peso, resp):
        fa, fb = 0.16 * max(0.0, peso), 0.16 * max(0.0, -peso)
        return {
            "cadera": (0, peso * 0.04, -peso * 0.05),
            "torso": (resp * 0.012, -peso * 0.03, peso * 0.04),
            "pecho": (resp * 0.02, 0, peso * 0.01),
            "muslo_i": (-fa * 0.5, 0, 0.02 + fa * 0.25), "rodilla_i": (fa, 0, 0), "pie_i": (-fa * 0.4, 0, 0),
            "muslo_d": (-fb * 0.5, 0, -0.02 - fb * 0.25), "rodilla_d": (fb, 0, 0), "pie_d": (-fb * 0.4, 0, 0),
        }

    def quieto(nombre, brazos, segundos=6):
        n = 30 * segundos
        c = Clip(esq, nombre, n)
        asignar(esq, c.accion)
        for f in range(0, n + 1, 5):
            t = 2 * math.pi * f / n
            peso = peso_en(t)
            resp = math.sin(t * segundos * 0.25 * 2)  # una respiración cada 4 s... más o menos
            poses = piernas_quieto(peso, resp)
            poses.update(brazos(t, peso, resp))
            c.clave(f, poses, alto=base - 0.004 - abs(peso) * 0.008, lado=peso * 0.025)
        out.append(c)

    def brazos_sueltos(t, peso, resp):
        # Los dedos y muñecas nunca están quietos del todo.
        return {
            "brazo_i": (0.02 + math.sin(t * 2) * 0.02, 0.05, 0.09 + resp * 0.012 + max(0.0, peso) * 0.03),
            "brazo_d": (0.02 - math.sin(t * 2) * 0.02, -0.05, -0.09 - resp * 0.012 - max(0.0, -peso) * 0.03),
            "codo_i": (-0.16 - 0.04 * math.sin(t * 3), 0, 0), "codo_d": (-0.16 - 0.04 * math.cos(t * 3), 0, 0),
            "mano_i": (-0.15, 0.1, 0.05 * math.sin(t * 5)), "mano_d": (-0.15, -0.1, -0.05 * math.sin(t * 4)),
        }

    def brazos_bolsillos(t, peso, resp):
        return {
            "brazo_i": (0.12, 0.1, 0.15 + resp * 0.01), "brazo_d": (0.12, -0.1, -0.15 - resp * 0.01),
            "codo_i": (-0.5, 0, 0), "codo_d": (-0.5, 0, 0),
            "mano_i": (0.1, 0, 0.2), "mano_d": (0.1, 0, -0.2),
            "pecho": (resp * 0.02 - 0.03, 0, peso * 0.01),  # algo encorvado
        }

    def brazos_cruzados(t, peso, resp):
        golpe = max(0.0, math.sin(t * 6)) ** 8  # tamborilea con los dedos
        return {
            "brazo_i": (-0.3, -0.95, 0.12 + resp * 0.01), "brazo_d": (-0.38, 0.95, -0.12 - resp * 0.01),
            "codo_i": (-1.95, 0, 0), "codo_d": (-1.85, 0, 0),
            "mano_i": (0.1, 0, 0), "mano_d": (0.1 + golpe * 0.25, 0, 0),
            "pecho": (resp * 0.02 - 0.02, 0, 0),
        }

    def brazos_chela(t, peso, resp):
        b = brazos_sueltos(t, peso, resp)
        b.update({
            "brazo_d": (-0.2 + math.sin(t * 2) * 0.03, 0.3, -0.1),
            "codo_d": (-1.3 + math.sin(t * 3) * 0.05, 0, 0),
            "mano_d": (0.0, 0, 0),
        })
        return b

    quieto("esperar", brazos_sueltos)
    quieto("esperar_bolsillos", brazos_bolsillos)
    quieto("esperar_brazos", brazos_cruzados)
    quieto("esperar_chela", brazos_chela)

    # --- hablar: gesticula con las manos al ritmo de lo que dice (4 s). La cabeza la mueve
    # asistente.gd (mira a Nico y asiente).
    c = Clip(esq, "hablar", 120)
    asignar(esq, c.accion)
    for f in range(0, 121, 4):
        t = 2 * math.pi * f / 120.0
        peso = peso_en(t + 0.5)
        resp = math.sin(t * 2)
        poses = piernas_quieto(peso, resp)
        # Golpes de énfasis (manos que bajan) y una apertura de palmas a la mitad.
        enfasis = max(0.0, math.sin(t * 4)) ** 3
        abre = math.exp(-((f - 66) / 14.0) ** 2)
        derecha = 0.6 + 0.4 * math.sin(t * 2 + 0.6)
        poses.update({
            "brazo_d": (-0.35 * derecha - 0.1 * enfasis + 0.15 * abre, 0.35 - 0.3 * abre, -0.12 - 0.35 * abre),
            "codo_d": (-1.15 * derecha + 0.25 * enfasis + 0.2 * abre, 0, 0),
            "mano_d": (0.25 * enfasis - 0.1, -0.2, -0.4 * abre),
            "brazo_i": (-0.15 * (1 - derecha) - 0.05 + 0.15 * abre, -0.2 * abre, 0.1 + 0.35 * abre),
            "codo_i": (-0.4 - 0.5 * (1 - derecha) + 0.2 * abre, 0, 0),
            "mano_i": (-0.1, 0.2, 0.4 * abre),
            "pecho": (0.03 * enfasis + resp * 0.015, math.sin(t) * 0.05, 0),
            "torso": (0.03 * enfasis, -peso * 0.03, peso * 0.04),
        })
        c.clave(f, poses, alto=base - 0.004 - abs(peso) * 0.008 - 0.004 * abre, lado=peso * 0.025)
    out.append(c)

    # --- enojo: agita el puño, se inclina y patea el suelo (1 s). La cabeza también es del clip.
    c = Clip(esq, "enojo", 30)
    asignar(esq, c.accion)
    for f in range(0, 31, 2):
        t = 2 * math.pi * f / 30.0
        sacude = math.sin(t * 3)
        pisa = max(0.0, math.sin(t)) ** 2
        poses = {
            "cadera": (0.05, 0, 0), "torso": (0.18, 0, 0), "pecho": (0.06, sacude * 0.04, 0),
            "cuello": (0.05, 0, 0), "cabeza": (0.08 + sacude * 0.06, math.sin(t) * 0.18, 0),
            "brazo_d": (-2.3 + sacude * 0.22, 0, -0.2), "codo_d": (-1.0 + sacude * 0.3, 0, 0),
            "mano_d": (-0.3, 0, 0),
            "brazo_i": (0.1, 0, 0.55), "codo_i": (-1.4, 0.5, 0), "mano_i": (0.2, 0, -0.3),
            "muslo_i": (-0.05, 0, 0.04), "rodilla_i": (0.1, 0, 0),
            "muslo_d": (-0.3 * pisa, 0, -0.04), "rodilla_d": (0.5 * pisa + 0.05, 0, 0), "pie_d": (0.2 * pisa, 0, 0),
        }
        c.clave(f, poses, alto=base - 0.02)
    out.append(c)

    # --- tocar_guitarra (sirve para el bajo): mismos brazos que _pose_tocar() de asistente.gd,
    # que es donde calza el instrumento, con el cuerpo marcando el golpe (24 cuadros = 2 golpes
    # a velocidad 0,5, como los bailes).
    c = Clip(esq, "tocar_guitarra", 24)
    asignar(esq, c.accion)
    for f in range(0, 25, 1):
        t = 2 * math.pi * f / 24.0
        golpe = abs(math.sin(t))
        rasgueo = math.sin(t * 4)
        poses = {
            "brazo_i": (-0.75, 0.2, 0.55), "codo_i": (-1.1 + golpe * 0.06, 0, 0), "mano_i": (-0.2, 0, 0.3),
            "brazo_d": (-0.3, 0.55, -0.05), "codo_d": (-1.25 + rasgueo * 0.25, 0, 0), "mano_d": (rasgueo * 0.2, 0, 0),
            "cadera": (0.04, 0, 0.03), "torso": (0.06 + golpe * 0.08, 0, -0.03), "pecho": (golpe * 0.04, 0, 0),
            "cuello": (golpe * 0.15, 0, 0), "cabeza": (golpe * 0.3 - 0.05, 0, 0),
            "muslo_i": (-0.05, 0, 0.1), "rodilla_i": (0.1 + golpe * 0.06, 0, 0),
            "muslo_d": (-0.05 - golpe * 0.1, 0, -0.1), "rodilla_d": (0.1 + golpe * 0.2, 0, 0),
            "pie_d": (-golpe * 0.12, 0, 0),
        }
        c.clave(f, poses, alto=base - 0.02 - golpe * 0.03, lado=0.0)
    out.append(c)

    # --- bailar_cabecear: a 150 bpm (golpe cada 0.4 s; clip de 2 golpes = 0.8 s = 24 cuadros).
    c = Clip(esq, "bailar_cabecear", 24)
    asignar(esq, c.accion)
    for f in range(0, 25, 2):
        t = 2 * math.pi * f / 24.0
        golpe = abs(math.sin(t))
        poses = {
            "cabeza": (golpe * 0.5 - 0.15, 0, 0), "cuello": (golpe * 0.22, 0, 0),
            "torso": (golpe * 0.14, 0, 0), "pecho": (golpe * 0.06, 0, 0),
            "brazo_i": (-0.1, 0, 0.13), "brazo_d": (-0.1, 0, -0.13),
            "codo_i": (-0.5 - golpe * 0.3, 0, 0), "codo_d": (-0.5 - golpe * 0.3, 0, 0),
            "mano_i": (-0.3, 0, 0), "mano_d": (-0.3, 0, 0),
            "muslo_i": (-golpe * 0.1, 0, 0.03), "muslo_d": (-golpe * 0.1, 0, -0.03),
            "rodilla_i": (golpe * 0.2, 0, 0), "rodilla_d": (golpe * 0.2, 0, 0),
            "pie_i": (-golpe * 0.1, 0, 0), "pie_d": (-golpe * 0.1, 0, 0),
        }
        c.clave(f, poses, alto=base - golpe * 0.03)
    out.append(c)

    # --- bailar_pogo: salta en cada golpe (0.8 s, dos saltos).
    c = Clip(esq, "bailar_pogo", 24)
    asignar(esq, c.accion)
    for f in range(0, 25, 2):
        t = 2 * math.pi * f / 24.0
        aire = abs(math.sin(t))
        gira = math.sin(t * 0.5)
        poses = {
            "muslo_i": (-(1 - aire) * 0.3, 0, 0.05), "muslo_d": (-(1 - aire) * 0.3 - aire * 0.2, 0, -0.05),
            "rodilla_i": ((1 - aire) * 0.55, 0, 0), "rodilla_d": ((1 - aire) * 0.55 + aire * 0.4, 0, 0),
            "pie_i": (aire * 0.3, 0, 0), "pie_d": (aire * 0.4, 0, 0),
            "brazo_i": (-2.6 + aire * 0.4, 0, 0.25), "codo_i": (-0.5, 0, 0),
            "brazo_d": (-0.5 - aire * 0.5, 0, -0.35), "codo_d": (-1.2, 0, 0),
            "torso": (0.08, gira * 0.3, 0), "pecho": (0.04, gira * 0.1, 0),
            "cabeza": (-0.1 + aire * 0.2, 0, 0),
        }
        c.clave(f, poses, alto=base + aire * 0.16 - (1 - aire) * 0.04)
    out.append(c)

    # --- bailar_balanceo: de lado a lado (1.6 s).
    c = Clip(esq, "bailar_balanceo", 48)
    asignar(esq, c.accion)
    for f in range(0, 49, 3):
        t = 2 * math.pi * f / 48.0
        lado = math.sin(t)
        poses = {
            "cadera": (0, 0, -lado * 0.09), "torso": (0, 0, lado * 0.13), "pecho": (0, lado * 0.08, lado * 0.03),
            "cabeza": (0.05, 0, -lado * 0.15),
            "brazo_i": (-0.1, 0, 0.15 + max(0.0, lado) * 0.15), "brazo_d": (-0.1, 0, -0.15 - max(0.0, -lado) * 0.15),
            "codo_i": (-0.6, 0, 0), "codo_d": (-0.6, 0, 0),
            "muslo_i": (0, 0, 0.03), "muslo_d": (0, 0, -0.03),
            "rodilla_i": (max(0.0, lado) * 0.22, 0, 0), "rodilla_d": (max(0.0, -lado) * 0.22, 0, 0),
        }
        c.clave(f, poses, alto=base - abs(lado) * 0.012, lado=lado * 0.04)
    out.append(c)

    # Cada clip queda en su propia pista NLA para que el exportador los saque todos.
    esq.animation_data.action = None
    for c in out:
        pista = esq.animation_data.nla_tracks.new()
        pista.name = c.nombre
        tira = pista.strips.new(c.nombre, 0, c.accion)
        tira.name = c.nombre
        pista.mute = True
    bpy.context.scene.render.fps = fps
    return out


# ================================================================== horneado


def imagen(nombre, tam):
    im = bpy.data.images.get(nombre)
    if im:
        bpy.data.images.remove(im)
    return bpy.data.images.new(nombre, tam[0], tam[1], alpha=False, float_buffer=False)


def preparar_cycles():
    sc = bpy.context.scene
    try:
        sc.render.engine = "CYCLES"
    except TypeError as e:
        print("Sin Cycles:", e)
        return False
    sc.cycles.device = "CPU"
    sc.cycles.samples = 64
    sc.render.bake.margin = 4
    return True


def nodo_imagen(ob, im):
    """Pone un nodo de imagen activo en cada material del objeto (destino del horneado)."""
    for m in ob.data.materials:
        nt = m.node_tree
        n = next((x for x in nt.nodes if x.type == "TEX_IMAGE" and x.name == "horneado"), None)
        if n is None:
            n = nt.nodes.new("ShaderNodeTexImage")
            n.name = "horneado"
        n.image = im
        nt.nodes.active = n


def hornear_cuerpo(ob, nombre, cabeza=None):
    if not preparar_cycles():
        return
    im = imagen(nombre + "_sombra", (256, 256))
    nodo_imagen(ob, im)
    activar(ob)
    # Solo este cuerpo: los otros quedaban en el mismo lugar y le tapaban la luz (la mujer se
    # horneaba dentro del hombre y salía casi negra, con manchas que parecían deformaciones).
    # Su propia cabeza sí se queda: oscurece el cuello bajo la mandíbula.
    otros = [o for o in bpy.context.scene.objects
             if o not in (ob, cabeza) and o.type == "MESH" and not o.hide_render]
    for o in otros:
        o.hide_render = True
    bpy.context.scene.cycles.samples = 512
    bpy.context.scene.cycles.use_denoising = False
    bpy.ops.object.bake(type="AO", margin=6)
    for o in otros:
        o.hide_render = False
    suavizar(im, 2)
    guardar(im, nombre + "_sombra.png")


def suavizar(im, pasos):
    """Desenfoque de caja (sin numpy de Blender: listas) para quitar el grano del horneado."""
    w, h = im.size
    px = list(im.pixels)
    for _ in range(pasos):
        nuevo = px[:]
        for y in range(h):
            for x in range(w):
                acc = 0.0
                n = 0
                for dy in (-1, 0, 1):
                    yy = min(max(y + dy, 0), h - 1)
                    for dx in (-1, 0, 1):
                        xx = min(max(x + dx, 0), w - 1)
                        acc += px[(yy * w + xx) * 4]
                        n += 1
                v = acc / n
                i = (y * w + x) * 4
                nuevo[i] = nuevo[i + 1] = nuevo[i + 2] = v
        px = nuevo
    im.pixels = px


def hornear_cabeza(alta, baja, sufijo=""):
    if not preparar_cycles():
        return
    mat = bpy.data.materials.new("cabeza_horneado")
    mat.use_nodes = True
    baja.data.materials.clear()
    baja.data.materials.append(mat)
    for tipo, archivo in (("AO", "cabeza_ao" + sufijo), ("NORMAL", "cabeza_normal" + sufijo)):
        im = imagen(archivo, (256, 128))
        nodo_imagen(baja, im)
        bpy.ops.object.select_all(action="DESELECT")
        alta.select_set(True)
        baja.select_set(True)
        bpy.context.view_layer.objects.active = baja
        sc = bpy.context.scene
        sc.render.bake.use_selected_to_active = True
        sc.render.bake.cage_extrusion = 0.035
        sc.render.bake.max_ray_distance = 0.07
        if tipo == "NORMAL":
            sc.render.bake.normal_space = "OBJECT"
            bpy.ops.object.bake(type="NORMAL", margin=4)
        else:
            bpy.ops.object.bake(type="AO", margin=4)
        sc.render.bake.use_selected_to_active = False
        guardar(im, archivo + ".png")
    baja.data.materials.clear()


def guardar(im, archivo):
    os.makedirs(SALIDA_TEX, exist_ok=True)
    ruta = os.path.join(SALIDA_TEX, archivo)
    im.filepath_raw = ruta
    im.file_format = "PNG"
    im.save()
    print("horneado:", ruta)


# ================================================================== capucha


def capucha(nombre, cuerpo, nodos, esq):
    """Capucha de polerón caída: un cuello holgado alrededor de la nuca (más bajo adelante) y la
    bolsa de la capucha sobre la espalda, un escudo redondeado que termina en punta suave. Se
    ajusta a este cuerpo con rayos (el cuello desde el eje del cuello; la bolsa desde dentro del
    cuerpo hacia la espalda) y sigue al hueso pecho; el cuello, algo al hueso cuello. modelo.gd la
    muestra solo si la receta lleva capucha y le pone la tela del polerón."""
    dg = bpy.context.evaluated_depsgraph_get()
    bvh = BVHTree.FromObject(cuerpo, dg)
    nb = nodos["base_cuello"][0]
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    def pegar(origen, d, holgura):
        hit = bvh.ray_cast(origen, d, 0.6)[0]
        return bm.verts.new((hit if hit is not None else origen + d * 0.1) + d * holgura)

    def unir(filas, escala_u):
        caras = []
        for i in range(len(filas) - 1):
            for j in range(len(filas[i]) - 1):
                f = bm.faces.new((filas[i][j], filas[i + 1][j], filas[i + 1][j + 1], filas[i][j + 1]))
                for lp, (ii, jj) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                    lp[uv].uv = (escala_u * jj / (len(filas[i]) - 1), ii / (len(filas) - 1))
                caras.append(f)
        return caras

    # Cuello: 4 anillos (borde enrollado, alto, bajo y metido contra el cuerpo).
    lados = 24
    cuello = []
    for alza, holgura in ((0.012, 0.012), (0.0, 0.026), (-0.03, 0.024), (-0.04, 0.004)):
        fila = []
        for j in range(lados + 1):  # la costura queda adelante
            phi = 2 * math.pi * j / lados
            atras = (1 - math.cos(phi)) / 2
            z = nb.z + 0.012 + 0.03 * atras - 0.022 * (1 - atras) + alza
            d = Vector((math.sin(phi), -math.cos(phi), 0.0))
            # El trapecio es casi plano: un poco más abajo el rayo ya pega en el hombro. El
            # cuello sube hasta quedar pegado a la base del cuello (a 11 cm del eje, como mucho).
            for _ in range(20):
                hit = bvh.ray_cast(Vector((0.0, nb.y, z)), d, 0.6)[0]
                if hit is None or (hit - Vector((0.0, nb.y, z))).length < 0.11:
                    break
                z += 0.004
            fila.append(pegar(Vector((0.0, nb.y, z)), d, holgura))
        cuello.append(fila)
    caras_cuello = unir(cuello, 3.0)

    # Bolsa: filas de arriba (bajo el cuello) hacia la punta; columnas de un lado al otro.
    atras_y = Vector((0.0, 1.0, 0.0))
    columnas = 10
    bolsa = []
    pasos = [0.0, 0.12, 0.28, 0.45, 0.62, 0.78, 0.9, 1.0]
    for t in pasos:
        z = nb.z + 0.005 - t * 0.24
        ancho = 0.12 + 0.03 * math.sin(math.pi * min(t / 0.6, 1.0)) - 0.13 * max(0.0, (t - 0.55) / 0.45) ** 1.6
        ancho = max(ancho, 0.012)
        fila = []
        for j in range(columnas + 1):
            u = 2.0 * j / columnas - 1.0
            borde = abs(u) ** 3
            lleno = (1 - u * u) * math.sin(math.pi * (0.15 + 0.85 * t)) ** 0.7
            holgura = 0.006 + 0.045 * lleno * (1 - borde)
            if t >= 1.0:
                holgura = 0.004
            fila.append(pegar(Vector((u * ancho, nb.y - 0.04, z)), atras_y, holgura))
        bolsa.append(fila)
    caras_bolsa = unir(bolsa, 1.5)

    # Normales hacia afuera (el cuello hacia el eje; la bolsa hacia la espalda, +Y).
    bm.normal_update()
    for caras, afuera in ((caras_cuello, None), (caras_bolsa, atras_y)):
        for f in caras:
            c = f.calc_center_median()
            if f.normal.dot(afuera or Vector((c.x, c.y - nb.y, 0.0))) < 0:
                f.normal_flip()
    n_borde = 2 * (lados + 1)  # los dos primeros anillos del cuello siguen algo al cuello
    me = bpy.data.meshes.new(nombre + "_capucha")
    bm.to_mesh(me)
    bm.free()
    for pol in me.polygons:
        pol.use_smooth = True
    ob = bpy.data.objects.new(nombre + "_capucha", me)
    bpy.context.collection.objects.link(ob)
    mat = bpy.data.materials.get("capucha") or bpy.data.materials.new("capucha")
    me.materials.append(mat)
    ob.parent = esq
    g_pecho = ob.vertex_groups.new(name="pecho")
    g_cuello = ob.vertex_groups.new(name="cuello")
    for v in me.vertices:
        if v.index < n_borde:
            g_pecho.add([v.index], 0.65, "REPLACE")
            g_cuello.add([v.index], 0.35, "REPLACE")
        else:
            g_pecho.add([v.index], 1.0, "REPLACE")
    mod = ob.modifiers.new("esqueleto", "ARMATURE")
    mod.object = esq
    return ob


# ================================================================== armado


def persona(nombre, mujer, x=0.0):
    cuerpo, nodos = malla_cuerpo(nombre + "_cuerpo", mujer)
    uv_cuerpo(cuerpo)
    hs = huesos(nodos)
    cabeza = malla_cabeza(nombre + "_cabeza", 20, 16, mujer=mujer)
    cabeza.location = hs["cabeza"][0]
    activar(cabeza)
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    cabeza.data.materials.append(material_zona("cabeza"))
    esq = armar_esqueleto(nombre, nodos)
    pesar(cuerpo, cabeza, esq)
    cuerpo.parent = esq
    capucha(nombre, cuerpo, nodos, esq)
    return esq, cuerpo, cabeza


def exportar(esq, archivo):
    os.makedirs(SALIDA_GLB, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    esq.select_set(True)
    for h in esq.children:
        h.select_set(True)
    ruta = os.path.join(SALIDA_GLB, archivo)
    bpy.ops.export_scene.gltf(
        filepath=ruta, export_format="GLB", use_selection=True, export_apply=True,
        export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True,
        export_frame_step=1, export_skins=True, export_morph=False, export_yup=True,
        export_materials="EXPORT", export_image_format="NONE", export_texcoords=True,
        export_normals=True, export_def_bones=False, export_optimize_animation_size=True,
    )
    print("exportado:", ruta)


def main():
    limpiar_escena()
    hechos = []
    for nombre, mujer, x in (("hombre", False, 0.0), ("mujer", True, 0.8)):
        if SOLO and SOLO != nombre:
            continue
        esq, cuerpo, cabeza = persona(nombre, mujer)
        clips(esq, mujer)
        if HORNEAR:
            hornear_cuerpo(cuerpo, nombre, cabeza)
        if EXPORTAR:
            exportar(esq, nombre + ".glb")
        esq.location.x = x
        hechos.append(esq)
    if HORNEAR:
        for mujer, sufijo in ((False, ""), (True, "_mujer")):
            alta = malla_cabeza("cabeza_alta", 160, 120, mujer=mujer)
            baja = malla_cabeza("cabeza_baja", 20, 16, mujer=mujer)
            # Lejos de los cuerpos, que si no le tapan la luz (quedaba entre los pies).
            alta.location.x = baja.location.x = 50.0
            hornear_cabeza(alta, baja, sufijo)
            bpy.data.objects.remove(alta, do_unlink=True)
            bpy.data.objects.remove(baja, do_unlink=True)
    return hechos


main()
