extends Node3D

const BIKES = [
	{"name": "Mahalle 125", "price": 0, "speed": 14.0, "file": "bike_cg125"},
	{"name": "Gece 250", "price": 8000, "speed": 19.0, "file": "bike_naked_black"},
	{"name": "Duman 400", "price": 20000, "speed": 25.0, "file": "bike_naked_grey"}]
const PLACES = ["Bakkal", "Çay Ocağı", "Berber", "Tamirci"]
const SPOTS = [Vector3(-24, 0, 15), Vector3(24, 0, 15), Vector3(-24, 0, -15), Vector3(24, 0, -15)]
const TALKER = Vector3(7, 0, -9)
const GAS = Rect2(1380, 540, 180, 140)
const BRAKE = Rect2(1180, 580, 170, 100)

var page = "menu"
var money = 1000
var day = 1
var clock = 540.0
var job = 0
var owned = [0]
var selected = 0
var speed = 0.0
var msg = ""
var msg_time = 0.0
var riding = -1
var player: Node3D
var rider: Node3D
var cam: Camera3D
var marker: Node3D
var bikes = []
var walls = []
var buttons = []
var fingers = {}
var stick_id = -1
var stick_from = Vector2.ZERO
var stick = Vector2.ZERO
var ui: Control
var horn: AudioStreamPlayer
var cover: Texture2D

func _ready():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.68, 0.76)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.75)
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	cam = Camera3D.new()
	add_child(cam)
	build_city()
	player = Node3D.new()
	add_child(player)
	rider = model("rider", player)
	stand()
	for i in 3:
		var holder = Node3D.new()
		add_child(holder)
		model(BIKES[i].file, holder).position.y = 0.31
		holder.position = Vector3(-3 + i * 2.5, 0, -6)
		bikes.append(holder)
	var npc = model("rider", self)
	npc.position = TALKER + Vector3.UP * 0.75
	pose_stand(npc)
	marker = box(Vector3.ZERO, Vector3(2.5, 0.1, 2.5), Color.YELLOW)
	snow()
	make_horn()
	if ResourceLoader.exists("res://Assets/Art/kapak.png"):
		cover = load("res://Assets/Art/kapak.png")
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.draw.connect(draw_ui)
	layer.add_child(ui)
	load_game()

func box(p, s, c):
	var m = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = s
	var mat = StandardMaterial3D.new()
	mat.albedo_color = c
	b.material = mat
	m.mesh = b
	m.position = p
	add_child(m)
	return m

func model(file, parent) -> Node3D:
	var path = "res://Assets/Resources/" + file + ".glb"
	var node: Node3D
	if ResourceLoader.exists(path):
		node = load(path).instantiate()
	else:
		node = Node3D.new()
		var fallback = box(Vector3.ZERO, Vector3(0.4, 0.8, 0.8), Color.DARK_RED)
		remove_child(fallback)
		node.add_child(fallback)
	parent.add_child(node)
	return node

func pose(r, part, angle):
	var n = r.find_child(part, true, false)
	if n:
		n.rotation_degrees = Vector3(angle, 0, 0)

func pose_stand(r):
	for s in ["L", "R"]:
		pose(r, "thigh_" + s, -90)
		pose(r, "shin_" + s, 90)
		pose(r, "upper_arm_" + s, 0)
		pose(r, "forearm_" + s, -80)

func stand():
	rider.position = Vector3(0, 0.75, 0)
	pose_stand(rider)

func build_city():
	box(Vector3(0, -0.55, 0), Vector3(140, 1, 140), Color(0.82, 0.84, 0.87))
	var colors = [Color(0.45, 0.43, 0.42), Color(0.7, 0.5, 0.4), Color(0.8, 0.72, 0.55)]
	for x in range(-2, 3):
		for z in range(-2, 3):
			if x == 0 and z == 0:
				continue
			var p = Vector3(x * 24, 0, z * 24)
			var h = 4 + abs(x * 3 + z * 2) % 5
			box(p + Vector3.UP * h / 2.0, Vector3(12, h, 12), colors[abs(x + z * 2) % 3])
			box(p + Vector3.UP * (h + 0.2), Vector3(12.8, 0.4, 12.8), Color.WHITE)
			for side in [-1, 1]:
				for i in [-1, 0, 1]:
					box(p + Vector3(i * 3.5, 2.5, side * 6.02), Vector3(1.8, 1.4, 0.05), Color(0.15, 0.2, 0.28))
			walls.append(p)

func snow():
	var s = CPUParticles3D.new()
	var flake = BoxMesh.new()
	flake.size = Vector3.ONE * 0.05
	s.mesh = flake
	s.amount = 500
	s.lifetime = 6.0
	s.preprocess = 6.0
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(40, 1, 40)
	s.gravity = Vector3(0, -0.6, 0)
	s.position.y = 10
	add_child(s)

func make_horn():
	var data = PackedByteArray()
	for i in 11025:
		data.append((40 if sin(i * 0.22) > 0 else -40) + (30 if sin(i * 0.28) > 0 else -30))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.data = data
	horn = AudioStreamPlayer.new()
	horn.stream = wav
	add_child(horn)

func save_game():
	var f = FileAccess.open("user://kayit.dat", FileAccess.WRITE)
	f.store_var([money, day, job, owned, selected])

func load_game():
	if FileAccess.file_exists("user://kayit.dat"):
		var d = FileAccess.open("user://kayit.dat", FileAccess.READ).get_var()
		money = d[0]
		day = d[1]
		job = d[2]
		owned = d[3]
		selected = d[4]

func say(t):
	msg = t
	msg_time = 3.0

func _input(e):
	if e is InputEventScreenTouch:
		if not e.pressed:
			fingers.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
			return
		for b in buttons:
			if b[0].has_point(e.position):
				fingers[e.index] = e.position
				b[1].call()
				return
		if page == "game" and e.position.x < 600 and e.position.y > 340:
			stick_id = e.index
			stick_from = e.position
		else:
			fingers[e.index] = e.position
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			stick = ((e.position - stick_from) / 80.0).limit_length(1.0)
		else:
			fingers[e.index] = e.position

func holding(r):
	for p in fingers.values():
		if r.has_point(p):
			return true
	return false

func _process(dt):
	marker.position = SPOTS[job % 4] + Vector3.UP * 0.05
	if page == "game":
		play(dt)
	var back = player.global_transform.basis.z
	cam.position = cam.position.lerp(player.position + back * 5.0 + Vector3.UP * 2.8, min(1.0, dt * 6))
	cam.look_at(player.position + Vector3.UP * 1.2)
	ui.queue_redraw()

func play(dt):
	clock += dt
	msg_time -= dt
	if clock >= 1440:
		clock = 0.0
		day += 1
		save_game()
	var x = stick.x
	var y = -stick.y
	if riding >= 0:
		var gas = holding(GAS) or y > 0.3
		var brake = holding(BRAKE) or y < -0.3
		if brake:
			speed = move_toward(speed, 0.0, dt * 25)
		else:
			speed = move_toward(speed, BIKES[riding].speed if gas else 0.0, dt * (8 if gas else 4))
		player.rotation.y -= x * 1.6 * dt * clamp(speed / 4.0, 0.0, 1.0)
	else:
		speed = clamp(y, -0.5, 1.0) * 4.5
		player.rotation.y -= x * 2.4 * dt
	var next = player.position - player.global_transform.basis.z * speed * dt
	var hit = abs(next.x) > 66 or abs(next.z) > 66
	for w in walls:
		if abs(next.x - w.x) < 6.5 and abs(next.z - w.z) < 6.5:
			hit = true
	if hit:
		speed = 0.0
	else:
		player.position = next
	if riding >= 0:
		bikes[riding].position = player.position
		bikes[riding].rotation = Vector3(0, player.rotation.y, -x * speed * 0.015)
	else:
		var swing = sin(Time.get_ticks_msec() * 0.009) * 30 * clamp(abs(speed), 0.0, 1.0)
		pose(rider, "thigh_L", -90 + swing)
		pose(rider, "thigh_R", -90 - swing)
	if player.position.distance_to(SPOTS[job % 4]) < 3:
		money += 250
		say(PLACES[job % 4] + " işi tamam, +250 TL")
		job += 1
		save_game()

func act():
	if riding >= 0:
		if speed > 2:
			say("Önce yavaşla")
			return
		bikes[riding].rotation.z = 0
		player.position += player.global_transform.basis.x
		riding = -1
		speed = 0.0
		stand()
	elif player.position.distance_to(TALKER) < 3:
		page = "talk"
	elif player.position.distance_to(bikes[selected].position) > 3:
		say("Kendi motorunun yanına git: " + BIKES[selected].name)
	else:
		riding = selected
		speed = 0.0
		player.position = bikes[selected].position
		player.rotation.y = bikes[selected].rotation.y
		rider.position = Vector3(0, 0.98, 0.3)
		for s in ["L", "R"]:
			pose(rider, "thigh_" + s, 0)
			pose(rider, "shin_" + s, 0)
			pose(rider, "upper_arm_" + s, 40)
			pose(rider, "forearm_" + s, -17)

func go(p):
	page = p
	stick = Vector2.ZERO
	stick_id = -1
	save_game()

func buy(i):
	if riding >= 0:
		say("Önce motordan in")
	elif i in owned:
		selected = i
	elif money >= BIKES[i].price:
		money -= BIKES[i].price
		owned.append(i)
		selected = i
	else:
		say("Paran yetmiyor")
	save_game()

func answer(n):
	if n == 0:
		say("Sarı işarete git: " + PLACES[job % 4])
	elif n == 1:
		if money >= 50:
			money -= 50
			say("Çaylar içildi")
		else:
			say("Cepte para yok")
	go("game")

func text(x, y, s, size = 32, color = Color.WHITE):
	ui.draw_string(ThemeDB.fallback_font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func button(r, s, action, main = false):
	ui.draw_rect(r, Color(0.95, 0.72, 0.15) if main else Color(0.07, 0.09, 0.12, 0.85))
	text(r.position.x + 20, r.get_center().y + 11, s, 30, Color.BLACK if main else Color.WHITE)
	buttons.append([r, action])

func draw_ui():
	buttons.clear()
	if page == "menu":
		if cover:
			ui.draw_texture_rect(cover, Rect2(820, 30, 660, 660), false)
		text(80, 120, "ARKA SOKAK 3D", 70)
		button(Rect2(150, 200, 450, 120), "DEVAM ET", go.bind("game"), true)
		button(Rect2(150, 350, 450, 90), "GARAJ", go.bind("garage"))
		text(150, 520, "Gün %d    %d TL" % [day, money], 36)
	elif page == "garage":
		ui.draw_rect(Rect2(0, 0, 1600, 720), Color(0.05, 0.09, 0.12))
		button(Rect2(40, 30, 200, 80), "GERİ", go.bind("menu"))
		text(1250, 85, "%d TL" % money, 40)
		for i in 3:
			var px = 100 + i * 480
			text(px + 40, 300, BIKES[i].name, 44)
			text(px + 40, 360, "Hız %d km/sa" % int(BIKES[i].speed * 4.5), 30)
			var label = "KULLANIMDA" if selected == i else ("SEÇ" if i in owned else "%d TL" % BIKES[i].price)
			button(Rect2(px + 40, 420, 360, 100), label, buy.bind(i), selected != i)
		if msg_time > 0:
			text(600, 650, msg, 34, Color.YELLOW)
			msg_time -= get_process_delta_time()
	elif page == "talk":
		ui.draw_rect(Rect2(100, 290, 1000, 110), Color(0, 0, 0, 0.8))
		text(130, 355, "Tesbihli Rıfat: Hayırdır yeğen, işler nasıl?")
		var lines = ["İş var mı abi?", "Bir çay ısmarla (50 TL)", "Görüşürüz abi"]
		for i in 3:
			button(Rect2(100, 420 + i * 90, 1000, 75), lines[i], answer.bind(i))
	else:
		ui.draw_rect(Rect2(30, 30, 200, 200), Color(0.1, 0.15, 0.2, 0.85))
		for w in walls:
			dot(w, Color.GRAY)
		dot(SPOTS[job % 4], Color.YELLOW)
		dot(bikes[selected].position, Color.CYAN)
		dot(player.position, Color.RED)
		text(30, 270, "Görev: " + PLACES[job % 4], 30, Color.BLACK)
		text(1220, 60, "Gün %d  %02d:%02d" % [day, int(clock) / 60, int(clock) % 60], 36, Color.BLACK)
		text(1220, 115, "%d TL" % money, 46, Color(0.1, 0.35, 0.1))
		if msg_time > 0:
			text(420, 170, msg, 34, Color.BLACK)
		button(Rect2(700, 20, 200, 70), "MENÜ", go.bind("menu"))
		var center = stick_from if stick_id >= 0 else Vector2(180, 560)
		ui.draw_circle(center, 90, Color(0, 0, 0, 0.25))
		ui.draw_circle(center + stick * 60, 35, Color.WHITE)
		var label = "İN" if riding >= 0 else ("KONUŞ" if player.position.distance_to(TALKER) < 3 else "BİN")
		button(Rect2(1400, 400, 160, 100), label, act, true)
		if riding >= 0:
			button(GAS, "GAZ", Callable(self, "nothing"), true)
			button(BRAKE, "FREN", Callable(self, "nothing"))
			button(Rect2(1180, 440, 170, 100), "KORNA", horn.play)

func dot(p, c):
	ui.draw_rect(Rect2(125 + p.x * 1.4, 125 + p.z * 1.4, 10, 10), c)

func nothing():
	pass
