# 마법 부여: 장비마다 2자리, 그중 고른 1개만 효과가 남 (인벤토리에서 장비를 오른쪽 클릭해서 바꿈)
# 수치와 비용은 장비 재료 등급(나무 < 돌 < 철 < 금 < 다이아몬드)이 높을수록 커짐. 0.1 단위로 무작위
# 장비 정보: e["enchants"] = [{"id", "value"} 또는 {}, 같은 것], e["active"] = 0 또는 1
class_name Enchant

const TIER_ORDER := ["wood", "stone", "copper", "iron", "gold", "diamond"]
## 등급별 수치 위치 (0 = 나무 수치, 1 = 다이아몬드 수치)
const TIER_T := {"wood": 0.0, "stone": 0.25, "copper": 0.375, "iron": 0.5, "gold": 0.75, "diamond": 1.0}
## 한 번 부여할 때 드는 골드 (장비 재료 등급별)
const COST := {"wood": 80, "stone": 150, "copper": 250, "iron": 400, "gold": 1000, "diamond": 2500}

## 옵션: 이름, 장비 이름 앞에 붙는 말, 단위, 나무 등급 범위(lo), 다이아몬드 등급 범위(hi) - 사이 등급은 고르게 나눔
##   dark = 암흑의 기운(검붉은 연기), 아니면 반짝임
const OPTIONS := {
	# 검
	"sharp": {"name": "날카로움", "adj": "날카로운", "unit": "공격력 +%s", "lo": [0.1, 0.8], "hi": [1.2, 3.0], "color": Color(1, 0.35, 0.3)},
	"luck": {"name": "행운", "adj": "행운의", "unit": "몬스터 골드 +%s%%", "lo": [1.0, 2.0], "hi": [3.0, 5.0], "color": Color(1, 0.85, 0.3)},
	"crit": {"name": "치명", "adj": "치명적인", "unit": "치명타 확률 +%s%%", "lo": [1.0, 2.0], "hi": [4.0, 8.0], "color": Color(1, 0.55, 0.15)},
	"lifesteal": {"name": "흡혈", "adj": "피에 굶주린", "unit": "준 피해의 %s%% 체력 회복", "lo": [0.5, 1.0], "hi": [2.0, 4.0], "color": Color(0.75, 0.05, 0.2), "dark": true},
	"haste": {"name": "신속", "adj": "신속한", "unit": "공격 속도 +%s%%", "lo": [2.0, 4.0], "hi": [6.0, 12.0], "color": Color(0.4, 0.9, 1.0)},
	# 곡괭이
	"efficiency": {"name": "효율", "adj": "효율적인", "unit": "채굴력 +%s", "lo": [0.5, 1.0], "hi": [2.0, 4.0], "color": Color(0.4, 1.0, 0.75)},
	"abundance": {"name": "풍요", "adj": "풍요로운", "unit": "광석 1개 더 나올 확률 %s%%", "lo": [2.0, 3.0], "hi": [5.0, 8.0], "color": Color(0.55, 1.0, 0.35)},
	"treasure": {"name": "보물 감지", "adj": "보물을 찾는", "unit": "주변 %s칸 안의 보물상자가 반짝임", "lo": [3.0, 4.0], "hi": [6.0, 8.0], "color": Color(1, 0.75, 0.2)},
	"eye": {"name": "광부의 눈", "adj": "밝은 눈의", "unit": "어둠 속 시야 +%s%%", "lo": [10.0, 15.0], "hi": [30.0, 45.0], "color": Color(1, 1, 0.7)},
	# 방어구
	"protect": {"name": "보호", "adj": "수호의", "unit": "방어력 +%s", "lo": [0.5, 1.0], "hi": [2.0, 3.0], "color": Color(0.45, 0.6, 1.0)},
	"vitality": {"name": "활력", "adj": "활력의", "unit": "최대 체력 +%s", "lo": [3.0, 6.0], "hi": [10.0, 15.0], "color": Color(1, 0.45, 0.55)},
	"swift": {"name": "가벼움", "adj": "가벼운", "unit": "이동 속도 +%s%%", "lo": [2.0, 3.0], "hi": [5.0, 8.0], "color": Color(0.6, 1.0, 0.6)},
	"regen": {"name": "재생", "adj": "재생의", "unit": "초당 체력 %s 회복", "lo": [0.1, 0.2], "hi": [0.3, 0.5], "color": Color(0.35, 1.0, 0.5)},
	"thorns": {"name": "가시", "adj": "가시 돋친", "unit": "부딪힌 몬스터에게 피해의 %s%% 되돌려줌", "lo": [3.0, 6.0], "hi": [12.0, 20.0], "color": Color(0.45, 0.1, 0.55), "dark": true},
	# 모든 장비
	"sturdy": {"name": "견고함", "adj": "견고한", "unit": "%s%% 확률로 내구도가 닳지 않음", "lo": [5.0, 10.0], "hi": [20.0, 30.0], "color": Color(0.78, 0.82, 0.95)},
}
const BY_TYPE := {
	"sword": ["sharp", "luck", "crit", "lifesteal", "haste", "sturdy"],
	"pickaxe": ["efficiency", "abundance", "treasure", "eye", "sturdy"],
	"armor": ["protect", "vitality", "swift", "regen", "thorns", "sturdy"],
}
const QUALITY_NAMES := ["하급", "중급", "상급", "최상급"]
const QUALITY_COLORS := [Color(0.8, 0.8, 0.8), Color(0.55, 0.9, 0.5), Color(0.45, 0.7, 1.0), Color(1.0, 0.6, 0.25)]


static func kind_of(e: Dictionary) -> String:
	return "armor" if Items.is_armor(e["type"]) else String(e["type"])


static func options_for(e: Dictionary) -> Array:
	return BY_TYPE.get(kind_of(e), [])


static func cost(e: Dictionary) -> int:
	return int(COST.get(e["tier"], 100))


## 이 장비 등급에서 옵션 수치 범위 [최소, 최대]
static func range_for(id: String, tier: String) -> Vector2:
	var o: Dictionary = OPTIONS[id]
	var t: float = TIER_T.get(tier, 0.0)
	var lo: Array = o["lo"]
	var hi: Array = o["hi"]
	return Vector2(lerpf(lo[0], hi[0], t), lerpf(lo[1], hi[1], t))


## 무작위 마법 하나 (0.1 단위)
static func roll(e: Dictionary) -> Dictionary:
	var ids := options_for(e)
	var id: String = ids[randi() % ids.size()]
	var r := range_for(id, e["tier"])
	var value := snappedf(randf_range(r.x, r.y), 0.1)
	value = clampf(value, snappedf(r.x, 0.1), snappedf(r.y, 0.1))
	return {"id": id, "value": value}


static func slots(e: Dictionary) -> Array:
	var s: Array = e.get("enchants", [{}, {}])
	while s.size() < 2:
		s.append({})
	return s


## 지금 효과가 있는 마법 ({} = 없음)
static func active(e: Dictionary) -> Dictionary:
	if e.is_empty():
		return {}
	var s := slots(e)
	var a := int(e.get("active", 0))
	if s[a].is_empty():
		a = 1 - a
	return s[a]


static func has_any(e: Dictionary) -> bool:
	return not active(e).is_empty()


static func value_text(ench: Dictionary) -> String:
	if ench.is_empty():
		return ""
	var o: Dictionary = OPTIONS[ench["id"]]
	return String(o["unit"]) % ("%.1f" % float(ench["value"]))


## 수치가 범위 안에서 어느 정도인지 (0 하급 ~ 3 최상급)
static func quality(ench: Dictionary, tier: String) -> int:
	var r := range_for(ench["id"], tier)
	var t := (float(ench["value"]) - r.x) / maxf(0.01, r.y - r.x)
	if t >= 0.95:
		return 3
	if t >= 0.7:
		return 2
	if t >= 0.35:
		return 1
	return 0


static func color_of(ench: Dictionary) -> Color:
	return OPTIONS[ench["id"]]["color"] if not ench.is_empty() else Color.WHITE


static func is_dark(ench: Dictionary) -> bool:
	return not ench.is_empty() and bool(OPTIONS[ench["id"]].get("dark", false))


# ---------- 효과 합계 (장착·손에 든 장비의 '적용 중' 마법만) ----------

## 손에 든 검/곡괭이의 마법 수치 (그 옵션이 아니면 0)
static func held(id: String) -> float:
	var e := Game.get_equipment(Game.held_item())
	var a := active(e)
	return float(a["value"]) if not a.is_empty() and a["id"] == id else 0.0


## 공격에 쓰는 검의 마법 수치 (던전은 손에 안 들어도 가장 좋은 검을 씀)
static func weapon(ref: String, id: String) -> float:
	var a := active(Game.get_equipment(ref))
	return float(a["value"]) if not a.is_empty() and a["id"] == id else 0.0


## 장착한 방어구 4부위의 마법 수치 합
static func armor(id: String) -> float:
	var total := 0.0
	for part in Items.ARMOR_SLOTS:
		var a := active(Game.get_equipment(Game.equipped_ref(part)))
		if not a.is_empty() and a["id"] == id:
			total += float(a["value"])
	return total


## 장착한 방어구 중 마법이 걸린 것의 기운 색 (없으면 투명)
static func armor_aura() -> Array:
	for part in ["chest", "helmet", "legs", "boots"]:
		var a := active(Game.get_equipment(Game.equipped_ref(part)))
		if not a.is_empty():
			return [color_of(a), is_dark(a)]
	return []


# ---------- 겉모습: 반짝임 / 암흑의 기운 ----------

## rect 주변에 마법 기운을 그림 (canvas 의 _draw 안에서). t = 시간
static func draw_aura(c: CanvasItem, rect: Rect2, color: Color, dark: bool, t: float, strength: float = 1.0) -> void:
	var center := rect.get_center()
	var r := maxf(rect.size.x, rect.size.y) * 0.5
	if dark:
		# 검붉은/보랏빛 연기가 피어오름
		for i in 7:
			var phase := fmod(t * 0.6 + i / 7.0, 1.0)
			var x := sin(i * 2.3 + t * 1.5) * r * 0.7
			var p := center + Vector2(x, r * 0.6 - phase * r * 1.6)
			c.draw_circle(p, r * (0.18 + phase * 0.22), Color(color.darkened(0.3), 0.35 * (1.0 - phase) * strength))
		c.draw_circle(center, r * 0.9, Color(color, 0.08 * strength))
	else:
		# 테두리가 은은하게 빛나고 별 모양 반짝임이 떠다님
		c.draw_circle(center, r * 0.85, Color(color, (0.07 + 0.05 * sin(t * 3.0)) * strength))
		for i in 4:
			var a := t * 1.2 + i * TAU / 4.0
			var p := center + Vector2(cos(a), sin(a) * 0.8) * r * (0.55 + 0.15 * sin(t * 2.0 + i))
			var tw := absf(sin(t * 4.0 + i * 1.7))
			var s := r * 0.12 * (0.5 + tw)
			c.draw_line(p - Vector2(s, 0), p + Vector2(s, 0), Color(color.lightened(0.4), 0.9 * tw * strength), maxf(1.0, r * 0.04))
			c.draw_line(p - Vector2(0, s), p + Vector2(0, s), Color(color.lightened(0.4), 0.9 * tw * strength), maxf(1.0, r * 0.04))
