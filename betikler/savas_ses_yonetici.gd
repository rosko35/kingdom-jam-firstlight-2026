class_name SavasSesYonetici
extends Node
## Son Savas'in olaylarini ve durumunu seslere baglar.
##
## Oyun dosyalarina dokunmaz: SonSavas'in ses sinyallerini dinler; sinyali olmayan seyi (kosu adimi)
## oyunun durum alanindan okur. Kullanim: SonSavas sahnesinin cocugu olarak ekle; oyun ebeveynden bulunur.
## Takim 0 -> sol (EfektSol), 1 -> sag (EfektSag); isabette ses vurulan takimin tarafinda calar.
## Plan bu oyun icin ses tablosu vermiyor: eslemeler ve seviyeler Claude onerisi, takim degistirebilir.
##
## IKSIR fazi icin Emirhan'in seslerini bulmadi: orada gecici olarak mevcut sesler kullanilir
## (iksir hazir = sunak_yandi, muhurleme vurusu = muhur_vurus). Ot alma / birakma sessiz.

## Her calan ses icin yayilir (test ve hata ayiklama icin). takim: -1 = ortak.
signal caldi(ad: StringName, takim: int)

@export var oyun: Node

const SERITLER := [SesCalar.Serit.SOL, SesCalar.Serit.SAG]

var eksik := {}
var _yukleme := [null, null]        # agir vurus yuklenirken calan ses (erken birakilirsa kesilir)
var _isabet := {}                   # bu karenin isabeti: vuran takim -> "hafif" | "agir" | "bag" | "kirildi"
var _adim_no := [0, 0]
var _bagli := false


func _ready() -> void:
	if oyun == null:
		oyun = get_parent()
	if oyun == null or not oyun.has_signal("duello_basladi"):
		push_warning("SavasSesYonetici: SonSavas dugumu bulunamadi")
		return
	oyun.geri_sayim_degisti.connect(func(_n): _cal(&"geri_sayim"))
	oyun.faz_degisti.connect(_faz)
	oyun.duello_basladi.connect(func(): _cal(&"savas_duello_basladi"))
	# iksir fazi (gecici sesler)
	oyun.iksir_hazir.connect(func(t, _tur): _cal(&"sunak_yandi", t))
	oyun.karistirma.connect(func(t, isabet): if isabet: _cal(&"muhur_vurus", t))
	oyun.iksir_kullanildi.connect(_iksir_kullanildi)
	oyun.iksir_bos.connect(func(t): _cal(&"enerji_yetersiz", t))
	# dovus
	oyun.kilic_savruldu.connect(func(t): _cal(&"kilic_savurma", t))
	oyun.kilic_isabet.connect(func(t, _h): _isabet_yaz(t, "hafif"))
	oyun.agir_vurus.connect(_agir_vurus)
	oyun.bag_hamlesi.connect(_bag_hamlesi)
	oyun.parry_kirildi.connect(func(t): _isabet_yaz(1 - t, "kirildi"))
	oyun.parry.connect(func(t, mukemmel): _cal(&"savas_mukemmel_parry" if mukemmel else &"kalkan_isabet", t))
	oyun.atilma.connect(_atilma)
	oyun.agir_yukleniyor.connect(_yukleniyor)
	oyun.bag_doldu.connect(func(t): _cal(&"enerji_doldu", t))
	# ucurum
	oyun.ucurumdan_dustu.connect(func(t): _cal(&"savas_dusus", t))
	oyun.geri_getirildi.connect(func(t): _cal(&"savas_geri_getirme", t))
	# arena nesneleri
	oyun.nesne_uyari.connect(_nesne_uyari)
	oyun.nesne_tetiklendi.connect(func(_t, tur): if tur == "buz_dikeni": _cal(&"savas_buz_dikeni"))
	oyun.nesne_isabet.connect(func(t, _tur): _cal(&"aci", t))
	# dag olaylari
	oyun.dag_olayi_uyari.connect(func(_tur): _cal(&"savas_olay_uyari"))
	oyun.dag_olayi.connect(_dag_olayi)
	oyun.dag_olayi_isabet.connect(func(t, _tur): _cal(&"aci", t))
	# bitis
	oyun.son_vurus.connect(func(_k): _cal(&"savas_son_vurus"))
	oyun.tur_bitti.connect(_tur_bitti)
	oyun.duraklatildi_degisti.connect(func(_d): _cal(&"duraklat"))
	_bagli = true


func _process(dt: float) -> void:
	if _bagli:
		guncelle(dt)


## Test ham zamanlamayi elle surebilsin diye acik.
func guncelle(_dt: float) -> void:
	_isabetleri_cal()
	if oyun.faz != "duello":
		return
	for t in 2:
		var s = oyun.sovalyeler[t]
		if s.durum != "hizli_kosu":
			continue
		var n := floori(s.adim / PI)
		if n != _adim_no[t]:
			_adim_no[t] = n
			_cal(&"adim", t)


func _faz(yeni: String) -> void:
	if yeni == "iksir":
		_cal(&"basla")
		_adim_no = [0, 0]
	elif yeni == "duello":
		_adim_no = [0, 0]


# --- isabetler: ayni karede gelen sinyaller tek sese birlesir (agir vurus hem kilic_isabet hem agir_vurus yayar) ---

func _isabet_yaz(vuran: int, tur: String) -> void:
	var oncelik := {"hafif": 0, "agir": 1, "bag": 2, "kirildi": 3}
	if not _isabet.has(vuran) or oncelik[tur] > oncelik[_isabet[vuran]]:
		_isabet[vuran] = tur


func _agir_vurus(t: int, isabet: bool) -> void:
	_yukleme_kes(t)
	if isabet:
		_isabet_yaz(t, "agir")


func _bag_hamlesi(t: int, isabet: bool) -> void:
	_yukleme_kes(t)
	if isabet:
		_isabet_yaz(t, "bag")


func _isabetleri_cal() -> void:
	for vuran in _isabet:
		var ad := &"savas_hafif_isabet"
		match _isabet[vuran]:
			"agir": ad = &"savas_agir_isabet"
			"bag": ad = &"savas_bag_hamlesi"
			"kirildi": ad = &"savas_parry_kirildi"
		_cal(ad, 1 - vuran)        # vurulan takimin tarafinda calar
		if _isabet[vuran] != "hafif":
			_cal(&"aci", 1 - vuran)
	_isabet.clear()


# --- agir vurus yuklemesi ---

func _yukleniyor(t: int) -> void:
	_yukleme_kes(t)
	_yukleme[t] = _cal(&"savas_yukleniyor", t)


func _yukleme_kes(t: int) -> void:
	var p = _yukleme[t]
	if p != null and is_instance_valid(p):
		p.queue_free()
	_yukleme[t] = null


func _atilma(t: int) -> void:
	_yukleme_kes(t)
	_cal(&"atilma", t)


# --- iksir, nesne, dag olayi ---

func _iksir_kullanildi(t: int, tur: String) -> void:
	# gecici: can = yumusak can, hiz = atilma ruzgari, dondurma = buz
	match tur:
		"can": _cal(&"odun_kurtarildi", t)
		"hiz": _cal(&"atilma", t)
		"dondurma": _cal(&"savas_buzlanma", 1 - t)


func _nesne_uyari(tur: String) -> void:
	if tur == "ruzgar_borusu":
		_cal(&"savas_ruzgar_borusu")
	elif tur == "can_sarkaci":
		_cal(&"savas_can_tokmagi")


func _dag_olayi(tur: String) -> void:
	match tur:
		"ruzgar": _cal(&"savas_ruzgar")
		"yildirim": _cal(&"savas_yildirim")
		"kaya": _cal(&"savas_kaya")
		"buz": _cal(&"savas_buzlanma")


func _tur_bitti(sonuc: Dictionary) -> void:
	var k: int = sonuc.get("kazanan", 2)
	if k == 0 or k == 1:
		_cal(&"zafer_ezgisi")
	else:
		_cal(&"yenilgi_ezgisi")   # berabere: varsayim, takim istemezse kaldirilir


func _cal(ad: StringName, t := -1, ekstra_db := 0.0) -> AudioStreamPlayer:
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return null
	caldi.emit(ad, t)
	var serit: SesCalar.Serit = SesCalar.Serit.ORTA if t < 0 else SERITLER[clampi(t, 0, 1)]
	return SesBankasi.cal(self, ad, serit, ekstra_db)
