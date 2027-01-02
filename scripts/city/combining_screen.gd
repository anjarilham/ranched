class_name CombiningScreen
extends LabRoomScreen
## Combining two creatures, in a back room of the Lab. The player picks who gives
## the body and who the colours and the part, sees who would come of it, and is
## asked once more. `combine_requested` asks main.gd to make the change, and
## main.gd then calls `show_child`.

signal combine_requested(body_id: String, giver_id: String)

const ROLES := ["Gives its body and its moves:", "Gives its colours and its part:"]

## Who is picked for each role. _stage is "pick", "sure", "busy" or "done".
var picked: Array[String] = ["", ""]
var _names: Array[String] = ["", ""]
var _colors := []


func open(state: GameState) -> void:
	_enter(state, CombiningRoom.new())
	picked = [state.monster_order[0], state.monster_order[1]]
	for i in range(2):
		(room as CombiningRoom).show_parent(i, state.monsters[picked[i]])
	_show_pair()


## Picking the one who has the other role swaps the two.
func pick(role: int, id: String) -> void:
	if _stage != "pick" or picked[role] == id:
		return
	if picked[1 - role] == id:
		picked[1 - role] = picked[role]
		(room as CombiningRoom).show_parent(1 - role, _state.monsters[picked[1 - role]])
	picked[role] = id
	(room as CombiningRoom).show_parent(role, _state.monsters[id])
	_show_pair(true)


func _show_pair(quiet: bool = false) -> void:
	_stage = "pick"
	var trouble := _state.combining_trouble(picked[0], picked[1])
	var lines := []
	for role in range(2):
		lines.append([ROLES[role], UiSkin.SOFT, 15])
		lines.append(_choices(role))
	if trouble == "":
		var m := _state.preview_combining(picked[0], picked[1])
		(room as CombiningRoom).show_preview(m)
		lines.append(["It would be %s" % _kind(m), UiSkin.GOLD, 17])
		if m.learned_move != "":
			lines.append([Combining.describe_move(m), UiSkin.TEXT, 15])
		lines.append([_start(m), UiSkin.TEXT, 15])
	else:
		(room as CombiningRoom).show_preview(null)
		lines.append([trouble, WARN, 16])
	_show_panel("Combine two creatures", lines, [["Combine them   (Enter)", trouble == "", _ask, trouble != ""], ["Back   (Esc)", false, close, false]], quiet)


func _kind(m: MonsterData) -> String:
	return "%s %s." % [SpeciesCatalog.one(m.species), m.look() if m.mixed_with != "" else "like any other"]


func _start(m: MonsterData) -> String:
	var more := Combining.describe(m)
	return "Young again. " + ("It starts with %s." % more if more != "" else "These two have not learned enough yet to hand anything down.")


func _choices(role: int) -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for id in _state.monster_order:
		var m: MonsterData = _state.monsters[id]
		var chosen := picked[role] == id
		var btn := Button.new()
		btn.text = m.display_name
		btn.icon = UiSkin.icon(m.body() if role == 0 else Combining.look_of(m))
		btn.expand_icon = true
		btn.clip_text = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(128, 38)
		btn.add_theme_font_size_override("font_size", 15)
		UiSkin.dress(btn, UiSkin.PICKED if chosen else UiSkin.PLAIN, chosen)
		btn.pressed.connect(pick.bind(role, id))
		grid.add_child(btn)
	return grid


## It cannot be undone and is saved at once, so it takes a second yes.
func _ask() -> void:
	if _stage != "pick" or _state.combining_trouble(picked[0], picked[1]) != "":
		return
	_stage = "sure"
	_names.clear()
	_colors.clear()
	for id in picked:
		var m: MonsterData = _state.monsters[id]
		_names.append(m.display_name)
		_colors.append(CreatureRig.SCULPTED[Combining.look_of(m)].get_script_constant_map()["PALETTE"][0])
	_show_panel("Are you sure?", [
		["%s and %s will both be gone for good." % _names, WARN, 18],
		["Nobody can turn them back. In their place comes one young creature: %s" % _kind(_state.preview_combining(picked[0], picked[1])), UiSkin.TEXT, 16],
	], [["Yes, combine them   (Enter)", true, _combine, false], ["Not yet   (Esc)", false, _show_pair, false]])


func _combine() -> void:
	if _stage != "sure":
		return
	_stage = "busy"
	_close_panel()
	combine_requested.emit(picked[0], picked[1])


func show_child(m: MonsterData) -> void:
	await (room as CombiningRoom).combine(m, _colors)
	_stage = "done"
	var lines := [
		["%s, from %s and %s." % [m.species, _names[0], _names[1]], UiSkin.GOLD, 18],
		[m.look().left(1).to_upper() + m.look().substr(1) + "." if m.mixed_with != "" else "It looks like any other of its kind.", UiSkin.TEXT, 17],
		[m.personality, UiSkin.TEXT, 17],
	]
	if m.learned_move != "":
		lines.append([Combining.describe_move(m), UiSkin.TEXT, 16])
	lines.append([_start(m), UiSkin.SOFT, 16])
	_show_panel("This is %s!" % m.display_name, lines, [["Welcome!   (Enter)", true, close, false]])


func _may_leave() -> bool:
	return _stage != "busy"


func _on_enter() -> void:
	match _stage:
		"pick":
			_ask()
		"sure":
			_combine()
		"done":
			close()


func _on_escape() -> void:
	if _stage == "sure":
		_show_pair()
	else:
		close()
