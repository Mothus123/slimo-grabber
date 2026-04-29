extends Node3D

## Nodo objetivo que la cámara debe seguir y orbitar.
@export var target_path: NodePath = NodePath()
## Offset inicial respecto al objetivo. Define la distancia y el ángulo
## iniciales de la cámara (se convierten a yaw/pitch/distance al iniciar).
@export var offset: Vector3 = Vector3(0.0, 5.0, 11.0)
## Altura (sobre el objetivo) hacia la que apunta la cámara.
@export var look_height: float = 0.5
## Suavizado del seguimiento de posición (alto = cámara rígida, bajo = laggy).
@export var smooth: float = 9.0

@export_group("Orbit (right-click drag)")
## Botón del mouse usado para arrastrar y orbitar la cámara.
@export var drag_button: MouseButton = MOUSE_BUTTON_RIGHT
## Sensibilidad horizontal (yaw) en radianes por pixel de movimiento del mouse.
@export var yaw_sensitivity: float = 0.006
## Sensibilidad vertical (pitch) en radianes por pixel de movimiento del mouse.
@export var pitch_sensitivity: float = 0.005
## Invierte el eje Y del drag (estilo DCC vs estilo videojuego).
@export var invert_y: bool = false
## Límite inferior del pitch en grados (evita pasar por debajo del suelo).
@export var pitch_min_deg: float = -15.0
## Límite superior del pitch en grados (evita mirar desde arriba completamente vertical).
@export var pitch_max_deg: float = 80.0
## Si true, oculta el cursor mientras se arrastra (modo captura).
@export var capture_mouse_while_dragging: bool = true

@export_group("Zoom (mouse wheel)")
## Distancia mínima al objetivo (se multiplica la distancia base).
@export var zoom_min: float = 0.42
## Distancia máxima al objetivo.
@export var zoom_max: float = 2.6
## Paso del zoom por tick de rueda.
@export var zoom_step: float = 0.09

@onready var _camera: Camera3D = $Camera3D
var _target: Node3D

var _base_distance: float = 1.0
var _yaw: float = 0.0
var _pitch: float = 0.0
var _zoom: float = 1.0
var _dragging: bool = false


func _ready() -> void:
	_target = get_node_or_null(target_path) as Node3D

	_base_distance = maxf(offset.length(), 0.001)
	_yaw = atan2(offset.x, offset.z)
	var horiz := Vector2(offset.x, offset.z).length()
	_pitch = atan2(offset.y, horiz)
	_pitch = clampf(_pitch, deg_to_rad(pitch_min_deg), deg_to_rad(pitch_max_deg))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == drag_button:
			_dragging = event.pressed
			if capture_mouse_while_dragging:
				Input.mouse_mode = (
					Input.MOUSE_MODE_CAPTURED if _dragging else Input.MOUSE_MODE_VISIBLE
				)
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = clampf(_zoom - zoom_step, zoom_min, zoom_max)
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom + zoom_step, zoom_min, zoom_max)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var rel: Vector2 = event.relative
		_yaw -= rel.x * yaw_sensitivity
		var dy := rel.y * pitch_sensitivity
		if invert_y:
			dy = -dy
		_pitch = clampf(
			_pitch + dy,
			deg_to_rad(pitch_min_deg),
			deg_to_rad(pitch_max_deg)
		)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _dragging:
		_dragging = false
		if capture_mouse_while_dragging:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if _target == null:
		return

	var dist := _base_distance * _zoom
	var cp := cos(_pitch)
	var dir := Vector3(sin(_yaw) * cp, sin(_pitch), cos(_yaw) * cp)
	var desired := _target.global_position + dir * dist

	global_position = global_position.lerp(desired, clampf(smooth * delta, 0.0, 1.0))

	var look_at_point := _target.global_position + Vector3(0.0, look_height, 0.0)
	if _camera != null:
		_camera.look_at(look_at_point, Vector3.UP)
