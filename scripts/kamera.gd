extends Camera3D
# Tek ekran izometrik kamera: yaristaki sovalyeleri kadrajlar.

const DENGE: Denge = preload("res://denge.tres")
const GERI := 60.0
const YUMUSAKLIK := 4.0

@export var sovalye1_yolu: NodePath
@export var sovalye2_yolu: NodePath

@onready var takip: Array[Node3D] = [get_node(sovalye1_yolu), get_node(sovalye2_yolu)]

# Sarsintisiz takip konumu; sarsinti bunun ustune kayma olarak eklenir (birikmez)
var takip_konumu := Vector3.ZERO
var sarsinti_kaymasi := Vector3.ZERO

var _sars_siddet := 0.0
var _sars_sure := 0.0
var _sars_kalan := 0.0
var _sars_t := 0.0
var _gurultu := FastNoiseLite.new()


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	rotation_degrees = Vector3(-35.0, 45.0, 0.0)
	near = 0.5
	far = 300.0
	takip_konumu = _hedef_konum()
	global_position = takip_konumu
	size = _hedef_size()
	_gurultu.seed = 7
	_gurultu.frequency = 1.0
	_sarsintiya_baglan.call_deferred()


# Sarsinti olaylari: tutusma, gayzer puskurmesi, kopru cokusu (CLAUDE.md 7.3)
func _sarsintiya_baglan() -> void:
	for s in takip:
		var odun := s.get_node_or_null("Odun") as Odun
		if odun != null:
			odun.tutustu.connect(func() -> void: sars(DENGE.sarsinti_tutusma.x, DENGE.sarsinti_tutusma.y))
	for n in get_tree().get_nodes_in_group("tur_dinleyen"):
		var g := n as Gayzer
		if g != null:
			g.puskurdu.connect(_engel_sarsti.bind(g, DENGE.sarsinti_gayzer))
	for k in get_tree().get_nodes_in_group("yanan_kopru"):
		k.coktu.connect(_engel_sarsti.bind(k, DENGE.sarsinti_kopru))


# Yalniz kadraja yakin engeller kamerayi sarsar
func _engel_sarsti(engel: Node3D, v: Vector2) -> void:
	var fark := engel.global_position - odak()
	fark.y = 0.0
	if fark.length() <= DENGE.sarsinti_menzili:
		sars(v.x, v.y)


# Genel sarsinti: siddet 0-1, sure sn. Daha guclusu varken zayifi yok sayilir (birikmez)
func sars(siddet: float, sure: float) -> void:
	if sure <= 0.0:
		return
	var simdiki := _sars_siddet * (_sars_kalan / _sars_sure) if _sars_sure > 0.0 else 0.0
	if siddet >= simdiki:
		_sars_siddet = siddet
		_sars_sure = sure
		_sars_kalan = sure


# Elenen ya da bitiren sovalye kadrajdan cikar; son kalan hep takip edilir
func takipten_cikar(s: Node3D) -> void:
	if takip.size() > 1:
		takip.erase(s)


func _process(delta: float) -> void:
	var k := 1.0 - exp(-YUMUSAKLIK * delta)
	takip_konumu = takip_konumu.lerp(_hedef_konum(), k)
	size = lerpf(size, _hedef_size(), k)
	_sarsintiyi_isle(delta)
	global_position = takip_konumu + sarsinti_kaymasi


func _sarsintiyi_isle(delta: float) -> void:
	if _sars_kalan <= 0.0:
		sarsinti_kaymasi = Vector3.ZERO
		return
	_sars_kalan = maxf(_sars_kalan - delta, 0.0)
	_sars_t += delta * DENGE.sarsinti_frekansi
	var sonme := _sars_kalan / _sars_sure
	var a := _sars_siddet * sonme * sonme * DENGE.sarsinti_azami
	var x := _gurultu.get_noise_2d(_sars_t, 0.0)
	var y := _gurultu.get_noise_2d(_sars_t, 100.0)
	# Kayma kamera duzleminde (ekrana gore yatay / dikey)
	sarsinti_kaymasi = (global_transform.basis.x * x + global_transform.basis.y * y) * a


func odak() -> Vector3:
	var toplam := Vector3.ZERO
	for s in takip:
		toplam += s.global_position
	return toplam / takip.size()


func _hedef_konum() -> Vector3:
	return odak() + global_transform.basis.z * GERI


func _hedef_size() -> float:
	var en_az := INF
	var en_cok := -INF
	for s in takip:
		en_az = minf(en_az, s.global_position.z)
		en_cok = maxf(en_cok, s.global_position.z)
	var t := clampf((en_cok - en_az) / DENGE.lav_azami_uzaklik, 0.0, 1.0)
	return lerpf(DENGE.kamera_size_yakin, DENGE.kamera_size_uzak, t)
