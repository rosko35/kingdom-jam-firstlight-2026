class_name Sovalye extends CharacterBody3D

signal atildi
signal sunaga_ulasti
signal indi  # havada yeterince kaldiktan sonra yere basti

const DENGE: Denge = preload("res://denge.tres")
const ESIK := 0.0001  # ayrik adimda sayaclarin kayan nokta payi

@export var takim := 1  # 1 mavi, 2 kirmizi
@export var cihaz := 0

@onready var girdi: OyuncuGirdisi = $OyuncuGirdisi
@onready var govde: MeshInstance3D = $Govde
@onready var odun: Odun = $Odun

# Tur akisi kapatir: geri sayimda, bitiste ve elenince hareket yok
var aktif := true
var sariyor := false

var _yercekimi := 0.0
var _sicrama_hizi := 0.0
var _bakis := Vector3(0.0, 0.0, -1.0)
var _atilma_kalan := 0.0
var _bekleme_kalan := 0.0
var _ruzgar_kalan := 0.0
var _havada_sure := 0.0


func _ready() -> void:
	girdi.cihaz = cihaz
	# Sabit yukseklik ve kosu hizindaki mesafeden turet
	var sure := DENGE.sicrama_mesafesi / DENGE.sovalye_kosu_hizi
	_yercekimi = 8.0 * DENGE.sicrama_yuksekligi / (sure * sure)
	_sicrama_hizi = 4.0 * DENGE.sicrama_yuksekligi / sure
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.45, 1.0) if takim == 1 else Color(1.0, 0.25, 0.25)
	govde.material_override = m
	atildi.connect(func() -> void: odun.isit(DENGE.atilma_isi))


# Parkurdaki ilerleme (m): parkur z=0'dan -z yonune uzanir
func ilerleme() -> float:
	return -global_position.z


# Odun yanmissa sovalye diz coker, hareket edemez
func kilitli() -> bool:
	return not aktif or odun.durum == Odun.Durum.YANDI


func ruzgar_ver(sure: float) -> void:
	_ruzgar_kalan = sure


func ruzgarda_mi() -> bool:
	return _ruzgar_kalan > ESIK


# Sunak cagirir
func sunaktan_gecti() -> void:
	odun.sifirla()
	sunaga_ulasti.emit()


func kosu_hizi() -> float:
	var h := DENGE.sovalye_kosu_hizi
	if sariyor:
		h *= 1.0 - DENGE.odun_sarma_hiz_kaybi
	if ruzgarda_mi():
		h *= 1.0 + DENGE.ruh_ruzgari_hiz_orani
	return h


func _physics_process(delta: float) -> void:
	if _ruzgar_kalan > 0.0:
		_ruzgar_kalan -= delta
	if kilitli():
		sariyor = false
		_atilma_kalan = 0.0
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y = 0.0 if is_on_floor() else velocity.y - _yercekimi * delta
		move_and_slide()
		return

	sariyor = girdi.r2_basili()
	var yon := girdi.dunya_yonu()
	if yon.length() > 0.0:
		_bakis = yon.normalized()
	if _bekleme_kalan > 0.0:
		_bekleme_kalan -= delta

	if _atilma_kalan <= ESIK and _bekleme_kalan <= ESIK and girdi.kare_basildi():
		_atilma_kalan = DENGE.atilma_suresi
		atildi.emit()

	if _atilma_kalan > ESIK:
		velocity.x = _bakis.x * DENGE.atilma_hizi
		velocity.z = _bakis.z * DENGE.atilma_hizi
		_atilma_kalan -= delta
		if _atilma_kalan <= ESIK:
			_bekleme_kalan = DENGE.atilma_bekleme
	else:
		var h := kosu_hizi()
		velocity.x = yon.x * h
		velocity.z = yon.z * h

	if is_on_floor():
		velocity.y = 0.0
		if girdi.carpi_basildi():
			velocity.y = _sicrama_hizi - 0.5 * _yercekimi * delta  # ayrik adim duzeltmesi
	else:
		velocity.y -= _yercekimi * delta
	move_and_slide()
	if is_on_floor():
		if _havada_sure > DENGE.inis_en_az_havada:
			indi.emit()
		_havada_sure = 0.0
	else:
		_havada_sure += delta
