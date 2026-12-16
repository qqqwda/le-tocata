extends Node3D
## Lluvia visible sobre el patio (el recuerdo de 2001). Partículas en GPU: líneas finas que caen
## y salpicaduras en el suelo. Barata: dos GPUParticles3D.

## Solo sobre el patio: la casa (techada) llega hasta z = 0 y las gotas caen un poco hacia +z,
## así que la caja empieza en z = 0,6.
@export var centro := Vector3(-0.5, 0, 8.8)
@export var extension := Vector3(9.0, 0.5, 8.2)


func _ready() -> void:
	var gotas := GPUParticles3D.new()
	gotas.amount = 1800
	gotas.lifetime = 0.9
	gotas.preprocess = 1.0
	gotas.visibility_aabb = AABB(Vector3(-12, -12, -14), Vector3(24, 24, 28))
	gotas.position = centro + Vector3(0, 9.0, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extension
	pm.direction = Vector3(0.08, -1, 0.03)
	pm.spread = 2.0
	pm.initial_velocity_min = 11.0
	pm.initial_velocity_max = 13.0
	pm.gravity = Vector3(0, -6, 0)
	gotas.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.015, 0.45)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.78, 0.85, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	q.material = m
	gotas.draw_pass_1 = q
	add_child(gotas)

	var salpicadura := GPUParticles3D.new()
	salpicadura.amount = 300
	salpicadura.lifetime = 0.25
	salpicadura.position = centro + Vector3(0, 0.05, 0)
	salpicadura.visibility_aabb = AABB(Vector3(-12, -2, -14), Vector3(24, 6, 28))
	var ps := ParticleProcessMaterial.new()
	ps.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ps.emission_box_extents = Vector3(extension.x, 0.0, extension.z)
	ps.direction = Vector3(0, 1, 0)
	ps.spread = 60.0
	ps.initial_velocity_min = 0.6
	ps.initial_velocity_max = 1.2
	ps.gravity = Vector3(0, -9.8, 0)
	salpicadura.process_material = ps
	var b := BoxMesh.new()
	b.size = Vector3(0.03, 0.03, 0.03)
	var mb := StandardMaterial3D.new()
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.albedo_color = Color(0.8, 0.82, 0.88)
	b.material = mb
	salpicadura.draw_pass_1 = b
	add_child(salpicadura)
