extends SceneTree
# Slicer for the CraftPix "Xmas Snowball" snowman sprite sheet
# (free pack, OGA-BY 3.0: https://opengameart.org/content/angry-snowman-sprite).
#
# Cuts the raw sheet into per-animation frame strips and builds the SpriteFrames
# resource used by characters/snowman/snowman.tscn.
#
# Run headless from the project root:
#   & "C:\Game Dev\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --headless --path . -s res://tools/slice_snowman.gd

const SHEET := "C:/Game Dev/Assets/craftpix-net-622365-xmas-snowball-character-free-sprite/xmas snowball sprite/png/xmas snowball sprite(3).png"
const OUT_DIR := "res://characters/snowman"

const ALPHA_THRESHOLD := 16
# Components narrower than this are splash debris / rotated text labels, not frames.
const MIN_FRAME_WIDTH := 150
# Rows of the sheet as [name, y0, y1], verified against the sheet's rotated labels.
const ROWS := [
	["walk", 1117, 1395],
	["idle", 1605, 1892],
	["hurt", 2102, 2400],
	["attack", 2537, 2914],
	["dead", 3042, 3368],
]
# Playback speed (fps) per animation.
const SPEEDS := {
	"idle": 5.0,
	"walk": 8.0,
	"hurt": 12.0,
	"attack": 6.0,
	"dead": 10.0,
}
# Animations that play once instead of looping.
const ONE_SHOT := ["hurt", "attack", "dead"]

var _data: PackedByteArray
var _w := 0
var _h := 0

func _init() -> void:
	var img := Image.load_from_file(SHEET)
	if img == null:
		push_error("Could not load sheet: %s" % SHEET)
		quit(1)
		return
	img.convert(Image.FORMAT_RGBA8)
	_w = img.get_width()
	_h = img.get_height()
	_data = img.get_data()

	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	# Collect frames per animation first, so all strips share one cell size.
	var per_anim := {}
	for row in ROWS:
		per_anim[row[0]] = _extract_frames(row[1], row[2])

	var cell_w := 0
	var cell_h := 0
	for anim in per_anim:
		for f in per_anim[anim]:
			cell_w = maxi(cell_w, f[1] - f[0] + 1)
			cell_h = maxi(cell_h, f[3] - f[2] + 1)

	var ext_resources: Array = []  # [id, anim]
	var sub_resources: Array = []  # [id, anim, frame_index, rect]
	var animations: Array = []
	var ext_id := 0
	var sub_id := 0
	for row in ROWS:
		var anim: String = row[0]
		var frames: Array = per_anim[anim]
		var tex_id := "tex_%s" % anim
		ext_resources.append([tex_id, anim])
		var frame_ids: Array = []
		for i in frames.size():
			var f: Array = frames[i]
			var sub := "atlas_%s_%d" % [anim, i]
			# Region in strip texture coordinates: cell i, bottom-aligned.
			var rect := Rect2i(i * cell_w + (cell_w - (f[1] - f[0] + 1)) / 2, cell_h - (f[3] - f[2] + 1), f[1] - f[0] + 1, f[3] - f[2] + 1)
			sub_resources.append([sub, tex_id, rect])
			frame_ids.append(sub)
			sub_id += 1
		animations.append([anim, frame_ids])

		# Write the strip.
		var strip := Image.create(cell_w * frames.size(), cell_h, false, Image.FORMAT_RGBA8)
		for i in frames.size():
			var f: Array = frames[i]
			var frame_img := img.get_region(Rect2i(f[0], f[2], f[1] - f[0] + 1, f[3] - f[2] + 1))
			var dest_x: int = i * cell_w + (cell_w - (f[1] - f[0] + 1)) / 2
			var dest_y: int = cell_h - (f[3] - f[2] + 1)
			strip.blit_rect(frame_img, Rect2i(Vector2i.ZERO, frame_img.get_size()), Vector2i(dest_x, dest_y))
		strip.save_png("%s/snowman_%s.png" % [OUT_DIR, anim])
		print("%s: %d frames, cell %dx%d" % [anim, frames.size(), cell_w, cell_h])

	_write_sprite_frames_tres(ext_resources, sub_resources, animations)
	quit(0)


func _mask(x: int, y: int) -> bool:
	return _data[(y * _w + x) * 4 + 3] > ALPHA_THRESHOLD


func _extract_frames(y0: int, y1: int) -> Array:
	# Connected-component labeling (4-connected) over the row's alpha mask.
	var row_h := y1 - y0 + 1
	var labels := PackedInt32Array()
	labels.resize(_w * row_h)
	labels.fill(-1)
	var comps: Array = []
	var next_label := 0
	for sy in row_h:
		for sx in _w:
			if not _mask(sx, y0 + sy) or labels[sy * _w + sx] != -1:
				continue
			var stack: Array = [sy * _w + sx]
			labels[sy * _w + sx] = next_label
			var x0 := sx
			var x1 := sx
			var by0 := sy
			var by1 := sy
			while not stack.is_empty():
				var cur: int = stack.pop_back()
				var cy := cur / _w
				var cx := cur % _w
				x0 = mini(x0, cx)
				x1 = maxi(x1, cx)
				by0 = mini(by0, cy)
				by1 = maxi(by1, cy)
				for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
					var nx: int = cx + d[0]
					var ny: int = cy + d[1]
					if nx < 0 or nx >= _w or ny < 0 or ny >= row_h:
						continue
					if labels[ny * _w + nx] != -1 or not _mask(nx, y0 + ny):
						continue
					labels[ny * _w + nx] = next_label
					stack.append(ny * _w + nx)
			comps.append([x0, x1, y0 + by0, y0 + by1])
			next_label += 1

	# Keep frame-sized components only; order by sub-band (the dead row cascades
	# over two bands) then left to right.
	var frames: Array = []
	for c in comps:
		if c[1] - c[0] + 1 >= MIN_FRAME_WIDTH:
			frames.append(c)
	frames.sort_custom(func(a, b):
		var ba: int = (a[2] - y0) / 340
		var bb: int = (b[2] - y0) / 340
		if ba != bb:
			return ba < bb
		return a[0] < b[0])
	return frames


func _write_sprite_frames_tres(ext_resources: Array, sub_resources: Array, animations: Array) -> void:
	var lines: PackedStringArray = []
	lines.append("[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]" % [ext_resources.size() + sub_resources.size() + 1])
	lines.append("")
	for ext in ext_resources:
		lines.append("[ext_resource type=\"Texture2D\" path=\"res://characters/snowman/snowman_%s.png\" id=\"%s\"]" % [ext[1], ext[0]])
	lines.append("")
	for sub in sub_resources:
		lines.append("[sub_resource type=\"AtlasTexture\" id=\"%s\"]" % sub[0])
		lines.append("atlas = ExtResource(\"%s\")" % sub[1])
		lines.append("region = Rect2(%d, %d, %d, %d)" % [sub[2].position.x, sub[2].position.y, sub[2].size.x, sub[2].size.y])
		lines.append("")
	lines.append("[resource]")
	var anim_entries: PackedStringArray = []
	for anim in animations:
		var name: String = anim[0]
		var frame_ids: Array = anim[1]
		var frames: PackedStringArray = []
		for fid in frame_ids:
			frames.append("SubResource(\"%s\")" % fid)
		anim_entries.append("{")
		anim_entries.append("\"frames\": [%s]," % ", ".join(frames))
		anim_entries.append("\"loop\": %s," % ["false" if ONE_SHOT.has(name) else "true"])
		anim_entries.append("\"name\": &\"%s\"," % name)
		anim_entries.append("\"speed\": %s" % SPEEDS[name])
		anim_entries.append("},")
	lines.append("animations = [%s]" % "".join(anim_entries).trim_suffix(","))
	var file := FileAccess.open("%s/snowman_frames.tres" % OUT_DIR, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("wrote %s/snowman_frames.tres" % OUT_DIR)
