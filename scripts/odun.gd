class_name Odun extends Node
# Kutsal odun: isi gostergesi (CLAUDE.md 2.2). Sovalyenin cocugu olarak durur.

signal isi_degisti(isi: float)
signal tutustu
signal kurtarildi
signal yandi
signal yeni_odun

enum Durum { SAGLAM, TUTUSTU, YANDI }

const DENGE: Denge = preload("res://denge.tres")
const ESIK := 0.0001  # ayrik adimda sayaclarin kayan nokta payi
const ISI_UST := 100.0

var isi := 0.0
var durum := Durum.SAGLAM
var kalan := 0.0  # tutusma sayaci ya da yeni odun beklemesi

var _alev_sayisi := 0
var _kaynaklar := {}  # alev disi surekli isi kaynaklari (kizgin zemin): nesne kimligi -> isi/sn

@onready var sovalye: Sovalye = get_parent()


func _ready() -> void:
	# Alevlere sinyalle baglan: mevcutlar (hepsi hazir olunca) ve sonradan eklenenler
	_alevlere_baglan.call_deferred()
	get_tree().node_added.connect(_dugum_eklendi)


func _alevlere_baglan() -> void:
	for n in get_tree().get_nodes_in_group("sondurulebilir"):
		_alevi_bagla(n)


func _dugum_eklendi(n: Node) -> void:
	_alevi_bagla(n)


func _alevi_bagla(n: Node) -> void:
	var alev := n as AlevTemel
	if alev == null or alev.sovalye_girdi.is_connected(_alev_girdi):
		return
	alev.sovalye_girdi.connect(_alev_girdi)
	alev.sovalye_cikti.connect(_alev_cikti)


func _alev_girdi(b: Node3D) -> void:
	if b == sovalye:
		_alev_sayisi += 1


func _alev_cikti(b: Node3D) -> void:
	if b == sovalye:
		_alev_sayisi = maxi(_alev_sayisi - 1, 0)


func alevde_mi() -> bool:
	return _alev_sayisi > 0


# Alev disi surekli isi kaynagi (hiz: isi/sn). Hiz 0 ya da altiysa kaynak kaldirilir
func isi_kaynagi_ata(kaynak: Object, hiz: float) -> void:
	if hiz > 0.0:
		_kaynaklar[kaynak.get_instance_id()] = hiz
	else:
		_kaynaklar.erase(kaynak.get_instance_id())


func isi_kaynagi_kaldir(kaynak: Object) -> void:
	_kaynaklar.erase(kaynak.get_instance_id())


# Anlik isinma hizi (isi/sn): alev ve kaynaklardan buyuk olan gecerli (varsayim: toplanmaz)
func isinma_hizi() -> float:
	var h := DENGE.odun_isinma_alev if alevde_mi() else 0.0
	for v: float in _kaynaklar.values():
		h = maxf(h, v)
	return h


func _physics_process(delta: float) -> void:
	if not sovalye.aktif:
		return
	match durum:
		Durum.SAGLAM:
			var hiz := isinma_hizi()
			if hiz > 0.0:
				isit(hiz * delta)
			elif isi > 0.0:
				_isi_ata(isi - DENGE.odun_sogumasi * delta)
		Durum.TUTUSTU:
			kalan -= delta
			if kalan <= ESIK:
				durum = Durum.YANDI
				kalan = DENGE.yeni_odun_bekleme
				yandi.emit()
		Durum.YANDI:
			kalan -= delta
			if kalan <= ESIK:
				durum = Durum.SAGLAM
				kalan = 0.0
				_isi_ata(0.0)
				yeni_odun.emit()


# Isi ekler; odun sariliysa isinma yariya iner
func isit(miktar: float) -> void:
	if durum != Durum.SAGLAM:
		return
	if sovalye.sariyor:
		miktar *= DENGE.odun_sarma_isinma_orani
	_isi_ata(isi + miktar)
	if isi >= ISI_UST:
		durum = Durum.TUTUSTU
		kalan = DENGE.tutusma_suresi
		tutustu.emit()


# Ruhun kurtarmasi: yalniz tutusmus odunda ise yarar
func kurtar() -> bool:
	if durum != Durum.TUTUSTU:
		return false
	durum = Durum.SAGLAM
	kalan = 0.0
	_isi_ata(DENGE.odun_kurtarma_isi)
	kurtarildi.emit()
	return true


# Sunak: isi sifirlanir (tutusmus odun da soner)
func sifirla() -> void:
	if durum == Durum.YANDI:
		return
	durum = Durum.SAGLAM
	kalan = 0.0
	_isi_ata(0.0)


func _isi_ata(deger: float) -> void:
	deger = clampf(deger, 0.0, ISI_UST)
	if deger != isi:
		isi = deger
		isi_degisti.emit(isi)
