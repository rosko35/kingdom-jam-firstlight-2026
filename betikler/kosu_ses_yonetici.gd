class_name KosuSesYonetici
extends Node
## Hayat Kosusu'nun olaylarini seslere baglar.
##
## Oyun dosyalarina dokunmaz: HayatKosusu'nun ses sinyallerini dinler; sinyali olmayan seyi (kosu adimi)
## kosucunun `adim` degerinden uretir. Kullanim: HayatKosusu sahnesinin cocugu olarak ekle.
## Takim / serit 0 -> sol (EfektSol), 1 -> sag (EfektSag). Plan ses tablosu vermiyor: eslemeler ve
## seviyeler Claude onerisi, takim degistirebilir.
## MUZIK (`kosu_muzik`, piyano, ~92 sn, dongulu): tur_basladi'nda baslar, tur_bitti'de yumusakca kapanir, duraklatmada durur.
## Sabit tempolu, oyunun tempo egrisine bagli degil (perde oynamasi kapali). ORTAM sesi YOK. Olumsuz ses (kil payi, bosa gitme) yok.
## Dosyasi olmayan ses `eksik` sozlugune sayilir ve sessiz gecilir (`caldi` yine yayilir).

signal caldi(ad: StringName, takim: int)

@export var oyun: Node
## Butun efektlerin ortak kisma ayari (dB); Olum Dansi'ndaki gibi dusuk baslar. Yalniz bu oyunda gecerli.
@export var efekt_db := -26.0
## Kosu adimi digerlerinden de sessiz olsun (cok sik calar).
@export var adim_ekstra_db := -4.0

const SERITLER := [SesCalar.Serit.SOL, SesCalar.Serit.SAG]
const TUZAK_SES := {&"dusen_kaya": &"kosu_kaya", &"kutuk": &"kosu_kutuk", &"ruh_alevi": &"kosu_alev", &"ruzgar": &"kosu_ruzgar"}

var eksik := {}
var _adim_no := [0, 0]
var _bagli := false
var _muzik: AudioStreamPlayer = null


func _ready() -> void:
	if oyun == null:
		oyun = get_parent()
	if oyun == null or not oyun.has_signal("tuzak_calisti"):
		push_warning("KosuSesYonetici: HayatKosusu dugumu bulunamadi")
		return
	oyun.geri_sayim_degisti.connect(func(_n): _cal(&"geri_sayim"))
	oyun.tur_basladi.connect(_tur_basladi)
	oyun.zipladi.connect(func(t): _cal(&"kosu_ziplama", t))
	oyun.atildi.connect(func(t): _cal(&"kosu_atilma", t))
	oyun.tuzak_uyari.connect(func(serit, _tur): _cal(&"kosu_uyari", serit))
	oyun.tuzak_calisti.connect(_tuzak_calisti)
	oyun.tuzak_isabet.connect(func(serit, _tur, _t): _cal(&"kosu_isabet", serit))
	oyun.kosucu_oldu.connect(func(t, _neden): _cal(&"kosu_olum", t))
	oyun.yeniden_dogdu.connect(func(t): _cal(&"kosu_dogma", t))
	oyun.checkpoint.connect(func(t, _sira): _cal(&"kosu_checkpoint", t))
	oyun.ruh_hamlesi.connect(func(t): _cal(&"kosu_hamle", t))
	# 13 Aralik (Emirhan): kandirma odulu (bosa giden tuzagin yanindaki kosucu hiz alir) -> kisa hiz sesi
	oyun.kandirma_odulu.connect(func(t): _cal(&"kosu_atilma", t, -3.0))
	oyun.yardim_kilit.connect(func(t): _cal(&"kosu_yardim", t))
	oyun.yardim_yakaladi.connect(func(t): _cal(&"kosu_yardim", t))
	oyun.kosucu_bitirdi.connect(func(t, _sure): _cal(&"kosu_kapi", t))
	oyun.tur_bitti.connect(_tur_bitti)
	oyun.duraklatildi_degisti.connect(_duraklatildi)
	_bagli = true


func _process(dt: float) -> void:
	if _bagli:
		guncelle(dt)


## Kosu adimi: kosucunun adim sayaci her PI'de bir ayak yere basar (savas_ses_yonetici ile ayni mantik).
## Test ham zamanlamayi elle surebilsin diye acik.
func guncelle(_dt: float) -> void:
	if oyun.faz != "yaris":
		return
	for t in 2:
		var k = oyun.kosucular[t]
		if k.durum != "kosu":
			_adim_no[t] = floori(k.adim / PI)
			continue
		var n := floori(k.adim / PI)
		if n != _adim_no[t]:
			_adim_no[t] = n
			_cal(&"kosu_adim", t, adim_ekstra_db)


func _tur_basladi() -> void:
	_adim_no = [0, 0]
	_cal(&"basla")
	_muzik_durdur()
	_muzik = _cal(&"kosu_muzik")
	if _muzik != null and "loop" in _muzik.stream:
		_muzik.stream.loop = true


func _tur_bitti(_sonuc: Dictionary) -> void:
	_muzik_durdur()
	_cal(&"zafer_ezgisi")


func _duraklatildi(durum: bool) -> void:
	if _muzik != null and is_instance_valid(_muzik):
		_muzik.stream_paused = durum
	_cal(&"duraklat")


func _muzik_durdur() -> void:
	var m := _muzik
	_muzik = null
	if m != null and is_instance_valid(m):
		var tw := m.create_tween()
		tw.tween_property(m, "volume_db", -60.0, 0.6)
		tw.tween_callback(m.queue_free)


func _tuzak_calisti(serit: int, tur: String, _takim: int) -> void:
	var ad: StringName = TUZAK_SES.get(StringName(tur), &"")
	if ad != &"":
		_cal(ad, serit)


func _cal(ad: StringName, t := -1, ekstra_db := 0.0) -> AudioStreamPlayer:
	caldi.emit(ad, t)
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return null
	var serit: SesCalar.Serit = SesCalar.Serit.ORTA if t < 0 else SERITLER[clampi(t, 0, 1)]
	return SesBankasi.cal(self, ad, serit, ekstra_db + (0.0 if ad == &"kosu_muzik" else efekt_db))
