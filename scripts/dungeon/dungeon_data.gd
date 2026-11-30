# 던전 데이터: 10개 세계 x 10 스테이지 (1-1 ~ 10-10), 몬스터 종류, 보상
# 스테이지 번호: 0 = 1-1, 9 = 1-10(보스), 10 = 2-1 ... 99 = 10-10
# 레벨: 1 ~ 100 (스테이지 번호 + 1). 레벨이 오를수록 몬스터 체력·공격력이 커짐
class_name DungeonData

const WORLD_COUNT := 10
const STAGES_PER_WORLD := 10
const STAGE_COUNT := WORLD_COUNT * STAGES_PER_WORLD

## 몬스터 종류
##   shape: 생김새 (slime 슬라임, bat 박쥐, humanoid 사람형, spider 거미, golem 골렘)
##   ai: 움직임 (hopper 통통 튀며 다가옴, flyer 날아서 다가옴, walker 걸어서 다가옴,
##               shooter 거리를 두고 투사체 발사, charger 노려보다가 돌진)
##   hp / damage / speed: 레벨 1 기준
const MONSTERS := {
	# 1. 버려진 갱도
	"green_slime": {"name": "초록 슬라임", "shape": "slime", "ai": "hopper", "color": Color(0.45, 0.85, 0.4), "hp": 18, "damage": 8, "speed": 50},
	"cave_bat": {"name": "동굴 박쥐", "shape": "bat", "ai": "flyer", "color": Color(0.42, 0.34, 0.45), "hp": 12, "damage": 6, "speed": 52},
	"zombie_miner": {"name": "좀비 광부", "shape": "humanoid", "ai": "walker", "color": Color(0.45, 0.6, 0.4), "hp": 26, "damage": 10, "speed": 30},
	"pebble_golem": {"name": "꼬마 바위 골렘", "shape": "golem", "ai": "walker", "color": Color(0.55, 0.5, 0.45), "hp": 32, "damage": 9, "speed": 24},
	# 2. 버섯 동굴
	"spore_slime": {"name": "포자 슬라임", "shape": "slime", "ai": "hopper", "color": Color(0.7, 0.45, 0.85), "hp": 20, "damage": 9, "speed": 55},
	"mushroom_soldier": {"name": "버섯 병정", "shape": "humanoid", "ai": "walker", "color": Color(0.85, 0.3, 0.3), "hp": 30, "damage": 10, "speed": 34},
	"spore_shooter": {"name": "포자 버섯", "shape": "slime", "ai": "shooter", "color": Color(0.9, 0.55, 0.75), "hp": 16, "damage": 8, "speed": 20},
	"spore_bat": {"name": "포자 박쥐", "shape": "bat", "ai": "flyer", "color": Color(0.85, 0.5, 0.7), "hp": 14, "damage": 8, "speed": 58},
	# 3. 해골 묘지
	"skeleton": {"name": "해골 병사", "shape": "humanoid", "ai": "walker", "color": Color(0.9, 0.88, 0.8), "hp": 28, "damage": 11, "speed": 40},
	"skeleton_archer": {"name": "해골 궁수", "shape": "humanoid", "ai": "shooter", "color": Color(0.8, 0.78, 0.7), "hp": 20, "damage": 9, "speed": 30},
	"ghost_bat": {"name": "유령 박쥐", "shape": "bat", "ai": "flyer", "color": Color(0.7, 0.8, 0.95), "hp": 14, "damage": 7, "speed": 60},
	"grave_spider": {"name": "무덤 거미", "shape": "spider", "ai": "charger", "color": Color(0.75, 0.75, 0.8), "hp": 26, "damage": 11, "speed": 42},
	# 4. 거미 둥지
	"cave_spider": {"name": "동굴 거미", "shape": "spider", "ai": "charger", "color": Color(0.35, 0.3, 0.3), "hp": 30, "damage": 12, "speed": 40},
	"web_spider": {"name": "거미줄 거미", "shape": "spider", "ai": "shooter", "color": Color(0.55, 0.5, 0.6), "hp": 22, "damage": 9, "speed": 30},
	"nest_bat": {"name": "둥지 박쥐", "shape": "bat", "ai": "flyer", "color": Color(0.35, 0.28, 0.25), "hp": 14, "damage": 7, "speed": 62},
	"egg_slime": {"name": "알 슬라임", "shape": "slime", "ai": "hopper", "color": Color(0.9, 0.88, 0.78), "hp": 20, "damage": 9, "speed": 56},
	# 5. 용암 동굴
	"lava_slime": {"name": "용암 슬라임", "shape": "slime", "ai": "hopper", "color": Color(1.0, 0.45, 0.15), "hp": 24, "damage": 11, "speed": 58},
	"fire_bat": {"name": "불박쥐", "shape": "bat", "ai": "flyer", "color": Color(0.95, 0.35, 0.2), "hp": 16, "damage": 9, "speed": 66},
	"magma_golem": {"name": "마그마 골렘", "shape": "golem", "ai": "charger", "color": Color(0.5, 0.25, 0.18), "hp": 40, "damage": 14, "speed": 36},
	"flame_spirit": {"name": "화염 정령", "shape": "humanoid", "ai": "shooter", "color": Color(1.0, 0.6, 0.2), "hp": 22, "damage": 11, "speed": 34},
	# 6. 얼음 동굴
	"ice_slime": {"name": "얼음 슬라임", "shape": "slime", "ai": "hopper", "color": Color(0.6, 0.85, 1.0), "hp": 24, "damage": 10, "speed": 55},
	"frost_mage": {"name": "서리 마법사", "shape": "humanoid", "ai": "shooter", "color": Color(0.45, 0.6, 0.95), "hp": 22, "damage": 11, "speed": 30},
	"ice_golem": {"name": "얼음 골렘", "shape": "golem", "ai": "walker", "color": Color(0.7, 0.85, 0.95), "hp": 44, "damage": 13, "speed": 30},
	"frost_spider": {"name": "서리 거미", "shape": "spider", "ai": "charger", "color": Color(0.75, 0.9, 1.0), "hp": 30, "damage": 12, "speed": 44},
	# 7. 고대 유적
	"ruin_guard": {"name": "유적 수호병", "shape": "humanoid", "ai": "walker", "color": Color(0.75, 0.65, 0.4), "hp": 34, "damage": 12, "speed": 42},
	"stone_golem": {"name": "돌 골렘", "shape": "golem", "ai": "charger", "color": Color(0.6, 0.58, 0.55), "hp": 44, "damage": 14, "speed": 36},
	"curse_bat": {"name": "저주 박쥐", "shape": "bat", "ai": "shooter", "color": Color(0.55, 0.3, 0.65), "hp": 16, "damage": 10, "speed": 40},
	"ruin_archer": {"name": "유적 궁수", "shape": "humanoid", "ai": "shooter", "color": Color(0.7, 0.6, 0.38), "hp": 24, "damage": 11, "speed": 32},
	# 8. 독 늪
	"poison_slime": {"name": "독 슬라임", "shape": "slime", "ai": "hopper", "color": Color(0.55, 0.8, 0.2), "hp": 26, "damage": 11, "speed": 58},
	"swamp_spider": {"name": "늪 거미", "shape": "spider", "ai": "charger", "color": Color(0.3, 0.42, 0.25), "hp": 34, "damage": 13, "speed": 44},
	"swamp_shaman": {"name": "늪 주술사", "shape": "humanoid", "ai": "shooter", "color": Color(0.35, 0.55, 0.35), "hp": 24, "damage": 11, "speed": 30},
	"bog_bat": {"name": "늪 박쥐", "shape": "bat", "ai": "flyer", "color": Color(0.45, 0.6, 0.3), "hp": 18, "damage": 10, "speed": 64},
	# 9. 수정 동굴
	"crystal_golem": {"name": "수정 골렘", "shape": "golem", "ai": "walker", "color": Color(0.55, 0.85, 0.9), "hp": 46, "damage": 14, "speed": 34},
	"crystal_bat": {"name": "수정 박쥐", "shape": "bat", "ai": "flyer", "color": Color(0.75, 0.6, 1.0), "hp": 18, "damage": 10, "speed": 70},
	"crystal_slime": {"name": "수정 슬라임", "shape": "slime", "ai": "shooter", "color": Color(0.5, 0.95, 0.85), "hp": 22, "damage": 11, "speed": 24},
	"crystal_spider": {"name": "수정 거미", "shape": "spider", "ai": "charger", "color": Color(0.55, 0.9, 1.0), "hp": 32, "damage": 13, "speed": 46},
	# 10. 마왕의 성
	"dark_knight": {"name": "암흑 기사", "shape": "humanoid", "ai": "walker", "color": Color(0.3, 0.28, 0.35), "hp": 40, "damage": 14, "speed": 46},
	"dark_mage": {"name": "암흑 마법사", "shape": "humanoid", "ai": "shooter", "color": Color(0.5, 0.2, 0.45), "hp": 26, "damage": 12, "speed": 32},
	"demon_bat": {"name": "악마 박쥐", "shape": "bat", "ai": "flyer", "color": Color(0.75, 0.15, 0.2), "hp": 20, "damage": 11, "speed": 72},
	"hell_golem": {"name": "지옥 골렘", "shape": "golem", "ai": "charger", "color": Color(0.45, 0.12, 0.12), "hp": 48, "damage": 15, "speed": 36},
}

## 세계 (10개): 이름, 벽·배경·장식 색, 나오는 몬스터, 보스
const WORLDS: Array[Dictionary] = [
	{"name": "버려진 갱도", "wall": Color(0.38, 0.3, 0.24), "bg": Color(0.12, 0.09, 0.07), "accent": Color(1.0, 0.7, 0.3),
		"monsters": ["green_slime", "cave_bat", "zombie_miner", "pebble_golem"],
		"desc": "무너진 버팀목과 나무 상자가 널린 좁은 갱도", "layout": {"w": [20, 28], "h": [9, 12], "rooms": 0, "types": ["open", "pillars", "corridor"], "hazards": []},
		"boss": {"name": "킹 슬라임", "shape": "slime", "color": Color(0.35, 0.8, 0.3)}},
	{"name": "버섯 동굴", "wall": Color(0.32, 0.25, 0.36), "bg": Color(0.1, 0.07, 0.12), "accent": Color(0.85, 0.5, 1.0),
		"monsters": ["spore_slime", "mushroom_soldier", "spore_shooter", "spore_bat"],
		"desc": "거대한 버섯 사이로 포자 안개가 떠다니는 동굴", "layout": {"w": [24, 32], "h": [11, 15], "rooms": 0, "types": ["pillars", "ring", "open"], "hazards": ["spore"]},
		"boss": {"name": "버섯 거인", "shape": "humanoid", "color": Color(0.85, 0.25, 0.3)}},
	{"name": "해골 묘지", "wall": Color(0.36, 0.36, 0.38), "bg": Color(0.08, 0.08, 0.11), "accent": Color(0.6, 0.85, 1.0),
		"monsters": ["skeleton", "skeleton_archer", "ghost_bat", "grave_spider"],
		"desc": "묘비가 줄지어 선 묘지. 바닥에서 뼈 가시가 솟아요", "layout": {"w": [26, 34], "h": [10, 13], "rooms": 0, "types": ["columns", "pillars"], "hazards": ["spikes"]},
		"boss": {"name": "해골 기사", "shape": "humanoid", "color": Color(0.92, 0.9, 0.82)}},
	{"name": "거미 둥지", "wall": Color(0.3, 0.28, 0.26), "bg": Color(0.07, 0.06, 0.06), "accent": Color(0.9, 0.9, 0.95),
		"monsters": ["cave_spider", "web_spider", "nest_bat", "egg_slime"],
		"desc": "끈적한 거미줄이 얽힌 높고 좁은 둥지", "layout": {"w": [20, 26], "h": [13, 16], "rooms": 0, "types": ["split", "pillars", "ring"], "hazards": ["web"]},
		"boss": {"name": "여왕 거미", "shape": "spider", "color": Color(0.4, 0.2, 0.35)}},
	{"name": "용암 동굴", "wall": Color(0.36, 0.2, 0.16), "bg": Color(0.14, 0.05, 0.03), "accent": Color(1.0, 0.45, 0.1),
		"monsters": ["lava_slime", "fire_bat", "magma_golem", "flame_spirit"],
		"desc": "용암이 흐르는 넓은 동굴. 용암을 밟으면 화상!", "layout": {"w": [28, 38], "h": [11, 14], "rooms": 0, "types": ["open", "ring", "pillars"], "hazards": ["lava"]},
		"boss": {"name": "용암 골렘", "shape": "golem", "color": Color(0.55, 0.22, 0.12)}},
	{"name": "얼음 동굴", "wall": Color(0.5, 0.62, 0.72), "bg": Color(0.1, 0.14, 0.2), "accent": Color(0.7, 0.9, 1.0),
		"monsters": ["ice_slime", "frost_mage", "ice_golem", "frost_spider"],
		"desc": "길고 낮은 얼음 굴. 빙판에서는 미끄러져요", "layout": {"w": [32, 42], "h": [9, 12], "rooms": 0, "types": ["open", "columns", "corridor"], "hazards": ["ice"]},
		"boss": {"name": "서리 거인", "shape": "humanoid", "color": Color(0.55, 0.75, 0.95)}},
	{"name": "고대 유적", "wall": Color(0.55, 0.48, 0.34), "bg": Color(0.14, 0.12, 0.08), "accent": Color(0.4, 0.9, 0.7),
		"monsters": ["ruin_guard", "stone_golem", "curse_bat", "ruin_archer"],
		"desc": "기둥이 늘어선 고대 신전. 가시 함정이 숨어 있어요", "layout": {"w": [26, 34], "h": [13, 16], "rooms": 1, "types": ["columns", "ring", "split"], "hazards": ["spikes"]},
		"boss": {"name": "고대 골렘", "shape": "golem", "color": Color(0.7, 0.62, 0.42)}},
	{"name": "독 늪", "wall": Color(0.28, 0.34, 0.22), "bg": Color(0.07, 0.1, 0.06), "accent": Color(0.6, 1.0, 0.3),
		"monsters": ["poison_slime", "swamp_spider", "swamp_shaman", "bog_bat"],
		"desc": "독 웅덩이가 곳곳에 고인 질척한 늪", "layout": {"w": [28, 36], "h": [11, 14], "rooms": 1, "types": ["pillars", "open", "split"], "hazards": ["poison"]},
		"boss": {"name": "늪의 여왕", "shape": "spider", "color": Color(0.35, 0.5, 0.2)}},
	{"name": "수정 동굴", "wall": Color(0.3, 0.3, 0.45), "bg": Color(0.07, 0.07, 0.14), "accent": Color(0.6, 1.0, 0.95),
		"monsters": ["crystal_golem", "crystal_bat", "crystal_slime", "crystal_spider"],
		"desc": "수정 덩어리가 길을 막는 미로 같은 동굴", "layout": {"w": [22, 30], "h": [12, 16], "rooms": 1, "types": ["pillars", "columns", "ring", "split"], "hazards": ["ice"]},
		"boss": {"name": "수정 골렘", "shape": "golem", "color": Color(0.5, 0.85, 0.95)}},
	{"name": "마왕의 성", "wall": Color(0.26, 0.22, 0.28), "bg": Color(0.09, 0.04, 0.06), "accent": Color(1.0, 0.3, 0.3),
		"monsters": ["dark_knight", "dark_mage", "demon_bat", "hell_golem"],
		"desc": "용암 해자와 가시 함정이 지키는 마왕의 성", "layout": {"w": [30, 40], "h": [13, 16], "rooms": 1, "types": ["columns", "split", "ring"], "hazards": ["lava", "spikes"]},
		"boss": {"name": "마왕", "shape": "humanoid", "color": Color(0.35, 0.12, 0.2)}},
]

## 함정 / 지형 효과 (방 바닥 곳곳에 깔림)
##   slow: 이동 속도 배율 / dps: 초당 최대 체력의 몇 %가 깎이는지 / slip: 미끄러움 (가속이 이만큼 약해짐)
const HAZARDS := {
	"lava": {"name": "용암", "desc": "밟으면 화상 (구르면 피함)", "dps": 0.08, "slow": 0.85, "color": Color(1.0, 0.45, 0.1)},
	"poison": {"name": "독 웅덩이", "desc": "체력이 조금씩 깎이고 느려짐", "dps": 0.03, "slow": 0.65, "color": Color(0.55, 0.85, 0.2)},
	"web": {"name": "거미줄", "desc": "발이 묶여 아주 느려짐", "slow": 0.45, "color": Color(0.9, 0.9, 0.95)},
	"spore": {"name": "포자 안개", "desc": "몸이 무거워져 느려짐", "slow": 0.7, "color": Color(0.85, 0.55, 1.0)},
	"spikes": {"name": "가시 함정", "desc": "때때로 솟아올라 찌름", "hit": 0.12, "color": Color(0.85, 0.85, 0.9)},
	"ice": {"name": "빙판", "desc": "미끄러워서 멈추기 어려움", "slip": 0.2, "color": Color(0.7, 0.92, 1.0)},
}
## 가시 함정 주기 (초): 들어가 있다가 -> 깜빡이며 경고 -> 솟아오름
const SPIKE_CYCLE := 2.6
const SPIKE_WARN := 0.5
const SPIKE_UP := 0.8


## 보스 기본 능력치 (레벨 1 기준, 실제로는 보스 스테이지 레벨로 커짐)
const BOSS_HP := 180
const BOSS_DAMAGE := 14

## 세계별 클리어 보상 재료: [재료, 최소, 최대]
const REWARD_ITEMS: Array = [
	[["석탄", 3, 6]], [["석탄", 3, 6], ["철광석", 1, 3]], [["철광석", 2, 4]], [["철광석", 2, 4], ["철 주괴", 1, 1]],
	[["철 주괴", 1, 2], ["금광석", 1, 2]], [["금광석", 1, 3]], [["금광석", 2, 3], ["철 주괴", 1, 2]],
	[["금 주괴", 1, 2], ["자수정", 1, 2]], [["금 주괴", 1, 2], ["자수정", 1, 3]], [["금 주괴", 2, 3], ["다이아몬드", 1, 1]],
]


static func world_of(stage: int) -> int:
	return stage / STAGES_PER_WORLD


static func stage_name(stage: int) -> String:
	return "%d-%d" % [world_of(stage) + 1, stage % STAGES_PER_WORLD + 1]


static func is_boss_stage(stage: int) -> bool:
	return stage % STAGES_PER_WORLD == STAGES_PER_WORLD - 1


static func level(stage: int) -> int:
	return stage + 1


static func world_info(stage: int) -> Dictionary:
	return WORLDS[world_of(stage)]


# ---------- 난이도 ----------
# 난이도마다 1-1 ~ 10-10 진행 기록이 따로 있음 (쉬움 100 + 어려움 100 + 매우 어려움 100 = 300 스테이지)
#   hp / damage      : 일반 몬스터 체력·공격력 배율          boss_hp : 보스 체력 배율
#   speed            : 이동 속도 배율                        cooldown : 공격 간격 배율 (작을수록 자주 공격)
#   projectile       : 투사체 속도 배율                      extra_count / extra_waves : 몬스터 수·무리 추가
#   elite            : 정예 몬스터가 나올 확률 (체력 2.2배, 공격력 1.25배, 몸집 큼, 골드 4배)
#   reward / items   : 클리어 골드·재료 배율                 unlock : 열리려면 깨야 하는 이전 난이도 스테이지 수
const DIFFICULTY_ORDER: Array[String] = ["easy", "hard", "very_hard"]
const DIFFICULTIES := {
	"easy": {"name": "쉬움", "color": Color(0.55, 0.9, 0.5), "hp": 1.3, "damage": 1.2, "boss_hp": 1.2, "speed": 1.0,
		"cooldown": 1.0, "projectile": 1.0, "extra_count": 0, "extra_waves": 0, "elite": 0.0, "reward": 1.0, "items": 1,
		"unlock": "", "unlock_count": 0, "desc": "처음 던전에 들어가는 모험가를 위한 난이도"},
	"hard": {"name": "어려움", "color": Color(1.0, 0.65, 0.3), "hp": 2.2, "damage": 1.8, "boss_hp": 1.6, "speed": 1.12,
		"cooldown": 0.8, "projectile": 1.15, "extra_count": 2, "extra_waves": 1, "elite": 0.1, "reward": 2.2, "items": 2,
		"unlock": "easy", "unlock_count": 10, "desc": "몬스터가 더 많고 강해요. 가끔 정예 몬스터가 나와요"},
	"very_hard": {"name": "매우 어려움", "color": Color(1.0, 0.35, 0.35), "hp": 3.2, "damage": 2.6, "boss_hp": 2.2, "speed": 1.25,
		"cooldown": 0.62, "projectile": 1.3, "extra_count": 4, "extra_waves": 1, "elite": 0.22, "reward": 4.0, "items": 3,
		"unlock": "hard", "unlock_count": 10, "desc": "쉴 틈 없이 몰려오는 강한 몬스터들. 정예 몬스터가 자주 나와요"},
}

## 세계마다 추천 무기의 공격력 (몬스터 체력을 이 값에 맞춰서, 알맞은 무기로 몇 번 때리면 쓰러지도록)
const WORLD_WEAPON := [8, 12, 15, 18, 22, 26, 26, 26, 26, 26]


static func difficulty(diff: String = "") -> Dictionary:
	return DIFFICULTIES[diff if diff != "" else Game.dungeon_difficulty]


static func difficulty_name(diff: String) -> String:
	return DIFFICULTIES[diff]["name"]


## 난이도가 열렸는지 (이전 난이도의 1-10 보스를 깨야 열림)
static func difficulty_unlocked(diff: String) -> bool:
	var d: Dictionary = DIFFICULTIES[diff]
	if d["unlock"] == "":
		return true
	return Game.dungeon_progress_of(d["unlock"]) >= int(d["unlock_count"])


# ---------- 능력치 ----------

## 레벨(스테이지)에 따른 체력 배율: 세계마다 추천 무기에 맞춰 올라가고, 같은 세계 안에서도 조금씩 강해짐
static func hp_mult(stage: int) -> float:
	var w := world_of(stage)
	var y := stage % STAGES_PER_WORLD
	return WORLD_WEAPON[w] / 8.0 * (1.0 + 0.04 * y) * (1.0 + 0.06 * maxi(0, w - 5))


static func damage_mult(lv: int) -> float:
	return 1.0 + 0.035 * (lv - 1)


## 몬스터 하나의 실제 능력치 (스테이지·난이도 반영). elite = 정예 몬스터
static func monster_stats(id: String, stage: int, diff: String = "", elite: bool = false) -> Dictionary:
	var d := difficulty(diff)
	var lv := level(stage)
	var m: Dictionary = MONSTERS[id].duplicate()
	m["id"] = id
	m["max_hp"] = int(round(m["hp"] * hp_mult(stage) * d["hp"] * (2.2 if elite else 1.0)))
	m["damage"] = int(round(m["damage"] * damage_mult(lv) * d["damage"] * (1.25 if elite else 1.0)))
	m["speed"] = float(m["speed"]) * (1.0 + 0.003 * (lv - 1)) * d["speed"]
	m["cooldown"] = d["cooldown"]
	m["projectile"] = d["projectile"]
	m["elite"] = elite
	if elite:
		m["name"] = "정예 " + m["name"]
	return m


static func boss_stats(stage: int, diff: String = "") -> Dictionary:
	var d := difficulty(diff)
	var lv := level(stage)
	var w := world_info(stage)
	var b: Dictionary = w["boss"].duplicate()
	b["id"] = "boss"
	b["ai"] = "boss"
	b["max_hp"] = int(round(BOSS_HP * hp_mult(stage) * d["boss_hp"]))
	b["damage"] = int(round(BOSS_DAMAGE * damage_mult(lv) * d["damage"]))
	b["speed"] = (34.0 + 2.0 * world_of(stage)) * d["speed"]
	b["cooldown"] = d["cooldown"]
	b["projectile"] = d["projectile"]
	b["boss"] = true
	return b


## 스테이지 구성: 방 개수와 방마다 몬스터 무리(웨이브)
## 결과: [{"waves": [[몬스터 id, ...], ...], "boss": bool}, ...]
static func stage_rooms(stage: int, rng: RandomNumberGenerator, diff: String = "") -> Array[Dictionary]:
	var d := difficulty(diff)
	var w := world_info(stage)
	var y := stage % STAGES_PER_WORLD
	var x := world_of(stage)
	var rooms: Array[Dictionary] = []
	var layout: Dictionary = w["layout"]
	var normal_rooms := 2 if is_boss_stage(stage) else 3 + int(y >= 3) + int(y >= 6) + int(layout["rooms"])
	for r in normal_rooms:
		var waves: Array = []
		var wave_count := 1 + int(y >= 4) + int(r == normal_rooms - 1 and y >= 7) + int(d["extra_waves"])
		for i in wave_count:
			var wave: Array[String] = []
			var count := mini(3 + y / 3 + x / 3 + r / 2 + int(d["extra_count"]), 9 + int(d["extra_count"]))
			for j in count:
				wave.append(w["monsters"][rng.randi() % w["monsters"].size()])
			waves.append(wave)
		var types: Array = layout["types"]
		var type: String = types[rng.randi() % types.size()]
		var rw := rng.randi_range(layout["w"][0], layout["w"][1])
		var rh := rng.randi_range(layout["h"][0], layout["h"][1])
		if type == "corridor":              # 길고 낮은 통로
			rw += 10
			rh = 8
		rooms.append({"waves": waves, "boss": false, "w": rw, "h": rh, "type": type, "hazards": layout["hazards"]})
	if is_boss_stage(stage):
		rooms.append({"waves": [], "boss": true, "w": 34 + x, "h": 16, "type": "boss", "hazards": layout["hazards"]})
	return rooms


## 스테이지 전체 길이 (칸, 대략)
static func stage_length(rooms: Array[Dictionary]) -> int:
	var total := 0
	for room in rooms:
		total += int(room.get("w", 26)) + 2
	return total


## 스테이지의 몬스터 총 수 (보스 제외)
static func monster_total(rooms: Array[Dictionary]) -> int:
	var total := 0
	for room in rooms:
		for wave in room["waves"]:
			total += wave.size()
	return total


## 플레이어 최대 체력: 기본 100 + 깬 스테이지마다 +1 (세 난이도 모두 합쳐서, 최대 400)
static func player_max_hp() -> int:
	var total := 0
	for diff in DIFFICULTY_ORDER:
		total += Game.dungeon_progress_of(diff)
	return 100 + total + int(Enchant.armor("vitality"))         # 마법 부여: 활력


## 몬스터를 잡았을 때 얻는 골드
static func kill_coins(lv: int, rng: RandomNumberGenerator, diff: String = "", elite: bool = false) -> int:
	var d := difficulty(diff)
	return int(round((rng.randi_range(1, 2) + lv / 8) * float(d["reward"]) * (4.0 if elite else 1.0)))


## 스테이지 클리어 보상 {"coins", "items"}
static func clear_reward(stage: int, first_clear: bool, rng: RandomNumberGenerator, diff: String = "") -> Dictionary:
	var d := difficulty(diff)
	var lv := level(stage)
	var coins := int(round((15 + lv * 4) * float(d["reward"])))
	if is_boss_stage(stage):
		coins *= 3
	if first_clear:
		coins *= 2
	var items := {}
	for entry in REWARD_ITEMS[world_of(stage)]:
		var amount := rng.randi_range(entry[1], entry[2]) * (2 if is_boss_stage(stage) else 1) * int(d["items"])
		items[entry[0]] = int(items.get(entry[0], 0)) + amount
	items["약초"] = int(items.get("약초", 0)) + rng.randi_range(1, 3) * int(d["items"])
	# 햇살 마을 수리용 특수 재료
	var boss_mult := 2 if is_boss_stage(stage) else 1
	items["괴물 뼈"] = rng.randi_range(1, 3) * boss_mult * int(d["items"])
	if world_of(stage) >= 2:
		items["마력 결정"] = rng.randi_range(1, 2) * boss_mult * int(d["items"])
	return {"coins": coins, "items": items}
