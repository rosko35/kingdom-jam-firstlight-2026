class_name Gayzer extends AlevTemel
# Alev gayzeri (CLAUDE.md 2.4): 1 sn uyari, 1,5 sn puskurme, 2 sn bosluk dongusu.
# Ruh sondururse bir dongu atlanir (varsayim): sonraki puskurme yapilmaz; puskurme sirasindaysa kesilir.

signal uyari_basladi
signal puskurdu
signal bitti

enum Evre { BOSLUK, UYARI, PUSKURME }

@export var otomatik := true  # false: tur_basla() cagrilana kadar donmez

@onready var kutu: MeshInstance3D = $Kutu
@onready var delik: MeshInstance3D = $Delik
@onready var sekil: CollisionShape3D = $CollisionShape3D

var evre := Evre.BOSLUK
var _evre_kalan := 0.0
var _patladi := false  # bu dongude gercekten puskurdu
var _malzeme := StandardMaterial3D.new()


func _ready() -> void:
	aktif = false
	surekli_isle = true
	super._ready()
	add_to_group("tur_dinleyen")
	var b := DENGE.gayzer_boyutu
	var y := DENGE.gayzer_yuksekligi
	var kutu_sekli := BoxShape3D.new()
	kutu_sekli.size = Vector3(b, y, b)
	sekil.shape = kutu_sekli
	sekil.position.y = y * 0.5
	var m := BoxMesh.new()
	m.size = Vector3(b, y, b)
	kutu.mesh = m
	kutu.position.y = y * 0.5
	_malzeme.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	kutu.material_override = _malzeme
	var dm := CylinderMesh.new()
	dm.top_radius = b * 0.5
	dm.bottom_radius = b * 0.5
	dm.height = 0.05
	delik.mesh = dm
	delik.position.y = 0.03
	var dmal := StandardMaterial3D.new()
	dmal.albedo_color = Color(0.08, 0.08, 0.08)
	delik.material_override = dmal
	_basa_al()
	set_physics_process(otomatik)


# Tur basladiginda cagrilir: iki serit ayni fazdan baslar
func tur_basla() -> void:
	_basa_al()
	set_physics_process(true)


func _basa_al() -> void:
	sonuk = false
	aktif = false
	_patladi = false
	evre = Evre.BOSLUK
	_evre_kalan = DENGE.gayzer_bosluk
	_gorunum()


func sondur(_sure: float) -> void:
	if sonuk:
		return
	sonuk = true  # bir dongu atlanacak; ruh bosuna enerji harcamasin
	_yayini_guncelle()
	if _patladi:
		_patladi = false
		bitti.emit()
	sondu.emit()
	_gorunum()


func _physics_process(delta: float) -> void:
	_evre_kalan -= delta
	if _evre_kalan > ESIK:
		return
	match evre:
		Evre.BOSLUK:
			evre = Evre.UYARI
			_evre_kalan += DENGE.gayzer_uyari
			if not sonuk:
				uyari_basladi.emit()
		Evre.UYARI:
			evre = Evre.PUSKURME
			_evre_kalan += DENGE.gayzer_puskurme
			if not sonuk:
				aktif = true
				_patladi = true
				puskurdu.emit()
		Evre.PUSKURME:
			evre = Evre.BOSLUK
			_evre_kalan += DENGE.gayzer_bosluk
			aktif = false
			if _patladi:
				_patladi = false
				bitti.emit()
			sonuk = false  # atlanan dongu bitti
	_gorunum()


func _gorunum() -> void:
	if evre == Evre.UYARI and not sonuk:
		kutu.visible = true
		_malzeme.albedo_color = Color(1.0, 0.6, 0.1, 0.3)
	elif evre == Evre.PUSKURME and aktif and not sonuk:
		kutu.visible = true
		_malzeme.albedo_color = Color(1.0, 0.1, 0.05, 0.85)
	else:
		kutu.visible = false
