extends CharacterBody3D

## Velocidad máxima horizontal del slime (m/s).
@export var move_speed: float = 15.0
## Velocidad vertical aplicada al iniciar un salto (m/s).
@export var jump_velocity: float = 7.5
## Qué tan rápido alcanza [member move_speed] al aceptar input (m/s²).
## Valores altos = reacción inmediata; bajos = arranque suave.
@export var acceleration: float = 15.0
## Desaceleración al soltar input en el suelo (m/s²).
## Valores altos = frena en seco; bajos = desliza como líquido.
@export var friction: float = 38.0

@export_group("Two-blob kinematics")
## Altura local de la canica "cabeza" sobre el centro del CharacterBody3D (m).
## Define dónde flota el punto superior del slime en reposo.
@export var head_height: float = 0.6
## Velocidad con la que la cabeza persigue su posición ideal (sobre el cuerpo).
## Alto = cabeza rígida pegada al personaje; bajo = cabeza laggea detrás.
@export var head_follow: float = 20.0
## Qué tan rápido el "cuerpo" se desliza hacia su ancla (lerp).
## Alto = cuerpo pegado; bajo = cuerpo se arrastra con delay líquido.
@export var body_slip: float = 15.0
## Rigidez del resorte virtual que une el cuerpo con la cabeza.
## Alto = el cuerpo vuelve rápido a su lugar; bajo = rebota como gelatina.
@export var body_spring: float = 10.0
## Amortiguación del resorte cuerpo-cabeza (damping exponencial).
## Alto = sin rebote; bajo = oscilación prolongada.
@export var body_damping: float = 2.0
## Distancia vertical en reposo entre cabeza y cuerpo (m).
## Define el "largo" del slime cuando está quieto.
@export var rest_length: float = 0.52
## Cuánto se arrastra el cuerpo detrás del movimiento horizontal (multiplicador de velocidad).
## Alto = estela/cola larga al moverse; bajo = cuerpo sigue compacto.
@export var trail_from_speed: float = 0.4
## Longitud máxima del arrastre/cola del cuerpo (m).
@export var trail_max: float = 1.35
## Separación máxima permitida entre cabeza y cuerpo (m).
## Si la kinemática intenta separarlos más, se aplica clamp para evitar que el visual se deforme demasiado.
@export var max_stretch: float = 1.75
## Cuánto se inclina la cabeza en función de la aceleración horizontal.
## Crea el efecto de que la cabeza se echa hacia atrás al acelerar y hacia adelante al frenar.
@export var head_lean_from_accel: float = 0.06
## Inclinación máxima de la cabeza por aceleración (m), cap visual.
@export var head_lean_max: float = 0.25

@export_group("Blob look (shader)")
## Radio de la canica interna "cabeza" en espacio local del mesh del blob.
@export var blob_marble_r_head: float = 0.16
## Radio de la canica interna "cuerpo" en espacio local del mesh del blob.
@export var blob_marble_r_body: float = 0.2
## Suavidad del blend (smooth min) entre las dos canicas internas.
## Alto = las canicas se funden en una masa; bajo = se ven como dos esferas unidas por un cuello.
@export var blob_marble_smin_k: float = 0.5
## Radio de la esfera envelope que forma el volumen principal del blob (local).
## Es el "saco" que envuelve las canicas.
@export var blob_envelope_radius: float = 1.02
## Posición del envelope a lo largo del eje canica-canica. 0 = en la cabeza, 1 = en el cuerpo.
## Valores altos cargan el envelope hacia el cuerpo (gota colgante); bajos lo acercan a la cabeza.
@export_range(0.0, 1.0, 0.01) var blob_envelope_body_bias: float = 0.55
## Suavidad del blend entre el envelope y el core de canicas.
## Controla qué tan marcada se ve la transición.
@export var blob_envelope_smin_k: float = 0.48
## Radio del tubo axial que conecta las dos canicas (local).
## Evita que cuando el slime se estira mucho la canica lejana quede "cortada" fuera del envelope.
@export var blob_axis_radius: float = 0.38
## Suavidad del blend entre el tubo axial y el envelope esférico.
@export var blob_axis_smin_k: float = 0.42
## Intensidad global del ripple/ondulación líquida en la superficie del blob.
## 0 = inmóvil; valores altos = superficie muy inestable.
@export var blob_liquid_ripple: float = 0.45
## Velocidad vertical (m/s) a partir de la cual los efectos de "caída libre" alcanzan su máximo.
## Más bajo = los efectos líquidos se disparan con caídas pequeñas.
@export var blob_fall_speed_ref: float = 2.2
## Intensidad del pulso visual al aterrizar desde una caída.
@export var land_pulse: float = 0.3
## Velocidad a la que el pulso de aterrizaje se desvanece (por segundo).
@export var land_decay: float = 14.0

@export_group("Environment response")
## Longitud (m) de los raycasts que detectan paredes/obstáculos alrededor del slime.
@export var env_probe_distance: float = 2
## Distancia (en espacio local del mesh) dentro de la cual un obstáculo influye en los vértices.
@export var env_influence_range: float = 1.3
## Fuerza con la que un obstáculo empuja/deforma los vértices cercanos.
@export var env_push_strength: float = 1.5
## Cuánto se "abulta" lateralmente el blob al apoyarse contra un obstáculo (deformación tangencial).
@export var env_bulge: float = 0.3
## Multiplicador del radio de influencia radial del obstáculo. Alto = el obstáculo afecta vértices más lejanos alrededor del punto de contacto.
@export var env_radial_scale: float = 1.3
## Velocidad de suavizado (EMA) de los datos de obstáculo hacia el shader.
## Alto = reacción instantánea pero con jitter; bajo = transiciones suaves y perezosas.
@export var env_smoothing: float = 10.0
## Número máximo de obstáculos simultáneos procesados (hasta 6).
@export_range(1, 6) var env_max_obstacles: int = 4
## Máscara de capas de colisión que los probes consideran.
@export var env_probe_collision_mask: int = 0xFFFFFFFF
## Si true, el suelo (normales casi verticales) también actúa como obstáculo que deforma el blob. Apágalo si no quieres que el suelo plano afecte al mesh.
@export var env_include_floor: bool = true
## Tope para la longitud total del bulge lateral por vértice.
## Evita que varios obstáculos acumulados (ej. abrazar una columna) hagan crecer el slime.
@export var env_bulge_cap: float = 1.2
## Banda de acople al plano del obstáculo (se multiplica por [member env_influence_range] en el shader).
## Tras el ripple, los vértices dentro de esta franja se atraen al plano del raycast para cerrar huecos frente a suelo/pared.
@export var env_snap_band: float = 1.0
## Intensidad del acople al plano (0 = desactivado, 1 = pegar fuerte dentro de la banda).
@export var env_snap_strength: float = 1.0
## Si true, los planos de obstáculo usan los contactos reales de [method move_and_slide] cuando existen (prioridad sobre el raycast del mismo slot).
## Ajusta el blob al suelo/pared donde la física del [CharacterBody3D] realmente toca.
@export var env_use_physics_slide_contacts: bool = false
## Normal de contacto con este mínimo de alineación con UP se trata como suelo (slot del rayo hacia abajo).
@export var env_floor_normal_min_dot: float = 0.35
## Multiplicador de [member env_push_strength] para contactos físicos (más = deformación más firme contra el plano real).
@export var env_physics_contact_push_scale: float = 1.5
## Con el slime en suelo, mezcla el origen de los raycasts hacia los pies (0 = centro alto, 1 = casi en la base de la esfera).
@export var env_probe_origin_near_feet: float = 0.82

@export_group("Overhang droop")
## Cantidad de probes verticales usados para detectar apoyo (1–8).
## Se distribuyen 4 a lo largo del eje cuerpo↔cabeza y 4 en anillo perpendicular en el punto medio.
@export var droop_probe_count: int = 8
## Radio del anillo perpendicular de probes alrededor del eje cuerpo-cabeza (m).
## Define el "ancho de huella" con el que se detecta el borde de plataformas.
@export var droop_ring_radius: float = 0.28
## Distancia vertical (m) que baja cada raycast para buscar suelo.
## Si la plataforma está muy por debajo del slime, súbelo.
@export var droop_down_distance: float = 1.1
## Radio de influencia (en espacio local del mesh) de cada probe en los vértices cercanos.
## Controla qué tan suave es la transición entre la parte apoyada y la colgante.
@export var droop_influence: float = 5.0
## Cuánto cae (en local) la parte del blob que queda sobre vacío.
## Alto = el slime chorrea más allá del borde; bajo = apenas se nota el colgado.
@export var droop_amount: float = 1.0
## Tope absoluto del desplazamiento descendente por vértice (local).
@export var droop_max: float = 2.0
## Velocidad de suavizado (EMA) del estado de soporte.
## Alto = cambios bruscos al cruzar bordes; bajo = transición fluida al pasar sobre una plataforma.
@export var droop_smoothing: float = 12.0

@export_group("Floor / collision alignment")
## Si true, baja el blob visual (SDF) para que su base aproximada coincida con la base de la esfera de colisión.
## Evita el efecto de "esfera invisible pegada al suelo y gelatina flotando arriba".
@export var blob_align_visual_to_floor: bool = true
## Velocidad con la que la corrección vertical alcanza el valor deseado (por segundo).
@export var blob_align_smoothing: float = 18.0
## Tope de la corrección vertical en metros (espacio mundo). Protege contra saltos raros si la estimación falla.
@export var blob_align_max_world: float = 0.65
## Si true y hay contactos de suelo en [method move_and_slide], la referencia de suelo para alinear el blob usa la altura media de esos puntos (mejor al aplastarse que solo la esfera).
@export var blob_align_use_slide_floor: bool = true

@export_group("Visual blob nudge")
## Si true, cada [method _physics_process] (tras [method move_and_slide]) llama a [method nudge_blob_visual_toward_slide_contacts] cuando hay contactos.
@export var blob_visual_auto_nudge_from_slides: bool = false
## Tamaño máximo del empuje del SDF hacia los obstáculos (metros en mundo) por llamada a [method nudge_blob_visual_toward_slide_contacts].
@export var visual_contact_nudge_max_world: float = 0.12
## Qué tan rápido el offset visual alcanza el objetivo (por segundo; se usa como factor de lerp).
@export var visual_contact_nudge_smoothing: float = 16.0
## Velocidad a la que el objetivo de nudge vuelve a cero si no se renueva (metros/s en mundo).
@export var visual_contact_nudge_decay: float = 8.0

const _MAX_OBS := 6
const _MAX_SUPPORTS := 8

@onready var blob_mesh: MeshInstance3D = $BlobMesh
@onready var _collision_shape: CollisionShape3D = $CollisionShape3D

var _blob_mat: ShaderMaterial
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _was_on_floor: bool = true
var _land_impulse: float = 0.0

var _head_world: Vector3
var _body_world: Vector3
var _body_vel: Vector3 = Vector3.ZERO
var _prev_velocity: Vector3 = Vector3.ZERO

var _obs_pos_r: PackedColorArray = PackedColorArray()
var _obs_norm_push: PackedColorArray = PackedColorArray()
var _obs_count: int = 0

var _support_probes: PackedColorArray = PackedColorArray()

var _probe_dirs: PackedVector3Array = PackedVector3Array()

## Corrección vertical en metros (mundo): baja cabeza/cuerpo solo al pasar a [method to_local] del shader.
var _floor_align_world: float = 0.0

## Offset en mundo aplicado a cabeza/cuerpo al pintar el blob (acerca todo el visual hacia el contacto).
var _blob_visual_nudge_world: Vector3 = Vector3.ZERO
## Objetivo suavizado del nudge (mundo); lo rellena [method nudge_blob_visual_toward_slide_contacts].
var _blob_visual_nudge_target_world: Vector3 = Vector3.ZERO


func _ready() -> void:
	_blob_mat = blob_mesh.material_override as ShaderMaterial
	_push_blob_static_uniforms()

	var p := global_position
	_head_world = p + Vector3(0.0, head_height, 0.0)
	_body_world = p + Vector3(0.0, head_height - rest_length, 0.0)

	_probe_dirs = PackedVector3Array([
		Vector3(0, -1, 0),
		Vector3(1, 0, 0),
		Vector3(-1, 0, 0),
		Vector3(0, 0, 1),
		Vector3(0, 0, -1),
		Vector3(0, 1, 0),
	])

	_obs_pos_r.resize(_MAX_OBS)
	_obs_norm_push.resize(_MAX_OBS)
	for i in _MAX_OBS:
		_obs_pos_r[i] = Color(0.0, 0.0, 0.0, 0.0)
		_obs_norm_push[i] = Color(0.0, 0.0, 0.0, 0.0)

	_support_probes.resize(_MAX_SUPPORTS)
	for i in _MAX_SUPPORTS:
		_support_probes[i] = Color(0.0, 0.0, 0.0, 0.0)


func _push_blob_static_uniforms() -> void:
	if _blob_mat == null:
		return
	_blob_mat.set_shader_parameter("r_head", blob_marble_r_head)
	_blob_mat.set_shader_parameter("r_body", blob_marble_r_body)
	_blob_mat.set_shader_parameter("smin_k", blob_marble_smin_k)
	_blob_mat.set_shader_parameter("envelope_radius", blob_envelope_radius)
	_blob_mat.set_shader_parameter("envelope_bias", blob_envelope_body_bias)
	_blob_mat.set_shader_parameter("envelope_smin_k", blob_envelope_smin_k)
	_blob_mat.set_shader_parameter("axis_radius", blob_axis_radius)
	_blob_mat.set_shader_parameter("axis_smin_k", blob_axis_smin_k)
	_blob_mat.set_shader_parameter("liquid_ripple", blob_liquid_ripple)
	_blob_mat.set_shader_parameter("obstacle_bulge", env_bulge)
	_blob_mat.set_shader_parameter("obstacle_radial_scale", env_radial_scale)
	_blob_mat.set_shader_parameter("obstacle_max_bulge", env_bulge_cap)
	_blob_mat.set_shader_parameter("obstacle_snap_band", env_snap_band)
	_blob_mat.set_shader_parameter("obstacle_snap_strength", env_snap_strength)
	_blob_mat.set_shader_parameter("support_droop", droop_amount)
	_blob_mat.set_shader_parameter("support_droop_max", droop_max)


func _physics_process(delta: float) -> void:
	var on_floor_before := is_on_floor()
	var prev_vel_y := velocity.y

	var input_x := Input.get_axis("move_left", "move_right")
	var input_z := Input.get_axis("move_forward", "move_back")
	var direction := _camera_plane_move_vector(input_x, input_z)

	var target_vel_x := direction.x * move_speed
	var target_vel_z := direction.z * move_speed

	velocity.x = move_toward(velocity.x, target_vel_x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_vel_z, acceleration * delta)

	if direction.length() < 0.01:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)

	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity
	else:
		velocity.y -= gravity * delta

	move_and_slide()

	if is_on_floor() and not on_floor_before:
		var impact := clampf(absf(prev_vel_y) * 0.05, 0.0, 1.0)
		_land_impulse = maxf(_land_impulse, impact * land_pulse)

	_update_blob_kinematics(delta)
	_update_environment_probes(delta)
	_update_support_probes(delta)
	_update_floor_visual_alignment(delta)

	_blob_visual_nudge_target_world = _blob_visual_nudge_target_world.move_toward(
		Vector3.ZERO,
		visual_contact_nudge_decay * delta
	)
	if blob_visual_auto_nudge_from_slides:
		nudge_blob_visual_toward_slide_contacts(1.0)
	var nsm := clampf(visual_contact_nudge_smoothing * delta, 0.0, 1.0)
	_blob_visual_nudge_world = _blob_visual_nudge_world.lerp(_blob_visual_nudge_target_world, nsm)

	_prev_velocity = velocity
	_was_on_floor = is_on_floor()


func _update_blob_kinematics(delta: float) -> void:
	var base := global_position
	var vel_h := Vector3(velocity.x, 0.0, velocity.z)
	var speed_h := vel_h.length()
	var dir_h := vel_h / speed_h if speed_h > 0.08 else Vector3.ZERO

	var accel_h := Vector3(
		(velocity.x - _prev_velocity.x) / maxf(delta, 1e-5),
		0.0,
		(velocity.z - _prev_velocity.z) / maxf(delta, 1e-5)
	)
	var lean := accel_h * head_lean_from_accel
	if lean.length() > head_lean_max:
		lean = lean.normalized() * head_lean_max

	var ideal_head := base + Vector3(0.0, head_height, 0.0)
	if speed_h > 0.08:
		ideal_head += dir_h * minf(speed_h * 0.05, 0.16)
	ideal_head += lean

	var head_t := clampf(head_follow * delta, 0.0, 1.0)
	_head_world = _head_world.lerp(ideal_head, head_t)

	var trail := Vector3.ZERO
	if speed_h > 0.08:
		trail = dir_h * minf(speed_h * trail_from_speed, trail_max)

	var anchor_body := _head_world - Vector3(0.0, rest_length, 0.0) - trail - lean * 0.6
	var to_anchor := anchor_body - _body_world
	_body_vel += to_anchor * body_spring * delta
	_body_vel *= exp(-body_damping * delta)
	_body_world += _body_vel * delta

	var slip_t := clampf(body_slip * delta, 0.0, 0.8)
	_body_world = _body_world.lerp(anchor_body, slip_t)

	var to_head := _head_world - _body_world
	var dist := to_head.length()
	if dist > max_stretch and dist > 0.001:
		var dir := to_head / dist
		_body_world = _head_world - dir * max_stretch
		_body_vel = _body_vel.slide(dir)

	_land_impulse = move_toward(_land_impulse, 0.0, land_decay * delta)


func _blob_world_vertical_scale() -> float:
	var scl := global_transform.basis.get_scale()
	return maxf(maxf(absf(scl.x), absf(scl.y)), absf(scl.z))


func _collision_sphere_radius_world() -> float:
	if _collision_shape == null or not (_collision_shape.shape is SphereShape3D):
		return 0.0
	var sp := _collision_shape.shape as SphereShape3D
	var sc := _collision_shape.global_transform.basis.get_scale()
	return sp.radius * maxf(maxf(absf(sc.x), absf(sc.y)), absf(sc.z))


func _collision_support_center_world() -> Vector3:
	if _collision_shape != null:
		return _collision_shape.global_position
	return global_position


func _obstacle_slot_for_slide_normal(n: Vector3) -> int:
	var u := n.normalized()
	if u.dot(Vector3.UP) > env_floor_normal_min_dot:
		return 0
	if u.dot(Vector3.UP) < -0.55:
		return 5
	var best_i := 1
	var best_d := -1.0
	for j in range(1, 5):
		var dd := _probe_dirs[j].dot(-u)
		if dd > best_d:
			best_d = dd
			best_i = j
	if best_d < 0.2:
		return -1
	return best_i


func _floor_surface_y_from_slides() -> float:
	if not is_on_floor():
		return -1e9
	var sum := 0.0
	var cnt := 0
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var fn := c.get_normal()
		if fn.dot(Vector3.UP) < env_floor_normal_min_dot:
			continue
		sum += c.get_position().y
		cnt += 1
	if cnt == 0:
		return -1e9
	return sum / float(cnt)


func _floor_visual_bottom_world() -> float:
	var sv := _blob_world_vertical_scale()
	var head_rw := blob_marble_r_head * sv
	var body_rw := blob_marble_r_body * sv
	var env_rw := blob_envelope_radius * sv
	var axis_rw := blob_axis_radius * sv * 1.2
	var env_y := lerpf(_head_world.y, _body_world.y, blob_envelope_body_bias)
	var env_bottom := env_y - env_rw
	var marbles_bottom := minf(_head_world.y - head_rw, _body_world.y - body_rw)
	var axis_bottom := minf(_head_world.y, _body_world.y) - axis_rw
	return minf(env_bottom, minf(marbles_bottom, axis_bottom))


func _update_floor_visual_alignment(delta: float) -> void:
	var smooth_t := clampf(blob_align_smoothing * delta, 0.0, 1.0)
	if not blob_align_visual_to_floor:
		_floor_align_world = lerpf(_floor_align_world, 0.0, smooth_t)
		return
	if _collision_shape == null or not (_collision_shape.shape is SphereShape3D):
		_floor_align_world = lerpf(_floor_align_world, 0.0, smooth_t)
		return

	var R := _collision_sphere_radius_world()
	if R <= 1e-5:
		_floor_align_world = lerpf(_floor_align_world, 0.0, smooth_t)
		return

	var phys_bottom := _collision_support_center_world().y - R
	if blob_align_use_slide_floor and is_on_floor():
		var fy := _floor_surface_y_from_slides()
		if fy > -1e8:
			phys_bottom = fy
	var visual_bottom := _floor_visual_bottom_world()
	var miss := visual_bottom - phys_bottom
	var target := 0.0
	if is_on_floor() and miss > 0.0:
		target = minf(miss, blob_align_max_world)

	_floor_align_world = lerpf(_floor_align_world, target, smooth_t)


func _update_environment_probes(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	if space == null:
		return

	var origin := global_position + Vector3(0.0, head_height * 0.5, 0.0)
	var R := 0.0
	if _collision_shape != null and _collision_shape.shape is SphereShape3D:
		R = _collision_sphere_radius_world()
	if is_on_floor() and R > 1e-5:
		var feet_y := _collision_support_center_world().y - R
		origin.y = lerpf(origin.y, feet_y + R * 0.1, clampf(env_probe_origin_near_feet, 0.0, 1.0))

	var excl: Array[RID] = [get_rid()]
	var smooth_t := clampf(env_smoothing * delta, 0.0, 1.0)
	var local_basis_inv := blob_mesh.global_transform.basis.orthonormalized().inverse()

	var limit := mini(env_max_obstacles, mini(_MAX_OBS, _probe_dirs.size()))

	var t_pr := PackedColorArray()
	var t_np := PackedColorArray()
	t_pr.resize(_MAX_OBS)
	t_np.resize(_MAX_OBS)
	for j in _MAX_OBS:
		t_pr[j] = Color(0.0, 0.0, 0.0, 0.0)
		t_np[j] = Color(0.0, 0.0, 0.0, 0.0)

	for i in _MAX_OBS:
		if i < limit:
			var d: Vector3 = _probe_dirs[i]
			var to := origin + d * env_probe_distance
			var q := PhysicsRayQueryParameters3D.create(origin, to, env_probe_collision_mask, excl)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var keep := true
				if not env_include_floor and hit.has("normal"):
					var nrm: Vector3 = hit["normal"]
					if nrm.dot(Vector3.UP) > 0.85:
						keep = false
				if keep:
					var wp: Vector3 = hit.get("position", origin)
					var wn: Vector3 = hit.get("normal", -d)
					var lp := blob_mesh.to_local(wp)
					var ln := (local_basis_inv * wn).normalized()
					t_pr[i] = Color(lp.x, lp.y, lp.z, env_influence_range)
					t_np[i] = Color(ln.x, ln.y, ln.z, env_push_strength)

	if env_use_physics_slide_contacts:
		var best_score := PackedFloat32Array()
		best_score.resize(_MAX_OBS)
		for j in _MAX_OBS:
			best_score[j] = -1.0
		for si in get_slide_collision_count():
			var col := get_slide_collision(si)
			var wn: Vector3 = col.get_normal()
			if wn.length_squared() < 1e-8:
				continue
			wn = wn.normalized()
			var slot := _obstacle_slot_for_slide_normal(wn)
			if slot < 0 or slot >= limit:
				continue
			var wp: Vector3 = col.get_position()
			var score := col.get_depth()
			if score <= 1e-5:
				score = 1.0 / maxf(global_position.distance_squared_to(wp), 1e-5)
			if best_score[slot] >= score:
				continue
			best_score[slot] = score
			var lp2 := blob_mesh.to_local(wp)
			var ln2 := (local_basis_inv * wn).normalized()
			t_pr[slot] = Color(lp2.x, lp2.y, lp2.z, env_influence_range)
			var push := minf(env_push_strength * env_physics_contact_push_scale, 3.0)
			t_np[slot] = Color(ln2.x, ln2.y, ln2.z, push)

	for i in _MAX_OBS:
		_obs_pos_r[i] = _lerp_color(_obs_pos_r[i], t_pr[i], smooth_t)
		_obs_norm_push[i] = _lerp_color(_obs_norm_push[i], t_np[i], smooth_t)

	_obs_count = _MAX_OBS


func _update_support_probes(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	if space == null:
		return

	var excl: Array[RID] = [get_rid()]
	var smooth_t := clampf(droop_smoothing * delta, 0.0, 1.0)

	var axis := _head_world - _body_world
	var axis_len := axis.length()
	var axis_dir: Vector3 = Vector3.UP
	if axis_len > 0.01:
		axis_dir = axis / axis_len

	var perp1: Vector3
	if absf(axis_dir.dot(Vector3.UP)) > 0.9:
		perp1 = Vector3.RIGHT
	else:
		perp1 = axis_dir.cross(Vector3.UP).normalized()
	var perp2 := axis_dir.cross(perp1).normalized()

	var mid := (_body_world + _head_world) * 0.5
	var r := droop_ring_radius

	var probes: Array[Vector3] = [
		_body_world,
		_body_world.lerp(_head_world, 1.0 / 3.0),
		_body_world.lerp(_head_world, 2.0 / 3.0),
		_head_world,
		mid + perp1 * r,
		mid - perp1 * r,
		mid + perp2 * r,
		mid - perp2 * r,
	]

	var limit := clampi(droop_probe_count, 1, _MAX_SUPPORTS)

	for i in _MAX_SUPPORTS:
		var target := Color(0.0, 0.0, 0.0, 0.0)
		if i < limit:
			var probe_world: Vector3 = probes[i]
			var to := probe_world + Vector3(0.0, -droop_down_distance, 0.0)
			var q := PhysicsRayQueryParameters3D.create(
				probe_world, to, env_probe_collision_mask, excl
			)
			var hit := space.intersect_ray(q)
			var support := 0.0
			if not hit.is_empty():
				support = 1.0
			var lp := blob_mesh.to_local(probe_world)
			target = Color(lp.x, lp.z, support, droop_influence)

		var cur: Color = _support_probes[i]
		_support_probes[i] = _lerp_color(cur, target, smooth_t)


func _lerp_color(a: Color, b: Color, t: float) -> Color:
	return Color(
		lerpf(a.r, b.r, t),
		lerpf(a.g, b.g, t),
		lerpf(a.b, b.b, t),
		lerpf(a.a, b.a, t)
	)


## Movimiento horizontal relativo a la cámara 3D activa (W = hacia donde mira la cámara).
func _camera_plane_move_vector(input_x: float, input_z: float) -> Vector3:
	var raw := Vector3(input_x, 0.0, input_z)
	if raw.length() < 0.001:
		return Vector3.ZERO

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		if raw.length() > 1.0:
			return raw.normalized()
		return raw

	var b := cam.global_transform.basis
	var forward := (-b.z).slide(Vector3.UP)
	var right := b.x.slide(Vector3.UP)
	if forward.length_squared() < 1e-8:
		forward = Vector3(0.0, 0.0, -1.0)
	else:
		forward = forward.normalized()
	if right.length_squared() < 1e-8:
		right = Vector3(1.0, 0.0, 0.0)
	else:
		right = right.normalized()

	# get_axis devuelve input_z negativo con W; restar alinea W con -Z de la cámara (hacia adelante).
	var dir := right * input_x - forward * input_z
	if dir.length() > 1.0:
		return dir.normalized()
	if dir.length() < 0.001:
		return Vector3.ZERO
	return dir


## Acerca el blob visual **entero** (SDF cabeza + cuerpo) hacia los contactos actuales de [method move_and_slide].
## La dirección es la media de **-normal** de cada contacto (hacia el interior del obstáculo / pegar al suelo).
## No mueve la física del [CharacterBody3D]; solo el desplazamiento que se pasa al shader.
## [param strength_scale] escala la magnitud (típico 0–2). Sin contactos no hace nada.
func nudge_blob_visual_toward_slide_contacts(strength_scale: float = 1.0) -> void:
	if get_slide_collision_count() == 0:
		return
	var sum_in := Vector3.ZERO
	for i in get_slide_collision_count():
		sum_in += -get_slide_collision(i).get_normal()
	if sum_in.length_squared() < 1e-12:
		return
	var dir := sum_in.normalized()
	var mag := visual_contact_nudge_max_world * clampf(strength_scale, 0.0, 10.0)
	_blob_visual_nudge_target_world = dir * mag


func _process(_delta: float) -> void:
	if _blob_mat == null:
		return

	_push_blob_static_uniforms()
	var offset := _blob_visual_nudge_world + Vector3(0.0, -_floor_align_world, 0.0)
	_blob_mat.set_shader_parameter("head_local", to_local(_head_world + offset))
	_blob_mat.set_shader_parameter("body_local", to_local(_body_world + offset))

	_blob_mat.set_shader_parameter("obstacle_count", _obs_count)
	_blob_mat.set_shader_parameter("obstacle_pos_r", _obs_pos_r)
	_blob_mat.set_shader_parameter("obstacle_normal_push", _obs_norm_push)
	_blob_mat.set_shader_parameter("support_probes", _support_probes)

	var speed_h := Vector3(velocity.x, 0.0, velocity.z).length()
	var motion_h := clampf(speed_h / maxf(move_speed, 0.01), 0.0, 1.0)
	var fall_q := clampf(absf(velocity.y) / maxf(blob_fall_speed_ref, 0.05), 0.0, 1.0)
	var motion := clampf(maxf(motion_h, fall_q * 0.98), 0.0, 1.0)
	var wobble := clampf(
		speed_h * 0.04 + fall_q * 0.72 + _land_impulse * 0.85,
		0.0,
		1.0
	)
	_blob_mat.set_shader_parameter("motion", motion)
	_blob_mat.set_shader_parameter("wobble", wobble)
	_blob_mat.set_shader_parameter("impact_pulse", clampf(_land_impulse, 0.0, 1.0))
