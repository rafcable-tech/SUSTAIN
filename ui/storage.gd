extends RefCounted
## The manual save remains available after starting a different campaign.
const MANUAL = "user://campaign.json"
const AUTO = "user://dawn.json"
const SETTINGS = "user://settings.cfg"


static func save(game, path: String) -> bool:
	var out := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not out:
		return false
	out.store_string(JSON.stringify(game.snapshot(), "", false, true))
	out.flush()
	var ok := out.get_error() == OK
	out.close()
	if not ok:
		return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


static func load_into(game, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return false
	return game.restore(json.data)


static func last_save() -> String:
	if not FileAccess.file_exists(AUTO):
		return MANUAL if FileAccess.file_exists(MANUAL) else ""
	if FileAccess.file_exists(MANUAL) and FileAccess.get_modified_time(MANUAL) > FileAccess.get_modified_time(AUTO):
		return MANUAL
	return AUTO
