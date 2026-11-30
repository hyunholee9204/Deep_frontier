# 대화창 왼쪽의 얼굴 그림: 말하는 사람의 앞모습(머리~어깨)을 크게 확대해서 보여줌
# 글자가 나오는 동안(talking) 입이 움직이고, 가끔 눈을 깜빡임
class_name DialoguePortrait
extends Control

var look := {}
var talking := false

var _figure := _Figure.new()
var _frame := _Frame.new()


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figure)
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	resized.connect(_place)


func _place() -> void:
	var s := size.y / 21.0
	_figure.scale = Vector2(s, s)
	_figure.position = Vector2(size.x / 2.0, size.y / 2.0 + 15.5 * s)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_figure.look = look
	_figure.talking = talking
	_figure.queue_redraw()


func _draw() -> void:
	# 배경: 은은한 보랏빛 저녁 하늘 + 얼굴 뒤 밝은 빛
	var top := Color(0.42, 0.36, 0.55)
	var bottom := Color(0.2, 0.16, 0.24)
	for i in 10:
		draw_rect(Rect2(0, size.y * i / 10.0, size.x, size.y / 10.0 + 1), top.lerp(bottom, i / 9.0))
	draw_circle(size / 2.0 + Vector2(0, -size.y * 0.08), size.x * 0.36, Color(1, 0.9, 0.7, 0.12))


class _Figure extends Node2D:
	var look := {}
	var talking := false

	func _draw() -> void:
		if look.is_empty():
			return
		var t := Time.get_ticks_msec() / 1000.0
		TopDownLook.draw_person(self, look, TopDownLook.Dir.DOWN, 0.0)
		var hy := -23.0
		var skin: Color = look["skin"]
		var eye := Color(0.1, 0.08, 0.08)
		if fmod(t, 3.7) < 0.13:                       # 눈 깜빡임
			draw_rect(Rect2(-2.8, hy + 4.5, 1.3, 2), skin)
			draw_rect(Rect2(1.5, hy + 4.5, 1.3, 2), skin)
			draw_rect(Rect2(-2.8, hy + 5.8, 1.3, 0.5), eye)
			draw_rect(Rect2(1.5, hy + 5.8, 1.3, 0.5), eye)
		var open := talking and fmod(t * 7.0, 2.0) < 1.0
		var mouth := Color(0.45, 0.18, 0.16)
		if look.get("beard", false):
			if open:
				draw_rect(Rect2(-1, hy + 8.3, 2, 1.0), mouth)
		elif open:
			draw_rect(Rect2(-1, hy + 7.8, 2, 1.4), mouth)
		else:
			draw_rect(Rect2(-1, hy + 8.2, 2, 0.5), skin.darkened(0.3))


class _Frame extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r.grow(-1.5), Color(0.78, 0.6, 0.32), false, 3.0)
		draw_rect(r.grow(-4.5), Color(0, 0, 0, 0.35), false, 1.5)
		for p in [Vector2(5, 5), Vector2(size.x - 5, 5), Vector2(5, size.y - 5), Vector2(size.x - 5, size.y - 5)]:
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(1, 0.85, 0.45))
