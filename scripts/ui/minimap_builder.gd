# 마을·집처럼 타일이 아닌 장면을 미니맵 이미지로 만드는 도우미
# 장면 안의 Polygon2D(땅, 산, 벽지 등)와 건물·장식·입구·가구의 대략적인 모양을 그대로 칠함
class_name MinimapBuilder

const SKY := Color(0.53, 0.78, 0.95)


## area(월드 좌표) 영역을 cell 픽셀 단위로 칠한 이미지를 만듦
static func rasterize(root: Node, area: Rect2, cell: float) -> Image:
	var shapes: Array = []
	_collect(root, root, shapes)
	var w := int(ceil(area.size.x / cell))
	var h := int(ceil(area.size.y / cell))
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for py in h:
		for px in w:
			var point := area.position + Vector2(px + 0.5, py + 0.5) * cell
			var color := SKY
			for shape in shapes:      # 나중에 그려진 것이 위에 오도록 순서대로 덮어씀
				if shape["bounds"].has_point(point) and Geometry2D.is_point_in_polygon(point, shape["points"]):
					color = shape["color"]
			img.set_pixel(px, py, color)
	return img


# 장면 트리를 그리는 순서대로 돌면서 모양을 모음 (플레이어, UI는 제외)
static func _collect(node: Node, root: Node, shapes: Array) -> void:
	if node is CanvasLayer or node is Parallax2D or node.name == "Player":
		return
	if node is Polygon2D:
		var poly := node as Polygon2D
		_add(shapes, poly.get_global_transform() * poly.polygon, poly.color)
	elif node is Node2D and node.get_script() != null:
		_add_custom(node as Node2D, shapes)
	for child in node.get_children():
		_collect(child, root, shapes)


static func _add(shapes: Array, points: PackedVector2Array, color: Color) -> void:
	if points.size() < 3:
		return
	var bounds := Rect2(points[0], Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	shapes.append({"points": points, "bounds": bounds.grow(0.5), "color": color})


static func _rect(shapes: Array, pos: Vector2, rect: Rect2, color: Color) -> void:
	var r := Rect2(pos + rect.position, rect.size)
	_add(shapes, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), color)


static func _poly(shapes: Array, pos: Vector2, points: Array, color: Color) -> void:
	var result := PackedVector2Array()
	for p in points:
		result.append(pos + p)
	_add(shapes, result, color)


# 직접 그리는(_draw) 오브젝트들의 대략적인 모양
static func _add_custom(node: Node2D, shapes: Array) -> void:
	var pos := node.global_position
	var path: String = node.get_script().resource_path
	if path.ends_with("building.gd"):
		var w: float = node.size.x
		var h: float = node.size.y
		_rect(shapes, pos, Rect2(-w / 2.0, -h, w, h), node.wall_color)
		_poly(shapes, pos, [Vector2(-w / 2.0 - 8, -h), Vector2(0, -h * 1.5), Vector2(w / 2.0 + 8, -h)], node.roof_color)
		_rect(shapes, pos, Rect2(-8, -24, 16, 24), node.wall_color.darkened(0.6))
	elif path.ends_with("decor.gd"):
		match int(node.kind):
			0:  # 나무
				_rect(shapes, pos, Rect2(-3, -22, 6, 22), Color(0.42, 0.28, 0.16))
				_rect(shapes, pos, Rect2(-17, -46, 34, 24), Color(0.25, 0.52, 0.25))
			2:  # 우물
				_rect(shapes, pos, Rect2(-14, -14, 28, 14), Color(0.55, 0.55, 0.58))
			6:  # 창문
				_rect(shapes, pos, Rect2(-14, -26, 28, 26), Color(0.4, 0.28, 0.16))
				_rect(shapes, pos, Rect2(-10, -22, 20, 18), Color(0.6, 0.82, 0.95))
			7:  # 액자
				_rect(shapes, pos, Rect2(-9, -14, 18, 14), Color(0.55, 0.7, 0.85))
			8:  # 선반
				_rect(shapes, pos, Rect2(-16, -12, 32, 12), Color(0.5, 0.34, 0.2))
			9:  # 화분
				_rect(shapes, pos, Rect2(-6, -20, 12, 20), Color(0.32, 0.62, 0.32))
	elif path.ends_with("portal.gd"):
		match int(node.style):
			0:  # 광산 입구
				_poly(shapes, pos, [Vector2(-44, 0), Vector2(-20, -42), Vector2(4, -48), Vector2(40, -22), Vector2(46, 0)], Color(0.42, 0.4, 0.4))
				_rect(shapes, pos, Rect2(-12, -28, 24, 28), Color(0.08, 0.06, 0.06))
			1:  # 던전 동굴
				_poly(shapes, pos, [Vector2(-58, 0), Vector2(-30, -58), Vector2(-4, -66), Vector2(46, -40), Vector2(58, 0)], Color(0.25, 0.22, 0.28))
				_rect(shapes, pos, Rect2(-20, -36, 40, 36), Color(0.05, 0.03, 0.06))
			3:  # 문
				_rect(shapes, pos, Rect2(-11, -30, 22, 30), Color(0.5, 0.32, 0.18))
	elif path.ends_with("house_object.gd"):
		match int(node.kind):
			0:  # 창고
				_rect(shapes, pos, Rect2(-14, -16, 28, 16), Color(0.6, 0.4, 0.2))
				_rect(shapes, pos, Rect2(-3, -12, 6, 5), Color(1, 0.82, 0.3))
			1:  # 침대
				_rect(shapes, pos, Rect2(-24, -18, 6, 18), Color(0.5, 0.32, 0.18))
				_rect(shapes, pos, Rect2(-20, -14, 42, 12), Color(0.35, 0.5, 0.8))
				_rect(shapes, pos, Rect2(-20, -16, 12, 6), Color(1, 1, 1))
			2:  # 작업대
				_rect(shapes, pos, Rect2(-18, -16, 36, 16), Color(0.66, 0.48, 0.28))
			3:  # 용광로
				_rect(shapes, pos, Rect2(-16, -24, 32, 24), Color(0.5, 0.48, 0.47))
				_rect(shapes, pos, Rect2(-6, -10, 12, 10), Color(1, 0.55, 0.2))
