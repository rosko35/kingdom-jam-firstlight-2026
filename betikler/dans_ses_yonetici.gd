class_name DansSesYonetici
extends Node
## Olum Dansi'nin olaylarini seslere baglar.
##
## Oyun dosyalarina dokunmaz: OlumDansi'nin ses sinyallerini dinler. Kullanim: OlumDansi sahnesinin
## cocugu olarak ekle; oyun ebeveynden bulunur. Takim 0 -> sol (EfektSol), 1 -> sag (EfektSag).
## Plan bu oyun icin ses tablosu vermiyor: eslemeler ve seviyeler Claude onerisi, takim degistirebilir.
##
## Seyirci sesleri YOK: seyirci oyundan cikarilacak (Emirhan, 13 Aralik); `seyirci` sinyali dinlenmez.
## MUZIK (`dans_muzik`): tur_basladi'nda 0. sn'den baslar, tur_bitti'de yumusakca kapanir, duraklatmada durur.
## Dosya sabit tempolu degil: oyunun tempo egrisine (denge.bpm(t): 90 -> 126 BPM, 60 sn) gore, muzigin kendi
## vuruslari oyunun vuruslarina oturacak sekilde hizlandirilarak uretildi (perde sabit). Bu yuzden:
##  - perde oynamasi KAPALI olmali (SesBankasi.SABIT_PERDE'de), yoksa hiz bozulur;
##  - denge.bpm_bas / bpm_son / tur_suresi / ilk vurus zamani degisirse muzik YENIDEN uretilmeli;
##  - her oyuncu ayni muzigi duyar (ORTA, tek oynatici).
## Dosyasi olmayan ses `eksik` sozlugune sayilir ve sessiz gecilir (`caldi` yine yayilir).

## Her calan ses icin yayilir (test ve hata ayiklama icin). takim: -1 = ortak.
signal caldi(ad: StringName, takim: int)

@export var oyun: Node

const SERITLER := [SesCalar.Serit.SOL, SesCalar.Serit.SAG]

var eksik := {}
var _muzik: AudioStreamPlayer = null
var _carpan := [1, 1, 1, 1]        # oyuncu basina son bilinen carpan (yalniz artista ses)
var _carpan_artti := {}            # bu karede carpani artan takimlar: takim -> true
var _bag_basladi := {}             # bu karede bag bonusu acilan takimlar
var _bagli := false


func _ready() -> void:
	if oyun == null:
		oyun = get_parent()
	if oyun == null or not oyun.has_signal("nota_isabet"):
		push_warning("DansSesYonetici: OlumDansi dugumu bulunamadi")
		return
	oyun.geri_sayim_degisti.connect(func(_n): _cal(&"geri_sayim"))
	oyun.tur_basladi.connect(_tur_basladi)
	oyun.asama_degisti.connect(func(a): if a > 1: _cal(&"dans_asama"))
	oyun.nota_isabet.connect(func(t, _rol, _tus, kalite): _cal(&"dans_mukemmel" if kalite == "mukemmel" else &"dans_iyi", t))
	oyun.nota_kacti.connect(func(t, _rol): _cal(&"dans_kacti", t))
	oyun.yanlis_tus.connect(func(t, _rol): _cal(&"dans_yanlis", t))
	oyun.tutma_basladi.connect(func(t, _rol): _cal(&"dans_tutma", t))
	oyun.tutma_bitti.connect(func(t, _rol, basarili): _cal(&"dans_iyi" if basarili else &"dans_kacti", t))
	oyun.carpan_degisti.connect(_carpan_degisti)
	oyun.bag_bonusu_basladi.connect(_bag_basladi_yaz)
	oyun.bag_bonusu_bitti.connect(func(t): _cal(&"muhur_kapanma", t))
	oyun.esli_figur.connect(func(t, basarili, _tur): _cal(&"dans_figur" if basarili else &"dans_figur_bozuldu", t))
	oyun.final_pozu.connect(func(t, basarili): _cal(&"bitise_varis" if basarili else &"dans_final_bozuldu", t))
	oyun.tur_bitti.connect(_tur_bitti)
	oyun.duraklatildi_degisti.connect(_duraklatildi)
	_bagli = true


func _process(dt: float) -> void:
	if _bagli:
		guncelle(dt)


## Ayni karede gelen carpan artisi ve bag bonusu tek sese birlesir. Test ham zamanlamayi elle surebilsin diye acik.
func guncelle(_dt: float) -> void:
	for t in _carpan_artti:
		if not _bag_basladi.has(t):
			_cal(&"dans_carpan", t)
	_carpan_artti.clear()
	_bag_basladi.clear()


func _carpan_degisti(t: int, rol: int, c: int) -> void:
	var i := t * 2 + rol
	if c > _carpan[i]:
		_carpan_artti[t] = true
	_carpan[i] = c


func _bag_basladi_yaz(t: int) -> void:
	_bag_basladi[t] = true
	_cal(&"dans_bag_basladi", t)


func _tur_basladi() -> void:
	_carpan = [1, 1, 1, 1]
	_cal(&"basla")
	_muzik_durdur()
	_muzik = _cal(&"dans_muzik")


func _tur_bitti(_sonuc: Dictionary) -> void:
	_muzik_durdur()
	# tek ortak sonuc sesi: iki takim da puan alir (kazanan 5, kaybeden 2, berabere 5-5); kimin kazandigini ekran soyler
	_cal(&"zafer_ezgisi")


func _duraklatildi(durum: bool) -> void:
	if _muzik != null and is_instance_valid(_muzik):
		_muzik.stream_paused = durum
	_cal(&"duraklat")


func _muzik_durdur() -> void:
	var m := _muzik
	_muzik = null
	if m != null and is_instance_valid(m):
		# yumusak kapanis (0,6 sn); sonra kendini siler
		var tw := m.create_tween()
		tw.tween_property(m, "volume_db", -60.0, 0.6)
		tw.tween_callback(m.queue_free)


func _cal(ad: StringName, t := -1, ekstra_db := 0.0) -> AudioStreamPlayer:
	caldi.emit(ad, t)   # dosya olmasa da yayilir: test, hangi olayin hangi sesi istedigini gorur
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return null
	var serit: SesCalar.Serit = SesCalar.Serit.ORTA if t < 0 else SERITLER[clampi(t, 0, 1)]
	return SesBankasi.cal(self, ad, serit, ekstra_db)
