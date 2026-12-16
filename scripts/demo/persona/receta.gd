extends RefCounted
## La receta de una persona: todo lo que se decide antes de armarla (cara, piel, pelo, ropa,
## contextura, accesorios). Primero se tira al azar según el estilo, como el público; después la
## ficha del personaje (fichas.gd) pisa lo que define. Con ficha, el azar usa una semilla fija:
## el personaje sale igual en todas las partidas.
##
## Claves de la receta (los módulos cuerpo.gd, pelo.gd y accesorios.gd solo leen esto):
##   cara: int o String     identidad de tools/texturas_personas.py (cabeza_NN_<expr>.png)
##   contextura: String     "normal", "flaco", "guaton", "ancho", "encorvado", "nino"
##   color_ropa, color_piel, color_pelo: Color
##   tex_ropa: String       "tela_algodon", "tela_lana", ...
##   estampado: String      textura del pecho ("estampado_3", "estampado_jauria") o "" sin estampado
##   manga_corta, capucha, cinturon, mochila, reloj: bool
##   color_mochila: Color
##   chaqueta: Color o null; tex_chaq: String; prenda: String (tipo de chaqueta, ver cuerpo.gd)
##   pantalon: Color; tex_pant: String; falda: Color o null; largo_falda: float
##   zapato: Color; tipo_zapato: String ("zapatilla", "bototo", "zapato", "lona")
##   pelo: String           tipo de peinado (ver pelo.gd); color_lana: Color (gorro de lana)
##   color_tomate: Color    (el colet del tomate)
##   gorra: Color o null    (jockey); gorra_atras, gorra_lado: bool
##   tex_falda: String      "" = según el estilo
##   andar: String; gestos: Array[String]   (para la animación, ver fichas.gd)
##   accesorios: Array[String]  ids de accesorios.gd

const Fichas := preload("res://scripts/demo/persona/fichas.gd")
const Asistente := preload("res://scripts/demo/asistente.gd")

## Propiedades de la persona (no de la receta) que una ficha puede fijar.
const DE_LA_PERSONA := ["estilo", "mujer", "altura", "especial", "color_ropa", "color_piel", "color_pelo"]


static func crear(a) -> Dictionary:
	var rng: RandomNumberGenerator = a._rng
	var f: Dictionary = Fichas.FICHAS.get(a.ficha, {})
	if a.ficha != "" and f.is_empty():
		push_warning("Ficha desconocida: " + a.ficha)
	if not f.is_empty():
		rng.seed = hash(a.ficha)
		for k in DE_LA_PERSONA:
			if f.has(k):
				a.set(k, f[k])
	var E = Asistente.Estilo
	if a.estilo == E.AL_AZAR:
		a.estilo = rng.randi() % 5 + 1
	if a.mujer == null:
		a.mujer = a.estilo in [E.VECINA, E.ABUELA] or (not a.especial and a.estilo in [E.EMO, E.NORMAL, E.PUNK, E.METALERO, E.POLERON] and rng.randf() < 0.5)
	if a.color_piel == Asistente.PIEL_POR_DEFECTO and not a.especial:
		var pieles: Array[Color] = [Color(0.86, 0.68, 0.55), Color(0.78, 0.58, 0.44), Color(0.68, 0.48, 0.35),
			Color(0.9, 0.74, 0.62), Color(0.58, 0.4, 0.3)]
		a.color_piel = pieles[rng.randi() % pieles.size()]

	var elegir := func(lista: Array) -> Variant: return lista[rng.randi() % lista.size()]
	var negro := Color(0.07, 0.07, 0.08)
	var jeans: Color = elegir.call([Color(0.22, 0.28, 0.42), Color(0.15, 0.18, 0.28), Color(0.32, 0.38, 0.5)])
	var r := {
		"cara": a.cara, "contextura": "normal",
		"color_ropa": a.color_ropa, "color_piel": a.color_piel, "color_pelo": a.color_pelo,
		"tex_ropa": "tela_algodon", "estampado": "", "manga_corta": false, "capucha": false,
		"cinturon": false, "mochila": rng.randf() < 0.2, "reloj": rng.randf() < 0.3,
		"color_mochila": elegir.call([Color(0.1, 0.1, 0.12), Color(0.2, 0.25, 0.45), Color(0.45, 0.12, 0.12)]),
		"chaqueta": null, "tex_chaq": "tela_cuero", "prenda": "abierta",
		"pantalon": jeans, "tex_pant": "tela_jeans", "falda": null, "largo_falda": 0.3,
		"zapato": negro, "tipo_zapato": "zapatilla",
		"pelo": "corto", "color_lana": elegir.call([Color(0.1, 0.1, 0.12), Color(0.5, 0.1, 0.12), Color(0.2, 0.3, 0.2)]),
		"color_tomate": elegir.call([Color(0.8, 0.1, 0.2), Color(0.1, 0.1, 0.1)]),
		"gorra": null, "gorra_atras": false, "gorra_lado": false, "tex_falda": "",
		"accesorios": [], "andar": "normal", "gestos": [],
	}
	var estampado := -1
	match a.estilo:
		E.METALERO:
			if rng.randf() < 0.75:
				r.color_ropa = negro.lightened(0.04)
			estampado = rng.randi() % 6
			r.manga_corta = rng.randf() < 0.6
			r.pelo = "largo" if rng.randf() < 0.7 else elegir.call(["corto", "gorro"])
			r.chaqueta = elegir.call([null, null, Color(0.09, 0.09, 0.1), Color(0.25, 0.32, 0.48)])
			if r.chaqueta != null and r.chaqueta.b > 0.4:
				r.tex_chaq = "tela_jeans"
			r.zapato = Color(0.1, 0.08, 0.06)
			r.tipo_zapato = "bototo"
			if r.cara < 0 and not a.mujer:
				r.cara = elegir.call([2, 2, 0, 10])
		E.PUNK:
			r.chaqueta = elegir.call([Color(0.08, 0.08, 0.09), Color(0.25, 0.32, 0.48)])
			if r.chaqueta.b > 0.4:
				r.tex_chaq = "tela_jeans"
			estampado = rng.randi() % 6
			r.pelo = "pelado" if rng.randf() < 0.5 else "corto"
			r.pantalon = elegir.call([negro, jeans, Color(0.35, 0.1, 0.1)])
			r.zapato = Color(0.1, 0.08, 0.06)
			r.tipo_zapato = "bototo"
			r.cinturon = true
		E.EMO:
			r.color_ropa = elegir.call([negro, Color(0.4, 0.08, 0.14), Color(0.12, 0.12, 0.2)])
			estampado = elegir.call([-1, 3, 5, 0])
			r.pantalon = negro
			r.pelo = "chasquilla"
			r.color_pelo = elegir.call([negro, negro, Color(0.05, 0.05, 0.12)])
			r.zapato = elegir.call([Color(0.9, 0.9, 0.88), negro])
			r.tipo_zapato = "lona"
			r.cinturon = true
			if a.mujer and rng.randf() < 0.5:
				r.falda = negro
			if r.cara < 0 and a.mujer:
				r.cara = 5
		E.POLERON:
			r.color_ropa = elegir.call([a.color_ropa, Color(0.4, 0.4, 0.42), Color(0.45, 0.1, 0.12), Color(0.15, 0.3, 0.2)])
			r.tex_ropa = "tela_lana"
			r.capucha = true
			r.pelo = elegir.call(["corto", "corto", "gorro"])
			if rng.randf() < 0.35:
				r.gorra = elegir.call([Color(0.1, 0.1, 0.12), Color(0.6, 0.1, 0.1), Color(0.15, 0.25, 0.5)])
			r.zapato = elegir.call([Color(0.9, 0.9, 0.88), Color(0.3, 0.3, 0.32)])
		E.VECINA:
			r.color_ropa = elegir.call([Color(0.85, 0.55, 0.65), Color(0.55, 0.7, 0.85)])  # bata
			r.tex_ropa = "tela_lana"
			r.color_pelo = Color(0.42, 0.38, 0.36)
			r.pelo = "moño"
			r.mochila = false
			r.falda = r.color_ropa
			r.largo_falda = 0.5
			r.pantalon = Color(0.75, 0.62, 0.55)
			r.tex_pant = "tela_algodon"
			r.zapato = Color(0.35, 0.2, 0.25)
			r.tipo_zapato = "zapato"
			r.accesorios = ["tubos"]
			if r.cara < 0:
				r.cara = Asistente.CARA_VIEJA
		E.ABUELA:
			r.color_ropa = Color(0.55, 0.5, 0.62)
			r.chaqueta = Color(0.42, 0.3, 0.26)  # chaleco de lana
			r.tex_chaq = "tela_lana"
			r.color_pelo = Color(0.78, 0.76, 0.74)
			r.pelo = "moño"
			r.mochila = false
			r.falda = Color(0.22, 0.2, 0.24)
			r.largo_falda = 0.5
			r.pantalon = Color(0.6, 0.5, 0.45)
			r.tex_pant = "tela_algodon"
			r.zapato = Color(0.12, 0.1, 0.1)
			r.tipo_zapato = "zapato"
			r.color_piel = Color(0.84, 0.68, 0.58)
			if r.cara < 0:
				r.cara = Asistente.CARA_VIEJA
		E.VENDEDOR:
			r.color_ropa = Color(0.82, 0.8, 0.74)
			r.chaqueta = elegir.call([Color(0.3, 0.25, 0.22), Color(0.2, 0.25, 0.32)])
			r.tex_chaq = "tela_lana"
			r.color_pelo = Color(0.35, 0.33, 0.32)
			r.pelo = "canoso"
			r.pantalon = Color(0.25, 0.24, 0.22)
			r.tex_pant = "tela_algodon"
			r.tipo_zapato = "zapato"
			r.mochila = false
			a.mujer = false
			if r.cara < 0:
				r.cara = Asistente.CARA_VIEJO
		E.CARABINERO:
			r.color_ropa = Color(0.24, 0.3, 0.2)
			r.chaqueta = Color(0.2, 0.26, 0.17)
			r.tex_chaq = "tela_algodon"
			r.prenda = "uniforme"
			r.pantalon = Color(0.2, 0.26, 0.17)
			r.tex_pant = "tela_algodon"
			r.gorra = Color(0.2, 0.26, 0.17)
			r.cinturon = true
			r.pelo = "pelado"
			r.tipo_zapato = "bototo"
			r.mochila = false
			r.accesorios = ["insignia_carabinero"]
			a.mujer = false
			if r.cara < 0:
				r.cara = elegir.call([11, 10])
		E.NORMAL:
			r.pelo = elegir.call(["corto", "largo", "corto", "pelado"])
			r.manga_corta = rng.randf() < 0.4
			estampado = elegir.call([-1, -1, 4, 2])
	if a.mujer and a.estilo not in [E.VECINA, E.ABUELA, E.CARABINERO]:
		if r.pelo in ["corto", "pelado", "gorro", "largo"]:
			r.pelo = elegir.call(["largo", "largo", "tomate", "bob", "chasquilla"])
		if r.falda == null and a.estilo in [E.PUNK, E.NORMAL] and rng.randf() < 0.35:
			r.falda = elegir.call([negro, Color(0.5, 0.08, 0.1), Color(0.18, 0.2, 0.3)])
		if rng.randf() < 0.3:
			r.color_pelo = elegir.call([Color(0.3, 0.16, 0.08), Color(0.55, 0.32, 0.15), Color(0.08, 0.06, 0.05)])
	if a.especial:
		r.mochila = false
		r.capucha = true
		r.pelo = "corto"
		a.mujer = false
		r.cara = Asistente.CARA_CABRO
		r.contextura = "nino"
	if r.cara < 0:
		r.cara = elegir.call(Asistente.CARAS_MUJER if a.mujer else Asistente.CARAS_HOMBRE)
	if rng.randf() < 0.12 and not a.especial and a.estilo in [E.METALERO, E.PUNK, E.EMO, E.NORMAL]:
		r.color_pelo = elegir.call([Color(0.35, 0.2, 0.1), Color(0.5, 0.05, 0.08), Color(0.12, 0.1, 0.3)])
	if estampado >= 0:
		r.estampado = "estampado_%d" % estampado
	if a.estilo == E.PUNK and r.chaqueta != null:
		r.accesorios.append("chapitas")

	# La ficha manda.
	for k in f:
		if k not in ["estilo", "mujer", "altura", "especial"]:
			r[k] = f[k]
	a.color_ropa = r.color_ropa
	a.color_piel = r.color_piel
	a.color_pelo = r.color_pelo
	a.cara = r.cara
	return r
