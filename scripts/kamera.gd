extends Camera3D
# Tek ekran izometrik kamera: iki sovalyeyi kadrajlar.

const DENGE: Denge = preload("res://denge.tres")
const GERI := 60.0
const YUMUSAKLIK := 4.0

@export var sovalye1_yolu: NodePath
@export var sovalye2_yolu: NodePath

@onready var _s1: Node3D = get_node(sovalye1_yolu)
@onready var _s2: Node3D = get_node(sovalye2_yolu)


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	rotation_degrees = Vector3(-35.0, 45.0, 0.0)
	near = 0.5
	far = 300.0
	global_position = _hedef_konum()
	size = _hedef_size()


func _process(delta: float) -> void:
	var k := 1.0 - exp(-YUMUSAKLIK * delta)
	global_position = global_position.lerp(_hedef_konum(), k)
	size = lerpf(size, _hedef_size(), k)


func _hedef_konum() -> Vector3:
	var orta := (_s1.global_position + _s2.global_position) * 0.5
	return orta + global_transform.basis.z * GERI


func _hedef_size() -> float:
	var fark := absf(_s1.global_position.z - _s2.global_position.z)
	var t := clampf(fark / DENGE.lav_azami_uzaklik, 0.0, 1.0)
	return lerpf(DENGE.kamera_size_yakin, DENGE.kamera_size_uzak, t)
