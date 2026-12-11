class_name Sovalye extends CharacterBody3D

signal atildi

const DENGE: Denge = preload("res://denge.tres")

@export var takim := 1  # 1 mavi, 2 kirmizi
@export var cihaz := 0

@onready var girdi: OyuncuGirdisi = $OyuncuGirdisi
@onready var govde: MeshInstance3D = $Govde

var _yercekimi := 0.0
var _sicrama_hizi := 0.0
var _bakis := Vector3(0.0, 0.0, -1.0)
var _atilma_kalan := 0.0
var _bekleme_kalan := 0.0


func _ready() -> void:
	girdi.cihaz = cihaz
	# Sabit yukseklik ve kosu hizindaki mesafeden turet
	var sure := DENGE.sicrama_mesafesi / DENGE.sovalye_kosu_hizi
	_yercekimi = 8.0 * DENGE.sicrama_yuksekligi / (sure * sure)
	_sicrama_hizi = 4.0 * DENGE.sicrama_yuksekligi / sure
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.45, 1.0) if takim == 1 else Color(1.0, 0.25, 0.25)
	govde.material_override = m


func _physics_process(delta: float) -> void:
	var yon := girdi.dunya_yonu()
	if yon.length() > 0.0:
		_bakis = yon.normalized()
	if _bekleme_kalan > 0.0:
		_bekleme_kalan -= delta

	if _atilma_kalan <= 0.0 and _bekleme_kalan <= 0.0 and girdi.kare_basildi():
		_atilma_kalan = DENGE.atilma_suresi
		atildi.emit()

	if _atilma_kalan > 0.0:
		velocity.x = _bakis.x * DENGE.atilma_hizi
		velocity.z = _bakis.z * DENGE.atilma_hizi
		_atilma_kalan -= delta
		if _atilma_kalan <= 0.0:
			_bekleme_kalan = DENGE.atilma_bekleme
	else:
		velocity.x = yon.x * DENGE.sovalye_kosu_hizi
		velocity.z = yon.z * DENGE.sovalye_kosu_hizi

	if is_on_floor():
		velocity.y = 0.0
		if girdi.carpi_basildi():
			velocity.y = _sicrama_hizi - 0.5 * _yercekimi * delta  # ayrik adim duzeltmesi
	else:
		velocity.y -= _yercekimi * delta
	move_and_slide()
