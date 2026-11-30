# 화면 오른쪽 위 원형 미니맵
# 현재 장면이 minimap_data()로 지도 이미지를 주면, 캐릭터를 가운데 두고 원 모양으로 잘라서 그림
#   minimap_data() 가 돌려주는 값:
#     image  : 지도 이미지 (픽셀 1개 = 월드의 cell x cell 영역)
#     origin : 이미지 (0, 0) 픽셀의 월드 좌표
#     cell   : 이미지 픽셀 1개가 덮는 월드 픽셀 수
#     zoom   : 이미지 픽셀 1개를 미니맵에서 몇 픽셀로 그릴지
#     world  : (광산만) 블록이 바뀔 때 지도를 고치기 위한 World
# 장면에 minimap_title() 이 있으면 미니맵 아래에 표시 (예: "광산 · 깊이 12칸")
extends Control

const RADIUS := 78.0
const SEGMENTS := 64
const FONT := preload("res://ui/ui_font.tres")

var _image: Image
var _texture: ImageTexture
var _origin := Vector2.ZERO
var _cell := 16.0
var _zoom := 3.0
var _player: Node2D
var _markers: Array[Node2D] = []
var _title := ""
var _title_timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(RADIUS * 2 + 12, RADIUS * 2 + 34)
	visible = false
	Game.settings_changed.connect(_apply_setting)
	_setup.call_deferred()      # 장면의 _ready (맵 생성 등)가 끝난 뒤에 준비


func _setup() -> void:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("minimap_data"):
		return
	var data: Dictionary = scene.minimap_data()
	_image = data["image"]
	_texture = ImageTexture.create_from_image(_image)
	_origin = data.get("origin", Vector2.ZERO)
	_cell = data.get("cell", 16.0)
	_zoom = data.get("zoom", 3.0)
	_player = scene.get_node_or_null("Player")
	if _player == null and scene.get("player") is Node2D:      # 마을: 플레이어가 Y 정렬용 Objects 아래에 있음
		_player = scene.get("player")
	if data.has("world"):
		data["world"].block_changed.connect(_on_block_changed)
	# 표시할 점: NPC(노란색), 입구(파란색)
	for node in scene.find_children("*", "Area2D", true, false):
		if node is NPC or node is Portal:
			_markers.append(node)
	_apply_setting()


func _apply_setting() -> void:
	visible = _texture != null and bool(Game.settings.get("minimap", true))


func _on_block_changed(cell: Vector2i, color: Color) -> void:
	if cell.x >= 0 and cell.y >= 0 and cell.x < _image.get_width() and cell.y < _image.get_height():
		_image.set_pixel(cell.x, cell.y, color)
		_texture.update(_image)


func _process(delta: float) -> void:
	if not visible:
		return
	_title_timer -= delta
	if _title_timer <= 0.0:
		_title_timer = 0.25
		var scene := get_tree().current_scene
		_title = scene.minimap_title() if scene != null and scene.has_method("minimap_title") else ""
	queue_redraw()


## 월드 좌표 -> 미니맵 위 좌표 (캐릭터가 가운데)
func _to_map(world_pos: Vector2, center: Vector2) -> Vector2:
	return center + (world_pos - _player.global_position) / _cell * _zoom


func _draw() -> void:
	if _texture == null or _player == null:
		return
	var center := Vector2(RADIUS + 6, RADIUS + 6)
	var image_size := Vector2(_image.get_width(), _image.get_height())
	var player_px := (_player.global_position - _origin) / _cell   # 이미지 위 캐릭터 위치

	# 테두리 바깥 원 + 지도 (원 모양 다각형에 지도 이미지를 입힘)
	draw_circle(center, RADIUS + 5, Color(0.24, 0.17, 0.1))
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in SEGMENTS:
		var dir := Vector2.RIGHT.rotated(TAU * i / SEGMENTS)
		points.append(center + dir * RADIUS)
		uvs.append((player_px + dir * RADIUS / _zoom) / image_size)
	draw_colored_polygon(points, Color.WHITE, uvs, _texture)

	# NPC·입구 점
	for marker in _markers:
		if not is_instance_valid(marker):
			continue
		var p := _to_map(marker.global_position + Vector2(0, -8), center)
		if p.distance_to(center) < RADIUS - 4:
			var color := Color(1, 0.85, 0.3) if marker is NPC else Color(0.4, 0.8, 1)
			draw_circle(p, 3.2, Color(0, 0, 0, 0.7))
			draw_circle(p, 2.3, color)

	# 내 캐릭터 (가운데)
	draw_circle(center, 4.5, Color(0, 0, 0, 0.8))
	draw_circle(center, 3.2, Color.WHITE)

	# 테두리 링
	draw_arc(center, RADIUS + 1.5, 0, TAU, SEGMENTS, Color(0.75, 0.58, 0.32), 3.0, true)
	draw_arc(center, RADIUS + 4.5, 0, TAU, SEGMENTS, Color(0.15, 0.1, 0.06), 2.0, true)

	# 장소 이름
	if _title != "":
		var pos := Vector2(0, RADIUS * 2 + 30)
		draw_string_outline(FONT, pos, _title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, 6, Color.BLACK)
		draw_string(FONT, pos, _title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(1, 0.95, 0.8))
