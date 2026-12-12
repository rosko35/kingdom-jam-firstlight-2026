class_name MahzenSesYonetici
extends Node
## Golge Mahzeni'nin olaylarini ve durumunu seslere baglar.
##
## Oyun dosyalarina dokunmaz: GolgeMahzeni'nin ses sinyallerini dinler, sinyali olmayan
## seyleri (sovalye adimi, golem yuruyusu, kivilcim dongusu) oyunun durum alanlarindan okur.
## Kullanim: GolgeMahzeni sahnesinin cocugu olarak ekle; oyun ebeveynden bulunur.
## Takim / oda 0 -> sol yari (EfektSol), 1 -> sag yari (EfektSag).
## Plan bu oyun icin ses tablosu vermiyor: eslemeler ve seviyeler Claude onerisi, takim degistirebilir.

## Her calan ses icin yayilir (test ve hata ayiklama icin). takim: -1 = ortak.
signal caldi(ad: StringName, takim: int)

@export var oyun: Node

const SERITLER := [SesCalar.Serit.SOL, SesCalar.Serit.SAG]
## Golem sesi sovalyesine bu mesafede tam, uzakta kisik duyulur (m).
const GOLEM_YAKIN := 3.0
const GOLEM_UZAK := 14.0
const GOLEM_UZAK_DB := -20.0
## Golem bu hizin altinda yuruyor sayilmaz (m/sn).
const GOLEM_DURGUN := 0.3
## Isik buyume sesi en sik bu aralikla (sn).
const ISIK_ARALIK := 1.0
const PUAN_ILK := 1.2
const PUAN_ARALIK := 0.22

var eksik := {}
var _dongu := {}
var _dt := 0.016
var _adim_no := [0, 0]
var _durum_onceki := ""
var _isik_bekleme := [0.0, 0.0]
var _isik_onceki := [1.8, 1.8]
var _bagli := false


func _ready() -> void:
	if oyun == null:
		oyun = get_parent()
	if oyun == null or not oyun.has_signal("tur_basladi"):
		push_warning("MahzenSesYonetici: GolgeMahzeni dugumu bulunamadi")
		return
	oyun.geri_sayim_degisti.connect(func(_n): _cal(&"geri_sayim"))
	oyun.tur_basladi.connect(func(): _cal(&"basla"))
	oyun.isik_degisti.connect(_isik)
	oyun.golem_fark_etti.connect(func(o): _cal(&"golem_fark_etti", o))
	oyun.golem_yakaladi.connect(_yakalandi)
	oyun.muhur_gorundu.connect(func(t, _s): _cal(&"muhur_gorundu", t))
	oyun.muhur_vuruldu.connect(func(t, _s): _cal(&"muhur_vurus", t))
	oyun.muhur_kirildi.connect(func(t, _s): _cal(&"muhur_kirilma", t))
	oyun.muhur_kapandi.connect(func(t, _s): _cal(&"muhur_kapanma", t))
	oyun.kilic_savruldu.connect(func(t): _cal(&"kilic_savurma", t))
	oyun.kalkan_vurdu.connect(func(t, isabet): _cal(&"kalkan_isabet" if isabet else &"atilma", t))
	oyun.kivilcim_birakildi.connect(func(t): _cal(&"kivilcim_birakma", oyun.ruhlar[t].oda))
	oyun.kivilcim_bos.connect(func(t): _cal(&"enerji_yetersiz", t))
	oyun.ruh_oda_degistirdi.connect(func(_t, o): _cal(&"perde_gecis", o))
	oyun.tur_bitti.connect(_tur_bitti)
	oyun.duraklatildi_degisti.connect(_duraklat)
	_bagli = true


func _process(dt: float) -> void:
	if _bagli:
		guncelle(dt)


## Test ham zamanlamayi elle surebilsin diye acik.
func guncelle(dt: float) -> void:
	_dt = dt
	var durum: String = oyun.durum
	if durum != _durum_onceki:
		if durum == "geri_sayim":
			_adim_no = [0, 0]
			_isik_bekleme = [0.0, 0.0]
			_isik_onceki = [oyun.denge.isik_en_kucuk, oyun.denge.isik_en_kucuk]
		if durum != "oyun":
			_dongulari_durdur()
		_durum_onceki = durum
	for t in 2:
		_isik_bekleme[t] = maxf(0.0, _isik_bekleme[t] - dt)
	if durum != "oyun":
		return
	for t in 2:
		_sovalye(t)
		_golem(t)
		_kivilcim(t)


func _sovalye(t: int) -> void:
	var s = oyun.sovalyeler[t]
	if s.durum != "kosu":
		return
	var n := floori(s.adim / PI)
	if n != _adim_no[t]:
		_adim_no[t] = n
		_cal(&"adim", t)
	else:
		_adim_no[t] = n


func _golem(t: int) -> void:
	var g = oyun.golemler[t]
	var s = oyun.sovalyeler[t]
	var yuruyor: bool = g.durum != "kukreme" and g.etkin_hiz > GOLEM_DURGUN
	var mesafe := Vector2(g.u - s.u, g.v - s.v).length()
	var db := lerpf(0.0, GOLEM_UZAK_DB, clampf((mesafe - GOLEM_YAKIN) / (GOLEM_UZAK - GOLEM_YAKIN), 0.0, 1.0))
	# koşarken adimlar hizlanir: 1,4 m/sn -> ~1,0, 6,2 m/sn -> ~1,4
	var perde := clampf(0.9 + g.etkin_hiz * 0.08, 0.9, 1.45)
	_dongu_ayarla("golem", t, &"golem_adim", yuruyor, db, perde)


func _kivilcim(t: int) -> void:
	var oda := -1
	for k in oyun.kivilcimlar:
		if k["takim"] == t:
			oda = k["oda"]
	_dongu_ayarla("kivilcim", maxi(oda, 0), &"kivilcim_dongu", oda >= 0, 0.0, 1.0, t)


func _isik(t: int, yaricap: float) -> void:
	var buyudu: bool = yaricap > _isik_onceki[t] + 0.05
	_isik_onceki[t] = yaricap
	if buyudu and _isik_bekleme[t] <= 0.0 and oyun.durum == "oyun":
		_isik_bekleme[t] = ISIK_ARALIK
		_cal(&"isik_buyume", oyun.ruhlar[t].oda)


func _yakalandi(t: int) -> void:
	_cal(&"golem_kukreme", t)
	_cal(&"aci", t)
	_cal(&"sersem", t)


func _tur_bitti(puanlar: Array) -> void:
	_dongulari_durdur()
	if oyun.kazanan == 0 or oyun.kazanan == 1:
		_cal(&"zafer_ezgisi")
	else:
		_cal(&"yenilgi_ezgisi")   # berabere: varsayim, takim istemezse kaldirilir
	var n := 0
	for t in 2:
		for i in int(puanlar[t]):
			get_tree().create_timer(PUAN_ILK + n * PUAN_ARALIK).timeout.connect(func(): _cal(&"puan_verme", t))
			n += 1


func _duraklat(durak: bool) -> void:
	_cal(&"duraklat")
	for p in _dongu.values():
		if is_instance_valid(p):
			p.stream_paused = durak


func _cal(ad: StringName, t := -1, ekstra_db := 0.0) -> AudioStreamPlayer:
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return null
	caldi.emit(ad, t)
	var serit: SesCalar.Serit = SesCalar.Serit.ORTA if t < 0 else SERITLER[clampi(t, 0, 1)]
	return SesBankasi.cal(self, ad, serit, ekstra_db)


## Dongulu ses: acik oldukca calar, kapaninca durur. serit = yari (oda); anahtar_no ayri dongu sayisi icin.
func _dongu_ayarla(anahtar: String, serit_no: int, ad: StringName, acik: bool,
		ekstra_db := 0.0, perde := 1.0, no := -1) -> void:
	var k := "%s_%d" % [anahtar, serit_no if no < 0 else no]
	var p: AudioStreamPlayer = _dongu.get(k)
	if p != null and not is_instance_valid(p):
		_dongu.erase(k)
		p = null
	if not acik:
		if p != null:
			p.queue_free()
			_dongu.erase(k)
		return
	if p == null:
		p = _cal(ad, serit_no, ekstra_db)
		if p == null:
			return
		p.pitch_scale = perde
		_dongu[k] = p
		return
	var hedef: float = SesBankasi.SES_DB.get(ad, 0.0) + ekstra_db
	p.volume_db = lerpf(p.volume_db, hedef, clampf(_dt * 10.0, 0.0, 1.0))
	p.pitch_scale = lerpf(p.pitch_scale, perde, clampf(_dt * 10.0, 0.0, 1.0))


func _dongulari_durdur() -> void:
	for p in _dongu.values():
		if is_instance_valid(p):
			p.queue_free()
	_dongu.clear()
