class_name RanchMaterials
extends RefCounted

var _cel_shader: Shader
var _outline_shader: Shader
var _water_shader: Shader
var _cache: Dictionary = {}


func _init() -> void:
	_cel_shader = load("res://shaders/cel_ink.gdshader")
	_outline_shader = load("res://shaders/ink_outline.gdshader")
	_water_shader = load("res://shaders/water_stream.gdshader")


func cel(
	key: String,
	color: Color,
	outline_width: float = 0.032,
	grain: float = 0.07,
	crosshatch: float = 0.22,
	emission_col: Color = Color.BLACK,
	emission_strength: float = 0.0
) -> ShaderMaterial:
	if _cache.has(key):
		return _cache[key]

	var mat := ShaderMaterial.new()
	mat.shader = _cel_shader
	mat.set_shader_parameter("albedo_color", color)
	mat.set_shader_parameter("grain_strength", grain)
	mat.set_shader_parameter("crosshatch_strength", crosshatch)
	mat.set_shader_parameter("emission_color", emission_col)
	mat.set_shader_parameter("emission_strength", emission_strength)

	if outline_width > 0.001:
		var outline := ShaderMaterial.new()
		outline.shader = _outline_shader
		outline.set_shader_parameter("outline_color", Color(0.08, 0.07, 0.06, 1.0))
		outline.set_shader_parameter("outline_width", outline_width)
		mat.next_pass = outline

	_cache[key] = mat
	return mat


func water(key: String, flow_speed: float = 0.85) -> ShaderMaterial:
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = _water_shader
	mat.set_shader_parameter("flow_speed", flow_speed)
	_cache[key] = mat
	return mat
