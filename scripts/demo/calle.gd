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
## Noche 2: "tarde", "lluvia" (desde que llegan los Picaflores), "noche" (desde la once) o
## "recuerdo" (2001, desde la botillería).
var _estado := ""
var _t := 0.0
var _yendo := {}          # los que se están yendo por la lluvia (clave -> trechos extra caminados)
var _apagon_dicho := {}   # quién ya comentó el apagón de la cuadra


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


func _process(delta: float) -> void:
	if juego == null:
		return
	_t += delta
	if _num_noche() >= 2:
		_proceso_n2()
		return
	var noche: bool = juego.fase >= 4  # Fase.CENA en adelante
	if noche != _noche:
		_actualizar(noche)


## Qué noche se juega (juego.gd vale 1, noche2.gd vale 2).
func _num_noche() -> int:
	if juego == null:
		return 1
	var n = juego.get("noche")
	return int(n) if n != null else 1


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
	var charlas: Array
	var k: String = clave + ("_n" if _noche else "_t")
	if _num_noche() >= 2:
		# El apagón de la cuadra (TOCATA2) se comenta una vez, antes que lo demás.
		if _noche and juego.get("apagon") and APAGON_N2.has(clave) and not _apagon_dicho.has(clave):
			_apagon_dicho[clave] = true
			await _conversar(clave, APAGON_N2[clave])
			return
		charlas = charlas_noche2(clave, _noche)
	else:
		var tabla: Dictionary = NOCHE if _noche else TARDE
		if not tabla.has(clave):
			return
		charlas = tabla[clave]
	if charlas.is_empty():
		return
	var vez: int = _veces.get(k, 0)
	_veces[k] = vez + 1
	await _conversar(clave, charlas[mini(vez, charlas.size() - 1)])


func _conversar(clave: String, charla: Array) -> void:
	var a: Node3D = _gente[clave]
	juego._empezar_dialogo(a)
	for l in charla:
		var quien: String = l[0]
		await juego._linea(quien, l[1], _quien(quien))
	juego._terminar_dialogo()


func _quien(nombre: String) -> Node3D:
	var npc: Node3D = null
	for c in _gente:
		if _gente[c].nombre == nombre:
			npc = _gente[c]
	return npc


# ================================================================ Noche 2

## El día después de la primera tocata. La tarde está seca; cuando llegan los Picaflores
## (Fase.BANDA) empieza a llover: el sopaipillero, los cabros y la niña se van, y desde la once
## aparece el hermano con paraguas. [aparece de tarde, aparece con lluvia]
const GENTE_N2 := {
	"sopaipillero": [true, false], "cuidador": [true, true], "senora_paradero": [true, true],
	"cabro_1": [true, false], "cabro_2": [true, false], "curao": [true, true], "nina_pelota": [true, false],
	"pokemon_1": [true, true], "pokemon_2": [true, true], "pokemon_3": [true, true], "evangelico": [false, true],
}
## En el recuerdo (2001, desde la botillería) solo quedan los que esa noche también estaban ahí.
const EN_EL_RECUERDO := ["senora_paradero", "curao"]
## Los que se van cuando empieza a llover: hacia dónde caminan (un punto o una ruta) y qué gritan al irse.
## El sopaipillero sigue por la vereda de enfrente hasta la transversal (x = -75) y dobla la esquina:
## desaparece detrás de las casas, no a media cuadra.
const SE_VAN_N2 := {
	"sopaipillero": [[Vector3(-73.2, 0.04, -17.7), Vector3(-73.2, 0.04, -34.0)],
		["Sopaipillero", "¡Ya, me fui! ¡Llegó el agua, joven! ¡Suerte con la tocata!"]],
	"cabro_1": [Vector3(62.0, 0.04, -18.0), ["Cabra", "¡Chucha, llueve! ¡Nos vemos en tu living, Nico!"]],
	"cabro_2": [Vector3(63.0, 0.04, -17.6), []],
	"nina_pelota": [Vector3(-30.0, 0.02, -14.6), ["Niña", "¡Mamáaa, está lloviendo!"]],
}
## El carro de sopaipillas va delante del sopaipillero cuando se va (adelante y a un lado, según
## hacia dónde camina: así dobla la esquina con él).
const CARRO_ADELANTE := 0.9
const CARRO_LADO := 0.2
## Si Nico anda cerca cuando uno llega al final de su ruta, sigue caminando otro trecho
## (hasta 3 veces) en vez de desaparecer frente a él.
const TRECHO_EXTRA := 30.0


func _proceso_n2() -> void:
	var estado := "tarde"
	if juego.fase == 8:        # Fase.RECUERDO
		estado = "recuerdo"
	elif juego.fase >= 4:      # Fase.CENA en adelante
		estado = "noche"
	elif juego.fase >= 2:      # Fase.BANDA: llegan los Picaflores y empieza a llover
		estado = "lluvia"
	if estado != _estado:
		_estado_n2(estado)
	if _yendo.has("sopaipillero"):
		_carro_delante(_gente["sopaipillero"])


func _estado_n2(estado: String) -> void:
	var antes := _estado
	_estado = estado
	_noche = estado != "tarde"
	for clave in GENTE:
		var aqui: bool
		match estado:
			"tarde":
				aqui = GENTE_N2[clave][0]
			"recuerdo":
				aqui = clave in EN_EL_RECUERDO
			"lluvia":
				aqui = GENTE_N2[clave][1] and clave != "evangelico"
			_:
				aqui = GENTE_N2[clave][1]
		var a: Node3D = _gente[clave]
		# Si empieza a llover con la partida andando, se van caminando (no desaparecen).
		if not aqui and a.visible and antes == "tarde" and SE_VAN_N2.has(clave) and _t > 3.0:
			_irse(clave)
			continue
		if _yendo.has(clave):
			continue
		_mostrar(clave, aqui, estado != "recuerdo")
	if not _yendo.has("sopaipillero"):
		_props["sopaipillas"].visible = _gente["sopaipillero"].visible
	_props["pelota"].visible = estado == "tarde"
	_props["feria"].visible = true


func _mostrar(clave: String, si: bool, se_habla := true) -> void:
	var a: Node3D = _gente[clave]
	a.visible = si
	if a.interactuable and GENTE[clave][7] != "":
		a.interactuable.activo = si and se_habla


func _irse(clave: String) -> void:
	var a: Node3D = _gente[clave]
	var ida: Array = SE_VAN_N2[clave]
	_yendo[clave] = 0
	if a.interactuable:
		a.interactuable.activo = false
	a.ir_a(ida[0] if ida[0] is Array else [ida[0]])
	a.llego.connect(_se_fue.bind(clave), CONNECT_ONE_SHOT)
	var adios: Array = ida[1]
	var pj: Node3D = juego.get("jugador")
	if not adios.is_empty() and pj and pj.global_position.distance_to(a.global_position) < 28.0:
		var quien := _quien(adios[0])
		juego.hud.decir(adios[0], adios[1], -1.0, quien.mujer if quien else null)


func _se_fue(clave: String) -> void:
	var a: Node3D = _gente[clave]
	var pj: Node3D = juego.get("jugador") if juego else null
	if pj and int(_yendo[clave]) < 3 and pj.global_position.distance_to(a.global_position) < 25.0:
		_yendo[clave] = int(_yendo[clave]) + 1
		var adelante := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
		var destino := a.position + adelante * TRECHO_EXTRA
		destino.x = clampf(destino.x, -125.0, 125.0)
		destino.z = clampf(destino.z, -70.0, 60.0)
		a.ir_a([destino])
		a.llego.connect(_se_fue.bind(clave), CONNECT_ONE_SHOT)
		return
	_yendo.erase(clave)
	_mostrar(clave, false)
	if clave == "sopaipillero":
		_props["sopaipillas"].visible = false


## Pone el carro de sopaipillas delante del que lo empuja, girado hacia donde camina
## (las personas miran hacia +z local; el carro es largo en x).
func _carro_delante(a: Node3D) -> void:
	var carro: Node3D = _props["sopaipillas"]
	var f := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
	# Suave: al partir y al doblar la esquina el carro gira con él, sin saltos.
	var k := minf(1.0, get_process_delta_time() * 5.0)
	carro.position = carro.position.lerp(a.position + f * CARRO_ADELANTE + Vector3(-f.z, 0.0, f.x) * CARRO_LADO, k)
	carro.rotation.y = lerp_angle(carro.rotation.y, a.rotation.y + PI * 0.5, k)


## Un dato de la partida (las decisiones de la Noche 1 viven en el nodo Juego).
func _dato(nombre: String, defecto = null):
	if juego == null:
		return defecto
	var v = juego.get(nombre)
	return defecto if v == null else v


## Las conversaciones de la Noche 2, en orden de visita (la última se repite). Usa lo que pasó
## anoche: la Carmen (vecina_amiga), el Rata (rata_trato), la foto de la Cata (cata_foto), las
## chelas (tomadas), el alargador y el cuaderno.
func charlas_noche2(clave: String, lluvia: bool) -> Array:
	var amiga: bool = bool(_dato("vecina_amiga", false))
	var rata: int = int(_dato("rata_trato", -1))
	var foto: bool = bool(_dato("cata_foto", false))
	var curao: bool = int(_dato("tomadas", 0)) >= 3
	var nuevo: bool = bool(_dato("alargador_nuevo", false))
	var cuaderno: bool = bool(_dato("cuaderno", false))
	match clave:
		"sopaipillero":
			if lluvia:
				return []
			return [
				[["Sopaipillero", "¡Joven! Anoche pasé a la salida, como le dije. Vendí cuarenta. Récord, oiga."], ["Nico", "¿Cuarenta?"], ["Sopaipillero", "Y una se la vendí al cabro del gorro. A los diez minutos lo atropellaron. No fue la sopaipilla, ¿ah? Que conste."]],
				[["Sopaipillero", "Hoy anuncian lluvia. Y si llueve me voy, ya se lo dije."], ["Nico", "¿Y si no llueve?"], ["Sopaipillero", "Llueve, joven. Me duele la rodilla. La rodilla no se equivoca; el de la tele, sí."]],
				[["Sopaipillero", "Esta mañana pasó uno de la inmobiliaria con una huincha. Midió la vereda de su casa. ¿Pa qué mide la vereda, digo yo? La vereda no se vende."]],
				[["Sopaipillero", "Don Lucho no me compró hoy. Veinte años llevándose dos sopaipillas a las cinco, y hoy no. Pasó de largo, mirando pal suelo."], ["Sopaipillero", "Está raro el caballero desde anoche. Desde que vio que iban a tocar de nuevo."]],
				[["Sopaipillero", "Las últimas antes del agua, joven. Con pebre o con mostaza."]],
			]
		"cuidador":
			if lluvia:
				return [
					[["Cuidador", "Aquí estoy, joven. Bajo la bolsa de basura. Un cuidador no se derrite."], ["Nico", "Váyase pa la casa. Se va a resfriar."], ["Cuidador", "¿Y quién le cuida la vereda? Anoche se le metió un perro al escenario. Hoy no se le mete nada, palabra."]],
					[["Cuidador", "El cabro de las muletas me quiso cobrar indemnización a mí también. Le pasé cien pesos pa que se fuera."], ["Cuidador", "Volvió con boleta. Escrita a mano, pero boleta."]],
					[["Cuidador", "El caballero de la botillería cerró temprano. Está parado en la reja, mirando su casa, joven. Con la luz apagada. Como esperando algo."]],
					[["Cuidador", "Usted entre no más. Yo le aviso si viene alguien. O algo."]],
				]
			var flaco: Array
			match rata:
				0:
					flaco = ["Cuidador", "El flaco que le pagó la luca a regañadientes... se quedó en la esquina hasta las cuatro, mirando el poste. Como contando los cables."]
				1:
					flaco = ["Cuidador", "El flaco que dejó quedarse, el que le dicen Rata... se fue el último. Se quedó un rato en la esquina, mirando el poste. Como contando los cables."]
				2:
					flaco = ["Cuidador", "El flaco que echó anoche no se fue, joven. Se quedó en la esquina, mirando el poste. Rato largo. Como contando los cables."]
				_:
					flaco = ["Cuidador", "Anoche, cuando terminaron, había un flaco en la esquina mirando el poste. Rato largo. Como contando los cables."]
			var naranjo: Array
			if nuevo:
				naranjo = [["Cuidador", "Anoche vi un alargador naranjo en su tarro de basura. En la mañana ya no estaba."], ["Cuidador", "Pensé que se lo llevó el camión. Pero el camión pasa los martes, joven."]]
			else:
				naranjo = [["Cuidador", "Anoche, cuando se le cortó la luz, salió olor a quemado de su pasillo. Llegaba hasta acá."], ["Cuidador", "Cambie ese alargador naranjo, joven. Esos son de los de antes. De los que no avisan."]]
			return [
				[["Cuidador", "¡Joven! Anoche le cuidé el auto al caballero que atropelló al cabro del gorro. Me pagó igual, ah. Temblando, pero me pagó."], ["Nico", "¿Y el Kevin?"], ["Cuidador", "Pasó en la mañana con muletas. Se paraba en cada puerta a contar la historia. Cada vez volaba más alto."]],
				[flaco],
				naranjo,
				[["Cuidador", "Los carabineros de anoche se estacionaron aquí mismo. Les ofrecí cuidarles la patrulla."], ["Cuidador", "No les hizo gracia. Igual se la cuidé."]],
				[["Cuidador", "Dicen que con las micros nuevas, las del Transantiago, nos vamos a quedar sin pega todos los de la calle."], ["Cuidador", "Yo le cuido lo que sea, joven. Hasta una micro articulada. Por partes."]],
				[["Cuidador", "Hoy cuido poco. Con lluvia la gente no sale, y el que sale no paga."]],
			]
		"senora_paradero":
			if lluvia:
				return [
					[["Señora", "Ya está lloviendo, mijo. Igual que esa noche. Esa noche yo también estaba esperando aquí."], ["Nico", "¿Esperando qué, señora?"], ["Señora", "La de las once y cuarto. Esa no se atrasa nunca."]],
					[["Señora", "Esa vez usted tenía el pelo más largo. Y el otro niño, el flaquito, me saludó al pasar. Siempre saludaba."], ["Nico", "¿Esa noche?"], ["Señora", "Esa noche. Llevaba la guitarra tapada con una bolsa del supermercado. Pa que no se mojara, me dijo."]],
					[["Señora", "No me mire así, mijo. Mi hija dice que me confundo de años. Puede ser."], ["Señora", "Pero las micros no se confunden. Pasan a la hora que pasan."]],
					[["Señora", "Váyase pa adentro, mijo, que se moja. Yo espero."]],
				]
			return [
				[["Señora", "Mijo, ¿anoche era usted el del ruido? No, si no reclamo. Yo no duermo igual."], ["Señora", "Pasó una ambulancia a las once y algo. Me asomé. Igual que la otra vez."], ["Nico", "Atropellaron a un cabro. Está bien, anda con muletas."], ["Señora", "Qué bueno, mijo. La otra vez no anduvo nadie con muletas."]],
				[["Señora", "Sigo esperando la amarilla. Mi nieto dice que en febrero ya no pasa, que hay que pagar con una tarjeta."], ["Señora", "¿Y si se me pierde la tarjeta? ¿Me quedo a vivir en el paradero?"]],
				[["Señora", "Vi el letrero de SE VENDE. Dígale a la Elena que me guarde un gajo del parrón."], ["Señora", "Las casas se venden, mijo. Las plantas se llevan."]],
				[["Señora", "El Lucho me arregló el enchufe de la cocina hace años. Si prendo la tetera y la tele juntas, se me apaga todo."], ["Señora", "\"Así es la instalación, señora\", me dice. Así es. Veinte años que así es."]],
				[["Señora", "Ya pasará, mijo. Siempre pasa."]],
			]
		"cabro_1":
			if lluvia:
				return []
			var chelas: Array
			if curao:
				chelas = [["Cabra", "Anoche te vimos en la puerta, weón. Le estabai hablando al tarro de la basura."], ["Nico", "No me acuerdo."], ["Cabro", "El tarro tampoco se acuerda. Tranqui."]]
			else:
				chelas = [["Cabro", "¿Y hoy hay tocata? ¿Con lluvia?"], ["Nico", "Adentro. En el living."], ["Cabra", "¿En el living de tu abuela? Igual que en las películas gringas. ¿Hay que sacarse las zapatillas?"]]
			var flog: Array
			if foto:
				flog = [["Cabra", "Saliste en el flog de la Cata, weón. Clarito. Con uno atrás tuyo."], ["Cabro", "Mi hermana dice que es photoshop."], ["Cabra", "Tu hermana dice que todo es photoshop. Hasta la luna."]]
			else:
				flog = [["Cabra", "La Cata subió una foto de la tocata. Saliste chiquitito, de lejos."], ["Cabro", "Y hay un weón atrás tuyo que nadie conoce. Le preguntamos a todos."]]
			return [
				[["Cabro", "¡Wena, Nico! ¿Cachaste anoche al weón que voló? ¡Dio como tres vueltas!"], ["Cabra", "Yo lo grabé con el celular. Se ve puro negro, pero se escucha el golpe."], ["Cabro", "Lo vamos a subir al flog. Con música de la Jauría."]],
				chelas,
				[["Cabra", "El lunes volvemos a la toma del liceo. Si no salimos en la tele, no cuenta."], ["Cabro", "Yo voy por las sopaipillas, no por la LOCE. Pero igual voy."]],
				flog,
				[["Cabro", "¿Tení un pucho? ...Ya, seguí sin tener. Filo."]],
			]
		"curao":
			if lluvia:
				return [
					[["Don Enrique", "¡Nicolasito! Mira cómo llueve. Igualito, te digo. Igualito."], ["Nico", "Váyase pa adentro, don Enrique. Se va a resfriar."], ["Don Enrique", "Yo me quedo. Si viene, quiero verlo."], ["Nico", "¿Quién?"], ["Don Enrique", "...El agua, po. El agua."]],
					[["Don Enrique", "El Lucho le hizo la luz a media cuadra, ¿sabíai? A mí me puso un enchufe que echaba chispas."], ["Don Enrique", "\"La corriente es mañosa, Enrique\", me decía. Mañosa. Como si fuera un perro."]],
					[["Don Enrique", "Esa noche el Lucho cerró temprano. Yo quería una caja de vino y me cerró la reja en la cara."], ["Don Enrique", "Treinta años y nunca me había cerrado en la cara. Nunca. Esa noche sí."]],
					[["Don Enrique", "...zzz... una más... zzz..."]],
				]
			var carmen: Array
			if amiga:
				carmen = [["Don Enrique", "La Carmen anda contando que le llevaste kuchen. Un kuchen, Nicolasito. A la Carmen."], ["Don Enrique", "Eso es diplomacia. Tu Tata no lo habría hecho mejor."]]
			else:
				carmen = [["Don Enrique", "La Carmen anda juntando firmas pa la junta de vecinos. Contra ti, Nicolasito."], ["Don Enrique", "Yo firmé. ...Pero con otro nombre. Puse \"Elvis\". A ver qué hacen."]]
			return [
				[["Don Enrique", "Nicolasito... anoche me quedé dormido aquí mismo. Me despertó la ambulancia. Pensé que venían por mí."], ["Nico", "Venían por el Kevin."], ["Don Enrique", "¿Quién es el Kevin?"], ["Nico", "Nadie, don Enrique."]],
				carmen,
				[["Don Enrique", "Oye... si anoche te dije que primero se apagó tu casa... me equivoqué."], ["Don Enrique", "Primero se apagó la cuadra. Toda. Y tu patio seguía prendido. Como un barco, Nicolasito. Un barco en el agua."]],
				[["Don Enrique", "Tu Tata era eléctrico. Eléctrico de verdad, con cartón. Él no dejaba que nadie le tocara el tablero."], ["Don Enrique", "Nadie. Ni la Elena. ...Después se murió, y lo tocaron todos."]],
				[["Don Enrique", "...mmh... ¿ya llovió?... zzz..."]],
			]
		"nina_pelota":
			if lluvia:
				return []
			var polera: Array = [["Niña", "Hoy en la mañana me vino a buscar el cabro del polerón. Pa jugar a la pelota."], ["Nico", "¿Y jugaste?"], ["Niña", "No. Mi mamá dice que no juegue con desconocidos. Pero él dice que conoce tu patio mejor que tú."]]
			if cuaderno:
				polera.append(["Niña", "Ah, y dice que le cuides el cuaderno. Que no lo dejes en el suelo."])
			else:
				polera.append(["Niña", "Ah, y anda buscando una caja. Dice que alguien se la llevó de tu bodega."])
			return [
				[["Niña", "¡Oye! ¿Es verdad que al Kevin lo atropellaron y voló? Mi mamá no me dejó mirar por la ventana."], ["Nico", "Voló un poquito."], ["Niña", "¡Qué envidia!"]],
				polera,
				[["Niña", "Mi papá dice que en tu casa van a hacer un edificio y vamos a tener sombra todo el día."], ["Niña", "A mí me gusta la sombra. Pero el edificio no."]],
				[["Niña", "Mi prima es pokemona. Tiene la chasquilla morada. Mi abuelita le dice \"la loca de la plaza\"."]],
				[["Niña", "Va a llover. Cuando llueve, la pelota se pone pesada y no rebota."]],
			]
		"evangelico":
			if not lluvia:
				return []
			return [
				[["Hermano", "¡Hermano! ¡Supe lo de anoche! ¡La ambulancia, los carabineros, el perro en el altar!"], ["Nico", "No era un altar. Era un escenario."], ["Hermano", "¡Todo es un altar, hermano! ¡Hasta un patio con un alargador!"]],
				[["Hermano", "¡El agua limpia, hermano! Pero el agua y la corriente no se juntan. Eso no sale en la Biblia, pero debería."]],
				[["Hermano", "Nuestra congregación se juntaba en la sede vecinal. El 2001 se nos quemó el enchufe del órgano. Lo había arreglado un vecino."], ["Hermano", "No digo nombres, hermano. Dios sabe los nombres. Y los vecinos también."]],
				[["Hermano", "Ve con Dios, hermano. Y con paraguas."]],
			]
		"pokemon_1":
			if lluvia:
				return [
					[["Pokemona", "¡Se nos arruinó la chasquilla, weón! ¡Tres horas con la plancha!"], ["Pokemón", "Te dije que trajerai gorro."]],
					[["Pokemón", "Estamos esperando que pare pa ir a tu tocata. Si no para, no vamos. El gel no es impermeable."]],
					[["Pokemona", "Recién pasó un cabro flaco con una guitarra tapada con bolsa. Iba pa tu casa."], ["Pokemona", "Le dijimos que se iba a mojar. Se rió. Como si ya estuviera mojado."]],
					[["Pokemona", "Ya, ándate a tu tocata. Nosotros nos quedamos bajo el resbalín."]],
				]
			var flog: Array
			if foto:
				flog = [["Pokemona", "¿Viste el flog de la Cata? Tu foto tiene más firmas que la mía con el Ráfaga, weón."], ["Pokemona", "Y el de atrás tuyo igual era rico. Medio pálido, pero rico."]]
			else:
				flog = [["Pokemona", "¿Viste el flog de la Cata? Saliste de lejos, chiquitito. Igual tiene más firmas que yo."], ["Pokemona", "Hay uno atrás tuyo. Medio pálido. ¿Es tu primo?"]]
			return [
				[["Pokemona", "¿Tú erís el de la tocata? Anoche nos colamos por el callejón y escuchamos desde afuera."], ["Pokemón", "La Jauría es medio emo. Me gustó. No le digai a nadie."]],
				flog,
				[["Pokemón", "Hoy en la noche hay fiesta en la sede. Pokemones contra pelolais. Va a correr sangre... y gel."]],
				[["Pokemona", "Mi mamá dice que no vaya a tu tocata porque una vez se murió un cabro ahí. ¿Es verdad?"], ["Nico", "...Sí."], ["Pokemona", "Ah. ...Igual voy, sí."]],
				[["Pokemona", "Agrégame al flog, po. Te firmo todos los días. Palabra de pokemona."]],
			]
	return []


## Lo que dicen la primera vez que Nico les habla durante el apagón de la cuadra.
const APAGON_N2 := {
	"cuidador": [["Cuidador", "Se fue en toda la cuadra, joven. Igualito que esa vez. Hasta el farol."], ["Cuidador", "Menos mal que esta vez su casa también se apagó. ...¿No?"]],
	"senora_paradero": [["Señora", "¿Ve, mijo? Se apagó."], ["Señora", "Ahora ya puede pasar la micro."]],
	"curao": [["Don Enrique", "¡Se apagó, Nicolasito! ¡Primero la cuadra! ¿Ves? ¡Te dije! ¡Primero la cuadra!"]],
	"evangelico": [["Hermano", "¡Tinieblas sobre la tierra, hermano! ...Y sobre la botillería también, fíjate."]],
	"pokemon_1": [["Pokemón", "¡Se cortó la luz en toda la plaza! ¡Perreo a oscuras!"], ["Pokemona", "...Nico. Las velas de la animita no se apagaron."]],
}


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
