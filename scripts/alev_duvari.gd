class_name AlevDuvari extends AlevTemel

@onready var kutu: MeshInstance3D = $Kutu
var _malzeme := StandardMaterial3D.new()


func _ready() -> void:
	super._ready()
	_malzeme.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	kutu.material_override = _malzeme
	_renk(0.85)
	sondu.connect(func() -> void: _renk(0.15))
	yeniden_yandi.connect(func() -> void: _renk(0.85))


func _renk(alfa: float) -> void:
	_malzeme.albedo_color = Color(1.0, 0.1, 0.05, alfa)


func _uyari_parlat(parlak: bool) -> void:
	_renk(0.85 if parlak else 0.15)
