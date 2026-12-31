extends SceneTree

# Pass file names without .png, such as w_tesla or i_spike_shell.
# Lays the icon set out at drawn size for review. Full colour now, so unlike the
# old monochrome sheet this shows what actually ships.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var ids: Array = []
	for i in range(1, a.size()): ids.append(a[i])
	var cell := 116
	var cols := 8
	var rows := int(ceil(float(ids.size()) / float(cols)))
	var sheet := Image.create(cell * cols, cell * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.13, 0.15, 0.20, 1.0))
	for i in range(ids.size()):
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/icons/%s.png" % ids[i]))
		if img == null: continue
		img.resize(98, 98, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGBA8)
		var ox := (i % cols) * cell + (cell - img.get_width()) / 2
		var oy := int(i / cols) * cell + (cell - img.get_height()) / 2
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var col := img.get_pixel(x, y)
				if col.a <= 0.01: continue
				var bg := sheet.get_pixel(ox + x, oy + y)
				sheet.set_pixel(ox + x, oy + y, bg.lerp(col, col.a))
	sheet.save_png(out)
	print("wrote ", out)
	quit()
