extends Node2D
## ACT IV - The Throne Room. The knight came here for a life; he leaves with a promise.
## The King removes the Crown, the vortex seals the Cursed Book, the stolen people return,
## and Mara is waiting among them.

const THRONE_POS := Vector2(576, 214)
const COL_NARRATOR := Color("#e59a45")
const COL_MARA := Color("#b9c7b0")
const MARA_INDEX := 1

## [poziție, aspect blestemat, aspect după transformare]
const SPIRITS := [
	[Vector2(180, 300), "ghost", "villager_1"],
	[Vector2(300, 380), "skeleton", "villager_2"],
	[Vector2(170, 470), "phantom_knight", "royal_knight"],
	[Vector2(330, 540), "ghost", "villager_3"],
	[Vector2(420, 300), "phantom_knight", "royal_knight"],
	[Vector2(972, 300), "ghost", "villager_4"],
	[Vector2(852, 380), "skeleton", "villager_5"],
	[Vector2(982, 470), "phantom_knight", "royal_knight"],
	[Vector2(822, 540), "spirit", "villager_6"],
	[Vector2(732, 300), "phantom_knight", "royal_knight"],
]

@onready var camera: ShakeCamera = $Camera2D
@onready var throne: Throne = $Throne
@onready var spirits_root: Node2D = $Spirits
@onready var king: Actor = $King
@onready var knight: Actor = $Knight
@onready var crown: Crown = $Crown
@onready var vortex: CPUParticles2D = $Vortex
@onready var book: DarkBook = $Book
@onready var dialog: DialogBox = $DialogBox
@onready var title_banner: Label = $UI/TitleBanner
@onready var end_panel: PanelContainer = $UI/EndPanel
@onready var stats_label: Label = $UI/EndPanel/VBox/Stats
@onready var replay_button: Button = $UI/EndPanel/VBox/Replay
@onready var confetti: CPUParticles2D = $UI/Confetti

var _spirits: Array[Actor] = []
var _t := 0.0


func _ready() -> void:
	GameState.current_floor = GameState.TOP_FLOOR
	GameState.checkpoint(GameState.TOP_FLOOR)
	book.visible = false
	book.scale = Vector2.ZERO
	end_panel.visible = false
	title_banner.modulate.a = 0.0
	replay_button.pressed.connect(_on_replay)
	UiKit.style_button(replay_button, GameState.COL_GOLD, 20)
	_spawn_spirits()
	crown.reparent(king)
	crown.position = Vector2(26, -6)
	_sequence()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _spawn_spirits() -> void:
	for i in SPIRITS.size():
		var entry: Array = SPIRITS[i]
		var a := Actor.new()
		var look: String = entry[1]
		a.character_id = look
		a.sprite_scale = 2.0
		a.float_bob = look != "skeleton"
		a.tint = Color(0.75, 0.78, 0.72, 0.75) if look != "skeleton" else Color(0.90, 0.88, 0.78, 1.0)
		a.position = entry[0]
		a.face_left = a.position.x > 576.0
		a.set_meta("after", entry[2])
		a.set_meta("mara", i == MARA_INDEX)
		spirits_root.add_child(a)
		_spirits.append(a)


func _sequence() -> void:
	var pname := GameState.player_name
	# The King and the knight climb the red carpet together.
	king.position = Vector2(600, 700)
	knight.position = Vector2(540, 720)
	var k := king.walk_to(Vector2(600, 380), 110.0)
	knight.walk_to(Vector2(536, 400), 110.0)
	await k.finished
	await dialog.say("The King", "I built these halls to keep a curse out. In the end, I opened the door myself.", GameState.COL_GOLD)
	await dialog.say("The King", "You came for my crown, %s. I cannot say I blame you." % pname, GameState.COL_GOLD)
	dialog.close()
	# He wears the Crown for one last moment, then leaves it behind.
	await king.walk_to(THRONE_POS + Vector2(0, -14), 90.0).finished
	king.face(1.0)
	king.z_index = 2
	var c := create_tween()
	c.tween_property(crown, "position", Vector2(0, -34), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await c.finished
	crown.glow = false
	GameState.play_sfx("heal", false)
	GameState.shake(6.0)
	FX.burst(self, king.global_position + Vector2(0, -34), GameState.COL_GOLD, 40, 240.0, 0.8, 4.0)
	crown.reparent(throne, true)
	var set_down := create_tween()
	set_down.tween_property(crown, "position", Vector2(0, -34), 0.7).set_trans(Tween.TRANS_SINE)
	await set_down.finished
	await dialog.say("", "The King takes the Crown from his head and leaves it on the empty throne.", COL_NARRATOR)
	await dialog.say("The King", "I took her voice for a mirror that could not speak. I have heard nothing else since.", GameState.COL_GOLD)
	await _vortex_sequence()
	await _transformation()
	await dialog.say("The King", "I cannot give you back the years she lost, %s. I can unmake the order that filled the glass." % pname, GameState.COL_GOLD)
	await dialog.say("The King", "Stay. Not as my executioner - as the keeper of the gates you once begged at.", GameState.COL_GOLD)
	await dialog.say("The Knight", "I came to break your crown. I am staying for the hand I was promised.", COL_MARA)
	dialog.close()
	_show_general_title()
	await get_tree().create_timer(2.4).timeout
	_show_end_panel()


func _vortex_sequence() -> void:
	book.visible = true
	GameState.play_sfx("magic", false)
	var appear := create_tween().set_parallel()
	appear.tween_property(book, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	appear.tween_property(book, "vortex", 1.0, 1.2)
	vortex.emitting = true
	for s in _spirits:
		s.set_tremble(1.2)
	var rumble := create_tween().set_loops(6)
	rumble.tween_callback(func(): GameState.shake(4.0))
	rumble.tween_interval(0.35)
	await dialog.say("", "A vortex of light draws the darkness out of the castle and back into the Cursed Book.", COL_NARRATOR)
	dialog.close()
	for s in _spirits:
		FX.burst(self, s.global_position, Color(0.35, 0.22, 0.12), 16, 120.0, 0.5, 4.0)
	await get_tree().create_timer(1.0).timeout
	# Cartea se trântește...
	vortex.emitting = false
	var slam := create_tween()
	slam.tween_property(book, "vortex", 0.0, 0.2)
	slam.parallel().tween_property(book, "open_amount", 0.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await slam.finished
	GameState.play_sfx("slam", false, 0.0)
	GameState.shake(20.0)
	GameState.hitstop(0.12, 0.05)
	FX.flash_screen(self, Color.WHITE, 0.4)
	for s in _spirits:
		s.set_tremble(0.0)
	await get_tree().create_timer(0.5).timeout
	# ...și se ferecă
	GameState.play_sfx("parry", false)
	var lock := create_tween()
	lock.tween_property(book, "lock_amount", 1.0, 0.8)
	await lock.finished
	GameState.play_sfx("perfect", false)
	# titlul jocului apare cu litere aurii pe copertă
	await book.engrave(2.6).finished
	await get_tree().create_timer(1.6).timeout
	var shrink := create_tween().set_parallel()
	shrink.tween_property(book, "position", Vector2(1050, 560), 0.8).set_trans(Tween.TRANS_SINE)
	shrink.tween_property(book, "scale", Vector2(0.5, 0.5), 0.8).set_trans(Tween.TRANS_SINE)
	await shrink.finished


func _transformation() -> void:
	GameState.play_sfx("heal", false)
	for s in _spirits:
		var after: String = s.get_meta("after")
		FX.burst(self, s.global_position, GameState.COL_GOLD, 24, 200.0, 0.6, 3.0)
		s.set_character(after, Color.WHITE)
		s.float_bob = false
		s.face(THRONE_POS.x - s.position.x)
		if after == "royal_knight":
			# Cavalerii își recapătă chipul uman și îngenunchează
			var kneel := create_tween()
			kneel.tween_property(s, "scale", Vector2(1.1, 0.78), 0.25).set_trans(Tween.TRANS_BACK)
			kneel.parallel().tween_property(s, "position:y", s.position.y + 6.0, 0.25)
		else:
			var hop := create_tween().set_loops(2)
			hop.tween_property(s, "position:y", s.position.y - 14.0, 0.18).set_ease(Tween.EASE_OUT)
			hop.tween_property(s, "position:y", s.position.y, 0.18).set_ease(Tween.EASE_IN)
		GameState.play_sfx("blip", true, -12.0)
		await get_tree().create_timer(0.12).timeout
	await dialog.say("", "Ghosts and skeletons become the castle's people again. The Phantom Knights take human form and kneel before the King and %s." % GameState.player_name, COL_NARRATOR)
	# The bell's owner steps forward. The revenge the knight carried finally has someone to hold.
	var mara: Actor = _spirits[MARA_INDEX]
	await mara.walk_to(Vector2(492, 430), 85.0).finished
	mara.face(1.0)
	knight.face(-1.0)
	await dialog.say("Mara", "I kept the bell. I could not remember who gave it to me, but I knew not to let it go.", COL_MARA)
	await dialog.say("", "The knight who came to break a crown lowers his sword.", COL_NARRATOR)
	knight.set_tremble(0.5)
	dialog.close()


func _show_general_title() -> void:
	title_banner.text = "%s\nKEEPER OF THE GATES" % GameState.player_name.to_upper()
	title_banner.scale = Vector2(1.5, 1.5)
	confetti.emitting = true
	GameState.play_sfx("perfect", false)
	GameState.shake(8.0)
	var t := create_tween()
	t.tween_property(title_banner, "modulate:a", 1.0, 0.25)
	t.parallel().tween_property(title_banner, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_end_panel() -> void:
	stats_label.text = "Parries: %d   (Perfect: %d)\nBounce Backs at 1 HP: %d\nShadows Defeated: %d\nDeaths: %d\nTime: %s" % [
		GameState.parries, GameState.perfect_parries, GameState.bounce_backs,
		GameState.kills, GameState.deaths, GameState.run_time_text()]
	GameState.finish_run()   # povestea s-a terminat: monedele și obiectele rămân
	end_panel.visible = true
	end_panel.modulate.a = 0.0
	create_tween().tween_property(end_panel, "modulate:a", 1.0, 0.4)
	replay_button.grab_focus()


func _on_replay() -> void:
	GameState.reset_run()
	GameState.go_home()


# -----------------------------------------------------------------------------
#  Decor: sala tronului – zid de piatră, steaguri și vitralii
# -----------------------------------------------------------------------------
func _draw() -> void:
	MedievalScenery.stone_wall(self, Rect2(0, 0, 1152, 232), 64.0, 24.0, GameState.COL_STONE_DARK)
	for i in 7:
		var x := 30.0 + i * 160.0
		if x > 440.0 and x < 700.0:
			continue
		MedievalScenery.arched_window(self, Rect2(x, 60, 100, 160), true, _t + i)
	MedievalScenery.banner(self, 452.0, 52.0, 56.0, 128.0, Color("#6d2420"))
	MedievalScenery.banner(self, 644.0, 52.0, 56.0, 128.0, Color("#6d2420"))
	MedievalScenery.wood_beam(self, Rect2(0, 224, 1152, 12))
	MedievalScenery.torch(self, Vector2(424, 198), _t, 0.8)
	MedievalScenery.torch(self, Vector2(728, 198), _t + 1.4, 0.8)
