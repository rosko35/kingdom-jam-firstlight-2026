class_name AlevTemel extends Area3D
# Tum ates engellerinin ortak temeli.

signal sovalye_girdi(sovalye: Node3D)
signal sovalye_cikti(sovalye: Node3D)
signal sondu
signal yeniden_yandi

var sonuk := false
var _kalan := 0.0
var _icerideki: Array[Node3D] = []


func _ready() -> void:
	add_to_group("sondurulebilir")
	collision_layer = 8  # katman 4: Tehlike
	collision_mask = 2   # katman 2: Sovalye
	body_entered.connect(_girdi)
	body_exited.connect(_cikti)
	set_physics_process(false)


func _girdi(b: Node3D) -> void:
	_icerideki.append(b)
	if not sonuk:
		sovalye_girdi.emit(b)


func _cikti(b: Node3D) -> void:
	_icerideki.erase(b)
	if not sonuk:
		sovalye_cikti.emit(b)


func sondur(sure: float) -> void:
	if sonuk:
		_kalan = maxf(_kalan, sure)
		return
	sonuk = true
	_kalan = sure
	# Icerideki sovalyeler artik aleve degmiyor (dinleyiciler tutarli kalsin)
	for b in _icerideki:
		sovalye_cikti.emit(b)
	sondu.emit()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_kalan -= delta
	if _kalan <= 0.0:
		sonuk = false
		set_physics_process(false)
		yeniden_yandi.emit()
		for b in _icerideki:
			sovalye_girdi.emit(b)


# Bir noktanin alana uzakligi (kutu sekilse kutuya, degilse merkeze)
func mesafe(nokta: Vector3) -> float:
	for c in get_children():
		var s := c as CollisionShape3D
		if s != null and s.shape is BoxShape3D:
			var yerel := s.global_transform.affine_inverse() * nokta
			var yar: Vector3 = (s.shape as BoxShape3D).size * 0.5
			return (yerel - yerel.clamp(-yar, yar)).length()
	return global_position.distance_to(nokta)
