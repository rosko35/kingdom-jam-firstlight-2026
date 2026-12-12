class_name YananKopru extends Node3D
# Yanan kopru (CLAUDE.md 2.4): ustune basilinca 1,5 sn titrer, sonra coker; alti lav.
# Ruh sonduremez (sondurulebilir grubunda DEGIL). Dugumun konumu kopru ortasidir;
# zemin, kopru uzunlugu kadar bosluk birakmalidir (serit.tscn).

signal basildi(sovalye: Sovalye)
signal coktu
signal sovalye_dustu(sovalye: Sovalye)  # alt lava dusen sovalye; tur akisi takimi eler

enum Durum { SAGLAM, TITRIYOR, COKTU }

const DENGE: Denge = preload("res://denge.tres")
const ESIK := 0.0001
const KALAS_SAYISI := 5  # plan 6: 4-5 kalas

@onready var basma: Area3D = $Basma
@onready var alt_lav: Area3D = $AltLav

var durum := Durum.SAGLAM
var _kalan := 0.0
var _gecen := 0.0
var _kalaslar: Array[StaticBody3D] = []
var _gorunumler: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group("yanan_kopru")
	var uzun := DENGE.kopru_uzunlugu
	var gen := DENGE.serit_genisligi
	var boy := uzun / KALAS_SAYISI
	var km := StandardMaterial3D.new()
	km.albedo_color = Color(0.45, 0.28, 0.12)
	for i in KALAS_SAYISI:
		var z := -uzun * 0.5 + (i + 0.5) * boy
		var g := StaticBody3D.new()
		g.collision_layer = 1  # katman 1: Zemin
		g.collision_mask = 0
		g.position = Vector3(0.0, -0.1, z)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(gen, 0.2, boy + 0.02)  # kalaslar arasi dikis olmasin
		cs.shape = bs
		g.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(gen, 0.2, boy - 0.06)
		mi.mesh = bm
		mi.material_override = km
		g.add_child(mi)
		add_child(g)
		_kalaslar.append(g)
		_gorunumler.append(mi)
	_kutu_ata($Basma/CollisionShape3D, Vector3(gen, 1.0, uzun), 0.5)
	_kutu_ata($AltLav/CollisionShape3D, Vector3(gen, 2.0, uzun), -1.5)
	var lm := BoxMesh.new()
	lm.size = Vector3(gen, 0.1, uzun)
	var yuzey: MeshInstance3D = $AltLav/Yuzey
	yuzey.mesh = lm
	var lmal := StandardMaterial3D.new()
	lmal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmal.albedo_color = Color(0.9, 0.2, 0.02)
	yuzey.material_override = lmal
	basma.collision_layer = 32  # katman 6: Tetikleyici
	basma.collision_mask = 2
	alt_lav.collision_layer = 16  # katman 5: Lav
	alt_lav.collision_mask = 2
	basma.body_entered.connect(_basildi)
	alt_lav.body_entered.connect(_lava_girdi)
	set_physics_process(false)


func _kutu_ata(cs: CollisionShape3D, boyut: Vector3, y: float) -> void:
	var b := BoxShape3D.new()
	b.size = boyut
	cs.shape = b
	cs.position.y = y


func _basildi(b: Node3D) -> void:
	var s := b as Sovalye
	if s == null or durum != Durum.SAGLAM:
		return
	durum = Durum.TITRIYOR
	_kalan = DENGE.kopru_cokme_suresi
	_gecen = 0.0
	set_physics_process(true)
	basildi.emit(s)


func _lava_girdi(b: Node3D) -> void:
	var s := b as Sovalye
	if s != null:
		sovalye_dustu.emit(s)


func _physics_process(delta: float) -> void:
	if durum != Durum.TITRIYOR:
		return
	_gecen += delta
	_kalan -= delta
	# Titreme yalniz gorsel; carpisma kalaslari yerinde kalir
	for i in _gorunumler.size():
		_gorunumler[i].position.x = sin(_gecen * 60.0 + i) * 0.04
	if _kalan <= ESIK:
		_cok()


func _cok() -> void:
	durum = Durum.COKTU
	set_physics_process(false)
	for g in _kalaslar:
		(g.get_child(0) as CollisionShape3D).disabled = true
	for mi in _gorunumler:
		mi.position.x = 0.0
		var t := create_tween()
		t.tween_property(mi, "position:y", -4.0, 0.6).set_ease(Tween.EASE_IN)
		t.tween_callback(mi.hide)
	coktu.emit()
