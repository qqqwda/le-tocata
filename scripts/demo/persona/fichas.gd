extends RefCounted
## Fichas de los personajes con nombre: cómo se ven siempre. Cada clave pisa la receta al azar
## (ver receta.gd). Lo que no está en la ficha se tira con una semilla fija (el nombre de la
## ficha), así que igual sale siempre lo mismo.
##
## Además de las claves de la receta, una ficha puede tener:
##   estilo, mujer, altura, especial   (propiedades de la persona)
##   andar: String    cómo camina: "normal", "lento", "nervioso", "flaite", "rigido", "curao",
##                    "nino", "cansado"
##   gestos: Array    gestos propios que hace quieta, además de los comunes (ver asistente.gd)
##
## Vocabulario que implementan los módulos:
##   cara (texturas_personas.py): un int (identidades genéricas 0..15) o el nombre de una cara
##     propia: cabeza_<nombre>_<expr>.png
##   contextura (cuerpo.gd): normal, flaco, guaton, ancho, encorvado, nino
##   prenda (cuerpo.gd, con chaqueta != null): abierta, cuero, mezclilla, mezclilla_sin_mangas,
##     franela, cardigan, chaleco_sin_mangas, parka, veston, uniforme, traje_paramedico,
##     delantal, cotona, bata, chaleco_reflectante
##   tex_pant: tela_jeans, tela_jeans_rotos, tela_algodon, tela_buzo
##   tex_falda: "" (según estilo), tela_algodon, tela_lana, tela_escocesa
##   tipo_zapato: zapatilla, zapatilla_skate, lona, bototo, zapato, pantufla
##   pelo (pelo.gd): corto, largo, melena, chasquilla, chasquilla_lado, tomate, bob, moño,
##     permanente, gorro, pelado, rapado, canoso, calvo_lados, peinado_atras, mohicano,
##     trenzas, pokemon
##   gorra: Color o null; gorra_atras / gorra_lado: bool
##   estampado (texturas): estampado_0..5, estampado_jauria, estampado_cables, estampado_oveja,
##     estampado_rayas, estampado_calavera
##   accesorios (accesorios.gd): lentes, chal, camara, parche, cadena, pucho, baquetas,
##     munequeras, bufanda, audifonos, aros, piercing, lapiz_oreja, biblia, corbata, maletin,
##     bolsa_malla, panoleta, medias_rayadas, tubos, chapitas, insignia_carabinero, bigote_grande

const Asistente := preload("res://scripts/demo/asistente.gd")
const E := Asistente.Estilo

const NEGRO := Color(0.07, 0.07, 0.08)

const FICHAS := {
	# ------------------------------------------------------------ principales
	# Nico, 22: cansado, carga la culpa. Solo se ve en la foto de la Cata.
	"nico": {"estilo": E.POLERON, "mujer": false, "cara": "nico", "contextura": "normal",
		"color_ropa": Color(0.2, 0.21, 0.24), "tex_ropa": "tela_lana", "capucha": true, "estampado": "",
		"pantalon": Color(0.2, 0.25, 0.38), "tex_pant": "tela_jeans", "zapato": Color(0.35, 0.33, 0.32),
		"tipo_zapato": "zapatilla", "pelo": "corto", "color_pelo": Color(0.12, 0.08, 0.06), "gorra": null,
		"color_piel": Color(0.8, 0.62, 0.5), "mochila": false, "reloj": true, "accesorios": [],
		"andar": "cansado"},
	# El Pato, 19 en 2001: guitarrista grunge. La piel la pone el juego (gris: es un recuerdo).
	"pato": {"estilo": E.METALERO, "mujer": false, "cara": "pato", "contextura": "flaco",
		"color_ropa": Color(0.1, 0.1, 0.11), "estampado": "estampado_jauria", "manga_corta": true,
		"chaqueta": Color(0.45, 0.14, 0.12), "prenda": "franela", "tex_chaq": "tela_lana",
		"pantalon": Color(0.25, 0.3, 0.42), "tex_pant": "tela_jeans_rotos", "zapato": NEGRO, "tipo_zapato": "lona",
		"pelo": "melena", "color_pelo": Color(0.08, 0.06, 0.05), "gorra": null, "mochila": false,
		"reloj": false, "accesorios": ["munequeras"], "andar": "normal"},
	# La abuela (señora Elena), 75: cálida, lúcida, firme.
	"abuela": {"estilo": E.ABUELA, "mujer": true, "cara": "abuela", "contextura": "normal",
		"color_ropa": Color(0.62, 0.55, 0.68), "chaqueta": Color(0.45, 0.22, 0.2), "prenda": "cardigan",
		"tex_chaq": "tela_lana", "falda": Color(0.25, 0.24, 0.28), "largo_falda": 0.5,
		"pantalon": Color(0.62, 0.52, 0.47), "tex_pant": "tela_algodon", "zapato": Color(0.12, 0.1, 0.1),
		"tipo_zapato": "zapato", "pelo": "moño", "color_pelo": Color(0.82, 0.8, 0.78),
		"color_piel": Color(0.84, 0.68, 0.58), "accesorios": ["lentes", "chal"], "andar": "lento",
		"gestos": ["tomar_te"]},
	# La Vale, 22: ex del Pato, serena. Emo con chasquilla como la Cata, pero sobria y mayor.
	"vale": {"estilo": E.EMO, "mujer": true, "cara": "vale", "contextura": "flaco",
		"color_ropa": Color(0.22, 0.22, 0.25), "estampado": "", "manga_corta": false,
		"chaqueta": Color(0.1, 0.1, 0.12), "prenda": "mezclilla", "tex_chaq": "tela_jeans",
		"pantalon": NEGRO, "tex_pant": "tela_jeans", "falda": null, "zapato": NEGRO, "tipo_zapato": "bototo",
		"pelo": "chasquilla_lado", "color_pelo": Color(0.05, 0.04, 0.05), "color_piel": Color(0.86, 0.7, 0.6),
		"accesorios": ["bufanda", "aros"], "cinturon": false, "mochila": false, "andar": "normal"},

	# ------------------------------------------------------------ la Jauría
	# El Feña, 23: vocalista, ansioso y entusiasta.
	"fena": {"estilo": E.POLERON, "mujer": false, "cara": "fena", "contextura": "flaco",
		"color_ropa": Color(0.1, 0.1, 0.11), "tex_ropa": "tela_algodon", "capucha": false, "manga_corta": true,
		"estampado": "estampado_jauria", "pantalon": Color(0.3, 0.36, 0.5), "tex_pant": "tela_jeans",
		"zapato": Color(0.92, 0.92, 0.9), "tipo_zapato": "zapatilla_skate", "pelo": "corto",
		"color_pelo": Color(0.2, 0.12, 0.07), "gorra": Color(0.6, 0.1, 0.1), "gorra_atras": true,
		"color_piel": Color(0.78, 0.58, 0.44), "accesorios": ["munequeras"], "mochila": false,
		"andar": "nervioso", "gestos": ["rascarse_nuca"]},
	# El Mono, 24: guitarrista parco y flaco ("el bombo pesa más que el Mono").
	"mono": {"estilo": E.METALERO, "mujer": false, "cara": "mono", "contextura": "flaco", "altura": 1.06,
		"color_ropa": NEGRO, "estampado": "estampado_calavera", "manga_corta": true,
		"chaqueta": Color(0.25, 0.32, 0.48), "prenda": "mezclilla_sin_mangas", "tex_chaq": "tela_jeans",
		"pantalon": NEGRO, "tex_pant": "tela_jeans_rotos", "zapato": Color(0.1, 0.08, 0.06), "tipo_zapato": "bototo",
		"pelo": "melena", "color_pelo": Color(0.22, 0.14, 0.08), "color_piel": Color(0.68, 0.48, 0.35),
		"accesorios": ["pucho", "cadena"], "mochila": false, "andar": "normal", "gestos": ["fumar"]},
	# La Coca, 20: bajista nueva, rara. Dibujó la oveja de los flyers.
	"coca": {"estilo": E.EMO, "mujer": true, "cara": "coca", "contextura": "normal",
		"color_ropa": Color(0.75, 0.72, 0.6), "estampado": "estampado_oveja", "manga_corta": true,
		"chaqueta": null, "falda": Color(0.15, 0.3, 0.25), "pantalon": NEGRO, "tex_pant": "tela_algodon",
		"zapato": Color(0.55, 0.15, 0.15), "tipo_zapato": "lona", "pelo": "bob",
		"color_pelo": Color(0.15, 0.4, 0.38), "color_piel": Color(0.9, 0.74, 0.62),
		"accesorios": ["audifonos", "medias_rayadas"], "cinturon": false, "mochila": true,
		"color_mochila": Color(0.85, 0.75, 0.3), "andar": "normal"},

	# ------------------------------------------------------------ los Cables Pelaos
	# La Jota, 20: baterista, grita al micrófono.
	"jota": {"estilo": E.PUNK, "mujer": true, "cara": "jota", "contextura": "normal",
		"color_ropa": NEGRO, "estampado": "estampado_cables", "manga_corta": true,
		"chaqueta": Color(0.25, 0.32, 0.48), "prenda": "mezclilla_sin_mangas", "tex_chaq": "tela_jeans",
		"pantalon": NEGRO, "tex_pant": "tela_jeans_rotos", "falda": null, "zapato": Color(0.1, 0.08, 0.06),
		"tipo_zapato": "bototo", "pelo": "rapado", "color_pelo": Color(0.75, 0.1, 0.35),
		"color_piel": Color(0.78, 0.58, 0.44), "accesorios": ["baquetas", "munequeras", "piercing", "chapitas"],
		"cinturon": true, "mochila": false, "andar": "normal"},
	# El Toño: guitarrista, el del "¡súbele!".
	"tono": {"estilo": E.PUNK, "mujer": false, "cara": 0, "contextura": "ancho",
		"color_ropa": Color(0.55, 0.1, 0.1), "estampado": "estampado_cables", "manga_corta": true,
		"chaqueta": null, "pantalon": NEGRO, "tex_pant": "tela_jeans_rotos", "zapato": Color(0.1, 0.08, 0.06),
		"tipo_zapato": "bototo", "pelo": "mohicano", "color_pelo": Color(0.2, 0.6, 0.2),
		"color_piel": Color(0.68, 0.48, 0.35), "accesorios": ["cadena", "munequeras"], "cinturon": true, "mochila": false},
	# El Seba: bajista, emo flaco. (¿A él iba el nick de la Fran?)
	"seba": {"estilo": E.EMO, "mujer": false, "cara": 1, "contextura": "flaco",
		"color_ropa": Color(0.4, 0.08, 0.14), "estampado": "estampado_rayas", "manga_corta": false,
		"chaqueta": null, "pantalon": NEGRO, "tex_pant": "tela_jeans", "zapato": Color(0.9, 0.9, 0.88),
		"tipo_zapato": "lona", "pelo": "chasquilla_lado", "color_pelo": NEGRO,
		"color_piel": Color(0.86, 0.68, 0.55), "accesorios": ["munequeras"], "cinturon": true, "mochila": false},

	# ------------------------------------------------------------ Canaleta Rota (Noche 2)
	# La Ro, 22: voz y guitarra. Habla bajito y canta enorme. Chaleco de lana, bufanda.
	"ro": {"estilo": E.EMO, "mujer": true, "cara": 6, "contextura": "flaco",
		"color_ropa": Color(0.55, 0.62, 0.5), "estampado": "", "manga_corta": false,
		"chaqueta": Color(0.62, 0.45, 0.3), "prenda": "cardigan", "tex_chaq": "tela_lana",
		"falda": null, "pantalon": Color(0.2, 0.22, 0.3), "tex_pant": "tela_jeans", "zapato": Color(0.5, 0.12, 0.12),
		"tipo_zapato": "lona", "pelo": "largo", "color_pelo": Color(0.3, 0.16, 0.08),
		"color_piel": Color(0.86, 0.7, 0.58), "accesorios": ["bufanda"], "mochila": false, "andar": "normal"},
	# El Joaco, 23: guitarra solista. Parka mojada, no suelta el estuche.
	"joaco": {"estilo": E.POLERON, "mujer": false, "cara": 2, "contextura": "flaco", "altura": 1.04,
		"color_ropa": Color(0.18, 0.2, 0.24), "tex_ropa": "tela_lana", "capucha": false, "estampado": "estampado_1",
		"chaqueta": Color(0.15, 0.3, 0.32), "prenda": "parka", "tex_chaq": "tela_algodon",
		"pantalon": Color(0.12, 0.12, 0.14), "tex_pant": "tela_jeans", "zapato": Color(0.35, 0.3, 0.25),
		"tipo_zapato": "bototo", "pelo": "melena", "color_pelo": Color(0.12, 0.08, 0.05), "gorra": null,
		"color_piel": Color(0.78, 0.6, 0.47), "accesorios": [], "mochila": false, "andar": "normal"},
	# La Coni, 21: bajo. Estudia ingeniería; pregunta dónde está el automático antes de enchufar.
	"coni": {"estilo": E.NORMAL, "mujer": true, "cara": 14, "contextura": "normal",
		"color_ropa": Color(0.7, 0.25, 0.2), "tex_ropa": "tela_lana", "estampado": "", "manga_corta": false,
		"chaqueta": Color(0.18, 0.2, 0.3), "prenda": "mezclilla", "tex_chaq": "tela_jeans", "falda": null,
		"pantalon": Color(0.15, 0.15, 0.17), "tex_pant": "tela_algodon", "zapato": Color(0.9, 0.9, 0.88),
		"tipo_zapato": "zapatilla", "pelo": "tomate", "color_pelo": Color(0.1, 0.07, 0.05), "color_tomate": Color(0.2, 0.4, 0.6),
		"color_piel": Color(0.8, 0.62, 0.5), "accesorios": [], "mochila": true,
		"color_mochila": Color(0.25, 0.3, 0.2), "andar": "normal"},
	# El Pelusa, 24: batería. Siempre empapado y contento; las baquetas en una bolsa de pan.
	"pelusa": {"estilo": E.PUNK, "mujer": false, "cara": 0, "contextura": "ancho",
		"color_ropa": Color(0.85, 0.6, 0.15), "estampado": "estampado_2", "manga_corta": true, "chaqueta": null,
		"pantalon": Color(0.3, 0.32, 0.25), "tex_pant": "tela_buzo", "zapato": Color(0.1, 0.08, 0.06),
		"tipo_zapato": "bototo", "pelo": "gorro", "color_lana": Color(0.55, 0.12, 0.15), "color_pelo": Color(0.15, 0.1, 0.06),
		"color_piel": Color(0.72, 0.52, 0.4), "accesorios": [], "mochila": false, "andar": "normal"},

	# ------------------------------------------------------------ la tocata
	# El Kevin, 19: el colado. Polerón blanco y jockey.
	"kevin": {"estilo": E.POLERON, "mujer": false, "cara": "kevin", "contextura": "flaco", "altura": 0.98,
		"color_ropa": Color(0.88, 0.88, 0.86), "tex_ropa": "tela_lana", "capucha": true, "estampado": "",
		"pantalon": Color(0.15, 0.17, 0.3), "tex_pant": "tela_buzo", "zapato": Color(0.92, 0.92, 0.9),
		"tipo_zapato": "zapatilla", "pelo": "rapado", "color_pelo": Color(0.1, 0.07, 0.05),
		"gorra": Color(0.15, 0.25, 0.55), "gorra_lado": true, "color_piel": Color(0.72, 0.52, 0.4),
		"accesorios": ["cadena"], "mochila": false, "andar": "flaite"},
	# La Rata, 25: flaite, amigo del Pato.
	"rata": {"estilo": E.POLERON, "mujer": false, "cara": "rata", "contextura": "flaco",
		"color_ropa": Color(0.18, 0.24, 0.2), "tex_ropa": "tela_lana", "capucha": true, "estampado": "",
		"pantalon": Color(0.3, 0.3, 0.32), "tex_pant": "tela_buzo", "zapato": Color(0.3, 0.3, 0.32),
		"tipo_zapato": "zapatilla", "pelo": "rapado", "color_pelo": Color(0.08, 0.06, 0.05),
		"gorra": NEGRO, "color_piel": Color(0.68, 0.48, 0.35), "accesorios": ["cadena", "aros"],
		"mochila": false, "andar": "flaite", "gestos": ["mirar_lados"]},
	# La Cata, 17: la del fotolog. Emo con chasquilla como la Vale, pero flogger y colorida.
	"cata": {"estilo": E.EMO, "mujer": true, "cara": "cata", "contextura": "flaco",
		"color_ropa": Color(0.85, 0.3, 0.55), "estampado": "estampado_calavera", "manga_corta": true,
		"chaqueta": null, "falda": NEGRO, "pantalon": NEGRO, "tex_pant": "tela_algodon",
		"zapato": Color(0.9, 0.9, 0.88), "tipo_zapato": "lona", "pelo": "chasquilla_lado",
		"color_pelo": Color(0.06, 0.04, 0.06), "color_piel": Color(0.9, 0.74, 0.62),
		"accesorios": ["camara", "munequeras", "piercing", "medias_rayadas"], "cinturon": true,
		"mochila": false, "andar": "nervioso", "gestos": ["sacar_foto"]},
	# La Fran, 17: punk, celosa.
	"fran": {"estilo": E.PUNK, "mujer": true, "cara": "fran", "contextura": "normal",
		"color_ropa": NEGRO, "estampado": "estampado_3", "chaqueta": Color(0.08, 0.08, 0.09), "prenda": "cuero",
		"tex_chaq": "tela_cuero", "falda": Color(0.6, 0.1, 0.12), "tex_falda": "tela_escocesa", "pantalon": NEGRO, "tex_pant": "tela_jeans",
		"zapato": Color(0.1, 0.08, 0.06), "tipo_zapato": "bototo", "pelo": "tomate",
		"color_pelo": Color(0.45, 0.08, 0.06), "color_tomate": NEGRO, "color_piel": Color(0.78, 0.58, 0.44),
		"accesorios": ["chapitas", "aros"], "cinturon": true, "mochila": false},
	# El Bastián, 17: emo llorón, pololo de la Fran. Anda con la mochila del liceo (en toma).
	"bastian": {"estilo": E.EMO, "mujer": false, "cara": "bastian", "contextura": "flaco",
		"color_ropa": NEGRO, "estampado": "estampado_5", "manga_corta": false, "chaqueta": null,
		"pantalon": NEGRO, "tex_pant": "tela_jeans", "zapato": NEGRO, "tipo_zapato": "lona",
		"pelo": "chasquilla_lado", "color_pelo": Color(0.15, 0.1, 0.07), "color_piel": Color(0.86, 0.68, 0.55),
		"accesorios": ["munequeras"], "cinturon": true, "mochila": true, "color_mochila": Color(0.12, 0.12, 0.14)},
	# El Cristóbal, 19 (Noche 2): el nuevo de la Fran si en la Noche 1 Nico le dio la razón. Estudia
	# contabilidad, trae paraguas de repuesto. Lo más opuesto a una tocata.
	"cristobal": {"estilo": E.NORMAL, "mujer": false, "cara": 3, "contextura": "normal",
		"color_ropa": Color(0.85, 0.85, 0.9), "tex_ropa": "tela_algodon", "estampado": "", "manga_corta": false,
		"chaqueta": Color(0.25, 0.3, 0.45), "prenda": "parka", "tex_chaq": "tela_algodon",
		"pantalon": Color(0.4, 0.36, 0.3), "tex_pant": "tela_algodon", "zapato": Color(0.2, 0.14, 0.1),
		"tipo_zapato": "zapato", "pelo": "peinado_atras", "color_pelo": Color(0.15, 0.1, 0.06), "gorra": null,
		"color_piel": Color(0.82, 0.64, 0.52), "accesorios": [], "mochila": false, "andar": "rigido"},
	# El cabro del polerón noventero: un niño. Nadie se acuerda de su cara.
	"cabro_fantasma": {"estilo": E.POLERON, "mujer": false, "especial": true, "altura": 0.88,
		"cara": "cabro_borroso", "contextura": "nino", "tex_ropa": "tela_lana", "capucha": true,
		"estampado": "", "pantalon": Color(0.2, 0.25, 0.38), "tex_pant": "tela_jeans",
		"zapato": Color(0.85, 0.85, 0.82), "tipo_zapato": "zapatilla", "pelo": "corto",
		"color_pelo": Color(0.1, 0.08, 0.06), "gorra": null, "mochila": false, "accesorios": [], "andar": "nino"},
	# La sombra: la silueta del Pato (melena y franela), toda en negro.
	"sombra": {"estilo": E.METALERO, "mujer": false, "cara": 0, "contextura": "flaco",
		"chaqueta": Color(0.04, 0.04, 0.05), "prenda": "franela", "tex_chaq": "tela_lana", "estampado": "",
		"pantalon": Color(0.04, 0.04, 0.05), "zapato": Color(0.03, 0.03, 0.03), "pelo": "melena",
		"gorra": null, "mochila": false, "reloj": false, "accesorios": []},
	"carabinero": {"estilo": E.CARABINERO, "mujer": false, "cara": 10, "contextura": "ancho",
		"color_piel": Color(0.72, 0.52, 0.4), "accesorios": ["insignia_carabinero"], "andar": "rigido"},
	"paramedico": {"estilo": E.NORMAL, "mujer": false, "cara": 3, "contextura": "normal",
		"color_ropa": Color(0.9, 0.45, 0.12), "chaqueta": Color(0.9, 0.45, 0.12), "prenda": "traje_paramedico",
		"tex_chaq": "tela_algodon", "pantalon": Color(0.9, 0.45, 0.12), "tex_pant": "tela_algodon",
		"zapato": NEGRO, "tipo_zapato": "bototo", "pelo": "corto", "estampado": "", "mochila": false,
		"accesorios": ["maletin"]},
	"paramedica": {"estilo": E.NORMAL, "mujer": true, "cara": 12, "contextura": "normal",
		"color_ropa": Color(0.9, 0.45, 0.12), "chaqueta": Color(0.9, 0.45, 0.12), "prenda": "traje_paramedico",
		"tex_chaq": "tela_algodon", "pantalon": Color(0.9, 0.45, 0.12), "tex_pant": "tela_algodon",
		"zapato": NEGRO, "tipo_zapato": "bototo", "pelo": "tomate", "falda": null, "estampado": "", "mochila": false,
		"accesorios": []},

	# ------------------------------------------------------------ el barrio
	# La señora Carmen, 72: la vecina gruñona. Bata, tubos y pantuflas.
	"carmen": {"estilo": E.VECINA, "mujer": true, "cara": "carmen", "contextura": "guaton",
		"color_ropa": Color(0.85, 0.55, 0.65), "prenda": "bata", "chaqueta": Color(0.85, 0.55, 0.65),
		"tex_chaq": "tela_lana", "falda": Color(0.85, 0.55, 0.65), "largo_falda": 0.5,
		"zapato": Color(0.55, 0.3, 0.4), "tipo_zapato": "pantufla", "pelo": "permanente",
		"color_pelo": Color(0.45, 0.32, 0.28), "color_piel": Color(0.86, 0.68, 0.58),
		"accesorios": ["tubos"], "andar": "lento", "gestos": ["brazos_jarra"]},
	# Don Tito, 60: almacenero copuchento. Cotona café, lápiz en la oreja.
	"don_tito": {"estilo": E.VENDEDOR, "mujer": false, "cara": "don_tito", "contextura": "guaton",
		"color_ropa": Color(0.85, 0.83, 0.78), "chaqueta": Color(0.55, 0.42, 0.28), "prenda": "cotona",
		"tex_chaq": "tela_algodon", "pantalon": Color(0.28, 0.26, 0.24), "pelo": "calvo_lados",
		"color_pelo": Color(0.3, 0.28, 0.27), "color_piel": Color(0.82, 0.62, 0.5),
		"accesorios": ["lapiz_oreja"], "gestos": ["secarse_manos"]},
	# Don Lucho, 65: botillero. Chaleco sin mangas, bigote canoso grande.
	"don_lucho": {"estilo": E.VENDEDOR, "mujer": false, "cara": "don_lucho", "contextura": "ancho",
		"color_ropa": Color(0.6, 0.62, 0.7), "chaqueta": Color(0.3, 0.3, 0.33), "prenda": "chaleco_sin_mangas",
		"tex_chaq": "tela_lana", "pantalon": Color(0.22, 0.22, 0.25), "pelo": "peinado_atras",
		"color_pelo": Color(0.75, 0.74, 0.72), "color_piel": Color(0.72, 0.54, 0.42),
		"accesorios": ["bigote_grande"]},
	# Don Enrique, 70: el curao del pasaje. Vestón viejo, nariz roja.
	"don_enrique": {"estilo": E.NORMAL, "mujer": false, "cara": "don_enrique", "contextura": "encorvado",
		"color_ropa": Color(0.7, 0.68, 0.6), "chaqueta": Color(0.32, 0.28, 0.22), "prenda": "veston",
		"tex_chaq": "tela_lana", "pantalon": Color(0.3, 0.28, 0.26), "tex_pant": "tela_algodon",
		"zapato": Color(0.2, 0.14, 0.1), "tipo_zapato": "zapato", "pelo": "gorro",
		"color_lana": Color(0.35, 0.3, 0.25), "color_pelo": Color(0.7, 0.7, 0.68), "estampado": "",
		"color_piel": Color(0.8, 0.58, 0.48), "manga_corta": false, "mochila": false, "andar": "curao"},
	# El sopaipillero: 20 años en la esquina. Parka azul y delantal blanco.
	"sopaipillero": {"estilo": E.VENDEDOR, "mujer": false, "cara": "sopaipillero", "contextura": "flaco",
		"color_ropa": Color(0.2, 0.3, 0.5), "chaqueta": Color(0.92, 0.92, 0.9), "prenda": "delantal",
		"tex_chaq": "tela_algodon", "pantalon": Color(0.25, 0.24, 0.22), "pelo": "gorro",
		"color_lana": Color(0.15, 0.2, 0.4), "color_piel": Color(0.68, 0.48, 0.35), "accesorios": []},
	# El cuidador de autos: chaleco reflectante y jockey.
	"cuidador": {"estilo": E.NORMAL, "mujer": false, "cara": 10, "contextura": "normal",
		"color_ropa": Color(0.35, 0.32, 0.3), "chaqueta": Color(0.95, 0.65, 0.1), "prenda": "chaleco_reflectante",
		"tex_chaq": "tela_algodon", "pantalon": Color(0.2, 0.25, 0.38), "tex_pant": "tela_jeans",
		"pelo": "corto", "color_pelo": Color(0.3, 0.28, 0.27), "gorra": Color(0.15, 0.25, 0.5),
		"color_piel": Color(0.68, 0.48, 0.35), "estampado": "", "manga_corta": false, "mochila": false,
		"gestos": ["hacer_senas"]},
	# La señora del paradero: un fantasma con la cara de la abuela, pero de otra época.
	"senora_paradero": {"estilo": E.ABUELA, "mujer": true, "cara": "abuela", "contextura": "encorvado",
		"color_ropa": Color(0.4, 0.38, 0.36), "chaqueta": Color(0.3, 0.24, 0.2), "prenda": "parka",
		"tex_chaq": "tela_lana", "falda": Color(0.2, 0.2, 0.22), "largo_falda": 0.5, "pelo": "moño",
		"color_pelo": Color(0.6, 0.58, 0.56), "color_piel": Color(0.76, 0.7, 0.68),
		"accesorios": ["panoleta", "bolsa_malla"]},
	# El hermano: predicador evangélico. Camisa blanca, corbata y biblia.
	"hermano": {"estilo": E.VENDEDOR, "mujer": false, "cara": 11, "contextura": "flaco",
		"color_ropa": Color(0.92, 0.92, 0.9), "chaqueta": null, "pantalon": Color(0.15, 0.15, 0.18),
		"pelo": "peinado_atras", "color_pelo": Color(0.06, 0.05, 0.05), "color_piel": Color(0.78, 0.58, 0.44),
		"accesorios": ["corbata", "biblia"], "gestos": ["predicar"]},
	"cabro_esquina": {"estilo": E.POLERON, "mujer": false, "cara": 1, "contextura": "flaco", "altura": 0.95,
		"color_ropa": Color(0.55, 0.1, 0.12), "capucha": true, "pantalon": Color(0.2, 0.2, 0.22),
		"tex_pant": "tela_buzo", "zapato": Color(0.92, 0.92, 0.9), "pelo": "corto", "gorra": null, "mochila": false},
	"cabra_esquina": {"estilo": E.POLERON, "mujer": true, "cara": 12, "contextura": "normal", "altura": 0.94,
		"color_ropa": Color(0.2, 0.3, 0.55), "capucha": true, "pantalon": Color(0.15, 0.15, 0.18),
		"tex_pant": "tela_buzo", "zapato": Color(0.92, 0.92, 0.9), "pelo": "tomate", "color_pelo": Color(0.2, 0.12, 0.07),
		"color_tomate": Color(0.8, 0.1, 0.2), "gorra": null, "accesorios": ["aros"], "mochila": false},
	# La niña de la pelota: unos 9 años.
	"nina": {"estilo": E.NORMAL, "mujer": true, "cara": "nina", "contextura": "nino", "altura": 0.7,
		"color_ropa": Color(0.9, 0.5, 0.65), "tex_ropa": "tela_lana", "estampado": "", "manga_corta": false,
		"pantalon": Color(0.3, 0.3, 0.5), "tex_pant": "tela_buzo", "falda": null, "zapato": Color(0.92, 0.92, 0.9),
		"pelo": "trenzas", "color_pelo": Color(0.15, 0.09, 0.05), "color_piel": Color(0.82, 0.64, 0.5),
		"mochila": false, "accesorios": [], "andar": "nino"},
	# Los pokemones de la plaza (2006): chasquillas con color, jockey de lado, aros.
	"pokemona": {"estilo": E.EMO, "mujer": true, "cara": 15, "contextura": "flaco",
		"color_ropa": Color(0.95, 0.4, 0.7), "estampado": "", "falda": null, "pantalon": Color(0.15, 0.15, 0.2),
		"tex_pant": "tela_jeans", "zapato": Color(0.95, 0.95, 0.95), "tipo_zapato": "zapatilla",
		"pelo": "pokemon", "color_pelo": Color(0.08, 0.06, 0.05), "accesorios": ["aros", "piercing"]},
	"pokemon": {"estilo": E.EMO, "mujer": false, "cara": 1, "contextura": "flaco",
		"color_ropa": Color(0.2, 0.55, 0.75), "estampado": "", "pantalon": Color(0.12, 0.12, 0.15),
		"zapato": Color(0.95, 0.95, 0.95), "tipo_zapato": "zapatilla", "pelo": "pokemon",
		"color_pelo": Color(0.35, 0.2, 0.1), "gorra": Color(0.95, 0.95, 0.95), "gorra_lado": true,
		"accesorios": ["aros"]},
	"pokemona_punk": {"estilo": E.PUNK, "mujer": true, "cara": 13, "contextura": "normal",
		"color_ropa": NEGRO, "estampado": "estampado_calavera", "chaqueta": null, "falda": Color(0.5, 0.08, 0.1), "tex_falda": "tela_escocesa",
		"pantalon": NEGRO, "tex_pant": "tela_algodon", "pelo": "pokemon", "color_pelo": Color(0.5, 0.15, 0.55),
		"accesorios": ["munequeras", "medias_rayadas", "piercing"]},
}
