# 마을(위에서 내려다보기)의 플레이어: WASD로 사방을 걸어 다니고, 가까운 사람·입구·동물과 E로 상호작용
# 발끝이 위치 기준 (Y 정렬로 나무·건물 뒤로 지나가면 가려짐)
class_name TownPlayer
extends CharacterBody2D

@export var speed := 82.0
@export var acceleration := 900.0

var dir := TopDownLook.Dir.DOWN
var _walk := 0.0
var _look := {}
var interact_area: Area2D
var camera: Camera2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	var body := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(9, 5)
	body.shape = rect
	body.position = Vector2(0, -2.5)
	add_child(body)

	interact_area = Area2D.new()
	interact_area.collision_layer = 0
	interact_area.collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 15.0
	shape.shape = circle
	shape.position = Vector2(0, -6)
	interact_area.add_child(shape)
	add_child(interact_area)

	camera = Camera2D.new()
	camera.zoom = Vector2(3, 3)
	camera.position = Vector2(0, -10)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)

	_refresh_look()
	Game.equipment_changed.connect(_refresh_look)


func _refresh_look() -> void:
	_look = TopDownLook.from_appearance(Game.appearance, Game.equipped_tiers())
	queue_redraw()


func _physics_process(delta: float) -> void:
	var can_act := Game.can_act()
	var input := Vector2.ZERO
	if can_act:
		input = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("jump", "move_down"))
		if input.length() > 1.0:
			input = input.normalized()
	velocity = velocity.move_toward(input * speed * (1.0 + Enchant.armor("swift") / 100.0), acceleration * delta)
	move_and_slide()
	dir = TopDownLook.dir_from_vector(input, dir)
	if velocity.length() > 8.0:
		_walk += delta
	else:
		_walk = 0.0
	queue_redraw()
	_update_interaction(can_act)


func _draw() -> void:
	var aura := Enchant.armor_aura()
	if not aura.is_empty():                   # 마법이 걸린 방어구: 몸 둘레 기운
		Enchant.draw_aura(self, Rect2(-9, -26, 18, 26), aura[0], aura[1], Time.get_ticks_msec() / 1000.0, 0.8)
	TopDownLook.draw_person(self, _look, dir, _walk)


## 바라보는 쪽을 바꿈 (대화 상대 쪽으로 돌기 등)
func face_toward(pos: Vector2) -> void:
	dir = TopDownLook.dir_from_vector(pos - global_position, dir)
	queue_redraw()


# 가장 가까운 상호작용 대상의 안내 문구를 띄우고, E를 누르면 상호작용
func _update_interaction(can_act: bool) -> void:
	var nearest: Interactable = null
	var nearest_dist := INF
	for area in interact_area.get_overlapping_areas():
		if area is Interactable:
			var dist := global_position.distance_to(area.global_position)
			if dist < nearest_dist:
				nearest = area
				nearest_dist = dist
	if Game.hud == null:
		return
	var available: bool = nearest != null and can_act and not Game.hud.is_busy()
	Game.hud.set_prompt("[E] " + nearest.prompt if available else "")
	if available and Input.is_action_just_pressed("interact"):
		face_toward(nearest.global_position)
		nearest.interact(self)
