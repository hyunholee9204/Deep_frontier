# 낮과 밤: 화면 전체를 시간에 맞는 색(새벽 분홍, 노을 주황, 밤 남색)으로 덮고, 불빛(가로등·창문·횃불 등) 주변만 밝게 뚫어 줌
# 장면에 light_sources() 함수가 있으면 불빛 목록을 받아 씀: [Vector4(전역 x, 전역 y, 반지름, 세기), ...]
# 화면에 가까운 불빛만 최대 MAX_LIGHTS 개 (셰이더 한 번으로 그려서 가벼움)
class_name NightOverlay
extends CanvasLayer

const MAX_LIGHTS := 48
const SHADER := """
shader_type canvas_item;
uniform vec4 dark_color = vec4(0.0);
uniform int light_count = 0;
uniform vec4 lights[48];
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec3 glow_color = vec3(1.0, 0.72, 0.35);

void fragment() {
	vec2 p = UV * rect_size;
	float lit = 0.0;
	for (int i = 0; i < 48; i++) {
		if (i >= light_count) { break; }
		vec4 l = lights[i];
		float d = distance(p, l.xy);
		float f = clamp(1.0 - d / l.z, 0.0, 1.0);
		lit = max(lit, f * f * (3.0 - 2.0 * f) * l.w);
	}
	float a = dark_color.a * (1.0 - lit);
	// 불빛 가장자리에 따뜻한 빛 (어두울수록 진하게)
	vec3 col = mix(dark_color.rgb, glow_color, clamp(lit * 0.9, 0.0, 1.0) * dark_color.a);
	COLOR = vec4(col, max(a, lit * dark_color.a * 0.18));
}
"""

var place := "outdoor"
var _rect: ColorRect
var _material: ShaderMaterial
var _lights := PackedVector4Array()


static func create(where: String) -> NightOverlay:
	var o := NightOverlay.new()
	o.place = where
	return o


func _ready() -> void:
	layer = 4                    # 게임 화면 위, UI(HUD) 아래
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER
	_material = ShaderMaterial.new()
	_material.shader = shader
	_rect.material = _material
	add_child(_rect)
	_lights.resize(MAX_LIGHTS)
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var dark := Game.darkness(place)
	_rect.visible = dark.a > 0.005
	if not _rect.visible:
		return
	_material.set_shader_parameter("dark_color", dark)
	_material.set_shader_parameter("rect_size", _rect.size)
	var scene := get_tree().current_scene
	var count := 0
	if scene != null and scene.has_method("light_sources"):
		var canvas := get_viewport().get_canvas_transform()
		var zoom := canvas.get_scale().x
		var view := Rect2(Vector2.ZERO, _rect.size)
		var center := view.size / 2.0
		var found: Array = []
		for l in scene.light_sources():
			var v: Vector4 = l
			var screen := canvas * Vector2(v.x, v.y)
			var r := v.z * zoom
			if view.grow(r).has_point(screen):
				found.append(Vector4(screen.x, screen.y, r, v.w))
		if found.size() > MAX_LIGHTS:
			found.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_squared_to(center) < Vector2(b.x, b.y).distance_squared_to(center))
		count = mini(found.size(), MAX_LIGHTS)
		for i in count:
			_lights[i] = found[i]
	_material.set_shader_parameter("lights", _lights)
	_material.set_shader_parameter("light_count", count)
