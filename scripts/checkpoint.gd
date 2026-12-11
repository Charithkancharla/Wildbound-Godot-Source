extends RefCounted
## Saves durable checkpoints. Interrupted writes leave a previous checkpoint available.

var file_path: String

func _init(path := "user://wildbound-campaign-v1.json") -> void:
	file_path = path

func read_checkpoint() -> Dictionary:
	for candidate in [file_path, file_path + ".previous"]:
		if not FileAccess.file_exists(candidate):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if data is Dictionary and data.get("version") == 1:
			return data
	return {}

func write_checkpoint(data: Dictionary) -> bool:
	var temporary := file_path + ".pending"
	var handle := FileAccess.open(temporary, FileAccess.WRITE)
	if handle == null:
		return false
	var written := handle.store_string(JSON.stringify(data))
	handle.close()
	if not written:
		return false
	var final := ProjectSettings.globalize_path(file_path)
	var previous := final + ".previous"
	if FileAccess.file_exists(final):
		if FileAccess.file_exists(previous) and DirAccess.remove_absolute(previous) != OK:
			return false
		if DirAccess.rename_absolute(final, previous) != OK:
			return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), final) == OK
