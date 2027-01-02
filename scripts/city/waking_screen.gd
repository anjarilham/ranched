class_name WakingScreen
extends LabRoomScreen
## Waking a creature from a file, in the back room of the Lab. It reads the file
## and shows what happens; `wake_requested` asks main.gd to make the change,
## and main.gd then calls `show_creature`.

signal wake_requested(found: Dictionary)

var _picker: FileDialog
## _stage is "empty", "held", "waking" or "awake".
var _found := {}


func open(state: GameState, path: String = "") -> void:
	_enter(state, WakingRoom.new())
	if path == "":
		_show_empty()
	else:
		take(path)


## A file was dropped on the window or picked. Ignored while one is waking.
func take(path: String) -> void:
	if _stage == "waking":
		return
	var found := Waking.read(path)
	if not found["ok"]:
		_show_empty(found["error"])
		return
	_found = found
	_stage = "held"
	room.show_seed(found["kind"])
	var kind: Dictionary = Waking.KINDS[found["kind"]]
	var trouble := _state.waking_trouble(found)
	var lines := [
		[found["name"], UiSkin.GOLD, 18],
		[kind["sense"], UiSkin.TEXT, 17],
		["Most likely: %s. But one never knows." % kind["species"], UiSkin.SOFT, 16],
	]
	if trouble != "":
		lines.append([trouble, WARN, 16])
	_show_panel("Someone is asleep in here", lines, [
		["Wake it for %d coins   (Enter)" % Waking.PRICE, trouble == "", _wake, trouble != ""],
		["Another file", false, _pick, false],
		["Back   (Esc)", false, close, false],
	])


func _show_empty(trouble: String = "") -> void:
	_stage = "empty"
	_found = {}
	room.show_seed("")
	var lines := [
		["Every file has a creature asleep in it. Drop any file on this window, or choose one.", UiSkin.TEXT, 17],
		["The kind of file matters, and what is in it decides the rest. The same file always gives the same creature, and works once.", UiSkin.SOFT, 16],
		["Your file is only read. It is never changed or sent anywhere.", UiSkin.SOFT, 16],
	]
	if trouble != "":
		lines.append([trouble, WARN, 16])
	lines.append(["You have %d coins. Waking costs %d." % [_state.coins, Waking.PRICE], UiSkin.GOLD, 16])
	_show_panel("Wake a creature", lines, [["Choose a file   (Enter)", true, _pick, false], ["Back   (Esc)", false, close, false]])


func _pick() -> void:
	if _picker == null:
		_picker = FileDialog.new()
		_picker.use_native_dialog = true
		_picker.access = FileDialog.ACCESS_FILESYSTEM
		_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_picker.title = "Choose a file to wake"
		_picker.file_selected.connect(take)
		add_child(_picker)
	_picker.popup_centered(Vector2i(900, 600))


func _wake() -> void:
	if _stage != "held" or _state.waking_trouble(_found) != "":
		return
	_stage = "waking"
	_close_panel()
	wake_requested.emit(_found)


func show_creature(m: MonsterData, change: Dictionary) -> void:
	await room.wake(m)
	_stage = "awake"
	var looks := m.look()
	var lines := [
		[m.species + (", " + looks if looks != "" else ""), UiSkin.GOLD, 18],
		[m.personality, UiSkin.TEXT, 17],
		[change["about"], UiSkin.SOFT, 16],
	]
	if not change["gift"].is_empty():
		lines.append(["It has the gift of %s: %s." % [change["gift"]["from"], Retirement.describe(change["gift"])], UiSkin.TEXT, 16])
	_show_panel("This is %s!" % m.display_name, lines, [["Welcome!   (Enter)", true, close, false], ["Wake another", false, _show_empty, false]])


func _may_leave() -> bool:
	return _stage != "waking"


func _on_enter() -> void:
	match _stage:
		"empty":
			_pick()
		"held":
			_wake()
		"awake":
			close()
