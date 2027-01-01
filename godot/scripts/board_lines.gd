class_name BoardLines
extends Control

var pairs: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var origin: Vector2 = get_global_rect().position
	for p in pairs:
		var a = p[0]
		var b = p[1]
		if not is_instance_valid(a) or not is_instance_valid(b):
			continue
		var ra: Rect2 = a.get_global_rect()
		var rb: Rect2 = b.get_global_rect()
		if ra.size.x <= 0.0 or rb.size.x <= 0.0:
			continue
		var p1 := Vector2(ra.position.x + ra.size.x * 0.5, ra.position.y + 8.0) - origin
		var p2 := Vector2(rb.position.x + rb.size.x * 0.5, rb.position.y + 8.0) - origin
		draw_line(p1, p2, UiKit.RED, 3.0, true)
