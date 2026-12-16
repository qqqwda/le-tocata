extends RefCounted
## Cuerpo hecho en Blender (tools/personas_blender.py -> modelos/personas/<hombre|mujer>.glb):
## esqueleto, cuerpo con una superficie por zona, cabeza esculpida y clips de animación.
##
## Para no romper nada de asistente.gd, cada hueso tiene su pivote (_cadera, _torso, _brazo_i...)
## en la misma posición: las poses procedurales (hablar, sentarse, tocar, gestos, mirar al
## jugador) mueven los pivotes como antes, y sincronizar() copia esas rotaciones a los huesos.
## Los clips de Blender (caminar, esperar, bailar) se mezclan encima con un peso que sube y baja
## suave. El pelo, los accesorios, la lata y los instrumentos siguen colgados de los pivotes.

const Asistente := preload("res://scripts/demo/asistente.gd")
const SHADER_CUERPO := preload("res://shaders/psx_cuerpo.gdshader")

## Hueso -> pivote de asistente.gd ("" = pivote propio que el código procedural no mueve).
const PIVOTES := {
	"cadera": "_cadera", "torso": "_torso", "pecho": "", "cuello": "_cuello", "cabeza": "_cabeza",
	"brazo_i": "_brazo_i", "codo_i": "_codo_i", "mano_i": "", "brazo_d": "_brazo_d", "codo_d": "_codo_d", "mano_d": "",
	"muslo_i": "_muslo_i", "rodilla_i": "_rodilla_i", "pie_i": "", "muslo_d": "_muslo_d", "rodilla_d": "_rodilla_d", "pie_d": "",
}
## Cuánto manda el clip en cada hueso (el resto lo pone el código): al caminar y esperar, la
## cabeza mira al jugador y a su alrededor.
## Clips donde la cabeza y el cuello los mueve asistente.gd (mirar a Nico, la mirada, asentir).
const CABEZA_LIBRE := ["caminar", "esperar", "esperar_bolsillos", "esperar_brazos", "esperar_chela", "hablar"]
## Segundos de mezcla al pasar de un clip a otro.
const MEZCLA := 0.3
const BAILES := ["bailar_cabecear", "bailar_pogo", "bailar_balanceo"]

static var _escenas := {}
static var _mats := {}
static var _loop_listo := {}

var skel: Skeleton3D
var anim: AnimationPlayer
var cabeza: MeshInstance3D
var cuerpo: MeshInstance3D
## La capucha del polerón (hecha en Blender, sigue al pecho). Se borra si la receta no la lleva.
var capucha: MeshInstance3D
## [indice, pivote, base_padre_inversa, base_propia, es_cabeza]
var _huesos: Array = []
var _peso := 0.0
var _clip := ""
var pivotes := {}


static func ruta(mujer: bool) -> String:
	return "res://modelos/personas/%s.glb" % ("mujer" if mujer else "hombre")


static func disponible(mujer: bool) -> bool:
	return ResourceLoader.exists(ruta(mujer))


static func armar(a, r: Dictionary):
	var m = new()
	m._armar(a, r)
	return m


func _armar(a, r: Dictionary) -> void:
	var archivo := ruta(a.mujer)
	if not _escenas.has(archivo):
		_escenas[archivo] = load(archivo)
	var inst: Node3D = _escenas[archivo].instantiate()
	inst.name = "Modelo"
	a._visual.add_child(inst)
	skel = inst.find_children("*", "Skeleton3D", true, false)[0]
	var anims := inst.find_children("*", "AnimationPlayer", true, false)
	if not anims.is_empty():
		anim = anims[0]
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_clips_en_ciclo(archivo)
	for mi in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.name.ends_with("cabeza"):
			cabeza = mi
		elif mi.name.ends_with("capucha"):
			capucha = mi
		else:
			cuerpo = mi
	_pivotes(a)
	_materiales(a, r)


## Los glb importan los clips sin ciclo: se lo ponemos una vez por archivo.
func _clips_en_ciclo(archivo: String) -> void:
	if _loop_listo.has(archivo):
		return
	_loop_listo[archivo] = true
	for nombre in anim.get_animation_list():
		anim.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR


# ------------------------------------------------------------------ pivotes


func _pivotes(a) -> void:
	# Transformación del esqueleto dentro de _visual (normalmente la identidad).
	var xf := Transform3D.IDENTITY
	var n: Node = skel
	while n != a._visual:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	for i in skel.get_bone_count():
		var nombre := skel.get_bone_name(i)
		var padre := skel.get_bone_parent(i)
		var rest := skel.get_bone_global_rest(i)
		var pv := Node3D.new()
		pv.name = "Pivote_" + nombre
		var cab := xf * rest.origin
		if padre < 0:
			a._visual.add_child(pv)
			pv.position = cab
		else:
			var pp: Node3D = pivotes[padre]
			pp.add_child(pv)
			pv.position = cab - xf * skel.get_bone_global_rest(padre).origin
		pivotes[i] = pv
		var base_padre := Basis.IDENTITY if padre < 0 else skel.get_bone_global_rest(padre).basis
		_huesos.append([i, pv, base_padre.inverse(), rest.basis, nombre in ["cabeza", "cuello"]])
		var campo: String = PIVOTES.get(nombre, "")
		if campo != "":
			a.set(campo, pv)
	a._alto_cadera = a._cadera.position.y
	# La lata de Baltazar en la mano derecha (la misma del cooler).
	var mano_d: Node3D = pivotes[skel.find_bone("mano_d")]
	a._lata = a._pivote(mano_d, Vector3(0, -0.07, 0.03))
	a._cil(a._lata, Vector3.ZERO, 0.03, 0.03, 0.11, a._mat(Color(0.12, 0.16, 0.42)), 8)
	a._cil(a._lata, Vector3(0, 0.01, 0), 0.031, 0.031, 0.035, a._mat(Color(0.9, 0.75, 0.3)), 8)


## Copia los pivotes a los huesos y mezcla el clip `clip` ("" = ninguno).
func sincronizar(clip: String, velocidad_clip: float, delta: float) -> void:
	if anim != null:
		if clip != "" and clip != _clip and anim.has_animation(clip):
			var seguia := _clip != "" and _peso > 0.0
			_clip = clip
			# Si venía de otro clip, se mezclan (sin salto). Los bailes y lo que parte de cero
			# empiezan en un punto al azar, para que la gente no se mueva toda igual.
			anim.play(clip, MEZCLA if seguia else 0.0)
			if not seguia or clip in BAILES:
				anim.seek(randf() * anim.current_animation_length, true)
		var activo := clip != "" and clip == _clip
		_peso = move_toward(_peso, 1.0 if activo else 0.0, delta * 5.0)
		if _peso > 0.0:
			anim.speed_scale = velocidad_clip
			anim.advance(delta)
		elif _clip != "":
			anim.stop()
			_clip = ""
	for h in _huesos:
		var pv: Node3D = h[1]
		# Pose local del hueso = base del padre⁻¹ · pivote · base propia (los pivotes no giran en reposo).
		var pose: Transform3D = Transform3D(h[2]) * pv.transform * Transform3D(h[3])
		var i: int = h[0]
		var w := _peso
		if h[4] and _clip in CABEZA_LIBRE:
			w = 0.0
		if w > 0.0:
			var q := pose.basis.get_rotation_quaternion().slerp(skel.get_bone_pose_rotation(i), w)
			var p := pose.origin.lerp(skel.get_bone_pose_position(i), w)
			skel.set_bone_pose_rotation(i, q)
			skel.set_bone_pose_position(i, p)
			# El pivote sigue al hueso: lo que cuelga de él (pelo, lata, guitarra) va con el cuerpo
			# que se ve. Las poses procedurales parten desde aquí cuando el clip se apaga.
			pv.transform = Transform3D(h[2].inverse()) * Transform3D(Basis(q), p) * Transform3D(h[3].inverse())
		else:
			skel.set_bone_pose_rotation(i, pose.basis.get_rotation_quaternion())
			skel.set_bone_pose_position(i, pose.origin)


# ------------------------------------------------------------------ materiales


func _materiales(a, r: Dictionary) -> void:
	var E = Asistente.Estilo
	var chaq_color: Color = r.chaqueta if r.chaqueta != null else r.color_ropa
	var chaq_tex: String = r.tex_chaq if r.chaqueta != null else r.tex_ropa
	var manga_larga: bool = r.chaqueta != null or not r.manga_corta
	# Zona -> [color, tela]. Mismo orden que ZONAS en tools/personas_blender.py.
	var piel := [r.color_piel, ""]
	var chaq := [chaq_color, chaq_tex]
	var pant := [r.pantalon, r.tex_pant]
	var zonas := {
		"cabeza": piel, "cuello": piel, "torso": chaq, "hombro": chaq,
		"brazo": chaq if manga_larga else piel, "antebrazo": chaq if manga_larga else piel, "mano": piel,
		"pelvis": pant, "muslo": pant, "pierna": pant, "pie": [r.zapato, "tela_cuero"],
	}
	cuerpo.material_override = _mat_cuerpo(zonas, "mujer" if a.mujer else "hombre")
	# Cabeza: la cara de siempre (asistente.gd cambia la expresión con material_override).
	for e in ["normal", "cerrados", "boca"]:
		a._mats_cara.append(a._mat_cara(r.cara, e, "rostro"))
	a._malla_cabeza = cabeza
	cabeza.material_override = a._mats_cara[0]
	cabeza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Lo que no es piel ni zona: cinturón, falda, polera estampada, capucha, mochila, reloj.
	var torso: Node3D = a._torso
	var z_pecho := 0.125 if a.mujer else 0.118
	if r.cinturon:
		var c: MeshInstance3D = a._cil(a._cadera, Vector3(0, 0.02, 0), 0.165, 0.168, 0.035, a._mat(Color(0.05, 0.05, 0.05)), 12)
		c.scale = Vector3(1, 1, 0.66)
		a._caja(a._cadera, Vector3(0, 0.02, 0.112), Vector3(0.05, 0.035, 0.012), a._mat(Color(0.75, 0.75, 0.72)))
	if r.falda != null:
		var largo: float = r.largo_falda
		a._mi(a._cadera, a._malla("falda%.2f" % largo, [[0.05, 0.175, 0.115], [-0.1, 0.2, 0.14], [-largo, 0.23, 0.18]]),
			a._mat(r.falda, r.tex_falda if r.tex_falda != "" else ("tela_algodon" if a.estilo != E.VECINA else "tela_lana")))
	if r.estampado != "":
		var y := 0.29 if a.mujer else 0.3
		var q: MeshInstance3D = a._quad(torso, Vector3(0, y, z_pecho + 0.006), Vector2(0.15, 0.15), a._mat_tex(r.estampado))
		q.rotation.x = -0.06
		if r.chaqueta != null:
			q.scale = Vector3(0.65, 0.65, 1)
	if r.capucha:
		if capucha:
			capucha.material_override = a._mat(chaq_color, chaq_tex)
		for lado in [-1.0, 1.0]:
			a._caja(torso, Vector3(0.045 * lado, 0.36, z_pecho + 0.004), Vector3(0.01, 0.12, 0.01), a._mat(Color(0.85, 0.85, 0.82)))
	if capucha and not r.capucha:
		capucha.queue_free()
		capucha = null
	if r.mochila:
		a._caja(torso, Vector3(0, 0.28, -0.165), Vector3(0.26, 0.32, 0.12), a._mat(r.color_mochila, "tela_algodon"))
	if r.reloj:
		var codo_i: Node3D = a._codo_i
		a._cil(codo_i, Vector3(0, -0.2, 0), 0.036, 0.036, 0.025, a._mat(Color(0.75, 0.75, 0.72)))


const ZONAS := ["cabeza", "cuello", "torso", "hombro", "brazo", "antebrazo", "mano", "pelvis", "muslo", "pierna", "pie"]


## Un material por combinación de colores y telas (las personas con la misma ficha lo comparten).
func _mat_cuerpo(zonas: Dictionary, cuerpo_tipo: String) -> ShaderMaterial:
	var clave := "%s|%s" % [cuerpo_tipo, zonas]
	if _mats.has(clave):
		return _mats[clave]
	var m := ShaderMaterial.new()
	m.shader = SHADER_CUERPO
	m.set_shader_parameter("sombra", load("res://texturas/fuentes/personas/%s_sombra.png" % cuerpo_tipo))
	var colores: Array[Color] = []
	var indices := PackedInt32Array()
	var telas: Array[String] = []
	for z in ZONAS:
		var d: Array = zonas[z]
		colores.append(d[0])
		var tex: String = d[1]
		if tex == "" or not ResourceLoader.exists("res://texturas/gen/%s.png" % tex):
			indices.append(-1)
			continue
		if not tex in telas:
			telas.append(tex)
		indices.append(mini(telas.find(tex), 3))
	for i in mini(telas.size(), 4):
		m.set_shader_parameter("tela_%d" % i, load("res://texturas/gen/%s.png" % telas[i]))
	m.set_shader_parameter("color_zona", colores)
	m.set_shader_parameter("tela_zona", indices)
	_mats[clave] = m
	return m
