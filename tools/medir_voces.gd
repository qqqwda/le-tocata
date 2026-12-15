extends SceneTree
## Mide cuánto se escuchan las voces contra la música y el público en la tocata.
## Pone a Nico en varios lugares, hace hablar a alguien del público y lee el nivel de cada bus.
## Uso: godot --path . --resolution 640x480 --disable-vsync -s res://tools/medir_voces.gd
## Imprime, por lugar: música, ambiente y voz (dB de pico promedio) y la diferencia voz - música.

const LUGARES := [
	["escenario", Vector3(3.0, 0.05, 6.5)],
	["fondo del patio", Vector3(2.5, 0.05, 1.5)],
	["pasillo", Vector3(4.75, 0.05, -6.0)],
	["casa", Vector3(-2.0, 0.47, -4.0)],
]
const LINEA := ["Público", "Los Cables Pelaos suenan como una licuadora. Me encanta, conchetumare."]


func _initialize() -> void:
	_correr.call_deferred()


func _nivel(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return -80.0
	return maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0))


## Promedio (en energía) del pico de cada bus durante `seg` segundos.
func _medir(seg: float) -> Dictionary:
	var suma := {"Musica": 0.0, "Ambiente": 0.0, "Voces": 0.0, "Master": 0.0}
	var n := 0
	var fin := Time.get_ticks_msec() + int(seg * 1000.0)
	while Time.get_ticks_msec() < fin:
		await process_frame
		n += 1
		for b in suma:
			suma[b] += db_to_linear(_nivel(b))
	var out := {}
	for b in suma:
		out[b] = linear_to_db(suma[b] / maxf(n, 1))
	return out


func _correr() -> void:
	var cfg := root.get_node_or_null("Config")
	cfg.pendiente = {"punto": "tocata", "lugar": "medir", "plata": 5000}
	change_scene_to_file("res://main.tscn")
	await create_timer(10.0).timeout
	var juego := current_scene.get_node("Juego")
	var hud = juego.hud
	print("Volúmenes de Config: música %.2f, ambiente %.2f, voces %.2f, general %.2f" % [
		cfg.vol_musica, cfg.vol_ambiente, cfg.vol_voces, cfg.vol_general])
	for l in LUGARES:
		juego.jugador.global_position = l[1]
		await create_timer(2.0).timeout
		var sin_voz: Dictionary = await _medir(2.0)
		hud.decir(LINEA[0], LINEA[1], 4.0, false)
		await create_timer(0.3).timeout
		var con_voz: Dictionary = await _medir(2.5)
		print("%-16s grito %.2f | sin voz: música %6.1f  ambiente %6.1f | hablando: música %6.1f  ambiente %6.1f  voz %6.1f | voz - música %+5.1f dB" % [
			l[0], hud.nivel_grito, sin_voz["Musica"], sin_voz["Ambiente"], con_voz["Musica"],
			con_voz["Ambiente"], con_voz["Voces"], con_voz["Voces"] - maxf(con_voz["Musica"], con_voz["Ambiente"])])
		await create_timer(2.5).timeout
	quit()
