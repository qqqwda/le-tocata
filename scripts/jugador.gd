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


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	rayo_interaccion.target_position = Vector3(0, 0, -distancia_interaccion)
	rayo_interaccion.add_exception(self)
	rayo_interaccion.collision_mask = 1 | 2  # mundo + interactuables


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# screen_relative no se escala con el viewport de 320x240.
		var movimiento: Vector2 = (event as InputEventMouseMotion).screen_relative
		rotate_y(-movimiento.x * sensibilidad_mouse)
		cabeza.rotate_x(-movimiento.y * sensibilidad_mouse)
		cabeza.rotation.x = clampf(cabeza.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	elif event.is_action_pressed("liberar_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interactuar") and not bloqueado:
		_interactuar()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravedad * delta

	_actualizar_apuntado()
	var entrada: Vector2 = Vector2.ZERO if bloqueado else Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	var direccion: Vector3 = (transform.basis * Vector3(entrada.x, 0.0, entrada.y)).normalized()
	var velocidad_objetivo: float = velocidad_correr if Input.is_action_pressed("correr") else velocidad_caminar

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
