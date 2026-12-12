class_name KorYagmuru extends Node3D
# Kor yagmuru bolgesi (CLAUDE.md 2.4): araliklarla yerde halka belirir, 1 sn sonra kor duser.
# Iki serit ayni tohumla ayni sirada halka uretir (esitlik kurali).

const DENGE: Denge = preload("res://denge.tres")
const ESIK := 0.0001
const KOR: PackedScene = preload("res://scenes/kor.tscn")

@export var bolge := Vector2(8.0, 8.0)  # x, z boyutu; merkez dugumun konumu
@export var tohum := 1
@export var otomatik := true  # false: tur_basla() cagrilana kadar yagmaz

var _rng := RandomNumberGenerator.new()
var _kalan := 0.0


func _ready() -> void:
	add_to_group("tur_dinleyen")
	_basa_al()
	set_physics_process(otomatik)


func tur_basla() -> void:
	for c in get_children():
		if c is Kor:
			c.queue_free()
	_basa_al()
	set_physics_process(true)


func _basa_al() -> void:
	_rng.seed = tohum
	_kalan = DENGE.kor_araligi


func _physics_process(delta: float) -> void:
	_kalan -= delta
	if _kalan > ESIK:
		return
	_kalan += DENGE.kor_araligi
	halka_olustur(Vector3(_rng.randf_range(-bolge.x * 0.5, bolge.x * 0.5), 0.0,
			_rng.randf_range(-bolge.y * 0.5, bolge.y * 0.5)))


# Yerel konuma halka + kor koyar
func halka_olustur(yerel: Vector3) -> Kor:
	var k: Kor = KOR.instantiate()
	add_child(k)
	k.position = yerel
	return k
