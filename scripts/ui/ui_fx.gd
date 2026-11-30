# 화면 연출 도우미
class_name UiFx


## 창이 살짝 작은 상태에서 커지며 나타나는 효과
static func pop_in(control: Control, duration: float = 0.18) -> void:
	control.modulate.a = 0.0
	control.scale = Vector2(0.95, 0.95)
	await control.get_tree().process_frame          # 크기가 정해진 뒤 가운데를 기준으로
	control.pivot_offset = control.size / 2.0
	var tween := control.create_tween().set_parallel()
	tween.tween_property(control, "modulate:a", 1.0, duration)
	tween.tween_property(control, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 버튼에 마우스를 올리면 살짝 커지는 효과
static func hover_grow(button: Control, amount: float = 1.05) -> void:
	button.mouse_entered.connect(func():
		button.pivot_offset = button.size / 2.0
		button.create_tween().tween_property(button, "scale", Vector2(amount, amount), 0.1))
	button.mouse_exited.connect(func():
		button.create_tween().tween_property(button, "scale", Vector2.ONE, 0.1))
