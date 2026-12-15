extends PanelContainer
class_name MuseumDirectory

signal museum_selected(museum_id: String)
signal closed

var search_input: LineEdit
var list: VBoxContainer

func _ready() -> void:
	custom_minimum_size = Vector2(560, 420)
	_build_ui()
	_refresh()

func _build_ui() -> void:
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 16)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var heading := Label.new()
	heading.text = "Find a museum"
	heading.add_theme_font_size_override("font_size", 20)
	column.add_child(heading)
	search_input = LineEdit.new()
	search_input.placeholder_text = "Search by museum or player name"
	search_input.text_changed.connect(_on_search_changed)
	column.add_child(search_input)
	list = VBoxContainer.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(list)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(closed.emit)
	column.add_child(cancel)

func _on_search_changed(_text: String) -> void:
	_refresh()

func _refresh() -> void:
	if list == null:
		return
	for child in list.get_children():
		child.queue_free()
	var museums := AppState.search_museums(search_input.text if search_input else "")
	if museums.is_empty():
		var empty := Label.new()
		empty.text = "No museums found."
		list.add_child(empty)
		return
	for museum in museums:
		var row := HBoxContainer.new()
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name := Label.new()
		name.text = "%s  —  %s" % [museum.get("name", "Unnamed Museum"), museum.get("owner_name", "Unknown player")]
		details.add_child(name)
		var description := Label.new()
		description.text = String(museum.get("description", ""))
		description.modulate = Color("#8d86a8")
		details.add_child(description)
		row.add_child(details)
		var enter := Button.new()
		enter.text = "Enter"
		enter.pressed.connect(_select_museum.bind(String(museum.get("id", ""))))
		row.add_child(enter)
		list.add_child(row)

func _select_museum(museum_id: String) -> void:
	museum_selected.emit(museum_id)
