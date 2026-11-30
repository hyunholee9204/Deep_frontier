# 내 집 (실내): 플레이어를 들어온 위치에 배치하고 카메라 범위 설정
extends Node2D

const WIDTH := 480          # 방 가로 길이 (픽셀)
const FLOOR_DEPTH := 40     # 화면 아래로 보이는 바닥 두께

@onready var player: CharacterBody2D = $Player
@onready var spawns: Node2D = $Spawns


func _ready() -> void:
	Sound.play_music("village")   # 마을 음악이 집 안에서도 끊기지 않고 이어짐
	var spawn: Node2D = spawns.get_node_or_null(Game.spawn_id) if Game.spawn_id != "" else null
	if spawn == null:
		spawn = spawns.get_node("door")
	player.global_position = spawn.global_position
	player.set_mine_gear(false)
	add_child(NightOverlay.create("indoor"))            # 밤에는 방이 살짝 어두워지고 벽등·용광로 주변만 밝음

	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_right = WIDTH
	camera.limit_bottom = FLOOR_DEPTH
	await get_tree().process_frame
	camera.reset_smoothing()


# ---------- 밤 불빛 ----------

func light_sources() -> Array:
	var result: Array = [Vector4(player.global_position.x, player.global_position.y - 6.0, 50.0, 0.6)]
	for path in ["Decor/WallLamp1", "Decor/WallLamp2"]:
		var lamp := get_node_or_null(path) as Node2D
		if lamp != null:
			result.append(Vector4(lamp.global_position.x, lamp.global_position.y, 90.0, 1.0))
	for node in find_children("*", "Area2D", true, false):
		if node is HouseObject and node.kind == HouseObject.Kind.FURNACE:
			result.append(Vector4(node.global_position.x, node.global_position.y - 14.0, 70.0, 0.9))
	return result


# ---------- 미니맵 ----------

const MINIMAP_AREA := Rect2(0, -160, WIDTH, 196)
const MINIMAP_CELL := 6.0


func minimap_data() -> Dictionary:
	return {"image": MinimapBuilder.rasterize(self, MINIMAP_AREA, MINIMAP_CELL),
		"origin": MINIMAP_AREA.position, "cell": MINIMAP_CELL, "zoom": 2.2}


func minimap_title() -> String:
	return "내 집"
