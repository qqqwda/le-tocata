extends StaticBody3D
## Objeto que el jugador puede usar con E. Vive en la capa de colisión 2, así que no bloquea
## al jugador, pero el rayo de interacción (máscara 1+2) sí lo detecta.

signal usado

@export var texto: String = "Usar"
@export var activo: bool = true
## Tamaño de la caja de colisión si no se le agrega una forma propia llamada "Forma".
@export var tam: Vector3 = Vector3(0.5, 0.5, 0.5)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	if not has_node("Forma"):
		var forma := CollisionShape3D.new()
		forma.name = "Forma"
		var caja := BoxShape3D.new()
		caja.size = tam
		forma.shape = caja
		add_child(forma)


func usar() -> void:
	if activo:
		usado.emit()
