extends Area3D

@export var touch_label: String = "Objeto"

var _touch_count: int = 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_touch_count += 1
	if _touch_count == 1:
		print("[Slime] toca: ", touch_label)


func _on_body_exited(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_touch_count = maxi(_touch_count - 1, 0)
