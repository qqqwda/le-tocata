extends "res://tools/recorrido_casa.gd"
## Lo mismo que recorrido_casa.gd, pero con la casa de la Noche 2 (scripts/demo/mudanza.gd):
## living vaciado, las 5 cajas apiladas en la pieza del fondo, la tarima con los equipos y el
## alargador. Revisa que se siga llegando de la puerta de la calle al living, la pieza de la
## abuela, el pasillo, la pieza del fondo, la cocina, la salida al patio y la escalera.
## Uso: godot --path . --resolution 640x480 -s res://tools/recorrido_mudanza.gd -- salida=capturas/recorrido_mudanza
## Imprime "CASA OK" o "CASA BLOQUEADA: ..." (y escribe mapa_casa.png en la salida).

const Mudanza := preload("res://scripts/demo/mudanza.gd")


func _initialize() -> void:
	salida = "capturas/recorrido_mudanza"
	_aplicar.call_deferred()
	super._initialize()


## recorrido_casa.gd espera 4 s después de cargar la escena antes de recorrer: a los 2 s se
## aplica la mudanza (y alcanza a registrarse en la física).
func _aplicar() -> void:
	await create_timer(2.0).timeout
	var escena := current_scene as Node3D
	var m := Mudanza.new()
	m.main = escena
	escena.add_child(m)
	m.vaciar_living()
	for i in m.APILADAS.size():
		m.apilar_caja(i)
	m.armar_escenario()
	m.armar_equipos()
	m.tender_alargador(false)
	print("mudanza aplicada")
