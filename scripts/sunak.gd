class_name Sunak extends Area3D
# Bolum sonu sunagi (CLAUDE.md 2.6). Bir kez yanar; donus noktasi DEGILDIR.

signal yandi(sovalye: Sovalye)

@onready var kaide: MeshInstance3D = $Kaide

var yanik := false
var _malzeme := StandardMaterial3D.new()


func _ready() -> void:
	collision_layer = 32  # katman 6: Tetikleyici
	collision_mask = 2    # katman 2: Sovalye
	body_entered.connect(_girdi)
	kaide.material_override = _malzeme
	_renk()


func _girdi(b: Node3D) -> void:
	var s := b as Sovalye
	if s == null or yanik:
		return
	yanik = true
	_renk()
	s.sunaktan_gecti()
	yandi.emit(s)


func _renk() -> void:
	_malzeme.albedo_color = Color(1.0, 0.55, 0.1) if yanik else Color(0.3, 0.3, 0.32)
