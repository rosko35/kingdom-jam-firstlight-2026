class_name DuelloSesYonetici
extends Node
## Duello'nun olaylarini seslere baglar.
##
## Oyun dosyalarina dokunmaz: Duello'nun sinyallerini dinler; sinyali olmayan iki ani (inis, son vurus
## agir cekimi) oyunun `kare_olaylari` ve `faz` degerinden okur. Kullanim: Duello sahnesinin cocugu olarak ekle
## (`duello_sesli.tscn` boyle acar). Takim 0 -> sol (EfektSol), 1 -> sag (EfektSag).
## Eslemeler ve seviyeler Claude onerisi (Emirhan'in onayiyla); takim degistirebilir. Bir kismi baska
## oyunlar icin secilmis seslerin yeniden kullanimidir (kilic, isabet, atilma, sicrama, teleport...).
## MUZIK (`duello_muzik`): ilk raunt basinda baslar, rauntlar arasinda surer, mac bitince yumusakca kapanir,
## duraklatmada durur. Dosyasi olmayan ses `eksik` sozlugune sayilir ve sessiz gecilir (`caldi` yine yayilir).

signal caldi(ad: StringName, takim: int)

@export var oyun: Node
## Butun efektlerin ortak kisma ayari (dB). Yalniz bu oyunda gecerli; muzigi etkilemez.
## 13 Aralik Emirhan: "efektler daha saglam hissedilsin" -> -26 -> -20 -> -17 (toplam +9 dB).
@export var efekt_db := -17.0
## Ayni ses bu sureden sik calmaz (ruh 0,32 sn'de bir top atar, kombo hizli): kulak yorulmasin.
@export var en_kisa_aralik := 0.06

const SERITLER := [SesCalar.Serit.SOL, SesCalar.Serit.SAG]
const MUZIK := &"duello_muzik"

var eksik := {}
var _bagli := false
var _muzik: AudioStreamPlayer = null
var _son_faz := ""
var _son_calis := {}      # ad -> gercek zaman (sn)


func _ready() -> void:
	if oyun == null:
		oyun = get_parent()
	if oyun == null or not oyun.has_signal("kombo_savruldu"):
		push_warning("DuelloSesYonetici: Duello dugumu bulunamadi")
		return
	oyun.geri_sayim_degisti.connect(func(_n): _cal(&"geri_sayim"))
	oyun.raunt_basladi.connect(_raunt_basladi)
	oyun.kombo_savruldu.connect(func(t, _adim): _cal(&"kilic_savurma", t))
	oyun.kombo_isabet.connect(func(t, adim): _cal(&"savas_agir_isabet" if adim >= 3 else &"savas_hafif_isabet", t))
	oyun.dash.connect(func(t): _cal(&"atilma", t))
	oyun.zipladi.connect(func(t): _cal(&"sicrama", t))
	oyun.dalis_vurusu.connect(func(t, isabet): _cal(&"savas_agir_isabet" if isabet else &"inis", t))
	oyun.tekme.connect(func(t, isabet): if isabet: _cal(&"duello_tekme", t))
	oyun.duvara_carpti.connect(_duvara_carpti)
	oyun.top_atildi.connect(func(t): _cal(&"duello_top_at", t))
	oyun.top_isabet.connect(func(t, _rol): _cal(&"duello_top_isabet", t))
	oyun.top_sektirildi.connect(func(t): _cal(&"savas_mukemmel_parry", t))
	# 13 Aralik: kalkan / deflect oyundan kalkti (heal geldi); sesleri blok / parry'ye tasindi.
	oyun.parry.connect(func(t, mukemmel): _cal(&"duello_deflect" if mukemmel else &"duello_kalkan", t))
	oyun.toplar_carpisti.connect(func(): _cal(&"duello_patlama"))
	oyun.isinlandi.connect(func(t): _cal(&"kosu_hamle", t))
	oyun.kilic_dalgasi.connect(func(t): _cal(&"kilic_savurma", t))
	oyun.agir_vurus.connect(func(t, isabet): _cal(&"savas_agir_isabet" if isabet else &"kilic_savurma", t))
	# Ulti normal toplardan ayri adla ve daha gur calar (ayni ad olsaydi ruhun topu ultiyi 0,06 sn kuralina takabiliyordu).
	# Ulti isabeti asagida kare_olaylari'ndan: dalganin SON topu buyuk patlama calar (gorselde de buyuk patlama var).
	oyun.ulti_dalga.connect(func(t): _cal(&"duello_ulti_at", t))
	# 13 Aralik (Emirhan): yeni mekaniklerin sessiz kalan anlari. Cogu Son Savas'ta ayni mekanik icin secilmis sesler.
	# Blok tusunun kendisi bilerek sessiz: sik basiliyor; anlamli anlar (parry, blok kirildi) sesli.
	oyun.agir_yukleniyor.connect(func(t): _cal(&"savas_yukleniyor", t))
	oyun.kombo_dal.connect(func(t, tur): _cal(&"sicrama" if tur == "dalis" else &"kilic_savurma", t))
	oyun.dalga_isabet.connect(func(t, _rol): _cal(&"savas_hafif_isabet", t))
	oyun.heal_basladi.connect(func(t, _rol): _cal(&"duello_heal", t))
	oyun.heal_kesildi.connect(func(t, _rol): _cal(&"enerji_yetersiz", t))
	oyun.heal_bitti.connect(func(t, _rol): _cal(&"enerji_doldu", t, -4.0))
	oyun.ulti_doldu.connect(func(t): _cal(&"duello_ulti_hazir", t))
	oyun.ulti_basladi.connect(func(t): _cal(&"savas_bag_hamlesi", t, 4.0))
	oyun.ulti_top_verildi.connect(func(t): _cal(&"kosu_yardim", t))
	oyun.nakavt.connect(func(t, _rol): _cal(&"duello_nakavt", t))
	oyun.ani_olum_basladi.connect(func(): _cal(&"savas_olay_uyari"))
	oyun.tur_bitti.connect(_tur_bitti)
	oyun.duraklatildi_degisti.connect(_duraklatildi)
	_bagli = true


func _process(dt: float) -> void:
	if _bagli:
		guncelle(dt)


## Sinyali olmayan anlar. Test elle surebilsin diye acik.
func guncelle(_dt: float) -> void:
	for e in oyun.kare_olaylari:
		match e["tur"]:
			"inis":
				_cal(&"inis", e["takim"])
			"hucum_isabet":       # dash sonrasi atilis vurusu (sinyali vurus aninda degil, evre sonunda)
				_cal(&"savas_agir_isabet", e["takim"])
			"kaldir_isabet":      # kombo dali: havaya kaldiran tekme
				_cal(&"duello_tekme", e["takim"])
			"ulti_isabet":
				_cal(&"duello_ulti_patlama" if e.get("son", false) else &"duello_ulti_isabet", e["takim"])
			"blok_kirildi":
				_cal(&"savas_parry_kirildi", e["hedef_takim"] if e.has("hedef_takim") else e["takim"])
	if oyun.faz != _son_faz:
		if oyun.faz == "son_vurus":
			_cal(&"savas_son_vurus")
		_son_faz = oyun.faz


func _raunt_basladi(_no: int) -> void:
	_cal(&"basla")
	if _muzik == null or not is_instance_valid(_muzik):
		_muzik = _cal(MUZIK)
		if _muzik != null and "loop" in _muzik.stream:
			_muzik.stream.loop = true


func _duvara_carpti(t: int, _rol: int) -> void:
	_cal(&"duello_duvar", t)
	_cal(&"sersem", t)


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


func _cal(ad: StringName, t := -1, ekstra_db := 0.0) -> AudioStreamPlayer:
	var simdi: float = oyun.gercek_t if oyun != null and "gercek_t" in oyun else 0.0
	if ad != MUZIK and simdi - float(_son_calis.get(ad, -99.0)) < en_kisa_aralik:
		return null
	_son_calis[ad] = simdi
	caldi.emit(ad, t)
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return null
	var serit: SesCalar.Serit = SesCalar.Serit.ORTA if t < 0 else SERITLER[clampi(t, 0, 1)]
	return SesBankasi.cal(self, ad, serit, ekstra_db + (0.0 if ad == MUZIK else efekt_db))
