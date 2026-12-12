class_name Ruh extends Area3D

signal enerji_degisti(enerji: float)
signal sondurdu(alev: AlevTemel)
signal enerji_yetersiz
signal odunu_kurtardi
signal ruzgar_verdi

const DENGE: Denge = preload("res://denge.tres")
const ESIK := 0.0001  # ayrik adimda sayaclarin kayan nokta payi

@export var sovalye_yolu: NodePath
@export var takim := 1
@export var cihaz := 1

@onready var girdi: OyuncuGirdisi = $OyuncuGirdisi
@onready var kure: MeshInstance3D = $Kure
@onready var sovalye: Sovalye = get_node(sovalye_yolu)

# Tur akisi kapatir: geri sayimda, bitiste ve elenince hareket yok
var aktif := true
var enerji := DENGE.ruh_enerji_ust
var kurtarma_bekleme := 0.0


func _ready() -> void:
	girdi.cihaz = cihaz
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.75, 1.0) if takim == 1 else Color(1.0, 0.6, 0.6)
	kure.material_override = m
	sovalye.sunaga_ulasti.connect(func() -> void: _enerji_ata(DENGE.ruh_enerji_ust))


func _physics_process(delta: float) -> void:
	if not aktif:
		return
	if kurtarma_bekleme > 0.0:
		kurtarma_bekleme -= delta
	_enerji_ata(enerji + DENGE.ruh_enerji_dolum * delta)

	var p := global_position + girdi.dunya_yonu() * DENGE.ruh_ucus_hizi * delta
	p.y = DENGE.ruh_yuksekligi
	# Bag siniri: yatay uzaklik asilirsa geri cek
	var fark := p - sovalye.global_position
	fark.y = 0.0
	if fark.length() > DENGE.ruh_bag_siniri:
		fark = fark.normalized() * DENGE.ruh_bag_siniri
		p = Vector3(sovalye.global_position.x + fark.x, p.y, sovalye.global_position.z + fark.z)
	global_position = p

	if girdi.carpi_basildi():
		if not _odunu_kurtar():
			_sondur()
	if girdi.kare_basildi():
		_ruzgar()


# Tutusmus odunun yanindaysa (yatay uzaklik <= sondurme menzili) odunu kurtarir
func _odunu_kurtar() -> bool:
	if kurtarma_bekleme > ESIK or sovalye.odun.durum != Odun.Durum.TUTUSTU:
		return false
	var fark := sovalye.global_position - global_position
	fark.y = 0.0
	if fark.length() > DENGE.sondurme_menzili:
		return false
	if not sovalye.odun.kurtar():
		return false
	kurtarma_bekleme = DENGE.odun_kurtarma_bekleme
	_enerji_ata(enerji - DENGE.odun_kurtarma_enerjisi)
	odunu_kurtardi.emit()
	return true


func _sondur() -> void:
	if enerji < DENGE.sondurme_enerjisi:
		enerji_yetersiz.emit()
		return
	var en_yakin: AlevTemel = null
	var en_kisa := DENGE.sondurme_menzili
	for n in get_tree().get_nodes_in_group("sondurulebilir"):
		var alev := n as AlevTemel
		if alev == null or alev.sonuk:
			continue
		var d := alev.mesafe(global_position)
		if d <= en_kisa:
			en_kisa = d
			en_yakin = alev
	if en_yakin != null:
		en_yakin.sondur(DENGE.sondurme_suresi)
		_enerji_ata(enerji - DENGE.sondurme_enerjisi)
		sondurdu.emit(en_yakin)


# Ruh ruzgari: yalniz enerji tam doluyken, enerjinin tamamini harcar
func _ruzgar() -> void:
	if enerji < DENGE.ruh_enerji_ust:
		enerji_yetersiz.emit()
		return
	sovalye.ruzgar_ver(DENGE.ruh_ruzgari_suresi)
	_enerji_ata(0.0)
	ruzgar_verdi.emit()


func _enerji_ata(deger: float) -> void:
	deger = clampf(deger, 0.0, DENGE.ruh_enerji_ust)
	if deger != enerji:
		enerji = deger
		enerji_degisti.emit(enerji)
