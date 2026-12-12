class_name SesYonetici
extends Node
## Alev Diyari'nin olaylarini ve durumunu seslere baglar (plan Bolum 9).
##
## Oyun dosyalarina dokunmaz: oyunun yayinladigi ses sinyallerini dinler, sinyali
## olmayan seyleri (adim, engeller, lav, ruh) oyunun durum alanlarindan okur.
## Kullanim: AlevDiyari sahnesinin cocugu olarak ekle; oyun ebeveynden bulunur.
##
## Takim 0 -> sol serit, takim 1 -> sag serit (EfektSol / EfektSag).
## Henuz dosyasi olmayan sesler (ruh_ruzgari, bag_gerildi, cadi_acilis) sessizce
## atlanir; dosya SesBankasi'ne eklenince kendiliginden calar.

## Her calan ses icin yayilir (test ve hata ayiklama icin). takim: -1 = ortak.
signal caldi(ad: StringName, takim: int)

## Oyun dugumu (alev_diyari.gd). Bos birakilirsa ebeveyn kullanilir.
@export var oyun: Node

## Engel sesleri sovalyeye bu kadar metre yakinken (v ekseninde) duyulur.
const YAKIN := 14.0
## Engel sesi en uzak mesafede bu kadar dB kisilir.
const UZAK_DB := -24.0
## Lav gurlemesi en yakinda bu kadar dB yukselir, bu mesafede ve otesinde duzdur.
const LAV_YAKIN_DB := 8.0
const LAV_YAKIN := 3.0
const LAV_UZAK := 24.0
## Lav alarmi: bu mesafeden yakinken calar, bu mesafeden uzaklasinca susar (plan 9.4).
const ALARM_ACIK := 6.0
const ALARM_KAPALI := 7.0
## Adim: sovalye.adim her PI'de bir adim sayilir (kosu: ~4,4 adim/sn).
const ADIM_ARALIK := PI
const ACI_BEKLEME := 1.2
## Yanan ya da biten takimin yakinindaki engel olaylari (or. kopru cokusu) bu sure daha calar.
const SON_OLAY := 1.0
const BAG_BEKLEME := 2.5
const PUAN_ILK := 1.2     # sonuc ekraninda ilk puan sesi (sn)
const PUAN_ARALIK := 0.22

const SERITLER := [SesCalar.Serit.SOL, SesCalar.Serit.SAG]

## Henuz dosyasi olmayip calinmak istenen sesler (ad -> kac kez istendi).
var eksik := {}

var _dongu := {}               # "anahtar" -> AudioStreamPlayer
var _muzik: AudioStreamPlayer
var _dt := 0.016
var _temiz := true             # hicbir dongu ya da muzik acik degil
var _onceki_parkur = null
var _engel_onceki := {}        # engel+takim -> onceki durum degeri
var _engel_bekleme := {}       # engel+takim -> kalan bekleme (sn)
var _adim_no := [0, 0]
var _sarili := [false, false]
var _temas := [false, false]
var _aci_bekleme := [0.0, 0.0]
var _gergin := [false, false]
var _bag_bekleme := [0.0, 0.0]
var _enerji_dolu := [true, true]
var _alarm := [false, false]
var _bitis_suresi := [0.0, 0.0]   # takim yandi/bitirdi olali gecen sure
var _kabarcik := 2.0
var _puanlar: Array = []       # [kalan sure, takim]
var _duraklatildi := false


func _ready() -> void:
	if oyun == null:
		oyun = get_parent()
	if oyun == null:
		return
	_baglan("geri_sayim_degisti", _geri_sayim)
	_baglan("tur_basladi", _tur_basladi)
	_baglan("odun_tutustu", func(t): _cal(&"tutusma", t))
	_baglan("odun_kurtarildi", func(t): _cal(&"odun_kurtarildi", t))
	_baglan("odun_yandi", func(t): _cal(&"odun_yandi", t))
	_baglan("yeni_odun", func(t): _cal(&"yeni_odun", t))
	_baglan("sondurdu", func(t): _cal(&"sondurme", t))
	_baglan("enerji_yetersiz", func(t): _cal(&"enerji_yetersiz", t))
	_baglan("ruzgar_verdi", func(t): _cal(&"ruh_ruzgari", t))
	# Varsayim: rakip seride birakilan alev, o seritte alevin yeniden yanma sesiyle duyulur.
	_baglan("alev_birakti", func(t): _cal(&"alev_yeniden_yandi", 1 - t))
	_baglan("sunak_yandi", func(t, _sira): _cal(&"sunak_yandi", t))
	_baglan("sicradi", func(t): _cal(&"sicrama", t))
	_baglan("indi", func(t): _cal(&"inis", t))
	_baglan("atildi", func(t): _cal(&"atilma", t))
	_baglan("takim_bitirdi", _takim_bitirdi)
	_baglan("takim_yandi", func(t): _cal(&"lavda_olum", t))
	_baglan("tur_bitti", _tur_bitti)
	_baglan("duraklatildi_degisti", _duraklatildi_degisti)


func _baglan(sinyal: StringName, f: Callable) -> void:
	if oyun.has_signal(sinyal):
		oyun.connect(sinyal, f)
	else:
		push_warning("SesYonetici: oyunda '%s' sinyali yok" % sinyal)


func _process(dt: float) -> void:
	guncelle(dt)


## Her kare cagrilir. Testte set_process(false) yapip elle cagrilabilir.
func guncelle(dt: float) -> void:
	if oyun == null or oyun.sovalyeler.size() < 2 or oyun.ruhlar.size() < 2:
		return
	_dt = dt
	var durum: String = oyun.durum
	if durum == "geri_sayim":
		_sifirla()          # tur (yeniden) basliyor
		return
	if durum == "sonuc":
		_dongulari_durdur()
		_puan_sesleri(dt)
		return
	if oyun.duraklatildi:
		return
	_oyun_sesleri(dt)


# --------------------------------------------------------------------------- sinyaller

func _geri_sayim(n: int) -> void:
	if n == 3:
		_cal(&"cadi_acilis")
	_cal(&"geri_sayim")


func _tur_basladi() -> void:
	_cal(&"basla")


func _takim_bitirdi(t: int, sira: int) -> void:
	if sira == 1:
		_cal(&"bitise_varis", t)


func _tur_bitti(puanlar: Array) -> void:
	_dongulari_durdur()
	# Varsayim: biri bitise vardiysa zafer, kimse varamadiysa (ikisi de yandi) yenilgi ezgisi.
	var biri_bitirdi := false
	for t in 2:
		if oyun.sovalyeler[t].bitirdi:
			biri_bitirdi = true
	_cal(&"zafer_ezgisi" if biri_bitirdi else &"yenilgi_ezgisi")
	# Cadinin puani: her puan icin bir ses (plan 9.5), once mavi sonra kirmizi.
	_puanlar.clear()
	var ofset := PUAN_ILK
	for t in 2:
		for i in int(puanlar[t]):
			_puanlar.append([ofset, t])
			ofset += PUAN_ARALIK


func _duraklatildi_degisti(d: bool) -> void:
	_duraklatildi = d
	for p in _dongu.values():
		p.stream_paused = d
	if _muzik != null and is_instance_valid(_muzik):
		_muzik.stream_paused = d
	_cal(&"duraklat")


# --------------------------------------------------------------------------- oyun icinde

func _oyun_sesleri(dt: float) -> void:
	var parkur = oyun.parkur
	var denge: Denge = oyun.denge
	if parkur != _onceki_parkur:       # tur sifirlandi, parkur yeniden kuruldu
		_onceki_parkur = parkur
		_engel_onceki.clear()
		_engel_bekleme.clear()
	_temiz = false
	_bekleme_azalt(dt)
	if _muzik == null or not is_instance_valid(_muzik):
		_muzik = _cal(&"muzik_ana")

	var lav_aktif: bool = oyun.zaman >= denge.lav_gecikmesi
	var en_yakin_lav := INF
	for t in 2:
		var s = oyun.sovalyeler[t]
		var r = oyun.ruhlar[t]
		if s.yandi or s.bitirdi:
			_takim_kapat(t)
			_bitis_suresi[t] += dt
			if _bitis_suresi[t] < SON_OLAY:     # dusme / varis ani olaylari kacmasin
				_engeller(t, s, parkur, denge, false)
			continue
		var lav_mesafe: float = s.v - oyun.lav_v
		en_yakin_lav = minf(en_yakin_lav, lav_mesafe)
		_sovalye(t, s, parkur, denge, dt)
		_odun(t, s, denge)
		_ruh(t, r, denge)
		_engeller(t, s, parkur, denge)
		# lav alarmi: yalnizca lav hareket ediyorken (baslangicta 4 m geride durur)
		if lav_aktif:
			if lav_mesafe < ALARM_ACIK:
				_alarm[t] = true
			elif lav_mesafe > ALARM_KAPALI:
				_alarm[t] = false
		else:
			_alarm[t] = false
		_dongu_ayarla(t, "lav_alarmi", &"lav_alarmi", _alarm[t],
				lerpf(0.0, 3.0, clampf(1.0 - lav_mesafe / ALARM_ACIK, 0.0, 1.0)))

	# lav gurlemesi: tur boyunca surekli, yaklastikca yukselir (plan 9.4)
	var lav_db := 0.0
	if lav_aktif and en_yakin_lav < INF:
		lav_db = lerpf(LAV_YAKIN_DB, 0.0,
				clampf((en_yakin_lav - LAV_YAKIN) / (LAV_UZAK - LAV_YAKIN), 0.0, 1.0))
	_dongu_ayarla(-1, "lav", &"lav_gurleme", true, lav_db)
	_kabarcik -= dt
	if _kabarcik <= 0.0:
		_kabarcik = randf_range(1.5, 4.0)
		_cal(&"lav_kabarcigi", randi() % 2)


func _sovalye(t: int, s, parkur, denge: Denge, dt: float) -> void:
	# odunu sarma / acma
	if s.sarili != _sarili[t]:
		_sarili[t] = s.sarili
		_cal(&"odunu_sarma" if s.sarili else &"odunu_acma", t)

	# adimlar: kopruda tahta, digerinde tas
	var no := int(floor(s.adim / ADIM_ARALIK))
	var kosuyor: bool = (s.durum == "kosu" or s.durum == "sarili_kosu") and s.z <= 0.0
	if kosuyor and no > _adim_no[t]:
		var koprude := false
		for e in parkur.engeller:
			if e.tur == Engel.Tur.KOPRU and e.koprude_mi(t, parkur.serit_u[t], s.u, s.v):
				koprude = true
				break
		_cal(&"adim_tahta" if koprude else &"adim", t)
	_adim_no[t] = no

	# alevle temas: acinin sesi (kizgin zemin degil, o ayri dongu)
	_aci_bekleme[t] = maxf(0.0, _aci_bekleme[t] - dt)
	var yanik := false
	var sicak := false
	for e in parkur.engeller:
		if e.sadece_serit >= 0 and e.sadece_serit != t:
			continue
		if e.isi_orani(t, parkur.serit_u[t], s.u, s.v, s.z, denge) > 0.0:
			if e.tur == Engel.Tur.KIZGIN_ZEMIN:
				sicak = true
			else:
				yanik = true
	if yanik and not _temas[t] and _aci_bekleme[t] <= 0.0:
		_cal(&"aci", t)
		_aci_bekleme[t] = ACI_BEKLEME
	_temas[t] = yanik
	_dongu_ayarla(t, "kizgin_zemin", &"kizgin_zemin", sicak)


func _odun(t: int, s, denge: Denge) -> void:
	# isi 60'i gecince hafif cizirti, isiyla yukselir (plan 9.2)
	var tutuyor: bool = not s.tutustu and s.isi > denge.duman_esigi and s.diz_kalan <= 0.0
	var oran := clampf((s.isi - denge.duman_esigi) / (denge.isi_ust_siniri - denge.duman_esigi), 0.0, 1.0)
	_dongu_ayarla(t, "odun_tutme", &"odun_tutme", tutuyor, lerpf(-14.0, 0.0, oran))
	# tutusunca geri sayim sesi, sure azaldikca hizlanir
	var gecen := 1.0 - clampf(s.tutusma_kalan / denge.tutusma_suresi, 0.0, 1.0)
	_dongu_ayarla(t, "odun_sayac", &"odun_yanma_sayaci", s.tutustu, 0.0, lerpf(1.0, 1.35, gecen))


func _ruh(t: int, r, denge: Denge) -> void:
	# suzulme surekli; ucarken perde yukselir (plan 9.3)
	_dongu_ayarla(t, "ruh_suzulme", &"ruh_suzulme", true, 0.0, 1.15 if r.durum == "ucus" else 1.0)
	var dolu: bool = r.enerji >= denge.enerji_ust_siniri - 0.01
	if dolu and not _enerji_dolu[t]:
		_cal(&"enerji_doldu", t)
	_enerji_dolu[t] = dolu
	_bag_bekleme[t] = maxf(0.0, _bag_bekleme[t] - _dt)
	if r.gergin and not _gergin[t] and _bag_bekleme[t] <= 0.0:
		_cal(&"bag_gerildi", t)
		_bag_bekleme[t] = BAG_BEKLEME
	_gergin[t] = r.gergin


func _engeller(t: int, s, parkur, denge: Denge, dongu := true) -> void:
	var duvar := INF     # sonmemis en yakin alev duvari (m)
	var top := INF       # sonmemis en yakin ates topu (m)
	for e in parkur.engeller:
		if e.sadece_serit >= 0 and e.sadece_serit != t:
			continue
		var anahtar: int = e.get_instance_id() * 2 + t
		var dur: float = e.durum(t, denge)
		var onceki: float = _engel_onceki.get(anahtar, dur)
		_engel_onceki[anahtar] = dur
		var dv := maxf(0.0, absf(e.v - s.v) - e.boy * 0.5)
		if dv > YAKIN:
			continue
		var db := _mesafe_db(dv)
		match e.tur:
			Engel.Tur.ALEV_DUVARI:
				if dur >= 1.0:
					duvar = minf(duvar, dv)
				if onceki == 0.0 and dur == 0.5:      # sonmustu, 0,5 sn sonra yeniden yanacak
					_cal(&"alev_yeniden_yandi", t, db)
			Engel.Tur.GAYZER:
				if dur == 0.5 and onceki == 0.0:
					_cal(&"gayzer_uyari", t, db)
				elif dur >= 1.0 and onceki < 1.0:
					_cal(&"gayzer_puskurme", t, db)
			Engel.Tur.ATES_TOPU:
				if dur >= 1.0:
					top = minf(top, dv)
			Engel.Tur.KOPRU:
				if dur == 0.5 and onceki == 1.0:
					_cal(&"kopru_catirtisi", t, db)
				elif dur == 0.0 and onceki > 0.0:
					_cal(&"kopru_cokusu", t, db)
			Engel.Tur.KOR_YAGMURU:
				if dur > 0.0 and dur < 1.0 and onceki == 0.0 and _engel_bekleme.get(anahtar, 0.0) <= 0.0:
					_engel_bekleme[anahtar] = 1.2
					_cal(&"kor_dususu", t, db)
				elif dur >= 1.0 and onceki < 1.0:
					_cal(&"kor_carpmasi", t, db)
			_:
				pass
	if dongu:
		_dongu_ayarla(t, "alev_duvari", &"alev_duvari", duvar < INF, _mesafe_db(duvar))
		_dongu_ayarla(t, "ates_topu", &"ates_topu", top < INF, _mesafe_db(top))


func _puan_sesleri(dt: float) -> void:
	if _duraklatildi or _puanlar.is_empty():
		return
	for p in _puanlar:
		p[0] -= dt
	while not _puanlar.is_empty() and _puanlar[0][0] <= 0.0:
		var p: Array = _puanlar.pop_front()
		_cal(&"puan_verme", p[1])


# --------------------------------------------------------------------------- yardimcilar

## Ses calar. t: takim (0 sol, 1 sag), -1 = ortak. Dosyasi yoksa sessizce atlar.
func _cal(ad: StringName, t := -1, ekstra_db := 0.0) -> AudioStreamPlayer:
	if not SesBankasi.SESLER.has(ad):
		eksik[ad] = eksik.get(ad, 0) + 1
		return null
	caldi.emit(ad, t)
	var serit: SesCalar.Serit = SesCalar.Serit.ORTA if t < 0 else SERITLER[clampi(t, 0, 1)]
	return SesBankasi.cal(self, ad, serit, ekstra_db)


func _mesafe_db(dv: float) -> float:
	if dv == INF:
		return 0.0
	return lerpf(0.0, UZAK_DB, clampf((dv - 2.0) / (YAKIN - 2.0), 0.0, 1.0))


## Dongulu sesi acar, kapatir ya da ayarlar. t: takim, -1 = ortak.
func _dongu_ayarla(t: int, anahtar: String, ad: StringName, acik: bool,
		ekstra_db := 0.0, perde := 1.0) -> void:
	var k := "%s_%d" % [anahtar, t]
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
		p = _cal(ad, t, ekstra_db)
		if p == null:
			return
		p.pitch_scale = perde
		_dongu[k] = p
		return
	var hedef: float = SesBankasi.SES_DB.get(ad, 0.0) + ekstra_db
	p.volume_db = lerpf(p.volume_db, hedef, clampf(_dt * 10.0, 0.0, 1.0))
	p.pitch_scale = lerpf(p.pitch_scale, perde, clampf(_dt * 10.0, 0.0, 1.0))


func _takim_kapat(t: int) -> void:
	for k in _dongu.keys():
		if k.ends_with("_%d" % t):
			var p: AudioStreamPlayer = _dongu[k]
			if is_instance_valid(p):
				p.queue_free()
			_dongu.erase(k)
	_alarm[t] = false


func _bekleme_azalt(dt: float) -> void:
	for k in _engel_bekleme.keys():
		_engel_bekleme[k] -= dt
	if _engel_onceki.size() > 600:      # biten gecici alevlerin kayitlari birikmesin
		_engel_onceki.clear()
		_engel_bekleme.clear()


## Turun sonu: dongulari keser, muzigi kisarak kapatir.
func _dongulari_durdur() -> void:
	for p in _dongu.values():
		if is_instance_valid(p):
			p.queue_free()
	_dongu.clear()
	if _muzik != null and is_instance_valid(_muzik):
		var m := _muzik
		var tw := m.create_tween()
		tw.tween_property(m, "volume_db", -50.0, 0.6)
		tw.tween_callback(m.queue_free)
	_muzik = null
	_alarm = [false, false]


## Yeni tur basliyor: her sey sifirlanir.
func _sifirla() -> void:
	if not _temiz:
		for p in _dongu.values():
			if is_instance_valid(p):
				p.queue_free()
		_dongu.clear()
		if _muzik != null and is_instance_valid(_muzik):
			_muzik.queue_free()
		_muzik = null
		_temiz = true
	_engel_onceki.clear()
	_engel_bekleme.clear()
	_onceki_parkur = null
	_adim_no = [0, 0]
	_sarili = [false, false]
	_temas = [false, false]
	_aci_bekleme = [0.0, 0.0]
	_gergin = [false, false]
	_bag_bekleme = [0.0, 0.0]
	_enerji_dolu = [true, true]
	_alarm = [false, false]
	_bitis_suresi = [0.0, 0.0]
	_kabarcik = 2.0
	_puanlar.clear()
	_duraklatildi = false
