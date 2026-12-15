extends Node
class_name NetworkService

signal connection_state_changed(state: String, detail: String)
signal server_message(message: Dictionary)

const DEFAULT_ENDPOINT := "ws://127.0.0.1:9000"

var endpoint := DEFAULT_ENDPOINT
var peer: WebSocketMultiplayerPeer
var state := "offline"

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func connect_to_server(next_endpoint: String = DEFAULT_ENDPOINT) -> bool:
	if state == "connecting" or state == "connected":
		return false
	endpoint = next_endpoint.strip_edges()
	if endpoint.is_empty():
		_set_state("error", "A server endpoint is required.")
		return false
	peer = WebSocketMultiplayerPeer.new()
	var result: Error = peer.create_client(endpoint)
	if result != OK:
		_set_state("error", "Unable to start the connection: %s" % error_string(result))
		peer = null
		return false
	multiplayer.multiplayer_peer = peer
	_set_state("connecting", endpoint)
	return true

func disconnect_from_server() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer = null
	_set_state("offline", "Disconnected")

func is_connected_to_server() -> bool:
	return state == "connected"

func send_command(command: Dictionary) -> bool:
	if not is_connected_to_server() or peer == null:
		return false
	var payload := JSON.stringify(command).to_utf8_buffer()
	peer.put_packet(payload)
	return true

func poll_messages() -> void:
	if peer == null or peer.get_available_packet_count() == 0:
		return
	var packet := peer.get_packet()
	var parsed = JSON.parse_string(packet.get_string_from_utf8())
	if parsed is Dictionary:
		server_message.emit(parsed)

func _process(_delta: float) -> void:
	poll_messages()

func _on_connected_to_server() -> void:
	_set_state("connected", endpoint)

func _on_connection_failed() -> void:
	_set_state("error", "The server rejected the connection.")

func _on_server_disconnected() -> void:
	_set_state("offline", "The server disconnected.")

func _set_state(next_state: String, detail: String) -> void:
	state = next_state
	connection_state_changed.emit(state, detail)
