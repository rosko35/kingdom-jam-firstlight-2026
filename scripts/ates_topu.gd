class_name AtesTopu extends AlevTemel
# Yuvarlanan ates topu (CLAUDE.md 2.4): seridi enine ileri geri kat eder.

@export var otomatik := true  # false: tur_basla() cagrilana kadar yuvarlanmaz

@onready var kutu: MeshInstance3D = $Kutu
@onready var sekil: CollisionShape3D = $CollisionShape3D

var yon := 1.0  # +1 sag, -1 sol (serit yerel x)
var _malzeme := StandardMaterial3D.new()


func _ready() -> void:
	surekli_isle = true
	super._ready()
	add_to_group("tur_dinleyen")
	var r := DENGE.ates_topu_yaricapi
	var s := SphereShape3D.new()
	s.radius = r
	sekil.shape = s
	sekil.position.y = r
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	kutu.mesh = m
	kutu.position.y = r
	kutu.material_override = _malzeme
	_renk(false)
	sondu.connect(func() -> void: _renk(true))
	yeniden_yandi.connect(func() -> void: _renk(false))
	_basa_al()
	set_physics_process(otomatik)


# Yolun yari uzunlugu (yerel x): topun merkezi duvara kadar gider
func sinir() -> float:
	return DENGE.serit_genisligi * 0.5 - DENGE.ates_topu_yaricapi


func tur_basla() -> void:
	_basa_al()
	set_physics_process(true)


func _basa_al() -> void:
	position.x = -sinir()
	yon = 1.0


func _physics_process(delta: float) -> void:
	super(delta)
	position.x += yon * DENGE.ates_topu_hizi * delta
	var s := sinir()
	if absf(position.x) >= s:
		position.x = signf(position.x) * s
		yon = -signf(position.x)
	# Yuvarlanma: +x'e giderken saat yonunde (z ekseni)
	kutu.rotation.z -= yon * DENGE.ates_topu_hizi / DENGE.ates_topu_yaricapi * delta


func _renk(sonuk_gorunum: bool) -> void:
	_malzeme.albedo_color = Color(0.4, 0.4, 0.4) if sonuk_gorunum else Color(1.0, 0.3, 0.05)


func _uyari_parlat(parlak: bool) -> void:
	_renk(not parlak)
