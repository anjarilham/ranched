class_name RanchMaterials
extends RefCounted

var _cel_shader: Shader
var _outline_shader: Shader
var _water_shader: Shader
var _ground_shader: Shader
var _cache: Dictionary = {}


func _init() -> void:
	_cel_shader = load("res://shaders/cel_ink.gdshader")
	_outline_shader = load("res://shaders/ink_outline.gdshader")
	_water_shader = load("res://shaders/water_stream.gdshader")
	_ground_shader = load("res://shaders/ranch_ground.gdshader")


func ground() -> ShaderMaterial:
	if _cache.has("__ground__"):
		return _cache["__ground__"]
	var mat := ShaderMaterial.new()
	mat.shader = _ground_shader
	_cache["__ground__"] = mat
	return mat


func cel(
	key: String,
	color: Color,
	outline_width: float = 0.034,
	grain: float = 0.085,
	_unused_crosshatch: float = 0.0,
	emission_col: Color = Color.BLACK,
	emission_strength: float = 0.0
) -> ShaderMaterial:
	if _cache.has(key):
		return _cache[key]

	var mat := ShaderMaterial.new()
	mat.shader = _cel_shader
	mat.set_shader_parameter("albedo_color", color)
	mat.set_shader_parameter("grain_strength", grain)
	mat.set_shader_parameter("emission_color", emission_col)
	mat.set_shader_parameter("emission_strength", emission_strength)

	if outline_width > 0.001:
		var outline := ShaderMaterial.new()
		outline.shader = _outline_shader
		outline.set_shader_parameter("outline_color", Color(0.06, 0.055, 0.05, 1.0))
		outline.set_shader_parameter("outline_width", outline_width)
		mat.next_pass = outline

	_cache[key] = mat
	return mat


## For bodies made with Sculpt. All their colours are in the mesh.
func beast() -> ShaderMaterial:
	if _cache.has("__beast__"):
		return _cache["__beast__"]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/beast.gdshader")
	mat.next_pass = ShaderMaterial.new()
	mat.next_pass.shader = load("res://shaders/beast_outline.gdshader")
	_cache["__beast__"] = mat
	return mat


const PATTERNS := {
	"plain": [0, 0.030], "wood": [1, 0.032], "planks": [2, 0.032], "shingle": [3, 0.040],
	"straw": [4, 0.028], "stone": [5, 0.034], "leaves": [6, 0.036], "glow": [7, 0.0],
	"flat": [0, 0.0], "soft": [6, 0.0], "pine": [6, 0.038], "mossboard": [8, 0.032],
}


## Material for the merged meshes made by MeshBatch.
func painted(kind: String) -> ShaderMaterial:
	var key := "painted_" + kind
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/painted.gdshader")
	var spec: Array = PATTERNS.get(kind, PATTERNS["plain"])
	mat.set_shader_parameter("pattern", spec[0])
	if float(spec[1]) > 0.0:
		var outline := ShaderMaterial.new()
		outline.shader = load("res://shaders/batch_outline.gdshader")
		outline.set_shader_parameter("outline_width", spec[1])
		mat.next_pass = outline
	_cache[key] = mat
	return mat


func water(key: String, flow_speed: float = 0.75, pool: bool = false) -> ShaderMaterial:
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = _water_shader
	mat.set_shader_parameter("flow_speed", flow_speed)
	mat.set_shader_parameter("pool", pool)
	_cache[key] = mat
	return mat
