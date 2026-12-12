class_name Kor extends AlevTemel
# Tek bir kor: yerde kirmizi halka belirir, 1 sn sonra kor duser (CLAUDE.md 2.4).
# Dusene kadar sondurulebilir (ruh havadaki koru sondurur); carpinca halkadaki sovalyenin odunu isinir.

signal carpti

@onready var kutu: MeshInstance3D = $Kutu    # havadaki kor
@onready var halka: MeshInstance3D = $Halka  # uyari halkasi
@onready var sekil: CollisionShape3D = $CollisionShape3D

var _gecen := 0.0
var _bitti := false


func _ready() -> void:
	aktif = false  # surekli alev degil; isi yalniz carpma aninda verilir
	surekli_isle = true
	super._ready()
	var r := DENGE.kor_halka_yaricapi
	var y := DENGE.kor_dusme_yuksekligi
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = y
	sekil.shape = s
	sekil.position.y = y * 0.5
	var hm := CylinderMesh.new()
	hm.top_radius = r
	hm.bottom_radius = r
	hm.height = 0.02
	halka.mesh = hm
	halka.position.y = 0.04
	var hmal := StandardMaterial3D.new()
	hmal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmal.albedo_color = Color(1.0, 0.1, 0.05, 0.45)
	halka.material_override = hmal
	var km := SphereMesh.new()
	km.radius = 0.25
	km.height = 0.5
	kutu.mesh = km
	kutu.position.y = y
	var kmal := StandardMaterial3D.new()
	kmal.albedo_color = Color(1.0, 0.35, 0.05)
	kutu.material_override = kmal
	sondu.connect(_sondu)


func _physics_process(delta: float) -> void:
	super(delta)
	if _bitti:
		return
	_gecen += delta
	var t := clampf(_gecen / DENGE.kor_bekleme, 0.0, 1.0)
	kutu.position.y = lerpf(DENGE.kor_dusme_yuksekligi, 0.25, t)
	if _gecen >= DENGE.kor_bekleme - ESIK:
		_carp()


func _carp() -> void:
	_bitti = true
	remove_from_group("sondurulebilir")
	for b in get_overlapping_bodies():
		var s := b as Sovalye
		if s != null:
			s.odun.isit(DENGE.kor_isisi)
	carpti.emit()
	await get_tree().create_timer(0.3).timeout
	queue_free()


# Havada sondurulen kor dusmeden yok olur
func _sondu() -> void:
	if _bitti:
		return
	_bitti = true
	remove_from_group("sondurulebilir")
	queue_free()


# Ruhun mesafesi yataydir: halkanin ustundeki ruh havadaki koru sondurebilir
func mesafe(nokta: Vector3) -> float:
	return Vector2(nokta.x - global_position.x, nokta.z - global_position.z).length()
