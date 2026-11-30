# 월드(카메라 3배 확대) 안에 글자를 선명하게 그리는 도우미
# 큰 글자를 1/3 크기로 줄여 그리면, 카메라가 3배 키웠을 때 화면에서 원래 크기로 또렷하게 보임
@tool
class_name WorldText

const FONT := preload("res://ui/ui_font.tres")
const SCALE := 1.0 / 3.0


static func draw(canvas: CanvasItem, center: Vector2, text: String,
		color: Color = Color.WHITE, font_size: int = 22) -> void:
	var width := 600.0
	var pos := Vector2(-width / 2.0, font_size * 0.35)
	canvas.draw_set_transform(center, 0.0, Vector2(SCALE, SCALE))
	canvas.draw_string_outline(FONT, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 6, Color(0, 0, 0, 0.85))
	canvas.draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
	canvas.draw_set_transform(Vector2.ZERO)
