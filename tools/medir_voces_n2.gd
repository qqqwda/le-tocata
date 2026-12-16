extends SceneTree
## Noche 2: mide cuánto se escuchan las voces contra la música (los Picaflores tocan en el living)
## y cuánto suena la lluvia, adentro y afuera de la casa. Como tools/medir_voces.gd.
## Uso: godot --path . --resolution 640x480 --disable-vsync --always-on-top -s res://tools/medir_voces_n2.gd
## Imprime, por lugar: música, ambiente, voz y lluvia (dB) y la diferencia voz - música.
## Termina con "VOCES N2 OK" si adentro de la casa la voz queda 6 a 11 dB sobre la música y la
## lluvia suena más apagada adentro que afuera; si no, "VOCES N2 FALLÓ: ...".

const LUGARES := [
	["living", Vector3(-0.6, 0.47, -7.4), true],
	["pasillo", Vector3(-0.6, 0.47, -3.2), true],
	["cocina", Vector3(2.1, 0.47, -1.9), true],
	["pieza arriba", Vector3(-2.0, 3.27, -3.0), false],
	["vereda", Vector3(2.0, 0.05, -13.0), false],
	["patio", Vector3(2.5, 0.05, 3.5), false],
]
const REPETIR := 4
const LINEA := ["Público", "Los Cables Pelaos suenan como una licuadora. Me encanta, conchetumare."]

var _fallo := false


func _initialize() -> void:
	_correr.call_deferred()


func _nivel(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return -80.0
	return maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0))


## Promedio (en energía) del pico de cada bus durante `seg` segundos.
func _medir(seg: float) -> Dictionary:
	var suma := {"Musica": 0.0, "Ambiente": 0.0, "Voces": 0.0, "Lluvia": 0.0}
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
	cfg.pendiente = {"punto": "n2_tocata", "noche": 2, "atajo": true, "lugar": "medir", "plata": 9000,
		"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": true, "rata_trato": 1, "cata_foto": false, "tomadas": 0}
	cfg.abrir_juego(self)
	await create_timer(2.0).timeout
	var juego := current_scene.get_node("Juego")
	var t := 0.0
	while not (juego.banda and juego.banda.sonando) and t < 90.0:
		await create_timer(0.5).timeout
		t += 0.5
	if not juego.banda.sonando:
		print("VOCES N2 FALLÓ: la banda no empezó a tocar")
		quit(1)
		return
	var hud = juego.hud
	var lluvia_adentro := 0.0
	var lluvia_afuera := 0.0
	for l in LUGARES:
		juego.jugador.global_position = l[1]
		await create_timer(2.5).timeout
		var r = juego.banda._reproductor
		var tope: float = r.max_db if r is AudioStreamPlayer3D else 0.0
		# La música cambia mucho entre partes del tema: se mide REPETIR veces y se promedia en dB.
		var sin_voz := {"Musica": 0.0, "Lluvia": 0.0}
		var con_voz := {"Musica": 0.0, "Voces": 0.0}
		var buenas := 0
		var intentos := 0
		while buenas < REPETIR and intentos < REPETIR * 3:
			intentos += 1
			# Sin charcos: si el agua llega al alargador salta el automático y se corta la música.
			for ch in juego.charcos.duplicate():
				juego._secar(ch)
			# Ni reclamos de la vecina: la medición es larga y con el ruido se pierde la noche.
			juego.ruido = 0.0
			# Que no quede nada en la cola de subtítulos (si no, la línea medida sale tarde).
			var espera := 0.0
			while (not hud._cola.is_empty() or _nivel("Voces") > -50.0) and espera < 20.0:
				await create_timer(0.5).timeout
				espera += 0.5
			await create_timer(1.5).timeout
			var s: Dictionary = await _medir(2.0)
			hud.decir(LINEA[0], LINEA[1], 4.0, false)
			# Se mide desde que la voz empieza de verdad (la línea anterior puede seguir en pantalla).
			var inicio := Time.get_ticks_msec()
			while _nivel("Voces") < -40.0 and Time.get_ticks_msec() - inicio < 8000:
				await process_frame
			var c: Dictionary = await _medir(2.5)
			if c["Voces"] < -40.0 or c["Musica"] < -40.0 or not juego.banda.sonando:
				print("  (%s: se repite: voz %.1f música %.1f sonando %s fase %d)" % [l[0], c["Voces"], c["Musica"], juego.banda.sonando, juego.fase])
				continue  # no alcanzó a sonar la voz (o se cortó la música): se repite
			buenas += 1
			for b in sin_voz:
				sin_voz[b] += s[b] / REPETIR
			for b in con_voz:
				con_voz[b] += c[b] / REPETIR
		if buenas < REPETIR:
			_fallo = true
			print("VOCES N2 FALLÓ: en %s no se pudo medir (%d de %d)" % [l[0], buenas, REPETIR])
			continue
		var dif: float = con_voz["Voces"] - con_voz["Musica"]
		print("%-13s tope %4.1f grito %.2f | sin voz: música %6.1f  lluvia %6.1f | hablando: música %6.1f  voz %6.1f | voz - música %+5.1f dB" % [
			l[0], tope, hud.nivel_grito, sin_voz["Musica"], sin_voz["Lluvia"], con_voz["Musica"], con_voz["Voces"], dif])
		if l[2]:
			lluvia_adentro = maxf(lluvia_adentro if lluvia_adentro != 0.0 else -80.0, sin_voz["Lluvia"])
			if dif < 6.0 or dif > 11.0:
				_fallo = true
				print("VOCES N2 FALLÓ: en %s la voz queda %+.1f dB sobre la música (se espera 6 a 11)" % [l[0], dif])
		elif l[0] in ["vereda", "patio"]:
			lluvia_afuera = maxf(lluvia_afuera if lluvia_afuera != 0.0 else -80.0, sin_voz["Lluvia"])
	print("lluvia: adentro %.1f dB, afuera %.1f dB" % [lluvia_adentro, lluvia_afuera])
	if lluvia_adentro > lluvia_afuera - 6.0:
		_fallo = true
		print("VOCES N2 FALLÓ: la lluvia no suena más apagada adentro")
	print("VOCES N2 OK" if not _fallo else "VOCES N2 FALLÓ (ver arriba)")
	quit(0 if not _fallo else 1)
