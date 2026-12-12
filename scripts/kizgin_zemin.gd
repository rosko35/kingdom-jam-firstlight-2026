class_name KizginZemin extends Area3D
# Kizgin zemin (CLAUDE.md 2.4): ustunde duruldugu surece odunu yavasca isitir. Ruh sonduremez.

const DENGE: Denge = preload("res://denge.tres")


func _ready() -> void:
	collision_layer = 8  # katman 4: Tehlike
	collision_mask = 2   # katman 2: Sovalye
	body_entered.connect(_girdi)
	body_exited.connect(_cikti)


func _girdi(b: Node3D) -> void:
	var s := b as Sovalye
	if s != null:
		s.odun.isi_kaynagi_ata(self, DENGE.odun_isinma_kizgin_zemin)


func _cikti(b: Node3D) -> void:
	var s := b as Sovalye
	if s != null:
		s.odun.isi_kaynagi_kaldir(self)
