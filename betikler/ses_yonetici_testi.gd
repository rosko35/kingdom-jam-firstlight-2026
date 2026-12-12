extends SceneTree

# Ses yoneticisi testi (kolsuz, ana sahne uzerinde, ses dinlenmez: hangi sesin hangi seritte
# calindigini sinyalden sayar). Calistirma:
#   Godot --headless --path . --script res://betikler/ses_yonetici_testi.gd

const DT := 1.0 / 60.0

class KGirdi extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	func _init(c: int) -> void:
		super(c, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return _yon
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return v
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func bagli() -> bool:
		return true

var hata := 0
var o: Node
var y: SesYonetici
var kayit: Array = []
var k := 0

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  OK   ", ad)
	else:
		hata += 1
		print("  HATA ", ad, "  ", ek)

func _say(ad: StringName, t := -2) -> int:
	var n := 0
	for e in kayit:
		if e[0] == ad and (t == -2 or e[1] == t):
			n += 1
	return n

func _kos(sure: float) -> void:
	for i in int(round(sure / DT)):
		o._process(DT)
		y.guncelle(DT)

func _dongu_var(anahtar: String) -> bool:
	return y._dongu.has(anahtar) and is_instance_valid(y._dongu[anahtar])

func _engel(tur: int, sira := 0) -> Engel:
	var n := 0
	for e in o.parkur.engeller:
		if e.tur == tur and e.sadece_serit < 0:
			if n == sira:
				return e
			n += 1
	return null

func _yerles(t: int, v: float, u_ofs := 0.0) -> void:
	var s = o.sovalyeler[t]
	s.isi = 0.0
	s.tutustu = false
	s.diz_kalan = 0.0
	s.v = v
	s.onceki_v = v
	s.u = o.parkur.serit_u[t] + u_ofs
	o.ruhlar[t].v = v
	o.ruhlar[t].u = s.u

func _process(_d: float) -> bool:
	k += 1
	if k == 1:
		_calistir()
		quit(1 if hata > 0 else 0)
	return false

func _calistir() -> void:
	var d: Denge = load("res://betikler/denge.tres").duplicate()
	o = load("res://sahneler/alev_diyari.tscn").instantiate()
	d.lav_gecikmesi = 9999.0   # lav, kendi testine gelene kadar baslamasin
	o.denge = d
	root.add_child(o)
	o.set_process(false)
	for i in 4:
		o.girdiler[i] = KGirdi.new(i)
	y = SesYonetici.new()
	y.oyun = o
	o.add_child(y)
	y.set_process(false)
	y.caldi.connect(func(ad, t): kayit.append([ad, t]))

	print("1) Geri sayim ve tur basi")
	_kos(3.3)
	_dogrula("durum oyun", o.durum == "oyun", o.durum)
	_dogrula("geri_sayim 3 kez", _say(&"geri_sayim") == 3, str(_say(&"geri_sayim")))
	_dogrula("basla 1 kez", _say(&"basla") == 1)
	_dogrula("muzik_ana basladi", _say(&"muzik_ana") == 1)
	_dogrula("muzik Muzik bus'inda", y._muzik != null and y._muzik.bus == &"Muzik")
	_dogrula("lav gurlemesi dongusu", _dongu_var("lav_-1"))
	_dogrula("ruh suzulme iki takim", _dongu_var("ruh_suzulme_0") and _dongu_var("ruh_suzulme_1"))
	_dogrula("cadi_acilis dosyasi yok -> eksik sayildi", y.eksik.get(&"cadi_acilis", 0) == 1)

	print("2) Adimlar, sicrama, atilma, sarma")
	_yerles(0, 1.0)
	o.girdiler[0]._yon = Vector2(0.0, -1.0)
	_kos(2.0)
	_dogrula("adim sesi sol seritte", _say(&"adim", 0) >= 6, str(_say(&"adim", 0)))
	_dogrula("sag takim adim atmadi", _say(&"adim", 1) == 0)
	o.girdiler[0]._yeni["a"] = true
	_kos(0.1)
	_dogrula("sicrama", _say(&"sicrama", 0) == 1)
	_kos(1.0)
	_dogrula("inis", _say(&"inis", 0) == 1)
	o.girdiler[0]._yeni["b"] = true
	_kos(0.1)
	_dogrula("atilma", _say(&"atilma", 0) == 1)
	o.girdiler[0]._bas["r2"] = true
	_kos(0.1)
	_dogrula("odunu sarma", _say(&"odunu_sarma", 0) == 1)
	o.girdiler[0]._bas["r2"] = false
	_kos(0.1)
	_dogrula("odunu acma", _say(&"odunu_acma", 0) == 1)
	o.girdiler[0]._yon = Vector2.ZERO

	print("3) Odun isisi, tutusma, kurtarma")
	var s0 = o.sovalyeler[0]
	var r0 = o.ruhlar[0]
	_yerles(0, 5.0)
	s0.isi = 80.0
	_kos(0.1)
	_dogrula("odun_tutme dongusu (isi 80)", _dongu_var("odun_tutme_0"))
	var db_80: float = y._dongu["odun_tutme_0"].volume_db
	s0.isi = 99.0
	_kos(1.0)
	_dogrula("odun_tutme isiyla yukselir", y._dongu["odun_tutme_0"].volume_db > db_80)
	s0.isi = 110.0
	_kos(0.1)
	_dogrula("tutusma", _say(&"tutusma", 0) == 1)
	_dogrula("sayac dongusu basladi, tutme durdu", _dongu_var("odun_sayac_0") and not _dongu_var("odun_tutme_0"))
	var p1: float = y._dongu["odun_sayac_0"].pitch_scale
	_kos(1.5)
	_dogrula("sayac hizlaniyor (perde artiyor)", y._dongu["odun_sayac_0"].pitch_scale > p1)
	o.girdiler[1]._yeni["a"] = true
	r0.kurtarma_bekleme = 0.0
	_kos(0.2)
	_dogrula("odun_kurtarildi", _say(&"odun_kurtarildi", 0) == 1)
	_dogrula("sayac durdu", not _dongu_var("odun_sayac_0"))

	print("4) Yanma ve yeni odun")
	s0.isi = 110.0
	_kos(0.1)
	_kos(3.2)
	_dogrula("odun_yandi", _say(&"odun_yandi", 0) == 1)
	_kos(2.7)
	_dogrula("yeni_odun", _say(&"yeni_odun", 0) == 1)

	print("5) Ruh: enerji, ruzgar, sondurme")
	r0.enerji = 0.0
	o.girdiler[1]._yeni["a"] = true
	_kos(0.1)
	_dogrula("enerji_yetersiz", _say(&"enerji_yetersiz", 0) == 1)
	r0.enerji = 100.0
	o.girdiler[1]._yeni["b"] = true
	_kos(0.1)
	_dogrula("ruh_ruzgari istendi (dosya yok)", y.eksik.get(&"ruh_ruzgari", 0) == 1)
	_kos(20.0)   # enerji yeniden dolar
	_dogrula("enerji_doldu", _say(&"enerji_doldu", 0) >= 1, str(_say(&"enerji_doldu", 0)))

	print("6) Engeller")
	var duvar := _engel(Engel.Tur.ALEV_DUVARI, 0)
	_yerles(1, duvar.v - 6.0)
	_kos(0.2)
	_dogrula("alev duvari dongusu (takim 1)", _dongu_var("alev_duvari_1"))
	var db_uzak: float = y._dongu["alev_duvari_1"].volume_db
	_yerles(1, duvar.v - 3.0)
	_kos(0.5)
	_dogrula("yaklasinca sesi yukselir", y._dongu["alev_duvari_1"].volume_db > db_uzak)
	duvar.v += 100.0
	_kos(0.2)
	_dogrula("uzaklasinca susar", not _dongu_var("alev_duvari_1"))
	duvar.v -= 100.0
	_yerles(1, duvar.v - 4.0)
	_kos(0.2)
	duvar.sondur(1, d)
	_kos(0.1)
	_dogrula("sondurunce dongu durur", not _dongu_var("alev_duvari_1"))
	_kos(d.sondurme_suresi)
	_dogrula("alev_yeniden_yandi uyarisi", _say(&"alev_yeniden_yandi", 1) >= 1, str(_say(&"alev_yeniden_yandi", 1)))
	_yerles(1, duvar.v - 4.0, 3.9)   # duvarin yaninda
	var gayzer := _engel(Engel.Tur.GAYZER, 0)
	_yerles(1, gayzer.v - 5.0, -3.5)
	_kos(5.0)
	_dogrula("gayzer uyari", _say(&"gayzer_uyari", 1) >= 1)
	_dogrula("gayzer puskurme", _say(&"gayzer_puskurme", 1) >= 1)
	var kor := _engel(Engel.Tur.KOR_YAGMURU, 0)
	_yerles(0, kor.v - 5.0)
	_kos(3.0)
	_dogrula("kor_dususu", _say(&"kor_dususu", 0) >= 1)
	_dogrula("kor_carpmasi", _say(&"kor_carpmasi", 0) >= 1)
	var top := _engel(Engel.Tur.ATES_TOPU, 0)
	_yerles(0, top.v - 6.0)
	_kos(0.3)
	_dogrula("ates topu dongusu", _dongu_var("ates_topu_0"))
	var zemin := _engel(Engel.Tur.KIZGIN_ZEMIN, 0)
	_yerles(0, zemin.v, zemin.u)
	_kos(0.3)
	_dogrula("kizgin zemin dongusu (uzerindeyken)", _dongu_var("kizgin_zemin_0"))
	_yerles(0, zemin.v + 40.0)
	_kos(0.3)
	_dogrula("kizgin zemin susar", not _dongu_var("kizgin_zemin_0"))
	var kopru := _engel(Engel.Tur.KOPRU, 0)
	_yerles(0, kopru.v, kopru.u)
	o.girdiler[0]._yon = Vector2.ZERO
	_kos(0.3)
	_dogrula("kopru catirtisi", _say(&"kopru_catirtisi", 0) >= 1)
	_kos(1.6)
	_dogrula("kopru cokusu", _say(&"kopru_cokusu", 0) >= 1)
	_dogrula("kopruden dusen takim yandi: lavda_olum", _say(&"lavda_olum", 0) >= 1)
	_dogrula("yanan takimin dongulari kapandi", not _dongu_var("ruh_suzulme_0") and not _dongu_var("odun_tutme_0"))
	_dogrula("sag takimin dongusu duruyor", _dongu_var("ruh_suzulme_1"))

	print("6b) Sondurme (ruhun tusu), sunak, koprude adim")
	var d2 := _engel(Engel.Tur.ALEV_DUVARI, 1)
	_yerles(1, d2.v - 3.0)
	o.ruhlar[1].v = d2.v
	o.ruhlar[1].u = o.parkur.serit_u[1] + d2.u
	o.ruhlar[1].enerji = 100.0
	o.girdiler[3]._yeni["a"] = true
	_kos(0.1)
	_dogrula("sondurme (sondurdu sinyali)", _say(&"sondurme", 1) == 1, str(_say(&"sondurme", 1)))
	_yerles(1, o.parkur.sunaklar[0] - 0.3)
	o.girdiler[2]._yon = Vector2(0.0, -1.0)
	_kos(0.4)
	_dogrula("sunak_yandi", _say(&"sunak_yandi", 1) == 1, str(_say(&"sunak_yandi", 1)))
	var k2 := _engel(Engel.Tur.KOPRU, 1)
	_yerles(1, k2.v - 1.0, k2.u)
	_kos(0.9)
	_dogrula("koprude adim_tahta", _say(&"adim_tahta", 1) >= 1, str(_say(&"adim_tahta", 1)))
	o.girdiler[2]._yon = Vector2.ZERO
	_yerles(1, 5.0)

	print("7) Aci, lav alarmi, bag")
	_yerles(1, 5.0)
	var duvar2 := _engel(Engel.Tur.ALEV_DUVARI, 2)
	_yerles(1, duvar2.v, duvar2.u)
	_kos(0.3)
	_dogrula("aci sesi", _say(&"aci", 1) >= 1, str(_say(&"aci", 1)))
	d.lav_gecikmesi = 0.0
	o.lav_v = o.sovalyeler[1].v - 3.0
	_kos(0.2)
	_dogrula("lav alarmi (3 m)", _dongu_var("lav_alarmi_1"))
	_dogrula("lav gurlemesi yaklasinca yukseldi", y._dongu["lav_-1"].volume_db > SesBankasi.SES_DB[&"lav_gurleme"] + 2.0)
	d.lav_gecikmesi = 9999.0
	o.lav_v = -200.0
	_kos(0.2)
	_dogrula("lav uzaklasinca alarm susar", not _dongu_var("lav_alarmi_1"))
	o.ruhlar[1].v = o.sovalyeler[1].v + 11.5
	_kos(0.1)
	_dogrula("bag_gerildi istendi (dosya yok)", y.eksik.get(&"bag_gerildi", 0) >= 1)

	print("8) Duraklatma")
	o.duraklat(true)
	_kos(0.1)
	_dogrula("duraklat sesi", _say(&"duraklat") == 1)
	_dogrula("dongular durakladi", y._dongu["lav_-1"].stream_paused and y._muzik.stream_paused)
	o.duraklat(false)
	_kos(0.1)
	_dogrula("devam: dongular acildi", not y._dongu["lav_-1"].stream_paused and not y._muzik.stream_paused)
	_dogrula("duraklat sesi iki kez (acma/kapama)", _say(&"duraklat") == 2)

	print("9) Tur sonu: biri bitirdi, digeri yandi")
	o.sovalyeler[1].bitirdi = true
	o.sovalyeler[0].yandi = true
	_kos(0.2)
	_dogrula("durum sonuc", o.durum == "sonuc", o.durum)
	_dogrula("zafer_ezgisi", _say(&"zafer_ezgisi") == 1)
	_dogrula("yenilgi calmadi", _say(&"yenilgi_ezgisi") == 0)
	_dogrula("dongular durdu", y._dongu.is_empty())
	var beklenen: int = o.puan[0] + o.puan[1]
	_kos(1.2 + 0.25 * beklenen + 0.5)
	_dogrula("puan_verme puan sayisi kadar (%d)" % beklenen, _say(&"puan_verme") == beklenen, str(_say(&"puan_verme")))

	print("10) Tekrar baslat")
	o.tur_sifirla()
	_kos(0.1)
	_dogrula("durum geri_sayim", o.durum == "geri_sayim")
	_dogrula("hepsi sifirlandi", y._dongu.is_empty() and y._muzik == null)
	var onceki_muzik := _say(&"muzik_ana")
	_kos(3.4)
	_dogrula("yeni turda muzik yeniden basladi", _say(&"muzik_ana") == onceki_muzik + 1)
	o.sovalyeler[0].yandi = true
	o.sovalyeler[1].yandi = true
	_kos(0.2)
	_dogrula("kimse bitirmedi: yenilgi_ezgisi", _say(&"yenilgi_ezgisi") == 1)

	print("--- hic calmayan sesler (bilgi): ", _hic_calmayan())
	print("--- eksik dosya istekleri: ", y.eksik)
	print("SONUC: ", hata, " hata")

func _hic_calmayan() -> Array:
	var l := []
	for ad in SesBankasi.SESLER.keys():
		if _say(ad) == 0:
			l.append(ad)
	return l
