extends CharacterBody3D
## Jugador en primera persona: WASD, mouse para mirar, Shift para correr, E para interactuar.

@export var velocidad_caminar: float = 3.0
@export var velocidad_correr: float = 5.5
@export var aceleracion: float = 12.0
@export var sensibilidad_mouse: float = 0.0025
@export var distancia_interaccion: float = 2.5

@onready var cabeza: Node3D = $Cabeza
@onready var rayo_interaccion: RayCast3D = $Cabeza/Camara/Rayo_Interaccion

var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
## Si es true no se puede caminar ni interactuar (cinemáticas del demo). Mirar sí.
var bloqueado: bool = false
## Interactuable al que apunta la cámara (o null).
var apuntado: Node = null
## Objeto que lleva en las manos (o null). Lo maneja juego.gd con tomar() y soltar().
var cargado: Node3D = null
## Si lo que lleva es pesado, camina más lento.
var carga_pesada := false

## Borrachera (0..1, la maneja borrachera.gd): el camino se tuerce.
var mareo := 0.0

## Se apretó E sin apuntar a nada (por ejemplo, para dejar lo que lleva en el suelo).
signal accion_libre


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	rayo_interaccion.target_position = Vector3(0, 0, -distancia_interaccion)
	rayo_interaccion.add_exception(self)
	rayo_interaccion.collision_mask = 1 | 2  # mundo + interactuables


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# screen_relative no se escala con el viewport de 320x240.
		var movimiento: Vector2 = (event as InputEventMouseMotion).screen_relative
		var sens: float = sensibilidad_mouse * float(_config("sensibilidad", 1.0))
		var y_inv: float = -1.0 if _config("invertir_y", false) else 1.0
		rotate_y(-movimiento.x * sens)
		cabeza.rotate_x(-movimiento.y * sens * y_inv)
		cabeza.rotation.x = clampf(cabeza.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	elif event.is_action_pressed("liberar_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interactuar") and not bloqueado:
		_interactuar()


## Lee un valor del autoload Config (si existe; las herramientas corren sin él).
func _config(clave: String, defecto):
	var c := get_node_or_null("/root/Config")
	return c.get(clave) if c else defecto


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravedad * delta

	_actualizar_apuntado()
	var entrada: Vector2 = Vector2.ZERO if bloqueado else Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	var direccion: Vector3 = (transform.basis * Vector3(entrada.x, 0.0, entrada.y)).normalized()
	if mareo > 0.0 and direccion != Vector3.ZERO:
		var t := Time.get_ticks_msec() / 1000.0
		direccion = direccion.rotated(Vector3.UP, (sin(t * 0.9) * 0.8 + sin(t * 2.3) * 0.4) * 0.45 * mareo)
	var velocidad_objetivo: float = velocidad_correr if Input.is_action_pressed("correr") else velocidad_caminar
	if cargado and carga_pesada:
		velocidad_objetivo = velocidad_caminar * 0.75

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.lerp(direccion * velocidad_objetivo, clampf(aceleracion * delta, 0.0, 1.0))
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	move_and_slide()


func _actualizar_apuntado() -> void:
	apuntado = null
	if bloqueado or not rayo_interaccion.is_colliding():
		return
	var objeto = rayo_interaccion.get_collider()
	if objeto is Node and objeto.has_method("usar") and objeto.get("activo"):
		apuntado = objeto


func _interactuar() -> void:
	if apuntado != null and is_instance_valid(apuntado):
		apuntado.usar()
	else:
		accion_libre.emit()


## Toma un objeto: queda en las manos, frente a la cámara.
func tomar(n: Node3D, pesado := false) -> void:
	cargado = n
	carga_pesada = pesado
	if n.get_parent():
		n.get_parent().remove_child(n)
	$Cabeza/Camara.add_child(n)
	n.position = Vector3(0.0, -0.42, -0.75) if pesado else Vector3(0.22, -0.3, -0.5)
	n.rotation = Vector3(0, PI, 0)


## Suelta lo que lleva y lo deja en `donde` (en el mundo). Devuelve el objeto.
func soltar(donde: Node, pos: Vector3, rot_y := 0.0) -> Node3D:
	var n := cargado
	if n == null:
		return null
	cargado = null
	carga_pesada = false
	n.get_parent().remove_child(n)
	donde.add_child(n)
	n.global_position = pos
	n.rotation = Vector3(0, rot_y, 0)
	return n


## Punto del suelo frente al jugador, a `dist` metros.
func punto_al_frente(dist := 0.9) -> Vector3:
	var p := global_position - global_transform.basis.z * dist
	p.y = global_position.y
	return p
