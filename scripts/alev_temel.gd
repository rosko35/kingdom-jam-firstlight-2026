class_name AlevTemel extends Area3D
# Tum ates engellerinin ortak temeli.

signal sovalye_girdi(sovalye: Node3D)
signal sovalye_cikti(sovalye: Node3D)
signal sondu
signal yanmak_uzere  # yeniden yanmadan 0,5 sn once (bolum 11)
signal yeniden_yandi

const DENGE: Denge = preload("res://denge.tres")
const ESIK := 0.0001  # ayrik adimda sayaclarin kayan nokta payi

var sonuk := false
# Engel kendi dongusunde alev uretmiyorsa (or. gayzer uyarisi) false; false iken isitmaz
var aktif := true:
	set(v):
		aktif = v
		_yayini_guncelle()
# Alt sinif kendi _physics_process'ini her karede istiyorsa _ready'den once true yapar
var surekli_isle := false

var _kalan := 0.0
var _uyari_verildi := false
var _icerideki: Array[Node3D] = []
var _yayilan := true  # dinleyicilere "alev yaniyor" dedik mi


func _ready() -> void:
	add_to_group("sondurulebilir")
	collision_layer = 8  # katman 4: Tehlike
	collision_mask = 2   # katman 2: Sovalye
	body_entered.connect(_girdi)
	body_exited.connect(_cikti)
	yanmak_uzere.connect(_uyari_yanip_son)
	set_physics_process(surekli_isle)


func _etkili() -> bool:
	return aktif and not sonuk


# Etki degistiyse iceridekilere girdi/cikti bildirir (Odun bu sinyallerle sayar)
func _yayini_guncelle() -> void:
	var e := _etkili()
	if e == _yayilan:
		return
	_yayilan = e
	for b in _icerideki:
		if e:
			sovalye_girdi.emit(b)
		else:
			sovalye_cikti.emit(b)


func _girdi(b: Node3D) -> void:
	_icerideki.append(b)
	if _yayilan:
		sovalye_girdi.emit(b)


func _cikti(b: Node3D) -> void:
	_icerideki.erase(b)
	if _yayilan:
		sovalye_cikti.emit(b)


func sondur(sure: float) -> void:
	if sonuk:
		_kalan = maxf(_kalan, sure)
		if _kalan > DENGE.yeniden_yanma_uyarisi + ESIK:
			_uyari_verildi = false
		return
	sonuk = true
	_kalan = sure
	_uyari_verildi = false
	# Icerideki sovalyeler artik aleve degmiyor (dinleyiciler tutarli kalsin)
	_yayini_guncelle()
	sondu.emit()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not sonuk:
		return
	_kalan -= delta
	if not _uyari_verildi and _kalan <= DENGE.yeniden_yanma_uyarisi + ESIK:
		_uyari_verildi = true
		yanmak_uzere.emit()
	if _kalan <= ESIK:
		sonuk = false
		set_physics_process(surekli_isle)
		yeniden_yandi.emit()
		_yayini_guncelle()


# Gri kutu uyarisi: son 0,5 sn'de 3 kez yanip soner (alt sinif _uyari_parlat ile gosterir)
func _uyari_yanip_son() -> void:
	var t := create_tween()
	for i in 3:
		t.tween_callback(_uyari_parlat.bind(true))
		t.tween_interval(0.08)
		t.tween_callback(_uyari_parlat.bind(false))
		t.tween_interval(0.08)


func _uyari_parlat(_parlak: bool) -> void:
	pass


# Bir noktanin alana uzakligi (kutu sekilse kutuya, degilse merkeze)
func mesafe(nokta: Vector3) -> float:
	for c in get_children():
		var s := c as CollisionShape3D
		if s != null and s.shape is BoxShape3D:
			var yerel := s.global_transform.affine_inverse() * nokta
			var yar: Vector3 = (s.shape as BoxShape3D).size * 0.5
			return (yerel - yerel.clamp(-yar, yar)).length()
	return global_position.distance_to(nokta)
