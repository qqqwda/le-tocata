"""Arma dialogue_adaptation/adaptado.json desde original.json + adaptacion.tsv + el reparto de voces.

  python dialogue_adaptation/armar.py
"""
import json
import os
import re

AQUI = os.path.dirname(os.path.abspath(__file__))

# Reparto propuesto (solo voces de la lista chilena). Ver personajes.md.
VOCES = {
    "Nico": "HqDjrw2JtdcxsDBOK5ZW",          # Joaquín
    "Pato": "Tm8bVnJtlhPQUOb8KzSd",          # Fer
    "Feña": "9CMcuydXvo9gGwBiQvfs",          # Bastián Reyes
    "Mono": "hNqeH7Wflw48bjzFSP93",          # Loko Pepe
    "Kevin": "Co5G1Vwjn9QUqUS8guAc",         # Antonio
    "Rata": "ClNifCEVq1smkl4M3aTk",          # Cristian Cornejo
    "Bastián": "r9d3KR9dTkQ1T819wsmJ",       # Nico Seguel
    "Pokemón": "r9d3KR9dTkQ1T819wsmJ",       # Nico Seguel
    "Don Lucho": "0mAmJOs5QSoLsncK0QRu",     # Martín Solís
    "Don Tito": "vsZteLIJLQO7A9Tx7enX",      # Matías
    "Don Enrique": "PYVTo00Q8WsiZWb97ZHV",   # Diego
    "Hermano": "PYVTo00Q8WsiZWb97ZHV",       # Diego
    "Carabinero": "ZuuXsIgssLuaZ8Slz3yX",    # Luis
    "Cuidador": "ZuuXsIgssLuaZ8Slz3yX",      # Luis
    "Vecino": "ZuuXsIgssLuaZ8Slz3yX",        # Luis
    "Paramédico": "ZuuXsIgssLuaZ8Slz3yX",    # Luis
    "Chofer": "0cheeVA5B3Cv6DGq65cT",        # Alejandro
    "Conductor": "0cheeVA5B3Cv6DGq65cT",     # Alejandro
    "Sopaipillero": "0cheeVA5B3Cv6DGq65cT",  # Alejandro
    "Asistente": "0cheeVA5B3Cv6DGq65cT",     # Alejandro (mujeres: Silvana)
    "Curao": "hNqeH7Wflw48bjzFSP93",         # Loko Pepe
    "Cabro": "noaVHWy2woNTVUCZEZEI",         # Carlos
    "???": "noaVHWy2woNTVUCZEZEI",           # Carlos (el cabro fantasma)
    "Toño": "noaVHWy2woNTVUCZEZEI",   # Carlos
    "Público": "noaVHWy2woNTVUCZEZEI",       # Carlos (mujeres del público: Catalina cálida)
    "Abuela": "aYQAm4rWuigkeuRA5i92",        # Grandma Aurora (multilingual_v2, sin etiquetas)
    "Señora Carmen": "rydssQ600JSAmdsCmuQu", # Katty
    "Vale": "uQKt669VHGzAA4LAJAaT",          # Javiera
    "Cata": "fXWh1uWJcqhsBnk5RY7Q",          # Claudia
    "Niña": "fXWh1uWJcqhsBnk5RY7Q",          # Claudia
    "Fran": "oJIuRMopN0sojGjwD6rQ",          # Camila
    "Cabra": "oJIuRMopN0sojGjwD6rQ",         # Camila
    "Coca": "NxmJt7aR0FMgBqiYrcc0",          # Esperanza
    "Jota": "6Gr4AVmTax1pMJO0lHRK",          # Catalina (Chilean Spanish)
    "Pokemona": "6Gr4AVmTax1pMJO0lHRK",      # Catalina (Chilean Spanish)
    "Señora": "5yNXxdAaHAkq8N8bGqwQ",        # Catalina (cálida)
    "Paramédica": "PFIHlfMr2oOjR5RKVg2N",    # Silvana
    # Noche 2: los Picaflores y Canaleta Rota (voces de la lista chilena que no se cruzan en escena).
    "Fabi": "uQKt669VHGzAA4LAJAaT",          # Javiera
    "Tomi": "noaVHWy2woNTVUCZEZEI",          # Carlos
    "Ro": "NxmJt7aR0FMgBqiYrcc0",            # Esperanza
    "Coni": "6Gr4AVmTax1pMJO0lHRK",          # Catalina (Chilean Spanish)
    "Joaco": "vsZteLIJLQO7A9Tx7enX",         # Matías
    "Pelusa": "0cheeVA5B3Cv6DGq65cT",        # Alejandro
    "Cristóbal": "PYVTo00Q8WsiZWb97ZHV",     # Diego (el nuevo de la Fran, formal)
}

# Líneas que no saca original.json: las con %s/%d (sin voz, siguen con blips) y la del ampli,
# que la dice el Feña o alguien del público al azar.
AMPLI = ("¡Nico, bájale al ampli! ¡La vecina se asomó!", "¡Nico, bájale al ampli, weón! ¡La vecina se asomó!")
EXTRA = [
    {"id": "ampli_fena", "personaje": "Feña", "contexto": "juego.gd:1880", "texto": AMPLI[0],
     "chileno": AMPLI[1], "tags": "[shouting] [nervous]", "ambiente": "tocata, la vecina se asoma",
     "notas": "no tenía voz: la decía el Feña o el público al azar"},
    {"id": "ampli_publico", "personaje": "Público", "contexto": "juego.gd:1880", "texto": AMPLI[0],
     "chileno": AMPLI[1], "tags": "[shouting] [nervous]", "ambiente": "tocata, la vecina se asoma",
     "notas": "no tenía voz: la decía el Feña o el público al azar"},
    {"id": "fmt_carmen_vez", "personaje": "Señora Carmen", "contexto": "atropello.gd:112",
     "texto": "¡Ya es la %s vez, Nico! ¡Le voy a contar a tu abuela!",
     "chileno": "¡Ya es la %s vez, Nico, por la cresta! ¡Le voy a contar a tu abuela!", "tags": "[annoyed] [shouting]",
     "ambiente": "calle, Carmen desde la reja"},
    {"id": "fmt_carmen_hora", "personaje": "Señora Carmen", "contexto": "juego.gd:1899",
     "texto": "¡Bajen esa música, cabros! ¡Son más de las %s!",
     "chileno": "¡Bajen esa música, cabros, por la cresta! ¡Son más de las %s!", "tags": "[shouting] [annoyed]",
     "ambiente": "tocata, la Carmen por la pandereta"},
]


def main():
    orig = json.load(open(os.path.join(AQUI, "original.json"), encoding="utf-8"))
    tabla = {}
    for l in open(os.path.join(AQUI, "adaptacion.tsv"), encoding="utf-8"):
        if not l.strip() or l.startswith("#"):
            continue
        p = l.rstrip("\n").split("\t") + ["", "", ""]
        tabla[p[0]] = (p[1].strip(), p[2].strip(), p[3].strip())
    etiq = {}
    for l in open(os.path.join(AQUI, "etiquetas.tsv"), encoding="utf-8"):
        if l.strip() and not l.startswith("#"):
            p = l.rstrip("\n").split("\t") + ["", ""]
            etiq[p[0]] = (p[1].strip(), p[2].strip())
    import sys
    sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "tools"))
    import voces_elevenlabs as ve
    lineas = ve.extraer()
    con_musica = set(ve.lineas_con_musica(lineas).values())  # (quién, texto)
    faltan = [d["id"] for d in orig if d["id"] not in tabla or d["id"] not in etiq]
    sobran = [k for k in tabla if k not in {d["id"] for d in orig}]
    assert not faltan and not sobran, (faltan, sobran)

    out = []
    for d in orig + EXTRA:
        if "chileno" in d:
            tags, chileno = d["tags"], d["chileno"]
            notas = d.get("notas", "sin voz: texto armado con %s (blips)")
        else:
            _, chileno, notas = tabla[d["id"]]
            tags = etiq[d["id"]][0]
            if chileno == "=":
                chileno = d["texto"]
        tts = chileno.replace("<3", "corazoncito")
        emo = [t for t in re.findall(r"\[[^\]]+\]", tags) if t not in ("[shouting]", "[whispers]", "[softly]")]
        grito = " ".join(["[shouting]"] + emo[:1] + [tts]) if ({(d["personaje"], d["texto"]), (d["personaje"], chileno)} & con_musica) else ""
        out.append({
            "id": d["id"], "personaje": d["personaje"], "voice_id": VOCES.get(d["personaje"], ""),
            "contexto": d["contexto"], "texto_original": d["texto"], "texto_chileno": chileno,
            "texto_tts": (tags + " " + tts).strip(), "texto_tts_grito": grito,
            "ambiente": etiq.get(d["id"], ("", d.get("ambiente", "")))[1], "notas": notas,
            "cambia": chileno != d["texto"],
        })
    sin_voz = {d["personaje"] for d in out if not d["voice_id"]}
    assert not sin_voz, sin_voz
    json.dump(out, open(os.path.join(AQUI, "adaptado.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    cambian = [d for d in out if d["cambia"]]
    largas = [d for d in cambian if len(d["texto_chileno"]) > len(d["texto_original"]) * 1.2 + 4]
    print(f"{len(out)} líneas, {len(cambian)} cambian, "
          f"{sum(len(d['texto_tts']) for d in cambian)} caracteres a regenerar")
    for d in largas:
        print("LARGA", d["id"], len(d["texto_original"]), "->", len(d["texto_chileno"]), d["texto_chileno"])


if __name__ == "__main__":
    main()
