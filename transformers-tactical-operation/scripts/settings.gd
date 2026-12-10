extends Node

## Global settings manager (autoload "Settings").
## Persists audio/video preferences to user://settings.cfg and applies them
## as soon as they change.

const SETTINGS_PATH := "user://settings.cfg"

var master_volume: float = 80.0
var music_volume: float = 80.0
var sfx_volume: float = 80.0
var muted: bool = false
var fullscreen: bool = false
var vsync: bool = true


func _ready() -> void:
	load_settings()
	apply_all()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return

	master_volume = clampf(float(config.get_value("audio", "master", master_volume)), 0.0, 100.0)
	music_volume = clampf(float(config.get_value("audio", "music", music_volume)), 0.0, 100.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx", sfx_volume)), 0.0, 100.0)
	muted = bool(config.get_value("audio", "muted", muted))
	fullscreen = bool(config.get_value("video", "fullscreen", fullscreen))
	vsync = bool(config.get_value("video", "vsync", vsync))


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("audio", "muted", muted)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "vsync", vsync)

	var err := config.save(SETTINGS_PATH)
	if err != OK:
		push_warning("Could not save settings to %s (error %d)." % [SETTINGS_PATH, err])


func apply_all() -> void:
	_apply_audio()
	_apply_video()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 100.0)
	_apply_audio()
	save_settings()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 100.0)
	_apply_audio()
	save_settings()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 100.0)
	_apply_audio()
	save_settings()


func set_muted(value: bool) -> void:
	muted = value
	_apply_audio()
	save_settings()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_video()
	save_settings()


func set_vsync(value: bool) -> void:
	vsync = value
	_apply_video()
	save_settings()


func _apply_audio() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	_set_bus_mute("Master", muted)


func _set_bus_volume(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.001) / 100.0))


func _set_bus_mute(bus_name: String, is_muted: bool) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_mute(index, is_muted)


func _apply_video() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)

	var vsync_mode := DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)
