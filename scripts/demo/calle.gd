extends Node3D
## La gente del pasaje con la que se puede conversar: lo que uno se pilla en cualquier calle de
## Santiago. Cada uno tiene frases de tarde y de noche; de noche, algunas se ponen raras.
## La crea juego.gd (calle.juego = self) y no bloquea nada: son conversaciones opcionales.
## Nadie se para en la ruta del público (vereda libre x 1,5–19,5 en z -12..-10, llegada en x=16).

const Asistente := preload("res://scripts/demo/asistente.gd")

var juego: Node

## clave: [estilo, nombre, posición, rot_y, mujer, aparece de tarde, aparece de noche, texto]
const GENTE := {
	"sopaipillero": [Asistente.Estilo.VENDEDOR, "Sopaipillero", Vector3(-15.5, 0.04, -17.7), -0.35, false, true, false, "Hablar con el sopaipillero"],
	"cuidador": [Asistente.Estilo.NORMAL, "Cuidador", Vector3(12.5, 0.04, -17.9), 0.25, false, true, true, "Hablar con el cuidador de autos"],
	"senora_paradero": [Asistente.Estilo.ABUELA, "Señora", Vector3(-9.85, 0.04, -18.2), 0.0, true, true, true, "Hablar con la señora del paradero"],
	"cabro_1": [Asistente.Estilo.POLERON, "Cabro", Vector3(26.0, 0.04, -18.0), 0.75, false, true, true, "Hablar con los cabros de la esquina"],
	"cabro_2": [Asistente.Estilo.POLERON, "Cabra", Vector3(26.9, 0.04, -17.6), -1.2, true, true, true, ""],
	"curao": [Asistente.Estilo.NORMAL, "Don Enrique", Vector3(-20.5, -0.22, -18.75), 0.15, false, true, true, "Hablar con el curao de la esquina"],
	"nina_pelota": [Asistente.Estilo.NORMAL, "Niña", Vector3(-6.0, 0.02, -14.6), PI * 0.5, true, true, false, "Hablar con la niña de la pelota"],
	"pokemon_1": [Asistente.Estilo.EMO, "Pokemona", Vector3(-89.5, 0.07, -0.5), 0.0, true, true, true, "Hablar con los de la plaza"],
	"pokemon_2": [Asistente.Estilo.EMO, "Pokemón", Vector3(-88.6, 0.07, 0.4), -1.8, false, true, true, ""],
	"pokemon_3": [Asistente.Estilo.PUNK, "Pokemona", Vector3(-90.4, 0.07, 0.6), 2.0, true, true, true, ""],
	"evangelico": [Asistente.Estilo.VENDEDOR, "Hermano", Vector3(-34.0, 0.04, -17.8), 0.0, false, false, true, "Hablar con el predicador"],
}

const _POKE_TARDE := [
	[["Pokemona", "¿Tení fotolog? Agrégame. Yo te firmo de vuelta, palabra."], ["Nico", "No tengo."], ["Pokemona", "...¿Y cómo existís?"]],
	[["Pokemón", "Estamos ensayando el perreo pa la fiesta del sábado. No mirís, weón."]],
	[["Pokemona", "Ayer fuimos al Portal. Nos echaron los guardias culiaos. Igual fue bacán."]],
]
const _POKE_NOCHE := [
	[["Pokemona", "Se escucha tu tocata hasta acá. Igual es como fome sin reggaetón, po."], ["Pokemón", "La de la batería está rica, eso sí."]],
	[["Pokemona", "Oye... hace rato pasó un cabro chico pa tu casa. Solo. Con un polerón como de los noventa."], ["Pokemón", "Le hablamos y ni se dio vuelta. Medio flaite el cabro."]],
	[["Pokemón", "La animita de la esquina tiene las velas prendidas. Y nunca nadie las prende."]],
]

## Conversaciones: cada visita usa la siguiente; la última se repite.
const TARDE := {
	"pokemon_1": _POKE_TARDE,
	"sopaipillero": [
		[["Sopaipillero", "¡Sopaipillas, sopaipillas calentitas! ¿Con pebre o con mostaza, joven?"], ["Nico", "Ahora no, gracias. Ando a full con la tocata."], ["Sopaipillero", "¿La tocata? Paso a venderles a la salida entonces. A las doce todos andan con hambre, po."]],
		[["Sopaipillero", "Llevo veinte años en esta esquina. Conocí a su abuelo, oiga. Me compraba de a seis."]],
		[["Sopaipillero", "Los cabros del liceo de la esquina estuvieron en toma un mes. Me compraban sopaipillas por la reja. Buen negocio, la revolución."]],
		[["Sopaipillero", "Si llueve me voy. El aceite y el agua no se llevan."]],
	],
	"cuidador": [
		[["Cuidador", "¡Ahí, ahí, ahí! ¡Dele, dele no más! ...Ah, si no anda en auto. Perdón, joven, es la costumbre."], ["Cuidador", "¿Esos cabros con la batería son suyos? Se bajaron de la micro con todo. Bien choros."]],
		[["Cuidador", "Aquí no se pierde ni un espejo mientras yo esté. Bueno, a veces sí. Pero menos."]],
	],
	"senora_paradero": [
		[["Señora", "¿Usted sabe si pasa la micro amarilla? Llevo media hora, mijo."], ["Señora", "Dicen que el otro año las cambian todas. Por unas verdes, con tarjeta. Yo no me voy a aprender esa lesera."], ["Nico", "Pasa cada veinte minutos, más o menos."], ["Señora", "Más o menos. Así es todo en este país, mijo."]],
		[["Señora", "Voy donde mi hija, a Maipú. Me llevo la bolsa con los porotos que le gustan al nieto."]],
	],
	"cabro_1": [
		[["Cabro", "¿Qué onda, weón? ¿Hay tocata hoy?"], ["Nico", "A las diez. Una luca."], ["Cabra", "¿Una luca? ¿Y si llevamos chela, po?"], ["Nico", "Una luca igual."], ["Cabro", "Ya, ya. Ahí nos vemos, weón."]],
		[["Cabra", "Mi hermano chico dice que la otra vez vio la tocata desde el techo. Le sacaron la cresta."]],
		[["Cabra", "¿Y qué bandas tocan? ¿No viene Tronic? ...Ya, era talla. Bueno, no tanto."], ["Cabro", "Esta weona tiene el disco de Gufi rayado de tanto ponerlo."]],
		[["Cabro", "¿Tení un pucho? ...Ya, filo."]],
	],
	"curao": [
		[["Don Enrique", "Nicolasito... ¿te acordai de mí? Yo te enseñé a andar en bicicleta. En esta misma vereda."], ["Nico", "Wena, don Enrique."], ["Don Enrique", "Tu abuela es una santa. Una santa, te digo."]],
		[["Don Enrique", "Pucha... esta casa la levantaron a pulso. Ladrillo por ladrillo. Ahora van a poner edificios. Edificios, Nicolasito."]],
		[["Don Enrique", "...zzz..."]],
	],
	"nina_pelota": [
		[["Niña", "¿Me pasai la pelota? Se me fue pa debajo del auto."], ["Nico", "Toma."], ["Niña", "¡Gracias! Mi mamá dice que no puedo ir a tu tocata porque soy chica."]],
		[["Niña", "El cabro chico de la otra cuadra dice que en tu patio hay un fantasma."], ["Nico", "...¿Qué cabro chico?"], ["Niña", "Uno que anda con un polerón. Nunca me acuerdo de su cara."]],
	],
}

const NOCHE := {
	"pokemon_1": _POKE_NOCHE,
	"cuidador": [
		[["Cuidador", "Buena la música, joven. Desde aquí se escucha clarito."], ["Cuidador", "Le cuido la vereda hasta que terminen. No se preocupe."]],
		[["Cuidador", "Oiga... hace rato pasó un cabro chico pa su casa. Solo. Le grité y no me miró."]],
		[["Cuidador", "¿Usted también siente olor a quemado? Debe ser de algún brasero."]],
	],
	"senora_paradero": [
		[["Señora", "Estoy esperando la micro de las once y cuarto."], ["Nico", "A esta hora ya no pasan, señora. ¿La acompaño a llamar un taxi?"], ["Señora", "No, mijo. Esa pasa. Siempre pasa."]],
		[["Señora", "La otra vez, en una noche como esta, también había lluvia. Y una ambulancia. Pasó por aquí mismo."]],
		[["Señora", "..."]],
	],
	"cabro_1": [
		[["Cabro", "¡Wena la tocata, weón! Salimos a tomar aire no más."], ["Cabra", "¿Cachaste la oveja de los flyers? Está en todos los postes. Hasta en los que no pegaste."]],
		[["Cabra", "Oye weón, ¿quién es el de la ventana de arriba de tu casa? Nos estaba mirando."], ["Nico", "Arriba no hay nadie. Mi abuela duerme abajo."], ["Cabra", "...Ah. Ya. Debe haber sido el reflejo."]],
	],
	"curao": [
		[["Don Enrique", "¡Nicolasito! Buena la batería. Igual que antes. Igualito."], ["Don Enrique", "Esa noche yo estaba aquí mismo. Vi las luces apagarse una por una. Primero tu casa, después la cuadra."]],
		[["Don Enrique", "Te voy a decir algo y no te rías: recién lo vi. Al cabro. Al Pato. Entró por el portón con la guitarra."], ["Nico", "Ya, don Enrique. Váyase a acostar."], ["Don Enrique", "Ya me voy, ya me voy. Pero no estoy tan curao."]],
		[["Don Enrique", "...zzz..."]],
	],
	"evangelico": [
		[["Hermano", "¡Hermano! ¡El Señor te ama aunque toques esa música del demonio!"], ["Nico", "Gracias, hermano."], ["Hermano", "Los muertos no tocan, hermano. Los muertos esperan. Acuérdate."]],
		[["Hermano", "¡Arrepiéntanse, que la luz se apaga y nadie sabe la hora!"]],
	],
}

## Ficha de persona/fichas.gd de cada uno.
const FICHA_DE := {
	"sopaipillero": "sopaipillero", "cuidador": "cuidador", "senora_paradero": "senora_paradero",
	"cabro_1": "cabro_esquina", "cabro_2": "cabra_esquina", "curao": "don_enrique", "nina_pelota": "nina",
	"pokemon_1": "pokemona", "pokemon_2": "pokemon", "pokemon_3": "pokemona_punk", "evangelico": "hermano",
}

var _gente := {}
var _veces := {}
var _noche := false
var _props := {}


func _ready() -> void:
	for clave in GENTE:
		var d: Array = GENTE[clave]
		var a := Asistente.new()
		a.estilo = d[0]
		a.nombre = d[1]
		a.position = d[2]
		a.rotation.y = d[3]
		a.mujer = d[4]
		a.ficha = FICHA_DE.get(clave, "")
		a.paciencia = 9999.0
		if clave == "senora_paradero":
			a.sentado = true  # en la banca del paradero, esperando la micro
		if clave == "curao":
			a.sentado = true
			a.con_chela = true
		elif clave in ["cabro_1", "cabro_2"]:
			a.pose = 1  # manos en los bolsillos
		elif clave == "cuidador":
			a.pose = 2
		add_child(a)
		_gente[clave] = a
		if d[7] != "":
			a.interactuable.activo = true
			a.interactuable.texto = d[7]
			a.interactuable.usado.connect(_hablar.bind(clave))
		else:
			a.sin_interaccion = true
	_chaleco(_gente["cuidador"])
	_carro_sopaipillas(Vector3(-16.4, 0.04, -17.9))
	_carro_feria(Vector3(-9.0, 0.04, -18.5))
	_pelota(Vector3(-5.4, 0.13, -14.2))
	_actualizar(false)


func _process(_delta: float) -> void:
	if juego == null:
		return
	var noche: bool = juego.fase >= 4  # Fase.CENA en adelante
	if noche != _noche:
		_actualizar(noche)


func _actualizar(noche: bool) -> void:
	_noche = noche
	for clave in GENTE:
		var d: Array = GENTE[clave]
		var aqui: bool = d[6] if noche else d[5]
		var a: Node3D = _gente[clave]
		a.visible = aqui
		if a.interactuable and d[7] != "":
			a.interactuable.activo = aqui
	_props["sopaipillas"].visible = not noche
	_props["pelota"].visible = not noche
	_props["feria"].visible = true


func _hablar(clave: String) -> void:
	if juego == null or juego._en_dialogo > 0:
		return
	var tabla: Dictionary = NOCHE if _noche else TARDE
	if not tabla.has(clave):
		return
	var charlas: Array = tabla[clave]
	var k: String = clave + ("_n" if _noche else "_t")
	var vez: int = _veces.get(k, 0)
	_veces[k] = vez + 1
	var charla: Array = charlas[mini(vez, charlas.size() - 1)]
	var a: Node3D = _gente[clave]
	juego._empezar_dialogo(a)
	for l in charla:
		var quien: String = l[0]
		var npc: Node3D = null
		for c in _gente:
			if _gente[c].nombre == quien:
				npc = _gente[c]
		await juego._linea(quien, l[1], npc)
	juego._terminar_dialogo()


# ---------------------------------------------------------------- utilería

func _mat(c: Color, emision := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if emision > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emision
	return m


func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	padre.add_child(mi)
	return mi


func _cil(padre: Node3D, pos: Vector3, r: float, alto: float, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = alto
	c.radial_segments = 10
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	padre.add_child(mi)
	return mi


## Chaleco reflectante del cuidador de autos (amarillo flúor con cintas).
func _chaleco(a: Node3D) -> void:
	var torso: Node3D = a.get("_torso")
	if torso == null:
		return
	var fluor := _mat(Color(0.85, 1.0, 0.1), 0.25)
	_caja(torso, Vector3(0, 0.3, 0.005), Vector3(0.37, 0.4, 0.27), fluor)
	for y in [0.2, 0.36]:
		_caja(torso, Vector3(0, y, 0.005), Vector3(0.375, 0.03, 0.275), _mat(Color(0.85, 0.85, 0.85), 0.6))


## Carro de sopaipillas: caja de lata con brasero, quitasol rojo y botella de mostaza.
func _carro_sopaipillas(pos: Vector3) -> void:
	var c := Node3D.new()
	c.position = pos
	add_child(c)
	_props["sopaipillas"] = c
	var lata := _mat(Color(0.7, 0.72, 0.74))
	_caja(c, Vector3(0, 0.75, 0), Vector3(1.0, 0.5, 0.6), lata)
	_caja(c, Vector3(0, 1.01, 0), Vector3(0.8, 0.02, 0.45), _mat(Color(0.12, 0.1, 0.08)))
	for k in 5:
		_cil(c, Vector3(-0.3 + k * 0.14, 1.03, 0.05 * (k % 2)), 0.05, 0.015, _mat(Color(0.85, 0.6, 0.25)))
	_cil(c, Vector3(0.3, 1.1, -0.15), 0.035, 0.16, _mat(Color(0.9, 0.8, 0.1)))
	_cil(c, Vector3(0.4, 1.1, -0.15), 0.035, 0.16, _mat(Color(0.8, 0.15, 0.1)))
	for sx in [-0.45, 0.45]:
		_cil(c, Vector3(sx, 0.25, 0.32), 0.25, 0.05, _mat(Color(0.1, 0.1, 0.1)), Vector3(PI * 0.5, 0, 0))
	_cil(c, Vector3(-0.4, 1.6, 0), 0.015, 1.2, lata)
	var quitasol := MeshInstance3D.new()
	var cono := CylinderMesh.new()
	cono.top_radius = 0.02
	cono.bottom_radius = 0.75
	cono.height = 0.3
	cono.radial_segments = 8
	quitasol.mesh = cono
	quitasol.material_override = _mat(Color(0.8, 0.15, 0.12))
	quitasol.position = Vector3(-0.4, 2.25, 0)
	c.add_child(quitasol)
	var cartel := Label3D.new()
	cartel.text = "SOPAIPILLAS\n$100"
	cartel.font_size = 40
	cartel.pixel_size = 0.004
	cartel.modulate = Color(0.95, 0.9, 0.2)
	cartel.outline_size = 8
	cartel.position = Vector3(0, 0.78, 0.31)
	cartel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	c.add_child(cartel)


## Carro de feria de cuadros de la señora del paradero, con puerros asomándose.
func _carro_feria(pos: Vector3) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation.z = 0.25
	add_child(c)
	_props["feria"] = c
	_caja(c, Vector3(0, 0.45, 0), Vector3(0.35, 0.6, 0.28), _mat(Color(0.25, 0.3, 0.55)))
	_caja(c, Vector3(0, 0.45, 0.141), Vector3(0.35, 0.6, 0.005), _mat(Color(0.7, 0.2, 0.2)))
	_cil(c, Vector3(-0.05, 0.85, 0.05), 0.02, 0.35, _mat(Color(0.45, 0.7, 0.35)), Vector3(0, 0, 0.2))
	_cil(c, Vector3(0.05, 0.85, -0.03), 0.02, 0.3, _mat(Color(0.45, 0.7, 0.35)), Vector3(0, 0, -0.15))
	_cil(c, Vector3(0.18, 0.55, 0), 0.008, 1.0, _mat(Color(0.3, 0.3, 0.3)))
	for sz in [-0.13, 0.13]:
		_cil(c, Vector3(0.18, 0.08, sz), 0.08, 0.03, _mat(Color(0.1, 0.1, 0.1)), Vector3(PI * 0.5, 0, 0))


func _pelota(pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 0.11
	e.height = 0.22
	e.radial_segments = 8
	e.rings = 5
	mi.mesh = e
	mi.material_override = _mat(Color(0.9, 0.9, 0.85))
	mi.position = pos
	add_child(mi)
	_props["pelota"] = mi
