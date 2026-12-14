## Byte Chase: a little maze game on the office PC, for breaks.
## You are Bit, a small robot. Collect every data packet in the circuit-board maze and dodge
## the viruses. Grab a shield to make the viruses weak for a few seconds and zap them.
## "Play online": when your friend Kamran emails you, he joins the maze as an orange robot and
## you race him for packets. (For now Kamran is played by the computer.)
## Controls: arrow keys or WASD. P pauses.
extends Control

const UI = preload("res://scripts/ui_kit.gd")

## The maze. # wall, . packet, o shield, P your start, F friend start, V virus start.
const MAZE := [
	"#####################",
	"#.........#.........#",
	"#.###.###.#.###.###.#",
	"#o###.###...###.###o#",
	"#...................#",
	"#.###.#.#####.#.###.#",
	"#.....#..VVV..#.....#",
	"###.#.###.#.###.#.###",
	"#...#....P F....#...#",
	"#.#####.#####.#####.#",
	"#o......#...#......o#",
	"#.####.##.#.##.####.#",
	"#...................#",
	"#####################",
]
const DIRS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
const PLAYER_SPEED := 5.0  # Cells per second.
const FRIEND_SPEED := 4.6
const VIRUS_SPEED := 3.9
const SCARED_SPEED := 2.4
const SHIELD_TIME := 6.0
const PACKET_POINTS := 10
const SHIELD_POINTS := 20
const ZAP_POINTS := 50
const VIRUS_COLORS := [Color("#ff4d6d"), Color("#c77dff"), Color("#ff9f1c")]

## "menu", "ready" (short countdown), "play", "paused" or "over".
var state := "menu"
var online := false
var friend_name := ""
var score := 0
var friend_score := 0
var lives := 3
var dots := {}  # Vector2i -> "." or "o"
var player := {}
var friend := {}
var viruses: Array[Dictionary] = []
var scared_time := 0.0
var _ready_time := 0.0
var _friend_down := 0.0
var _t := 0.0
var _start := Vector2i.ZERO
var _friend_start := Vector2i.ZERO
var _virus_starts: Array[Vector2i] = []

var _hud: Label
var _board: Control
var _menu: PanelContainer
var _menu_title: Label
var _menu_text: Label
var solo_btn: Button
var online_btn: Button


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(Color("#0b3d2a"), 0, Color.TRANSPARENT, 0, 6))
	_hud = UI.label("", 15, Color("#d7ffe9"))
	header.add_child(_hud)
	root.add_child(header)

	_board = Control.new()
	_board.size_flags_vertical = SIZE_EXPAND_FILL
	_board.clip_contents = true
	_board.draw.connect(_draw_board)
	root.add_child(_board)

	# Menu / result card in the middle of the board.
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", UI.box(Color(0.03, 0.12, 0.08, 0.94), 10, Color("#2fbf71"), 2, 18))
	_menu.set_anchors_preset(PRESET_CENTER)
	_menu.grow_horizontal = GROW_DIRECTION_BOTH
	_menu.grow_vertical = GROW_DIRECTION_BOTH
	_menu.custom_minimum_size = Vector2(380, 0)
	_board.add_child(_menu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_menu.add_child(v)
	_menu_title = UI.label("BYTE CHASE", 26, Color("#7dffb3"))
	_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_menu_title)
	_menu_text = UI.label("", 13, Color("#c8e6d4"))
	_menu_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_menu_text)
	solo_btn = UI.button("▶  Play solo")
	solo_btn.pressed.connect(func(): start(false))
	v.add_child(solo_btn)
	online_btn = UI.button("")
	online_btn.pressed.connect(func():
		if not Game.game_invite.is_empty():
			start(true))
	v.add_child(online_btn)
	var keys := UI.label("Arrow keys or WASD to move  ·  P to pause", 11, Color("#8fb8a0"))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(keys)

	Game.game_invite_changed.connect(_refresh_menu)
	_reset_maze()
	show_menu()


## Back to the start card (also shows Kamran's invite if he's online).
func show_menu(title := "BYTE CHASE", text := "") -> void:
	state = "menu" if title == "BYTE CHASE" else "over"
	_menu_title.text = title
	_menu_text.text = text if not text.is_empty() else "Collect every green data packet and dodge the viruses.\nGrab a blue shield to make them weak, then zap them!"
	_menu.visible = true
	_refresh_menu()
	_update_hud()


func _refresh_menu() -> void:
	var who: String = Game.game_invite
	online_btn.disabled = who.is_empty()
	online_btn.text = ("●  %s is online  ·  Play online" % who) if not who.is_empty() else "Play online  ·  nobody online right now"
	var col := UI.GREEN if not who.is_empty() else Color("#3c4043")
	online_btn.add_theme_stylebox_override("normal", UI.box(col, 4, Color.TRANSPARENT, 0, 8))
	online_btn.add_theme_stylebox_override("hover", UI.box(col.lightened(0.1), 4, Color.TRANSPARENT, 0, 8))
	online_btn.add_theme_stylebox_override("disabled", UI.box(col, 4, Color.TRANSPARENT, 0, 8))
	online_btn.add_theme_color_override("font_color", Color.WHITE)
	online_btn.add_theme_color_override("font_disabled_color", Color("#9aa0a6"))


## Starts a new game. online = race your friend (the one who invited you).
func start(play_online: bool) -> void:
	online = play_online and not Game.game_invite.is_empty()
	friend_name = Game.game_invite if online else ""
	if online:
		Game.clear_invite()
	score = 0
	friend_score = 0
	lives = 3
	_reset_maze()
	_reset_positions()
	_menu.visible = false
	state = "ready"
	_ready_time = 1.5
	get_viewport().gui_release_focus()
	_update_hud()


func packets_left() -> int:
	return dots.size()


func is_wall(c: Vector2i) -> bool:
	if c.y < 0 or c.y >= MAZE.size() or c.x < 0 or c.x >= MAZE[0].length():
		return true
	return MAZE[c.y][c.x] == "#"


func _reset_maze() -> void:
	dots.clear()
	_virus_starts.clear()
	for y in MAZE.size():
		for x in MAZE[y].length():
			var ch: String = MAZE[y][x]
			var c := Vector2i(x, y)
			match ch:
				".", "o":
					dots[c] = ch
				"P":
					_start = c
				"F":
					_friend_start = c
				"V":
					_virus_starts.append(c)


func _mover(cell: Vector2i, speed: float, color: Color) -> Dictionary:
	return {"cell": cell, "next": cell, "dir": Vector2i.ZERO, "want": Vector2i.ZERO, "t": 0.0,
		"speed": speed, "color": color, "home": cell}


func _reset_positions() -> void:
	player = _mover(_start, PLAYER_SPEED, Color("#4dabf7"))
	friend = _mover(_friend_start, FRIEND_SPEED, Color("#ff922b")) if online else {}
	viruses.clear()
	for i in _virus_starts.size():
		var v := _mover(_virus_starts[i], VIRUS_SPEED, VIRUS_COLORS[i % VIRUS_COLORS.size()])
		v["wait"] = 2.0 + i * 2.0  # Viruses leave their nest one by one, so you get a head start.
		viruses.append(v)
	scared_time = 0.0
	_friend_down = 0.0


func _process(delta: float) -> void:
	_t += delta
	if not is_visible_in_tree():
		return
	_board.queue_redraw()
	if state == "paused" or state == "menu" or state == "over":
		return
	if state == "ready":
		_ready_time -= delta
		if _ready_time <= 0.0:
			state = "play"
		return
	_read_input()
	step(delta)


func _read_input() -> void:
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		player["want"] = Vector2i.LEFT
	elif Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		player["want"] = Vector2i.RIGHT
	elif Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		player["want"] = Vector2i.UP
	elif Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		player["want"] = Vector2i.DOWN


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_P and state in ["play", "paused"]:
		state = "paused" if state == "play" else "play"
		_update_hud()
		accept_event()


## One game tick (public so the smoke test can run the game without a keyboard).
func step(delta: float) -> void:
	if state != "play":
		return
	scared_time = maxf(0.0, scared_time - delta)
	_move(player, delta, _player_choice)
	if online:
		if _friend_down > 0.0:
			_friend_down -= delta
		else:
			_move(friend, delta, _friend_choice)
	for v in viruses:
		if v.get("wait", 0.0) > 0.0:
			v["wait"] -= delta
			continue
		v["speed"] = SCARED_SPEED if scared_time > 0.0 else VIRUS_SPEED
		_move(v, delta, _virus_choice)
	_eat(player, true)
	if online and _friend_down <= 0.0:
		_eat(friend, false)
	_collide()
	if dots.is_empty() and state == "play":
		_finish(true)
	_update_hud()


## Moves along the grid. choose(m) is called at each cell to pick the next direction.
func _move(m: Dictionary, delta: float, choose: Callable) -> void:
	# Reversing is allowed any time (feels responsive).
	if m == player and m["want"] == -m["dir"] and m["dir"] != Vector2i.ZERO:
		var c: Vector2i = m["cell"]
		m["cell"] = m["next"]
		m["next"] = c
		m["dir"] = m["want"]
		m["t"] = 1.0 - m["t"]
	if m["next"] == m["cell"]:
		var d: Vector2i = choose.call(m)
		m["dir"] = d
		if d != Vector2i.ZERO and not is_wall(m["cell"] + d):
			m["next"] = m["cell"] + d
		else:
			return
	m["t"] += m["speed"] * delta
	if m["t"] >= 1.0:
		m["cell"] = m["next"]
		m["t"] = 0.0


func _open_dirs(c: Vector2i) -> Array:
	return DIRS.filter(func(d): return not is_wall(c + d))


func _player_choice(m: Dictionary) -> Vector2i:
	if m["want"] != Vector2i.ZERO and not is_wall(m["cell"] + m["want"]):
		return m["want"]
	if not is_wall(m["cell"] + m["dir"]):
		return m["dir"]
	return Vector2i.ZERO


func _virus_choice(v: Dictionary) -> Vector2i:
	var c: Vector2i = v["cell"]
	var opts := _open_dirs(c)
	if opts.size() > 1:
		opts.erase(-v["dir"])  # No U-turns unless it's a dead end.
	# Chase the nearest robot (you, or your friend online). Weak viruses run away from you.
	var target: Vector2i = player["cell"]
	if online and _friend_down <= 0.0 and _dist(c, friend["cell"]) < _dist(c, target):
		target = friend["cell"]
	if randf() < 0.25:
		return opts.pick_random()
	var best: Vector2i = opts[0]
	for d in opts:
		var better: bool = _dist(c + d, target) > _dist(c + best, target) if scared_time > 0.0 \
			else _dist(c + d, target) < _dist(c + best, target)
		if better:
			best = d
	return best


## The friend robot: heads for the nearest packet and avoids viruses that are close.
func _friend_choice(m: Dictionary) -> Vector2i:
	var start: Vector2i = m["cell"]
	var danger := {}
	if scared_time <= 0.0:
		for v in viruses:
			for d in DIRS + [Vector2i.ZERO]:
				danger[v["cell"] + d] = true
				danger[v["next"] + d] = true
	var first := {start: Vector2i.ZERO}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c != start and dots.has(c):
			return first[c]
		for d in DIRS:
			var n: Vector2i = c + d
			if is_wall(n) or first.has(n) or danger.has(n):
				continue
			first[n] = d if c == start else first[c]
			queue.append(n)
	var opts := _open_dirs(start).filter(func(d): return not danger.has(start + d))
	return opts.pick_random() if not opts.is_empty() else Vector2i.ZERO


func _dist(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _pos(m: Dictionary) -> Vector2:
	return Vector2(m["cell"]).lerp(Vector2(m["next"]), m["t"])


func _eat(m: Dictionary, is_player: bool) -> void:
	var c: Vector2i = m["next"] if m["t"] > 0.5 else m["cell"]
	if not dots.has(c):
		return
	var kind: String = dots[c]
	dots.erase(c)
	var pts := SHIELD_POINTS if kind == "o" else PACKET_POINTS
	if kind == "o":
		scared_time = SHIELD_TIME
	if is_player:
		score += pts
	else:
		friend_score += pts


func _collide() -> void:
	for v in viruses:
		if _pos(v).distance_to(_pos(player)) < 0.6:
			if scared_time > 0.0:
				score += ZAP_POINTS
				_send_home(v)
			else:
				_lose_life()
				return
		if online and _friend_down <= 0.0 and _pos(v).distance_to(_pos(friend)) < 0.6:
			if scared_time > 0.0:
				friend_score += ZAP_POINTS
				_send_home(v)
			else:
				_friend_down = 2.0
				friend = _mover(_friend_start, FRIEND_SPEED, friend["color"])


func _send_home(v: Dictionary) -> void:
	v["wait"] = 3.0
	v["cell"] = v["home"]
	v["next"] = v["home"]
	v["t"] = 0.0
	v["dir"] = Vector2i.ZERO


func _lose_life() -> void:
	lives -= 1
	if lives <= 0:
		_finish(false)
		return
	var keep_score := score
	_reset_positions()
	score = keep_score
	state = "ready"
	_ready_time = 1.2


func _finish(cleared: bool) -> void:
	state = "over"
	var text: String
	if online:
		if score > friend_score:
			text = "You win, %d to %d! %s owes you a tea." % [score, friend_score, friend_name]
		elif score < friend_score:
			text = "%s wins, %d to %d. Rematch next break?" % [friend_name, friend_score, score]
		else:
			text = "A draw, %d to %d!" % [score, friend_score]
	else:
		text = ("Maze cleared! Score: %d" % score) if cleared else ("The viruses got you. Score: %d" % score)
	show_menu("MAZE CLEARED!" if cleared else "GAME OVER", text + "\n\nBack to work when you're ready.")


func _update_hud() -> void:
	var s := "Byte Chase    ·    Score %d" % score
	if online:
		s = "Byte Chase  ·  online    ·    You %d   vs   %s %d" % [score, friend_name, friend_score]
	s += "    ·    " + "♥".repeat(maxi(lives, 0))
	if state == "paused":
		s += "    ·    PAUSED (P)"
	_hud.text = s


# ---------------------------------------------------------------- drawing

func _cell_size() -> float:
	return floorf(minf(_board.size.x / MAZE[0].length(), _board.size.y / MAZE.size()))


func _origin() -> Vector2:
	var cs := _cell_size()
	return ((_board.size - Vector2(MAZE[0].length(), MAZE.size()) * cs) / 2.0).floor()


func _center(p: Vector2) -> Vector2:
	var cs := _cell_size()
	return _origin() + (p + Vector2(0.5, 0.5)) * cs


func _draw_board() -> void:
	var cs := _cell_size()
	var o := _origin()
	_board.draw_rect(Rect2(Vector2.ZERO, _board.size), Color("#06140d"))
	# Walls: circuit-board blocks with a light copper trace on top.
	for y in MAZE.size():
		for x in MAZE[y].length():
			if MAZE[y][x] != "#":
				continue
			var r := Rect2(o + Vector2(x, y) * cs, Vector2(cs, cs))
			_board.draw_rect(r, Color("#0f4a30"))
			var mid := r.get_center()
			if is_wall(Vector2i(x + 1, y)):
				_board.draw_line(mid, mid + Vector2(cs / 2, 0), Color("#2fbf71"), 2)
			if is_wall(Vector2i(x, y + 1)):
				_board.draw_line(mid, mid + Vector2(0, cs / 2), Color("#2fbf71"), 2)
			if is_wall(Vector2i(x - 1, y)):
				_board.draw_line(mid, mid - Vector2(cs / 2, 0), Color("#2fbf71"), 2)
			if is_wall(Vector2i(x, y - 1)):
				_board.draw_line(mid, mid - Vector2(0, cs / 2), Color("#2fbf71"), 2)
	# Packets and shields.
	for c in dots:
		var p := _center(Vector2(c))
		if dots[c] == ".":
			_board.draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5, 5)), Color("#b9ffd6"))
		else:
			var pulse := 1.0 + sin(_t * 5.0) * 0.12
			_hexagon(p, cs * 0.3 * pulse, Color("#4cc9f0"))
			_hexagon(p, cs * 0.16 * pulse, Color("#e0fbff"))
	if state == "menu":
		return
	for v in viruses:
		_draw_virus(v)
	if online and _friend_down <= 0.0:
		_draw_robot(friend, friend_name)
	_draw_robot(player, "")
	if state == "ready":
		var f := ThemeDB.fallback_font
		_board.draw_string(f, _center(Vector2(_start)) + Vector2(-40, -cs * 0.9), "READY!", HORIZONTAL_ALIGNMENT_CENTER, 80, 18, Color("#ffe066"))


func _hexagon(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 6:
		var a := i * TAU / 6 + _t
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	_board.draw_colored_polygon(pts, color)


## A little square robot with an antenna; its eyes look where it's going.
func _draw_robot(m: Dictionary, label: String) -> void:
	var cs := _cell_size()
	var p := _center(_pos(m))
	var h := cs * 0.36
	var col: Color = m["color"]
	_board.draw_line(p + Vector2(0, -h), p + Vector2(0, -h - cs * 0.16), col.lightened(0.3), 2)
	_board.draw_circle(p + Vector2(0, -h - cs * 0.18), 2.5, Color("#ffe066") if fmod(_t, 0.8) < 0.4 else col.lightened(0.5))
	_board.draw_rect(Rect2(p - Vector2(h, h), Vector2(h, h) * 2), col)
	_board.draw_rect(Rect2(p - Vector2(h, h) + Vector2(2, 2), Vector2(h * 2 - 4, h * 0.6)), col.lightened(0.25))
	var look := Vector2(m["dir"]) * cs * 0.06
	for sx in [-1, 1]:
		var e := p + Vector2(sx * h * 0.45, -h * 0.1) + look
		_board.draw_circle(e, cs * 0.09, Color.WHITE)
		_board.draw_circle(e + look * 0.6, cs * 0.045, Color("#111"))
	if not label.is_empty():
		var f := ThemeDB.fallback_font
		_board.draw_string(f, p + Vector2(-40, -h - cs * 0.3), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 11, col.lightened(0.4))


## A spiky virus. When you have a shield it turns pale and wobbly.
func _draw_virus(v: Dictionary) -> void:
	var cs := _cell_size()
	var p := _center(_pos(v))
	var r := cs * 0.3
	var scared := scared_time > 0.0
	var col: Color = Color("#9bb1ff") if scared else v["color"]
	if scared and scared_time < 1.5 and fmod(_t, 0.3) < 0.15:
		col = Color.WHITE
	for i in 8:
		var a := i * TAU / 8 + _t * 2.0
		_board.draw_line(p, p + Vector2(cos(a), sin(a)) * r * 1.45, col, 2)
		_board.draw_circle(p + Vector2(cos(a), sin(a)) * r * 1.45, 2.0, col)
	_board.draw_circle(p, r, col)
	if scared:
		for i in 4:
			_board.draw_line(p + Vector2(-r * 0.6 + i * r * 0.4, r * 0.35), p + Vector2(-r * 0.4 + i * r * 0.4, r * 0.15), Color("#1b1b3a"), 1.5)
	else:
		for sx in [-1, 1]:
			_board.draw_circle(p + Vector2(sx * r * 0.38, -r * 0.1), r * 0.22, Color.WHITE)
			_board.draw_circle(p + Vector2(sx * r * 0.38, -r * 0.05), r * 0.11, Color("#111"))
			_board.draw_line(p + Vector2(sx * r * 0.65, -r * 0.5), p + Vector2(sx * r * 0.15, -r * 0.3), Color("#111"), 2)
