class_name Bitis extends Area3D
# Parkur sonundaki bitis cizgisi.

signal sovalye_vardi(sovalye: Sovalye)


func _ready() -> void:
	collision_layer = 32  # katman 6: Tetikleyici
	collision_mask = 2    # katman 2: Sovalye
	body_entered.connect(_girdi)


func _girdi(b: Node3D) -> void:
	var s := b as Sovalye
	if s != null:
		sovalye_vardi.emit(s)
