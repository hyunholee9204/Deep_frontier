// 타이틀 글자: 위는 밝은 금색, 아래는 진한 주황 금색 그라데이션 + 가끔 대각선으로 지나가는 빛
// 글자 본색(흰색)인 부분에만 적용되고, 외곽선·그림자는 그대로
shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(1.0, 0.96, 0.68, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.96, 0.56, 0.14, 1.0);
uniform float text_top = 20.0;
uniform float text_height = 90.0;
uniform float width = 640.0;
uniform float shine_period = 5.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec4 c = COLOR;
	if (c.r > 0.9 && c.g > 0.9 && c.b > 0.9) {
		float t = clamp((local.y - text_top) / text_height, 0.0, 1.0);
		vec3 col = mix(top_color.rgb, bottom_color.rgb, t);
		col = mix(col, col * 0.82, smoothstep(0.55, 0.6, t) * 0.35);   // 아래쪽 띠 음영
		float phase = mod(TIME, shine_period) / 1.4;                    // 0~1 동안 빛이 지나감
		float x = local.x + (local.y - text_top) * 0.45;
		float pos = mix(-160.0, width + 160.0, phase);
		float band = 1.0 - smoothstep(0.0, 34.0, abs(x - pos));
		col = mix(col, vec3(1.0, 1.0, 0.94), band * 0.75);
		c.rgb = col;
	}
	COLOR = c;
}
