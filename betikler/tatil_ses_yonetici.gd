class_name TatilSesYonetici
extends Node
## Vice City Tatili'nin olaylarini seslere baglar.
##
## Oyun dosyalarina dokunmaz: ViceCityTatili'nin sinyallerini dinler. Kullanim: ViceCityTatili sahnesinin
## cocugu olarak ekle (`vice_city_tatili_sesli.tscn` boyle acar). Takim / dukkan 0 -> sol, 1 -> sag
## (Kanzi'nin cicekcisi solda, Indy'nin kolyecisi sagda).
## Eslemeler ve seviyeler Claude onerisi (Emirhan'in onayiyla); takim degistirebilir.
## MUZIK (`tatil_muzik`) ve ORTAM (`tatil_dalga`, deniz) girisle baslar, donguludur, sonuc ekraninda yumusakca
## kapanir, duraklatmada durur. Dosyasi olmayan ses `eksik` sozlugune sayilir ve sessiz gecilir.
## Olumsuz ses yalniz "altin yetmedi" (hafif). Maskotun "red" tepkisi ayrica ses calmaz (yetmedi sesi yeter).

signal caldi(ad: StringName, takim: int)

@export var oyun: Node
## Butun efektlerin ortak ayari (dB). Yalniz bu oyunda gecerli; muzigi ve ortami etkilemez.
@export var efekt_db := -20.0
## Ayni ses bu sureden sik calmaz.
@export var en_kisa_aralik := 0.06
## Maskot sesi (selam) ayni maskotta bu sureden sik calmaz: sovalye tezgahin onunde gidip gelince bogmasin.
@export var maskot_araligi := 3.0

const SERITLER := [SesCalar.Serit.SOL, SesCalar.Serit.SAG]
const MASKOT_SES := [&"tatil_maymun", &"tatil_kedi"]
const DONGULER := [&"tatil_muzik", &"tatil_dalga"]

var eksik := {}
var _bagli := false
var _muzik: AudioStreamPlayer = null
var _dalga: AudioStreamPlayer = null
var _son_calis := {}
var _zaman := 0.0


func _ready() -> void:
	if oyun == null:
		oyun = get_parent()
	if oyun == null or not oyun.has_signal("altin_toplandi"):
		push_warning("TatilSesYonetici: ViceCityTatili dugumu bulunamadi")
		return
	oyun.geri_sayim_degisti.connect(_geri_sayim)
	oyun.tur_basladi.connect(func(): _cal(&"basla"))
	oyun.altin_toplandi.connect(func(t): _cal(&"tatil_altin", t))
	oyun.altin_verildi.connect(func(t, _n): _cal(&"tatil_altin_ver", t))
	oyun.satin_alindi.connect(func(t, _u): _cal(&"tatil_satis", t))
	oyun.altin_yetmedi.connect(func(t, _u): _cal(&"tatil_yetmedi", t))
	oyun.hediye_verildi.connect(func(t, _u): _cal(&"tatil_hediye", t))
	oyun.gorev_tamam.connect(func(t, _g): _cal(&"kosu_checkpoint", t))
	oyun.bolum_tamam.connect(func(): _cal(&"zafer_ezgisi"))
	oyun.tur_bitti.connect(_tur_bitti)
	oyun.maskot_tepki.connect(_maskot)
	oyun.duraklatildi_degisti.connect(_duraklatildi)
	_bagli = true


func _process(dt: float) -> void:
	_zaman += dt


func _geri_sayim(_n: int) -> void:
	_cal(&"geri_sayim")
	_donguleri_baslat()


func _donguleri_baslat() -> void:
	if _muzik == null or not is_instance_valid(_muzik):
		_muzik = _dongu(&"tatil_muzik")
	if _dalga == null or not is_instance_valid(_dalga):
		_dalga = _dongu(&"tatil_dalga")


func _dongu(ad: StringName) -> AudioStreamPlayer:
	var p := _cal(ad)
	if p != null and "loop" in p.stream:
		p.stream.loop = true
	return p


func _maskot(dukkan: int, tepki: String) -> void:
	if tepki == "red":
		return
	var ad: StringName = MASKOT_SES[clampi(dukkan, 0, 1)]
	var anahtar := "maskot_%d" % dukkan
	if tepki == "selam" and _zaman - float(_son_calis.get(anahtar, -99.0)) < maskot_araligi:
		return
	_son_calis[anahtar] = _zaman
	_cal(ad, dukkan)


func _tur_bitti(_sonuc: Dictionary) -> void:
	_kapat(_muzik)
	_kapat(_dalga)
	_muzik = null
	_dalga = null


func _duraklatildi(durum: bool) -> void:
	for p in [_muzik, _dalga]:
		if p != null and is_instance_valid(p):
			p.stream_paused = durum
	_cal(&"duraklat")


func _kapat(m: AudioStreamPlayer) -> void:
	if m != null and is_instance_valid(m):
		var tw := m.create_tween()
		tw.tween_property(m, "volume_db", -60.0, 1.0)
		tw.tween_callback(m.queue_free)


func _cal(ad: StringName, t := -1, ekstra_db := 0.0) -> AudioStreamPlayer:
	var dongu := ad in DONGULER
	if not dongu and _zaman - float(_son_calis.get(ad, -99.0)) < en_kisa_aralik:
		return null
	_son_calis[ad] = _zaman
	caldi.emit(ad, t)
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return null
	var serit: SesCalar.Serit = SesCalar.Serit.ORTA if t < 0 else SERITLER[clampi(t, 0, 1)]
	return SesBankasi.cal(self, ad, serit, ekstra_db + (0.0 if dongu else efekt_db))
