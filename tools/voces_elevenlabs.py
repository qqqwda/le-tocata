"""Voces de los diálogos con ElevenLabs (español chileno).

Saca todas las líneas de diálogo del código (scripts/**/*.gd), y por cada una genera un MP3 en
audio/voces/<clave>.mp3, donde clave = md5("Quién|texto")[:12]. El HUD (hud.gd) reproduce ese
archivo si existe; si no, usa los blips de siempre. Así una línea editada solo pide regenerar
esa línea, y las que tienen texto armado en tiempo de ejecución (con %d, %s) siguen con blips.

La clave de la API va en la variable de entorno ELEVENLABS_API_KEY (nunca en el repo).
El reparto (qué voz hace a cada personaje) está en tools/voces_reparto.json.

Comandos:
  python tools/voces_elevenlabs.py costo                 cuenta líneas y caracteres (no usa la API)
  python tools/voces_elevenlabs.py acentos               acentos en español de la biblioteca
  python tools/voces_elevenlabs.py buscar [--genero male|female] [--edad young|middle_aged|old]
                                         [--acento chilean] [--texto "abuela"]
                                         busca voces compartidas en español chileno
  python tools/voces_elevenlabs.py agregar <public_owner_id> <voice_id> <Nombre>
                                         agrega una voz de la biblioteca a "Mis voces"
  python tools/voces_elevenlabs.py mis_voces             lista las voces de tu cuenta
  python tools/voces_elevenlabs.py muestra               genera 4 líneas de prueba (Abuela, Nico, Feña, Pato)
  python tools/voces_elevenlabs.py generar [--solo Nico] [--max 50] [--si] [--grito]
                                         genera las líneas que faltan (pregunta antes de gastar).
                                         Con --grito: versiones gritadas (eleven_v3) de las líneas
                                         que se dicen con la banda tocando, en audio/voces/grito/.
  python tools/voces_elevenlabs.py limpiar               borra los MP3 de líneas que ya no existen
  python tools/voces_elevenlabs.py procesar              rehace volumen y tempo de todos los audios
                                         desde los originales (audio/fuentes_crudas/voces/)

Después de generar, el script importa los MP3 con Godot (--headless --import) para que el
juego los encuentre.
"""

import glob
import hashlib
import json
import os
import re
import subprocess
import sys
import time

import requests

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SALIDA = os.path.join(RAIZ, "audio", "voces")
REPARTO = os.path.join(RAIZ, "tools", "voces_reparto.json")
# Los MP3 tal como llegan de ElevenLabs (ignorados por git). audio/voces/ tiene la versión
# procesada (normalizada a LUFS_VOZ y, si se pide, más rápida), que es la que usa el juego.
CRUDAS = os.path.join(RAIZ, "audio", "fuentes_crudas", "voces")
LUFS_VOZ = -14.0  # mismo nivel promedio que las canciones de las bandas
API = "https://api.elevenlabs.io"
GODOT = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Packages",
                     "GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe",
                     "Godot_v4.7.2-stable_win64.exe")

# Mismo criterio que voces.gd para adivinar si un personaje sin voz asignada es mujer.
MUJERES = ["Señora", "Cabra", "Niña", "Pokemona", "Vecina", "Abuela", "Vale", "Carmen", "Coca",
           "Cata", "Fran", "Paramédica"]
NINOS = ["Cabro", "Niña", "Niño"]


# ---------------------------------------------------------------- extracción de líneas

_CADENA = r'"((?:[^"\\]|\\.)*)"'


def _desescapar(s):
    return (s.replace('\\"', '"').replace("\\n", "\n").replace("\\t", "\t").replace("\\\\", "\\"))


def _bloque(texto, i):
    """Desde texto[i] == '[' devuelve el contenido hasta el ']' que lo cierra."""
    nivel = 0
    en_cadena = False
    j = i
    while j < len(texto):
        c = texto[j]
        if en_cadena:
            if c == "\\":
                j += 1
            elif c == '"':
                en_cadena = False
        elif c == '"':
            en_cadena = True
        elif c == "[":
            nivel += 1
        elif c == "]":
            nivel -= 1
            if nivel == 0:
                return texto[i + 1:j]
        j += 1
    return ""


def _cadenas(bloque):
    return [_desescapar(m.group(1)) for m in re.finditer(_CADENA, bloque)]


DE_LA_CALLE = ["Sopaipillero", "Cuidador", "Señora", "Cabra", "Cabro", "Pokemona", "Pokemón", "Niña",
               "Hermano", "Don Enrique", "Curao", "Vecino"]


def _es_nombre(q):
    return (q[:1].isupper() and len(q) < 24 and len(q.split()) <= 2
            and not any(c in q for c in ".?!($,"))


ORIGEN = {}  # clave -> {(archivo, línea)}: de dónde sale cada diálogo


def _secciones(archivo, desde, hasta):
    """Rangos de líneas de un .gd entre dos encabezados '# ===== <nombre>'."""
    src = open(os.path.join(RAIZ, "scripts", "demo", archivo), encoding="utf-8").read().split("\n")
    marcas = [(i + 1, l) for i, l in enumerate(src) if l.startswith("# =====")]
    ini = next(n for n, l in marcas if l.rstrip().endswith(desde))
    fin = next((n for n, l in marcas if n > ini and l.rstrip().endswith(hasta)), len(src))
    return ini, fin


def lineas_con_musica(lineas):
    """Las líneas que se dicen con la banda tocando: la tocata de juego.gd, las escenas de la
    tocata (Cata, la pareja), los absurdos (Kevin, stage dive, pogo) y la borrachera."""
    ini, fin = _secciones("juego.gd", "la tocata", "lo raro")
    enteros = {"escenas_tocata.gd", "absurdos.gd", "borrachera.gd"}
    fuera = {"Paramédico", "Paramédica", "Conductor"}  # la ambulancia es en la calle
    out = {}
    for k, v in lineas.items():
        if v[0] in fuera:
            continue
        for arch, n in ORIGEN.get(k, ()):
            if arch in enteros or (arch == "juego.gd" and ini <= n < fin):
                out[k] = v
                break
    return out


def extraer():
    """Devuelve {clave: (quien, texto)} con todas las líneas habladas que se pueden voicear."""
    lineas = {}
    pares = []
    ORIGEN.clear()
    estado = {"ruta": "", "src": "", "pos": 0}

    def agregar(quien, texto):
        if not quien or "%" in texto or not texto.strip():
            return
        clave = hashlib.md5(f"{quien}|{texto}".encode("utf-8")).hexdigest()[:12]
        lineas[clave] = (quien, texto)
        n = estado["src"].count("\n", 0, estado["pos"]) + 1
        ORIGEN.setdefault(clave, set()).add((os.path.basename(estado["ruta"]), n))

    for ruta in glob.glob(os.path.join(RAIZ, "scripts", "**", "*.gd"), recursive=True):
        src = open(ruta, encoding="utf-8").read()
        estado["ruta"], estado["src"] = ruta, src
        # 1) _linea("Quién", "texto"), decir(...), hablar(...)
        for m in re.finditer(r'(?:_linea|decir|hablar)\(\s*' + _CADENA + r'\s*,\s*' + _CADENA, src):
            estado["pos"] = m.start()
            agregar(_desescapar(m.group(1)), _desescapar(m.group(2)))
        # 2) _linea("Quién", ["a", "b"][randi() % 2])
        for m in re.finditer(r'(?:_linea|decir|hablar)\(\s*' + _CADENA + r'\s*,\s*\[', src):
            estado["pos"] = m.start()
            for t in _cadenas(_bloque(src, m.end() - 1)):
                agregar(_desescapar(m.group(1)), t)
        # 3) _linea("Quién", frases[randi() % ...]): busca la definición de esa variable más arriba.
        for m in re.finditer(r'(?:_linea|decir|hablar)\(\s*' + _CADENA + r'\s*,\s*([A-Za-z_]\w*)\[', src):
            nombre = m.group(2)
            defs = list(re.finditer(r'\b' + nombre + r'\b\s*(?::[^=\n]*)?:?=\s*\[', src[:m.start()]))
            if defs:
                d = defs[-1]
                estado["pos"] = m.start()
                for t in _cadenas(_bloque(src, d.end() - 1)):
                    agregar(_desescapar(m.group(1)), t)
        # 4) Pares ["Quién", "texto"] (conversas de calle.gd, peleas, etc.). Solo en los scripts de
        #    escenas: en el resto esos pares son opciones de menú, no diálogos.
        if os.path.basename(ruta) in ("calle.gd", "escenas_tocata.gd", "absurdos.gd", "atropello.gd", "juego.gd"):
            for m in re.finditer(r'\[\s*' + _CADENA + r'\s*,\s*' + _CADENA + r'\s*\]', src):
                quien, texto = _desescapar(m.group(1)), _desescapar(m.group(2))
                if _es_nombre(quien) and " " in texto:
                    pares.append((quien, texto, ruta, src, m.start()))
    # Los pares valen si el que habla es un personaje conocido (habla en otra parte) o es de la calle.
    conocidos = {q for q, _ in lineas.values()}
    for quien, texto, ruta, src, pos in pares:
        if quien in conocidos or quien in DE_LA_CALLE:
            estado["ruta"], estado["src"], estado["pos"] = ruta, src, pos
            agregar(quien, texto)
    return lineas


# ---------------------------------------------------------------- reparto

def cargar_reparto():
    if not os.path.exists(REPARTO):
        print("Falta tools/voces_reparto.json")
        sys.exit(1)
    return json.load(open(REPARTO, encoding="utf-8"))


def voz_de(reparto, quien):
    """Devuelve (voice_id, ajustes) para un personaje, o (None, None) si no tiene voz."""
    voces = reparto.get("voces", {})
    ajustes = dict(reparto.get("ajustes", {}))
    v = voces.get(quien)
    if v is None:
        if any(quien.startswith(n) for n in NINOS):
            v = voces.get("_niño")
        elif any(quien.startswith(m) for m in MUJERES):
            v = voces.get("_mujer")
        else:
            v = voces.get("_hombre")
    if isinstance(v, str):
        v = {"id": v}
    if not v or not v.get("id") or v["id"].startswith("PEGAR"):
        return None, None
    ajustes.update({k: v[k] for k in v if k != "id" and not k.startswith("_")})
    return v["id"], ajustes


# ---------------------------------------------------------------- API

def _clave_api():
    k = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not k:
        print("Falta la variable de entorno ELEVENLABS_API_KEY.")
        print('  PowerShell:  $env:ELEVENLABS_API_KEY = "tu_clave"')
        print('  Git Bash:    export ELEVENLABS_API_KEY="tu_clave"')
        sys.exit(1)
    return k


def _get(ruta, **params):
    r = requests.get(API + ruta, headers={"xi-api-key": _clave_api()}, params=params, timeout=60)
    if r.status_code != 200:
        print("Error", r.status_code, r.text[:400])
        sys.exit(1)
    return r.json()


def _para_hablar(texto, v3=False):
    """Quita las acotaciones "(desde el suelo)" para que no se lean. eleven_v3 las recibe como
    indicación de actuación entre corchetes."""
    if v3:
        texto = re.sub(r"\(([^)]*)\)", r"[\1]", texto)
    else:
        texto = re.sub(r"\s*\([^)]*\)\s*", " ", texto)
    if "♪" in texto:
        texto = texto.replace("♪", "").strip()
        if v3:
            texto = "[singing] " + texto
    return texto.strip() or "..."


def tts(voice_id, texto, reparto, ajustes, grito=False):
    texto = _para_hablar(texto, grito)
    cuerpo = {
        "text": texto,
        "model_id": reparto.get("modelo", "eleven_multilingual_v2"),
        "voice_settings": {
            "stability": ajustes.get("estabilidad", 0.45),
            "similarity_boost": ajustes.get("parecido", 0.8),
            "style": ajustes.get("estilo", 0.25),
            "use_speaker_boost": True,
            "speed": ajustes.get("velocidad", 1.0),
        },
    }
    if grito:
        # eleven_v3 entiende etiquetas de actuación: grita por encima de la banda.
        cuerpo["text"] = "[shouting] " + texto
        cuerpo["model_id"] = reparto.get("modelo_grito", "eleven_v3")
        cuerpo["voice_settings"] = {"stability": 0.5, "similarity_boost": 0.8}
    if reparto.get("codigo_idioma"):
        cuerpo["language_code"] = reparto["codigo_idioma"]
    for intento in range(4):
        r = requests.post(f"{API}/v1/text-to-speech/{voice_id}",
                          params={"output_format": reparto.get("formato", "mp3_44100_64")},
                          headers={"xi-api-key": _clave_api(), "Content-Type": "application/json"},
                          json=cuerpo, timeout=120)
        if r.status_code == 200:
            return r.content
        if r.status_code in (429, 500, 502, 503):
            time.sleep(3 * (intento + 1))
            continue
        print(f"  Error {r.status_code}: {r.text[:300]}")
        return None
    return None


# ---------------------------------------------------------------- comandos

def cmd_costo():
    lineas = extraer()
    por = {}
    for q, t in lineas.values():
        n, c = por.get(q, (0, 0))
        por[q] = (n + 1, c + len(t))
    hechas = {os.path.splitext(f)[0] for f in os.listdir(SALIDA)} if os.path.isdir(SALIDA) else set()
    faltan = sum(len(t) for k, (q, t) in lineas.items() if k not in hechas)
    print(f"{'personaje':<22}{'líneas':>8}{'caracteres':>12}")
    for q, (n, c) in sorted(por.items(), key=lambda x: -x[1][1]):
        print(f"{q:<22}{n:>8}{c:>12}")
    total = sum(c for _, c in por.values())
    print(f"\nTotal: {len(lineas)} líneas, {total} caracteres. Ya generadas: {len(hechas & set(lineas))}.")
    print(f"Faltan: {faltan} caracteres (≈ créditos con eleven_multilingual_v2: 1 por carácter).")


def cmd_acentos():
    datos = _get("/v1/voices/accents", language="es")
    print(json.dumps(datos, ensure_ascii=False, indent=1)[:4000])


def cmd_buscar(args):
    params = {"language": "es", "page_size": 30}
    acento = _arg(args, "--acento", "chilean")
    if acento:
        params["accent"] = acento
    if _arg(args, "--genero"):
        params["gender"] = _arg(args, "--genero")
    if _arg(args, "--edad"):
        params["age"] = _arg(args, "--edad")
    if _arg(args, "--texto"):
        params["search"] = _arg(args, "--texto")
    datos = _get("/v1/shared-voices", **params)
    voces = datos.get("voices", [])
    if not voces:
        print("No hay voces con esos filtros. Prueba `acentos` para ver los valores válidos de --acento.")
    for v in voces:
        print(f"- {v.get('name')}  [{v.get('gender')}, {v.get('age')}, {v.get('accent')}, {v.get('use_case', '')}]")
        print(f"    voice_id={v.get('voice_id')}  public_owner_id={v.get('public_owner_id')}")
        desc = (v.get("description") or "").replace("\n", " ")
        if desc:
            print(f"    {desc[:160]}")
        if v.get("preview_url"):
            print(f"    escuchar: {v['preview_url']}")


def cmd_agregar(args):
    if len(args) < 3:
        print("Uso: agregar <public_owner_id> <voice_id> <Nombre>")
        return
    owner, vid, nombre = args[0], args[1], " ".join(args[2:])
    r = requests.post(f"{API}/v1/voices/add/{owner}/{vid}", headers={"xi-api-key": _clave_api()},
                      json={"new_name": f"Tocata - {nombre}"}, timeout=60)
    print(r.status_code, r.text[:300])


def cmd_mis_voces():
    datos = _get("/v2/voices", page_size=100)
    for v in datos.get("voices", []):
        lab = v.get("labels") or {}
        print(f"- {v.get('name')}  voice_id={v.get('voice_id')}  {lab.get('gender', '')} {lab.get('accent', '')}")


def _generar(pendientes, reparto, grito=False):
    carpeta = os.path.join(SALIDA, "grito") if grito else SALIDA
    os.makedirs(carpeta, exist_ok=True)
    indice_ruta = os.path.join(carpeta, "indice.json")
    indice = json.load(open(indice_ruta, encoding="utf-8")) if os.path.exists(indice_ruta) else {}
    hechas = 0
    for clave, (quien, texto) in pendientes:
        vid, aj = voz_de(reparto, quien)
        if not vid:
            continue
        print(f"  {quien}: {texto[:70]}")
        audio = tts(vid, texto, reparto, aj, grito)
        if audio is None:
            continue
        cruda = os.path.join(CRUDAS, "grito" if grito else "", clave + ".mp3")
        os.makedirs(os.path.dirname(cruda), exist_ok=True)
        open(cruda, "wb").write(audio)
        _procesar(cruda, os.path.join(carpeta, clave + ".mp3"), reparto)
        indice[clave] = {"quien": quien, "texto": texto}
        hechas += 1
    json.dump(indice, open(indice_ruta, "w", encoding="utf-8"), ensure_ascii=False, indent=1, sort_keys=True)
    print(f"Generadas {hechas} líneas.")
    if hechas:
        _importar()


def _procesar(cruda, destino, reparto):
    """Normaliza el volumen (loudnorm con límite de pico) y aplica el tempo del reparto."""
    tempo = float(reparto.get("tempo", 1.0))
    filtro = f"loudnorm=I={LUFS_VOZ}:TP=-1.5:LRA=11"
    if abs(tempo - 1.0) > 0.001:
        filtro = f"atempo={tempo}," + filtro
    r = subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", cruda, "-af", filtro,
                        "-ar", "44100", "-b:a", "96k", destino], capture_output=True, text=True)
    if r.returncode != 0:
        print("  ffmpeg falló:", r.stderr[:200])
        import shutil
        shutil.copyfile(cruda, destino)


def cmd_procesar():
    """Vuelve a procesar todos los audios desde los originales (p. ej. tras cambiar "tempo")."""
    reparto = cargar_reparto()
    hechos = 0
    for sub in ("", "grito"):
        destino_dir = os.path.join(SALIDA, sub)
        crudas_dir = os.path.join(CRUDAS, sub)
        if not os.path.isdir(destino_dir):
            continue
        os.makedirs(crudas_dir, exist_ok=True)
        for f in sorted(os.listdir(destino_dir)):
            if not f.endswith(".mp3"):
                continue
            cruda = os.path.join(crudas_dir, f)
            if not os.path.exists(cruda):  # audios de antes: el que está es el original
                import shutil
                shutil.copyfile(os.path.join(destino_dir, f), cruda)
            _procesar(cruda, os.path.join(destino_dir, f), reparto)
            hechos += 1
    print(f"Procesados {hechos} audios (volumen {LUFS_VOZ} LUFS, tempo {reparto.get('tempo', 1.0)}).")
    _importar()


def _importar():
    if not os.path.exists(GODOT):
        print("No encontré Godot para importar: abre el proyecto en el editor una vez.")
        return
    print("Importando en Godot...")
    subprocess.run([GODOT, "--headless", "--path", RAIZ, "--import"], stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL, timeout=600)


def cmd_muestra():
    reparto = cargar_reparto()
    lineas = extraer()
    elegidas = []
    for quien in ["Abuela", "Nico", "Feña", "Pato"]:
        cands = [(k, v) for k, v in lineas.items() if v[0] == quien and len(v[1]) > 30]
        if cands:
            elegidas.append(sorted(cands, key=lambda x: x[1][1])[0])
    print(f"Muestra: {len(elegidas)} líneas, {sum(len(v[1]) for _, v in elegidas)} caracteres.")
    _generar(elegidas, reparto)
    for k, (q, _) in elegidas:
        print(f"  {q}: audio/voces/{k}.mp3")


def cmd_generar(args):
    reparto = cargar_reparto()
    lineas = extraer()
    solo = _arg(args, "--solo")
    maximo = int(_arg(args, "--max", "0") or 0)
    grito = "--grito" in args
    carpeta = os.path.join(SALIDA, "grito") if grito else SALIDA
    if grito:
        lineas = lineas_con_musica(lineas)
    pend = []
    sin_voz = set()
    for k, (q, t) in sorted(lineas.items(), key=lambda x: x[1]):
        if solo and q != solo:
            continue
        if os.path.exists(os.path.join(carpeta, k + ".mp3")):
            continue
        if voz_de(reparto, q)[0] is None:
            sin_voz.add(q)
            continue
        pend.append((k, (q, t)))
    if maximo:
        pend = pend[:maximo]
    if sin_voz:
        print("Sin voz asignada (se saltan):", ", ".join(sorted(sin_voz)))
    chars = sum(len(t) for _, (_, t) in pend)
    print(f"Por generar: {len(pend)} líneas, {chars} caracteres (≈ {chars} créditos).")
    if not pend:
        return
    if "--si" not in args and input("¿Seguir? [s/N] ").strip().lower() != "s":
        return
    _generar(pend, reparto, grito)


def cmd_limpiar():
    lineas = extraer()
    if not os.path.isdir(SALIDA):
        return
    borradas = 0
    for carpeta in (SALIDA, os.path.join(SALIDA, "grito")):
        if not os.path.isdir(carpeta):
            continue
        for f in os.listdir(carpeta):
            if f.endswith(".mp3") and os.path.splitext(f)[0] not in lineas:
                os.remove(os.path.join(carpeta, f))
                if os.path.exists(os.path.join(carpeta, f + ".import")):
                    os.remove(os.path.join(carpeta, f + ".import"))
                borradas += 1
    print(f"Borrados {borradas} audios de líneas que ya no existen.")


def _arg(args, nombre, defecto=None):
    if nombre in args:
        i = args.index(nombre)
        if i + 1 < len(args):
            return args[i + 1]
    return defecto


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(0)
    c, resto = sys.argv[1], sys.argv[2:]
    {"costo": lambda: cmd_costo(), "acentos": lambda: cmd_acentos(), "buscar": lambda: cmd_buscar(resto),
     "agregar": lambda: cmd_agregar(resto), "mis_voces": lambda: cmd_mis_voces(),
     "muestra": lambda: cmd_muestra(), "generar": lambda: cmd_generar(resto),
     "limpiar": lambda: cmd_limpiar(), "procesar": lambda: cmd_procesar()}.get(c, lambda: print(__doc__))()
