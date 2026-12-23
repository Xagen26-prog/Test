class_name GameHUD
extends Control

const C_DARK := Color(0.043, 0.02, 0.082)
const C_CREAM := Color(0.965, 0.91, 1.0)
const C_LAVENDER := Color(0.78, 0.68, 0.95)
const C_GOLD := Color(0.851, 0.698, 0.298)
const C_GOLD_LIGHT := Color(1.0, 0.945, 0.722)
const C_GOLD_DARK := Color(0.541, 0.427, 0.231)
const C_PINK := Color(1.0, 0.361, 0.659)
const C_VIOLET := Color(0.608, 0.188, 1.0)
const C_PURPLE := Color(0.478, 0.149, 0.8)
const C_STONE := Color(0.18, 0.086, 0.322)

const HEART_SHAPE: Array[Vector2] = [
	Vector2(0.0, 0.36), Vector2(-0.42, -0.06), Vector2(-0.5, -0.34),
	Vector2(-0.32, -0.5), Vector2(-0.12, -0.45), Vector2(0.0, -0.28),
	Vector2(0.12, -0.45), Vector2(0.32, -0.5), Vector2(0.5, -0.34),
	Vector2(0.42, -0.06),
]

var game: Node
var _font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if game == null or _font == null:
		return
	var vp := size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = get_viewport_rect().size
	if game.is_won() or game.is_game_over():
		_draw_overlay(vp)
		return

	var hearts: int = game.hearts
	var max_hearts: int = game.max_hearts
	var collected: int = game.coins_collected
	var total_coins: int = game.coins.size()
	var kills: int = game.kills
	var total_enemies: int = game.enemies.size()
	var elapsed: float = game.elapsed

	# Top-left panel: hearts, coins, defeated enemies.
	_draw_panel(Rect2(28.0, 24.0, 640.0, 76.0))
	for i in max_hearts:
		_draw_heart(Vector2(68.0 + float(i) * 44.0, 62.0), 26.0, i < hearts)
	_draw_coin_icon(Vector2(214.0, 62.0), 15.0)
	_text("%d / %d" % [collected, total_coins], Vector2(238.0, 72.0), 25, C_CREAM)
	_text("ВРАГИ %d / %d" % [kills, total_enemies], Vector2(400.0, 72.0), 23, C_LAVENDER)

	# Top-right panel: timer.
	_draw_panel(Rect2(vp.x - 292.0, 24.0, 264.0, 64.0))
	_centered("ВРЕМЯ %s" % _format_time(elapsed), vp.x - 160.0, 67.0, 26, C_CREAM)

	# Top-center progress bar.
	var bar := Rect2(vp.x * 0.5 - 250.0, 42.0, 500.0, 14.0)
	draw_rect(bar.grow(4.0), Color(0.04, 0.02, 0.09, 0.8))
	draw_rect(bar.grow(4.0), C_GOLD_DARK, false, 2.0)
	var progress: float = clampf(game.get_progress(), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(maxf(2.0, bar.size.x * progress), bar.size.y)), C_PURPLE)
	draw_rect(Rect2(bar.position, Vector2(maxf(2.0, bar.size.x * progress), 4.0)), Color(C_GOLD_LIGHT.r, C_GOLD_LIGHT.g, C_GOLD_LIGHT.b, 0.5))
	var cp_list: Array = game.checkpoints
	for i in range(1, cp_list.size()):
		var cp: Dictionary = cp_list[i]
		var tx: float = bar.position.x + float(cp["x"]) / game.level_width * bar.size.x
		draw_line(Vector2(tx, bar.position.y - 2.0), Vector2(tx, bar.end.y + 2.0), Color(1.0, 1.0, 1.0, 0.35), 2.0)
	var mx: float = bar.position.x + bar.size.x * progress
	draw_circle(Vector2(mx, bar.position.y + bar.size.y * 0.5), 9.0, C_GOLD)
	draw_circle(Vector2(mx, bar.position.y + bar.size.y * 0.5), 5.5, C_PINK)

	# Control hint.
	if float(game.hint_timer) > 0.0 and game.is_playing():
		var a: float = clampf(float(game.hint_timer), 0.0, 1.0)
		var hint_rect := Rect2(vp.x * 0.5 - 620.0, 96.0, 1240.0, 78.0)
		draw_rect(hint_rect, Color(0.04, 0.02, 0.09, 0.72 * a))
		draw_rect(hint_rect, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.5 * a), false, 2.0)
		_centered("БЕГИ ВПРАВО  |  ПРЫГАЙ НА ВРАГОВ СВЕРХУ  |  СОБИРАЙ МОНЕТЫ  |  ДОЙДИ ДО ВРАТ", vp.x * 0.5, 128.0, 24, Color(C_GOLD_LIGHT.r, C_GOLD_LIGHT.g, C_GOLD_LIGHT.b, a))
		_centered("A / D или стрелки — бег    Пробел / W / вверх — прыжок    На телефоне — кнопки внизу", vp.x * 0.5, 158.0, 20, Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, a))

	# Toast message.
	if float(game.toast_timer) > 0.0 and String(game.toast_text) != "":
		var ta: float = clampf(float(game.toast_timer) * 2.0, 0.0, 1.0)
		_centered(String(game.toast_text), vp.x * 0.5 + 2.0, 238.0, 38, Color(0.02, 0.01, 0.05, 0.8 * ta))
		_centered(String(game.toast_text), vp.x * 0.5, 236.0, 38, Color(C_GOLD_LIGHT.r, C_GOLD_LIGHT.g, C_GOLD_LIGHT.b, ta))

func _draw_panel(rect: Rect2) -> void:
	draw_rect(rect, Color(0.04, 0.02, 0.09, 0.72))
	draw_rect(rect, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.50), false, 2.0)

func _draw_heart(center: Vector2, s: float, full: bool) -> void:
	var pts := PackedVector2Array()
	for p in HEART_SHAPE:
		pts.append(center + p * s)
	if full:
		draw_colored_polygon(pts, C_PINK)
		draw_circle(center + Vector2(-s * 0.24, -s * 0.2), s * 0.11, Color(1.0, 1.0, 1.0, 0.5))
	else:
		draw_colored_polygon(pts, C_STONE)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, C_GOLD_DARK if not full else C_GOLD_LIGHT, 2.0)

func _draw_coin_icon(center: Vector2, r: float) -> void:
	draw_circle(center, r, C_GOLD_DARK)
	draw_circle(center, r - 2.0, C_GOLD)
	draw_circle(center, r - 6.0, C_GOLD_LIGHT)
	draw_line(center + Vector2(-4.0, 0.0), center + Vector2(4.0, 0.0), C_GOLD_DARK, 2.0)
	draw_line(center + Vector2(0.0, -4.0), center + Vector2(0.0, 4.0), C_GOLD_DARK, 2.0)

func _draw_overlay(vp: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.01, 0.06, 0.76))
	var won: bool = game.is_won()
	var panel := Rect2(vp.x * 0.5 - 430.0, vp.y * 0.5 - 230.0, 860.0, 460.0)
	draw_rect(panel, Color(0.09, 0.043, 0.16, 0.97))
	draw_rect(panel.grow(7.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 2.0)
	draw_rect(panel, C_GOLD, false, 3.0)
	var title: String = "УРОВЕНЬ ПРОЙДЕН!" if won else "ИГРА ОКОНЧЕНА"
	var title_color: Color = C_GOLD_LIGHT if won else C_PINK
	_centered(title, vp.x * 0.5 + 3.0, panel.position.y + 112.0, 62, Color(0.0, 0.0, 0.0, 0.6))
	_centered(title, vp.x * 0.5, panel.position.y + 109.0, 62, title_color)
	draw_line(Vector2(vp.x * 0.5 - 220.0, panel.position.y + 142.0), Vector2(vp.x * 0.5 + 220.0, panel.position.y + 142.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.6), 2.0)
	_centered("МОНЕТЫ  %d / %d" % [int(game.coins_collected), game.coins.size()], vp.x * 0.5, panel.position.y + 212.0, 34, C_CREAM)
	_centered("ВРАГИ  %d / %d      ВРЕМЯ  %s" % [int(game.kills), game.enemies.size(), _format_time(float(game.elapsed))], vp.x * 0.5, panel.position.y + 262.0, 26, C_LAVENDER)
	var hint: String = "ENTER или R, либо касание экрана — сыграть ещё" if won else "ENTER или R, либо касание экрана — начать заново"
	_centered(hint, vp.x * 0.5, panel.position.y + 370.0, 25, C_GOLD_LIGHT)

func _text(text: String, pos: Vector2, font_size: int, color: Color) -> void:
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _centered(text: String, cx: float, baseline_y: float, font_size: int, color: Color) -> void:
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_font, Vector2(cx - w * 0.5, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%02d:%02d" % [total / 60, total % 60]
