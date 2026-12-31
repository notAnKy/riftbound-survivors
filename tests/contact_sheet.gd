extends SceneTree

# Dev tool: every actor on one sheet, body and face composited, so a change to
# the art can be judged as a set.
#   godot --headless --path . --script res://tests/contact_sheet.gd -- <out.png>

func _init() -> void:
	var names: Array[String] = []
	for file in DirAccess.get_files_at("res://assets/sprites"):
		if file.ends_with(".png") and not file.ends_with("_face.png") and not file.begins_with("floor"): names.append(file.trim_suffix(".png"))
	names.sort()
	var cols := 7
	var sheet := Image.create(cols * 256, int(ceil(names.size() / float(cols))) * 256, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("4b4468"))
	for i in range(names.size()):
		var at := Vector2i((i % cols) * 256, (i / cols) * 256)
		for suffix in ["", "_face"]:
			var path := ProjectSettings.globalize_path("res://assets/sprites/%s%s.png" % [names[i], suffix])
			if not FileAccess.file_exists(path): continue
			var img := Image.load_from_file(path)
			img.convert(Image.FORMAT_RGBA8)
			sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()
