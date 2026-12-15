extends Node

const SAVE_PATH := "user://pixel_museum.json"
const SAVE_VERSION := 1
const DISPLAY_FRAME_SIZE: Vector2 = Vector2(140.0, 140.0)
const DISPLAY_FRAME_INSET: float = 12.0

var museum: Dictionary = {
	"schema_version": SAVE_VERSION,
	"rooms": [{"id": "starter", "width": 32, "height": 18}],
	"display_zones": [{"id": "zone_1", "x": 220.0, "y": 250.0, "artwork_id": ""}, {"id": "zone_2", "x": 470.0, "y": 250.0, "artwork_id": ""}, {"id": "zone_3", "x": 720.0, "y": 250.0, "artwork_id": ""}]
}
const OWN_MUSEUM_ID := "museum_you"
const OWN_PLAYER_ID := "player_you"
var active_museum_id := OWN_MUSEUM_ID
var museum_directory: Array[Dictionary] = []
var artworks: Array[Dictionary] = []
var drafts: Array[Dictionary] = []
var palette_unlocks: Array[String] = ["paper", "ink", "red", "blue", "green", "gold"]

func _ready() -> void:
	load_data()
	_initialize_museum_directory()

func _initialize_museum_directory() -> void:
	var mina_layout := _demo_museum_layout()
	mina_layout["display_zones"][0]["artwork_id"] = "demo_mina_1"
	var rook_layout := _demo_museum_layout()
	rook_layout["display_zones"][1]["artwork_id"] = "demo_rook_1"
	museum_directory = [
		{"id": OWN_MUSEUM_ID, "owner_id": OWN_PLAYER_ID, "owner_name": "You", "name": "Your Museum", "description": "Your personal pixel-art museum.", "layout": museum},
		{"id": "museum_mina", "owner_id": "player_mina", "owner_name": "Mina", "name": "Mina's Color Archive", "description": "A quiet collection of bright studies.", "layout": mina_layout, "artworks": [_demo_artwork("demo_mina_1", "Morning Blocks", "Mina", 3)]},
		{"id": "museum_rook", "owner_id": "player_rook", "owner_name": "Rook", "name": "Rook's Tiny Gallery", "description": "Small rooms, strange paintings.", "layout": rook_layout, "artworks": [_demo_artwork("demo_rook_1", "Night Window", "Rook", 1)]}
	]

func _demo_artwork(artwork_id: String, title: String, creator: String, accent_index: int) -> Dictionary:
	var pixels := PackedByteArray()
	pixels.resize(16 * 16)
	for index in pixels.size():
		var x := index % 16
		var y := index / 16
		pixels[index] = accent_index if (x + y) % 3 == 0 else 0
	return {"id": artwork_id, "title": title, "creator": creator, "description": "A visitor preview artwork.", "width": 16, "height": 16, "pixels": Marshalls.raw_to_base64(pixels), "palette_version": 1, "published_at": "2026-12-15T00:00:00"}

func _demo_museum_layout() -> Dictionary:
	return {
		"schema_version": SAVE_VERSION,
		"rooms": [{"id": "starter", "width": 32, "height": 18}],
		"display_zones": [{"id": "zone_1", "x": 220.0, "y": 250.0, "artwork_id": ""}, {"id": "zone_2", "x": 470.0, "y": 250.0, "artwork_id": ""}, {"id": "zone_3", "x": 720.0, "y": 250.0, "artwork_id": ""}]
	}

func search_museums(query: String = "") -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var normalized := query.strip_edges().to_lower()
	for entry in museum_directory:
		var searchable := "%s %s" % [entry.get("name", ""), entry.get("owner_name", "")]
		if normalized.is_empty() or searchable.to_lower().contains(normalized):
			results.append(entry)
	return results

func enter_museum(museum_id: String) -> bool:
	for entry in museum_directory:
		if String(entry.get("id", "")) == museum_id:
			active_museum_id = museum_id
			return true
	return false

func return_to_own_museum() -> void:
	active_museum_id = OWN_MUSEUM_ID

func is_own_museum() -> bool:
	return active_museum_id == OWN_MUSEUM_ID

func active_museum() -> Dictionary:
	if is_own_museum():
		return museum
	for entry in museum_directory:
		if String(entry.get("id", "")) == active_museum_id:
			var layout = entry.get("layout", {})
			if layout is Dictionary:
				return layout
	return museum

func active_museum_entry() -> Dictionary:
	for entry in museum_directory:
		if String(entry.get("id", "")) == active_museum_id:
			return entry
	return museum_directory[0] if not museum_directory.is_empty() else {}

func can_edit_active_museum() -> bool:
	return is_own_museum()

func save_data() -> void:
	var payload := {"schema_version": SAVE_VERSION, "museum": museum, "artworks": artworks, "drafts": drafts, "palette_unlocks": palette_unlocks}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))

func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and int(parsed.get("schema_version", 0)) <= SAVE_VERSION:
		museum = parsed.get("museum", museum)
		artworks.assign(parsed.get("artworks", []))
		drafts.assign(parsed.get("drafts", []))
		palette_unlocks.assign(parsed.get("palette_unlocks", palette_unlocks))

func publish_artwork(title: String, description: String, width: int, pixels: PackedByteArray) -> Dictionary:
	var artwork := {"id": "art_%s" % Time.get_unix_time_from_system(), "title": title, "creator": "You", "description": description, "width": width, "height": width, "pixels": Marshalls.raw_to_base64(pixels), "palette_version": 1, "published_at": Time.get_datetime_string_from_system()}
	artworks.append(artwork)
	save_data()
	return artwork

func update_artwork(artwork_id: String, title: String, description: String, width: int, pixels: PackedByteArray) -> Dictionary:
	for artwork in artworks:
		if String(artwork.get("id", "")) == artwork_id:
			artwork["title"] = title
			artwork["description"] = description
			artwork["width"] = width
			artwork["height"] = width
			artwork["pixels"] = Marshalls.raw_to_base64(pixels)
			artwork["updated_at"] = Time.get_datetime_string_from_system()
			save_data()
			return artwork
	return {}

func latest_artwork() -> Dictionary:
	return artworks.back() if not artworks.is_empty() else {}

func artwork_by_id(artwork_id: String) -> Dictionary:
	for artwork in artworks:
		if String(artwork.get("id", "")) == artwork_id:
			return artwork
	return {}

func is_artwork_displayed(artwork_id: String) -> bool:
	for zone in museum["display_zones"]:
		if String(zone.get("artwork_id", "")) == artwork_id:
			return true
	return false

func place_artwork_in_zone(zone_id: String, artwork_id: String) -> bool:
	if not is_own_museum():
		return false
	var artwork := artwork_by_id(artwork_id)
	if artwork.is_empty():
		return false
	for zone in museum["display_zones"]:
		if String(zone.get("artwork_id", "")) == artwork_id:
			zone["artwork_id"] = ""
	for zone in museum["display_zones"]:
		if String(zone.get("id", "")) == zone_id:
			zone["artwork_id"] = artwork_id
			save_data()
			return true
	return false

func clear_artwork_from_zone(zone_id: String) -> bool:
	if not is_own_museum():
		return false
	for zone in museum["display_zones"]:
		if String(zone.get("id", "")) == zone_id:
			zone["artwork_id"] = ""
			save_data()
			return true
	return false

func artwork_for_zone(zone: Dictionary) -> Dictionary:
	var artwork_id := String(zone.get("artwork_id", ""))
	var source_artworks: Array[Dictionary] = artworks
	if not is_own_museum():
		var active_artworks = active_museum_entry().get("artworks", [])
		if active_artworks is Array:
			source_artworks.assign(active_artworks)
	for artwork in source_artworks:
		if artwork.get("id", "") == artwork_id:
			return artwork
	return {}
