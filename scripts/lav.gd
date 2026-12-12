class_name Lav extends Area3D
# Arkadan gelen lav (CLAUDE.md 2.5). On kenari dugumun konumudur; iki seridi birlikte kaplar.

signal basladi
signal sovalye_degdi(sovalye: Sovalye)

const DENGE: Denge = preload("res://denge.tres")

var ilerleme := 0.0  # on kenarin parkurdaki konumu (m)
var hiz := 0.0
var akiyor := false
# Ondeki sovalyeyi bulmak icin; tur akisi yaristan cikanlari siler
var takip: Array[Sovalye] = []

var _bekleme := 0.0


func _ready() -> void:
	collision_layer = 16  # katman 5: Lav
	collision_mask = 2    # katman 2: Sovalye
	body_entered.connect(_girdi)
	ilerleme = -global_position.z
	set_physics_process(false)


# Tur basladiginda cagrilir; gecikmeden sonra akmaya baslar
func baslat() -> void:
	_bekleme = DENGE.lav_gecikme
	set_physics_process(true)


func durdur() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not akiyor:
		_bekleme -= delta
		if _bekleme > 0.0:
			return
		akiyor = true
		basladi.emit()
	# Hiz parkur boyunca artar
	var t := clampf(ilerleme / DENGE.parkur_uzunlugu, 0.0, 1.0)
	hiz = lerpf(DENGE.lav_baslangic_hizi, DENGE.lav_bitis_hizi, t)
	# Ondeki sovalyenin 32 m'den fazla gerisinde kalirsa hizlanip arayi kapatir
	if _ondeki_ilerleme() - ilerleme > DENGE.lav_azami_uzaklik:
		hiz = maxf(hiz, DENGE.lav_yetisme_hizi)
	ilerleme = minf(ilerleme + hiz * delta, DENGE.parkur_uzunlugu)
	global_position.z = -ilerleme


func _ondeki_ilerleme() -> float:
	var en := -INF
	for s in takip:
		en = maxf(en, s.ilerleme())
	return en


# Sovalyenin lava uzakligi (m); arayuz ve ses icin
func uzaklik(s: Sovalye) -> float:
	return s.ilerleme() - ilerleme


func _girdi(b: Node3D) -> void:
	var s := b as Sovalye
	if s != null:
		sovalye_degdi.emit(s)
