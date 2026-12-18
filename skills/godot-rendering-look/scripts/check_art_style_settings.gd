extends SceneTree
## Checks every engine name in references/art-styles*.md against the running Godot build (written for 4.8).
##
## Run headless from an EMPTY temp project; the script writes small test assets there and runs --import on it:
##   <godot-exe> --headless --path <empty temp project> --script <this file> [-- --refs=<references dir>]
## Prints PASS / FAIL per name and quits with 1 on any FAIL.
##
## Checked:
## - every ```settings block: [project] keys (ProjectSettings) with quoted / enum / range values checked against the
##   setting's hint; [ClassName] keys (properties, inherited too), UPPER_CASE values (constants of that class, or
##   Class.CONSTANT) and numbers against range hints; [texture import] / [scene import] keys (from .import files the
##   engine writes for generated assets);
## - every backticked project-setting path, `Class.member` and import key in the prose;
## - every ```glsl block compiles (the headless dummy renderer parses shaders) and every ```gdscript block parses;
## - the lists below (shader words named in prose) and the behaviours the references mark (verified).

const REFERENCE_FILES: Array[String] = ["art-styles.md", "art-styles-retro.md", "art-styles-stylised.md"]

## Shader render modes named in prose; each must compile in a one-line spatial shader.
const SPATIAL_RENDER_MODES: Array[String] = [
	"unshaded", "vertex_lighting", "diffuse_toon", "specular_toon", "specular_disabled", "cull_front",
	"skip_vertex_transform", "depth_test_disabled", "fog_disabled",
]
## Sampler hints named in prose; each must compile on a sampler2D uniform.
const SAMPLER_HINTS: Array[String] = [
	"source_color", "filter_nearest", "filter_nearest_mipmap", "filter_nearest_mipmap_anisotropic", "filter_linear",
	"filter_linear_mipmap", "hint_screen_texture", "hint_depth_texture", "hint_normal_roughness_texture",
	"repeat_enable", "repeat_disable",
]
## Other shader snippets named in prose.
const SHADER_SNIPPETS: Dictionary = {
	"instance uniform": "shader_type spatial;\ninstance uniform float tint_amount = 0.0;\nvoid fragment() { ALBEDO = vec3(tint_amount); }\n",
	"light() with DIFFUSE_LIGHT / ATTENUATION": "shader_type spatial;\nvoid light() { DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI; }\n",
}

const PROJECT_ROOTS: Array[String] = ["rendering", "display", "physics", "application"]
const TEXTURE_IMPORT_ROOTS: Array[String] = ["compress", "mipmaps", "process", "detect_3d", "roughness"]
const SCENE_IMPORT_ROOTS: Array[String] = [
	"nodes", "meshes", "skins", "animation", "materials", "gltf", "import_script", "array_mesh", "mesh_library",
]
const ASSET_DIR := "res://_art_style_check"

var _fails := 0
var _passes := 0
var _seen := {}
var _texture_keys: Array[String] = []
var _scene_keys: Array[String] = []


func _init() -> void:
	var refs_dir := _refs_dir()
	print("references: ", refs_dir)
	_make_and_import_assets()
	_check_lists()
	for f in REFERENCE_FILES:
		var path := refs_dir.path_join(f)
		var text := FileAccess.get_file_as_string(path)
		if text.is_empty():
			_result(false, "file " + path, "missing or empty")
			continue
		_check_markdown(f, text)
	_check_behaviour()
	print("\n%d PASS, %d FAIL" % [_passes, _fails])
	quit(1 if _fails > 0 else 0)


func _refs_dir() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--refs="):
			return a.trim_prefix("--refs=")
	var here: String = (get_script() as Script).resource_path
	if here.begins_with("res://"):
		here = ProjectSettings.globalize_path(here)
	return here.get_base_dir().get_base_dir().path_join("references")


func _result(ok: bool, what: String, detail := "") -> void:
	if _seen.has(what):
		return
	_seen[what] = true
	if ok:
		_passes += 1
		print("PASS ", what)
	else:
		_fails += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


# --- assets and import keys ---------------------------------------------------------------------------------------

func _make_and_import_assets() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ASSET_DIR))
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.6, 0.3))
	img.save_png(ASSET_DIR + "/plain.png")
	# A glb with a NEAREST sampler and vertex colours.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0)]:
		st.set_color(Color.RED)
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(v.x, v.y))
		st.add_vertex(v)
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh.surface_set_material(0, mat)
	var root := Node3D.new()
	root.name = "pix"
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	root.add_child(mi)
	mi.owner = root
	var doc := GLTFDocument.new()
	var gs := GLTFState.new()
	doc.append_from_scene(root, gs)
	doc.write_to_filesystem(gs, ASSET_DIR + "/pix.glb")
	root.free()
	var out := []
	var code := OS.execute(OS.get_executable_path(),
			["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"], out, true)
	_result(code == 0, "asset import ran", "exit %d" % code)
	_texture_keys = _import_keys(ASSET_DIR + "/plain.png.import")
	_scene_keys = _import_keys(ASSET_DIR + "/pix.glb.import")
	_result(not _texture_keys.is_empty(), "texture .import has [params]")
	_result(not _scene_keys.is_empty(), "scene .import has [params]")


func _import_keys(path: String) -> Array[String]:
	var keys: Array[String] = []
	var in_params := false
	for line in FileAccess.get_file_as_string(path).split("\n"):
		line = line.strip_edges()
		if line.begins_with("["):
			in_params = line == "[params]"
		elif in_params and "=" in line:
			keys.append(line.get_slice("=", 0))
	return keys


# --- fixed lists --------------------------------------------------------------------------------------------------

func _check_lists() -> void:
	for m in SPATIAL_RENDER_MODES:
		var code := "shader_type spatial;\nrender_mode %s;\nvoid fragment() { ALBEDO = vec3(1.0); }\n" % m
		_result(_shader_compiles(code), "render_mode " + m)
	for h in SAMPLER_HINTS:
		var code := "shader_type spatial;\nuniform sampler2D t : %s;\nvoid fragment() { ALBEDO = texture(t, UV).rgb; }\n" % h
		_result(_shader_compiles(code), "sampler hint " + h)
	for k: String in SHADER_SNIPPETS:
		_result(_shader_compiles(SHADER_SNIPPETS[k]), "shader " + k)


func _shader_compiles(code: String) -> bool:
	var sh := Shader.new()
	sh.code = code + "\nuniform float art_style_check_sentinel;\n"
	for u in sh.get_shader_uniform_list():
		if u.name == "art_style_check_sentinel":
			return true
	return false


# --- markdown -----------------------------------------------------------------------------------------------------

func _check_markdown(file: String, text: String) -> void:
	var prose := ""
	var block := ""
	var lang := ""
	var in_block := false
	var block_no := 0
	for line in text.split("\n"):
		if line.begins_with("```"):
			if in_block:
				block_no += 1
				_check_block(file, block_no, lang, block)
				in_block = false
			else:
				in_block = true
				lang = line.trim_prefix("```").strip_edges()
				block = ""
			continue
		if in_block:
			block += line + "\n"
		else:
			prose += line + "\n"
	var span := RegEx.create_from_string("`([^`\\n]+)`")
	for m in span.search_all(prose):
		_check_token(m.get_string(1).strip_edges())


func _check_block(file: String, n: int, lang: String, body: String) -> void:
	match lang:
		"glsl":
			_result(_shader_compiles(body), "%s glsl block %d compiles" % [file, n])
		"gdscript":
			var s := GDScript.new()
			s.source_code = body
			_result(s.reload() == OK, "%s gdscript block %d parses" % [file, n])
		"settings":
			_check_settings(body)


func _check_token(tok: String) -> void:
	var root := tok.get_slice("/", 0)
	if "/" in tok and " " not in tok:
		if root in PROJECT_ROOTS:
			if tok.ends_with("/*"):
				_check_setting_prefix(tok.trim_suffix("*"))
			else:
				_result(ProjectSettings.has_setting(tok), "setting " + tok)
		elif root in TEXTURE_IMPORT_ROOTS:
			_result(tok in _texture_keys, "texture import " + tok)
		elif root in SCENE_IMPORT_ROOTS:
			_result(tok in _scene_keys, "scene import " + tok)
		return
	var cm := RegEx.create_from_string("^([A-Z][A-Za-z0-9]*)\\.([A-Za-z_][A-Za-z0-9_]*)(\\(\\))?$").search(tok)
	if cm and ClassDB.class_exists(cm.get_string(1)):
		_check_member(cm.get_string(1), cm.get_string(2))


func _check_setting_prefix(prefix: String) -> void:
	for p in ProjectSettings.get_property_list():
		if String(p.name).begins_with(prefix):
			_result(true, "setting " + prefix + "*")
			return
	_result(false, "setting " + prefix + "*")


func _check_member(cls: String, member: String) -> void:
	var ok := _has_property(cls, member) or member in ClassDB.class_get_integer_constant_list(cls, false) \
			or ClassDB.class_has_method(cls, member, false) or ClassDB.class_has_signal(cls, member) \
			or ClassDB.class_has_enum(cls, member, false)
	_result(ok, "%s.%s" % [cls, member])


func _has_property(cls: String, prop: String) -> bool:
	for p in ClassDB.class_get_property_list(cls, false):
		if p.name == prop:
			return true
	return false


func _property_info(cls: String, prop: String) -> Dictionary:
	for p in ClassDB.class_get_property_list(cls, false):
		if p.name == prop:
			return p
	return {}


# --- settings blocks ----------------------------------------------------------------------------------------------

func _check_settings(body: String) -> void:
	var section := ""
	for raw in body.split("\n"):
		var line := raw.get_slice(";", 0).strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("["):
			section = line.trim_prefix("[").trim_suffix("]")
			if section not in ["project", "texture import", "scene import"]:
				_result(ClassDB.class_exists(section), "class " + section)
			continue
		var key := line.get_slice("=", 0).strip_edges()
		var value := line.get_slice("=", 1).strip_edges() if "=" in line else ""
		match section:
			"project":
				_check_project_value(key, value)
			"texture import":
				_result(key in _texture_keys, "texture import " + key)
			"scene import":
				_result(key in _scene_keys, "scene import " + key)
			_:
				_check_class_value(section, key, value)


func _check_project_value(key: String, value: String) -> void:
	if not ProjectSettings.has_setting(key):
		_result(false, "setting " + key, "no such setting")
		return
	_result(true, "setting " + key)
	var info := {}
	for p in ProjectSettings.get_property_list():
		if p.name == key:
			info = p
	if info.is_empty() or value.is_empty():
		return
	_check_value_against_hint("setting %s = %s" % [key, value], info, value)


func _check_class_value(cls: String, key: String, value: String) -> void:
	if not ClassDB.class_exists(cls):
		return
	var info := _property_info(cls, key)
	_result(not info.is_empty(), "%s.%s" % [cls, key])
	if info.is_empty() or value.is_empty():
		return
	var qualified := RegEx.create_from_string("^([A-Z][A-Za-z0-9]*)\\.([A-Z][A-Z0-9_]+)$").search(value)
	if qualified:
		var c := qualified.get_string(1)
		_result(ClassDB.class_exists(c) and qualified.get_string(2) in ClassDB.class_get_integer_constant_list(c, false),
				"%s.%s = %s" % [cls, key, value])
	elif RegEx.create_from_string("^[A-Z][A-Z0-9_]+$").search(value):
		_result(value in ClassDB.class_get_integer_constant_list(cls, false), "%s.%s = %s" % [cls, key, value])
	else:
		_check_value_against_hint("%s.%s = %s" % [cls, key, value], info, value)


## Quoted strings against enum hints, integers against enum values, numbers against range hints.
func _check_value_against_hint(what: String, info: Dictionary, value: String) -> void:
	var hint: int = info.get("hint", PROPERTY_HINT_NONE)
	var hs: String = info.get("hint_string", "")
	if hint == PROPERTY_HINT_ENUM:
		var names: Array[String] = []
		var values: Array[int] = []
		var i := 0
		for item in hs.split(","):
			if ":" in item:
				names.append(item.get_slice(":", 0))
				i = item.get_slice(":", 1).to_int()
			else:
				names.append(item)
			values.append(i)
			i += 1
		if value.begins_with("\""):
			_result(value.trim_prefix("\"").trim_suffix("\"") in names, what, "allowed: " + hs)
		elif value.is_valid_int():
			_result(value.to_int() in values, what, "allowed: " + hs)
	elif hint == PROPERTY_HINT_RANGE and value.is_valid_float():
		var parts := hs.split(",")
		if parts.size() >= 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
			var v := value.to_float()
			var ok := (v >= parts[0].to_float() or "or_less" in hs) and (v <= parts[1].to_float() or "or_greater" in hs)
			_result(ok, what, "range " + hs)


# --- behaviour the references mark (verified) ---------------------------------------------------------------------

func _check_behaviour() -> void:
	var sv := SubViewport.new()
	_result(sv.canvas_item_default_texture_filter == Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR,
			"behaviour: SubViewport canvas filter defaults to Linear")
	_result(sv.msaa_3d == Viewport.MSAA_DISABLED and not sv.use_taa
			and sv.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "behaviour: SubViewport AA defaults off")
	_result(sv.positional_shadow_atlas_size == 2048, "behaviour: SubViewport positional shadow atlas 2048")
	sv.free()
	var ps := load(ASSET_DIR + "/pix.glb") as PackedScene
	if ps == null:
		_result(false, "behaviour: glTF test asset loads")
		return
	var inst := ps.instantiate()
	var mis := inst.find_children("*", "MeshInstance3D", true, false)
	var m: BaseMaterial3D = null
	if not mis.is_empty():
		m = (mis[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
	_result(m != null and m.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST,
			"behaviour: glTF NEAREST sampler imports as TEXTURE_FILTER_NEAREST")
	_result(m != null and m.vertex_color_use_as_albedo, "behaviour: glTF COLOR_0 sets vertex_color_use_as_albedo")
	inst.free()
	var extracted := ""
	for f in DirAccess.get_files_at(ASSET_DIR):
		if f.begins_with("pix") and f.ends_with(".png.import"):
			extracted = FileAccess.get_file_as_string(ASSET_DIR.path_join(f))
	_result("compress/mode=0" in extracted and "mipmaps/generate=true" in extracted,
			"behaviour: extracted glTF texture imports Lossless with mipmaps")
