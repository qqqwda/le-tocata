extends Node
## Ambientes en loop y sonidos sueltos, con fundidos. Usa los WAV de audio/canciones/
## (los genera tools/musica.py). Cada sonido se identifica por su nombre de archivo:
##   amb_noche          noche del pasaje: perros lejanos, transformador de 50 Hz, autos (loop 60 s)
##   amb_zumbido        zumbido eléctrico que crece y chisporrotea, para el alargador (loop 40 s)
##   amb_sirena_lejana  ambulancia muy lejos (10 s, una vez)
##   radio_cocina       el motivo de Patio de luz por una radio AM con estática (loop 44 s)
##   lluvia             lluvia fuerte con truenos lejanos (loop 60 s)
## (también sirve cualquier canción: "jauria_1", "patio_de_luz", ...)
##
## Uso desde juego.gd:
##   const AmbienteSonoro := preload("res://scripts/demo/ambiente_sonoro.gd")
##   var sonidos := AmbienteSonoro.new(); add_child(sonidos)
##   sonidos.reproducir("amb_noche", -10.0)                          # loop de fondo
##   sonidos.reproducir("amb_sirena_lejana", -4.0, false)            # una sola vez
##   sonidos.reproducir_en("amb_zumbido", Vector3(3.76, 1.7, -1.2))  # 3D, junto al tablero
##   sonidos.reproducir_en("radio_cocina", pos_radio, -6.0, true, 2.0, 1.5)  # con fundido de entrada
##   sonidos.volumen("amb_zumbido", 6.0, 4.0)                        # sube en 4 s
##   sonidos.parar("amb_noche", 2.0)                                 # baja en 2 s y se detiene
##   sonidos.parar_todo()

const Sintetizador := preload("res://scripts/demo/sintetizador.gd")
const SILENCIO_DB := -60.0
const ConfigScript := preload("res://scripts/config.gd")

var _reproductores := {}  # nombre -> AudioStreamPlayer o AudioStreamPlayer3D
var _tweens := {}


## Reproduce `nombre` no posicional. Si ya suena, solo ajusta el volumen.
func reproducir(nombre: String, volumen_db: float = 0.0, en_loop: bool = true, fundido: float = 0.0) -> Node:
	return _reproducir(nombre, null, volumen_db, en_loop, fundido, 1.0)


## Igual que reproducir(), pero suena en `posicion` (coordenadas del mundo).
## `unit_size` es la distancia en metros a la que se oye a volumen pleno.
func reproducir_en(nombre: String, posicion: Vector3, volumen_db: float = 0.0, en_loop: bool = true, unit_size: float = 3.0, fundido: float = 0.0) -> Node:
	return _reproducir(nombre, posicion, volumen_db, en_loop, fundido, unit_size)


## Lleva el volumen de `nombre` a `volumen_db` en `segundos`.
func volumen(nombre: String, volumen_db: float, segundos: float = 0.0) -> void:
	var r: Node = _reproductores.get(nombre)
	if r == null:
		return
	r.set_meta("volumen", volumen_db)
	_fundir(nombre, r, volumen_db, segundos)


## Detiene `nombre`, con fundido de salida opcional.
func parar(nombre: String, fundido: float = 0.0) -> void:
	var r: Node = _reproductores.get(nombre)
	if r == null:
		return
	_reproductores.erase(nombre)
	_matar_tween(nombre)
	if fundido <= 0.0:
		r.queue_free()
		return
	# Tween propio (no queda registrado): si el mismo sonido vuelve a empezar, no lo corta.
	var tw := create_tween()
	tw.tween_property(r, "volume_db", SILENCIO_DB, fundido)
	tw.finished.connect(r.queue_free)


func parar_todo(fundido: float = 0.0) -> void:
	for nombre in _reproductores.keys():
		parar(nombre, fundido)


func sonando(nombre: String) -> bool:
	return _reproductores.has(nombre)


func _reproducir(nombre: String, posicion: Variant, volumen_db: float, en_loop: bool, fundido: float, unit_size: float) -> Node:
	if _reproductores.has(nombre):
		var viejo: Node = _reproductores[nombre]
		viejo.set_meta("volumen", volumen_db)
		_fundir(nombre, viejo, volumen_db, fundido)
		return viejo
	var s := Sintetizador.cargar(nombre)
	if s == null:
		return null
	var r: Node
	if posicion is Vector3:
		var r3 := AudioStreamPlayer3D.new()
		r3.unit_size = unit_size
		r3.position = posicion
		r = r3
	else:
		r = AudioStreamPlayer.new()
	r.stream = Sintetizador.con_loop(s, en_loop)
	r.bus = ConfigScript.bus_para(nombre)
	r.set_meta("volumen", volumen_db)
	r.volume_db = SILENCIO_DB if fundido > 0.0 else volumen_db
	r.autoplay = true  # si todavía no estamos en el árbol, empieza al entrar
	add_child(r)
	if r.is_inside_tree():
		r.play()
	if not en_loop:
		r.finished.connect(_al_terminar.bind(nombre, r))
	_reproductores[nombre] = r
	if fundido > 0.0:
		_fundir(nombre, r, volumen_db, fundido)
	return r


func _al_terminar(nombre: String, r: Node) -> void:
	if _reproductores.get(nombre) == r:
		_reproductores.erase(nombre)
	r.queue_free()


func _fundir(nombre: String, r: Node, destino_db: float, segundos: float) -> Tween:
	_matar_tween(nombre)
	var tw := create_tween()
	if segundos <= 0.0:
		r.volume_db = destino_db
		tw.tween_interval(0.0)
	else:
		tw.tween_property(r, "volume_db", destino_db, segundos)
	_tweens[nombre] = tw
	return tw


func _matar_tween(nombre: String) -> void:
	var tw: Tween = _tweens.get(nombre)
	if tw and tw.is_valid():
		tw.kill()
	_tweens.erase(nombre)
