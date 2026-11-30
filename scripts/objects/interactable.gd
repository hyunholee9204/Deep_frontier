# 플레이어가 가까이 가서 E를 눌러 상호작용할 수 있는 모든 것의 기본 틀
# (NPC, 입구, 표지판 등이 이 스크립트를 상속받음)
@tool
class_name Interactable
extends Area2D

## 가까이 갔을 때 화면에 뜨는 안내 문구 (앞에 "[E] "가 붙음)
@export var prompt := "상호작용"


func _ready() -> void:
	collision_layer = 2    # 플레이어의 InteractArea가 2번 레이어를 감지
	collision_mask = 0
	monitoring = false


## 자식 스크립트에서 덮어써서 실제 동작을 정의
func interact(_player: Node2D) -> void:
	pass
