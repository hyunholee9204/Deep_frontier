# 건축 부지에서 블록 놓기 / 부수기
# - 마우스 왼쪽: 손에 든 건축 블록을 놓음 (누른 채 끌면 지나간 칸에 쭉 놓임)
# - 마우스 오른쪽 (또는 블록이 아닌 걸 들고 왼쪽): 즉시 부숨, 블록은 그대로 돌려받음
# - 마우스 휠 클릭: 가리킨 블록을 집어 손에 듦 (가지고 있을 때)
# 범위 제한 없이 화면 어디든 가능. 놓는 층은 건축 부지의 layer (X 키로 바꿈)
extends Node2D

@export var area: Node2D

const NO_CELL := Vector2i(-99999, -99999)

var _cell := NO_CELL
var _last_cell := NO_CELL
var _sound_cooldown := 0.0
var _object_done := false       # 한 번 누를 때 설비는 하나만 설치/회수


func _ready() -> void:
	z_index = 20


func _process(delta: float) -> void:
	_sound_cooldown -= delta
	_cell = area.front.local_to_map(area.front.to_local(get_global_mouse_position()))
	var acting := Game.can_act() and get_viewport().gui_get_hovered_control() == null
	var held := Game.held_item()
	var left := acting and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var right := acting and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)

	if left and _holding_object():
		if not _object_done and area.place_object(_cell):
			_sound("place")
		_object_done = true
	elif left and _holding_block():
		_along_line(func(c: Vector2i): _place(c, held))
	elif right or left:
		_along_line(_erase)
	else:
		_last_cell = NO_CELL
		_object_done = false
	queue_redraw()


func _holding_object() -> bool:
	return Game.held_item() == Game.FURNACE_ITEM and Game.get_count(Game.FURNACE_ITEM) > 0


func _holding_block() -> bool:
	var held := Game.held_item()
	return BuildBlocks.has_name(held) and Game.get_count(held) > 0


# 지난 프레임 칸부터 지금 칸까지 선을 따라 모두 처리 (빠르게 끌어도 빈틈 없음)
func _along_line(action: Callable) -> void:
	var from := _cell if _last_cell == NO_CELL else _last_cell
	var steps := maxi(absi(_cell.x - from.x), absi(_cell.y - from.y))
	for i in steps + 1:
		var t := 0.0 if steps == 0 else float(i) / steps
		action.call(Vector2i(roundi(lerpf(from.x, _cell.x, t)), roundi(lerpf(from.y, _cell.y, t))))
	_last_cell = _cell


func _place(cell: Vector2i, block_name: String) -> void:
	if not area.in_bounds(cell) or area.get_block(area.layer, cell) >= 0:
		return
	if area.layer == 0 and area.object_at(cell) != "":      # 설비가 있는 칸
		return
	var id := BuildBlocks.id_of(block_name)
	if area.layer == 0 and BuildBlocks.is_solid(id) and not area.player.fly_mode and area.overlaps_player(cell):
		return
	if not Game.remove_item(block_name, 1):
		return
	area.set_block(area.layer, cell, id)
	_sound("place")


func _erase(cell: Vector2i) -> void:
	if not area.in_bounds(cell):
		return
	var object_key: String = area.object_at(cell)
	if object_key != "" and area.layer == 0:
		if not _object_done:
			_object_done = true
			if area.remove_object(object_key):
				_sound("hit_dirt")
		return
	var id: int = area.get_block(area.layer, cell)
	if id < 0:
		return
	area.set_block(area.layer, cell, -1)
	Game.add_item(BuildBlocks.get_info(id)["name"], 1)       # 부순 블록은 그대로 돌려받음
	_sound("hit_dirt")


func _sound(sound: String) -> void:
	if _sound_cooldown <= 0.0:              # 끌면서 칠할 때 소리가 너무 겹치지 않게
		Sound.play(sound, 1.0, -4.0)
		_sound_cooldown = 0.05


func _unhandled_input(event: InputEvent) -> void:
	# 휠 클릭: 가리킨 블록 집기 (앞 층 먼저)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
		var id: int = area.get_block(0, _cell)
		if id < 0:
			id = area.get_block(1, _cell)
		if id < 0:
			return
		var block_name: String = BuildBlocks.get_info(id)["name"]
		if Game.get_count(block_name) > 0:
			Game.set_hotbar_slot(Game.selected_slot, block_name)
		elif Game.hud:
			Game.hud.show_toast("%s 가지고 있지 않아요 (건축 자재점에서 구입)" % Game.josa(block_name, "을", "를"), Color(1, 0.7, 0.5))
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if _cell == NO_CELL or not area.in_bounds(_cell):
		return
	var t := BuildBlocks.TILE
	var rect := Rect2(to_local(Vector2(_cell) * t), Vector2(t, t))
	var back_layer: bool = area.layer == 1
	var held := Game.held_item()
	if _holding_object():        # 설비 설치 미리보기 (2x2)
		var ok: bool = area.can_place_object(_cell)
		var box := Rect2(to_local(Vector2(_cell + Vector2i(0, -1)) * t), Vector2(t * 2, t * 2))
		draw_rect(box, Color(0.4, 1, 0.5, 0.18) if ok else Color(1, 0.3, 0.3, 0.2))
		draw_rect(box, Color(0.5, 1, 0.6, 0.9) if ok else Color(1, 0.35, 0.35, 0.9), false, 1.0)
		ItemIcon.draw_material(self, box.grow(-6), Game.FURNACE_ITEM)
		return
	if _holding_block() and area.get_block(area.layer, _cell) < 0:
		var id := BuildBlocks.id_of(held)
		draw_texture_rect_region(BuildBlocks.texture(), rect, BuildBlocks.region(id),
			Color(0.65, 0.65, 0.75, 0.55) if back_layer else Color(1, 1, 1, 0.55))
	draw_rect(rect, Color(0.6, 0.8, 1, 0.9) if back_layer else Color(1, 1, 1, 0.9), false, 1.0)
