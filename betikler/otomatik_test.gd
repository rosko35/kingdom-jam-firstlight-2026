extends SceneTree

# Oynanis dumani testi (kolsuz). Calistirma:
#   Godot --headless --path . --script res://betikler/otomatik_test.gd

class SahteGirdi extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	func _init() -> void:
		super(0, -1)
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

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad)
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _initialize() -> void:
	var d := Denge.new()
	# Bot "dumduz kos" yerine en serin noktaya kayar: parkur artik dumduz gecilemiyor (plan 2.10), test beceriyi olcer.
	print("1) Parkurda otopilotla ileri kosu (engellerden kacarak)")
	var p := Parkur.new(d)
	var s := Sovalye.new(0, p.serit_u[0])
	var r := Ruh.new(0, p.serit_u[0])
	var gs := SahteGirdi.new()
	var gr := SahteGirdi.new()
	gs._yon = Vector2(0.0, -1.0)
	var dt := 1.0 / 60.0
	var t := 0.0
	var lav := -4.0
	while t < 90.0 and not s.bitirdi and not s.yandi:
		# Basit otopilot: 3 m ilerideki en serin noktaya dogru kayarak kosar.
		# (Parkur artik dumduz gecilemiyor; bu test "becerikli oyuncu bitirebiliyor mu" diye sorar.)
		var en_iyi: float = s.u
		var en_az := INF
		for k in 15:
			var cu: float = p.serit_u[0] + lerpf(-3.5, 3.5, float(k) / 14.0)
			var top := 0.0
			for e in p.engeller:
				top += e.isi_orani(0, p.serit_u[0], cu, s.v + 3.0, 0.0, d)
			top += absf(cu - s.u) * 0.5
			if top < en_az:
				en_az = top
				en_iyi = cu
		gs._yon = Vector2(clampf((en_iyi - s.u) * 1.5, -1.0, 1.0), -1.0).normalized()
		# ruh sovalyenin yaninda kalir ve odun tutusunca kurtarir
		gr._yon = Vector2(0.0, -1.0) if r.v < s.v + 3.0 else Vector2.ZERO
		gr._yeni["a"] = s.tutustu or (r.hedef != null and r.hedef.v < s.v + 4.0)   # tutusan odunu kurtarir, onundeki alevi sondurur
		p.guncelle(dt)
		s.guncelle(dt, gs, p, d, true, lav)
		r.guncelle(dt, gr, s, p, d, true)
		if t > d.lav_gecikmesi:
			var oran: float = clampf(s.v / d.parkur_uzunlugu, 0.0, 1.0)
			lav += lerpf(d.lav_baslangic_hizi, d.lav_bitis_hizi, oran) * dt
			lav = maxf(lav, s.v - d.lav_en_cok_geride)
		t += dt
	_dogrula("sovalye bitise vardi", s.bitirdi, "v=%.1f yandi=%s t=%.1f" % [s.v, s.yandi, t])
	_dogrula("sure 45-90 sn arasi", t > 45.0 and t < 90.0, "t=%.1f" % t)
	_dogrula("lav sovalyeyi yakalamadi", not s.yandi)

	print("2) Serit disina cikamaz")
	var p2 := Parkur.new(d)
	var s2 := Sovalye.new(0, p2.serit_u[0])
	var g2 := SahteGirdi.new()
	g2._yon = Vector2(-1.0, 0.0)
	for i in 300:
		s2.guncelle(dt, g2, p2, d, true, -100.0)
	_dogrula("sol sinirda durdu", absf(s2.u - (p2.serit_u[0] - d.serit_genisligi * 0.5 + d.sovalye_yaricapi)) < 0.01,
			"u=%.2f" % s2.u)

	print("3) Alevde odun tutusur, ruh kurtarir")
	var p3 := Parkur.new(d)
	var s3 := Sovalye.new(0, p3.serit_u[0])
	var r3 := Ruh.new(0, p3.serit_u[0])
	var g3 := SahteGirdi.new()
	var gr3 := SahteGirdi.new()
	# 1. engel alev duvari: v=12, u=-2
	s3.v = 12.0
	s3.u = p3.serit_u[0] - 2.0
	r3.v = 12.0
	r3.u = p3.serit_u[0] - 2.0
	var tt := 0.0
	while tt < 2.5 and not s3.tutustu:
		p3.guncelle(dt)
		s3.guncelle(dt, g3, p3, d, true, -100.0)
		tt += dt
	_dogrula("odun ~1,2 sn'de tutustu", s3.tutustu and tt > 1.0 and tt < 1.5, "t=%.2f isi=%.0f" % [tt, s3.isi])
	gr3._yeni["a"] = true
	r3.guncelle(dt, gr3, s3, p3, d, true)
	_dogrula("ruh odunu kurtardi, isi 50", not s3.tutustu and absf(s3.isi - d.kurtarma_isisi) < 0.1,
			"isi=%.0f" % s3.isi)
	_dogrula("kurtarma enerji harcamadi", r3.enerji > 99.0, "enerji=%.0f" % r3.enerji)

	print("3b) Kurtarmadan sonra alevde ikinci tutusma (bilinen davranis: bekleme > tutusma suresi)")
	var p3b := Parkur.new(d)
	var s3b := Sovalye.new(0, p3b.serit_u[0])
	var r3b := Ruh.new(0, p3b.serit_u[0])
	var g3b := SahteGirdi.new()
	var gr3b := SahteGirdi.new()
	s3b.v = 12.0
	s3b.u = p3b.serit_u[0] - 2.0
	r3b.v = 12.0
	r3b.u = p3b.serit_u[0] - 2.0
	var t3b := 0.0
	while t3b < 3.0 and not s3b.tutustu:
		p3b.guncelle(dt)
		s3b.guncelle(dt, g3b, p3b, d, true, -100.0)
		r3b.guncelle(dt, gr3b, s3b, p3b, d, true)
		t3b += dt
	gr3b._yeni["a"] = true
	r3b.guncelle(dt, gr3b, s3b, p3b, d, true)
	var kurtarma_ok := r3b.kurtardi and not s3b.tutustu
	var ikinci := 0.0
	while ikinci < 3.0 and not s3b.tutustu:
		p3b.guncelle(dt)
		s3b.guncelle(dt, g3b, p3b, d, true, -100.0)
		r3b.guncelle(dt, gr3b, s3b, p3b, d, true)
		ikinci += dt
	_dogrula("kurtarma calisti, sonra alevde ~0,59 sn'de yeniden tutustu",
			kurtarma_ok and s3b.tutustu and absf(ikinci - (100.0 - d.kurtarma_isisi) / d.alev_isinmasi) < 0.1,
			"ikinci tutusma %.2f sn sonra" % ikinci)
	var bekleme_burada := r3b.kurtarma_bekleme
	var yanma := 0.0
	while yanma < d.tutusma_suresi + 1.0 and s3b.diz_kalan <= 0.0:
		gr3b._yeni["a"] = true        # ruh basiyor ama bekleme suruyor
		p3b.guncelle(dt)
		s3b.guncelle(dt, g3b, p3b, d, true, -100.0)
		r3b.guncelle(dt, gr3b, s3b, p3b, d, true)
		yanma += dt
	print("  [BILGI] ikinci tutusmada ruh bekleme %.2f sn > tutusma suresi %.1f sn: kurtarilamaz (karar Ali'de, kart 7.3)"
			% [bekleme_burada, d.tutusma_suresi])
	_dogrula("kurtarma beklemesi suruyorken ikinci tutusma kurtarilamaz ve odun yanar",
			bekleme_burada > d.tutusma_suresi and s3b.diz_kalan > 0.0 and absf(yanma - d.tutusma_suresi) < 0.2,
			"bekleme=%.2f yanma=%.2f diz=%.2f" % [bekleme_burada, yanma, s3b.diz_kalan])

	print("4) Kurtarilmazsa odun yanar, sovalye diz coker")
	var p4 := Parkur.new(d)
	var s4 := Sovalye.new(0, p4.serit_u[0])
	var g4 := SahteGirdi.new()
	s4.v = 12.0
	s4.u = p4.serit_u[0] - 2.0
	var t4 := 0.0
	while t4 < 8.0 and s4.diz_kalan <= 0.0:
		p4.guncelle(dt)
		s4.guncelle(dt, g4, p4, d, true, -100.0)
		t4 += dt
	_dogrula("odun yandi ve diz cokme basladi", s4.diz_kalan > 0.0, "t=%.2f" % t4)
	_dogrula("bekleme 2,5 sn", absf(s4.diz_kalan - d.yeni_odun_beklemesi) < 0.1, "%.2f" % s4.diz_kalan)

	print("5) Ruh alevi sondurur, enerji sondurme_enerjisi kadar duser")
	var p5 := Parkur.new(d)
	var s5 := Sovalye.new(0, p5.serit_u[0])
	var r5 := Ruh.new(0, p5.serit_u[0])
	var gr5 := SahteGirdi.new()
	s5.v = 12.0
	r5.v = 12.0
	r5.u = p5.serit_u[0] - 2.0
	var once := r5.enerji
	gr5._yeni["a"] = true
	r5.guncelle(dt, gr5, s5, p5, d, true)
	var duvar: Engel = p5.engeller[0]
	_dogrula("alev sonduruldu", duvar.durum(0, d) < 1.0, "durum=%.2f" % duvar.durum(0, d))
	_dogrula("enerji sondurme_enerjisi kadar dustu", absf((once - r5.enerji) - d.sondurme_enerjisi) < 0.5,
			"fark=%.1f beklenen=%.1f" % [once - r5.enerji, d.sondurme_enerjisi])
	_dogrula("karsi seride dokunmadi", duvar.durum(1, d) >= 1.0)

	print("6) Ruh bagi 12 m")
	var p6 := Parkur.new(d)
	var s6 := Sovalye.new(0, p6.serit_u[0])
	var r6 := Ruh.new(0, p6.serit_u[0])
	var g6 := SahteGirdi.new()
	g6._yon = Vector2(0.0, -1.0)
	for i in 600:
		r6.guncelle(dt, g6, s6, p6, d, true)
	_dogrula("bag siniri korundu", Vector2(r6.u - s6.u, r6.v - s6.v).length() <= d.bag_siniri + 0.01,
			"%.2f" % Vector2(r6.u - s6.u, r6.v - s6.v).length())

	print("7) Coken koprunun altina dusmek lav demek")
	var p7 := Parkur.new(d)
	var s7 := Sovalye.new(0, p7.serit_u[0])
	var g7 := SahteGirdi.new()
	s7.v = 60.0
	for i in 300:
		p7.guncelle(dt)
		s7.guncelle(dt, g7, p7, d, true, -100.0)
		if s7.yandi:
			break
	_dogrula("kopru coktu ve sovalye yandi", s7.yandi)

	print("8) Lav degince takim yanar")
	var p8 := Parkur.new(d)
	var s8 := Sovalye.new(0, p8.serit_u[0])
	var g8 := SahteGirdi.new()
	s8.guncelle(dt, g8, p8, d, true, 5.0)
	_dogrula("lav onundeyken yandi", s8.yandi)

	print("9) Iki serit birebir ayni")
	var p9 := Parkur.new(d)
	var ayni := true
	for e in p9.engeller:
		if e.durum(0, d) != e.durum(1, d):
			ayni = false
	_dogrula("engel durumlari iki seritte esit", ayni)
	_dogrula("serit genisligi esit", absf(p9.serit_u[0]) == absf(p9.serit_u[1]))

	print("")

	print("10) Alev Diyari sag tetik tusunu okumaz (karar 17; Girdi'deki tus Golge Mahzeni icin)")
	var bulunan := ""
	for f in ["sovalye.gd", "ruh.gd", "alev_diyari.gd", "arayuz.gd", "karakter_katmani.gd", "alev_katmani.gd", "parkur.gd", "engel.gd"]:
		var kod := FileAccess.get_file_as_string("res://betikler/" + f)
		if kod.contains('"r' + '2"') or kod.contains("TRIGGER_" + "RIGHT"):
			bulunan += f + " "
	_dogrula("Alev Diyari betikleri sag tetigi okumuyor", bulunan == "", bulunan)
	var s10 := Sovalye.new(0, 0.0)
	_dogrula("sovalyede sarma durumu yok", not ("sarili" in s10))
	_dogrula("ruhta alev tasima yok", not ("tasiyor" in Ruh.new(0, 0.0)))

	print("11) Sondurme yeni engel uretmez (sondurme sonrasi engel sayisi ayni)")
	var p11 := Parkur.new(d)
	var s11 := Sovalye.new(0, p11.serit_u[0])
	var r11 := Ruh.new(0, p11.serit_u[0])
	var g11 := SahteGirdi.new()
	s11.v = 12.0
	r11.v = 12.0
	r11.u = p11.serit_u[0]
	var engel_sayisi := p11.engeller.size()
	g11._yeni["a"] = true
	r11.guncelle(dt, g11, s11, p11, d, true)
	_dogrula("sondurme oldu", r11.sondurdu)
	_dogrula("sondurme sonrasi engel sayisi ayni", p11.engeller.size() == engel_sayisi)
	for i in 600:
		p11.guncelle(dt)
	_dogrula("10 sn sonra da engel sayisi ayni", p11.engeller.size() == engel_sayisi,
			"%d -> %d" % [engel_sayisi, p11.engeller.size()])

	print("12) Sunak: isi sifirlanir, ruh enerjisi dolar (plan 2.6)")
	var p12 := Parkur.new(d)
	var s12 := Sovalye.new(0, p12.serit_u[0])
	var r12 := Ruh.new(0, p12.serit_u[0])
	var s12b := Sovalye.new(1, p12.serit_u[1])
	var r12b := Ruh.new(1, p12.serit_u[1])
	var g12 := SahteGirdi.new()
	var gr12 := SahteGirdi.new()
	p12.engeller.clear()
	s12.v = p12.sunaklar[0] - 0.1
	s12.onceki_v = s12.v
	s12.u = p12.serit_u[0]
	s12.isi = 70.0
	r12.enerji = 20.0
	r12.v = s12.v
	r12b.enerji = 20.0
	g12._yon = Vector2(0.0, -1.0)
	for i in 4:
		s12.guncelle(dt, g12, p12, d, true, -100.0)
		r12.guncelle(dt, gr12, s12, p12, d, true)
		r12b.guncelle(dt, gr12, s12b, p12, d, true)
	_dogrula("sunaktan gecince isi sifirlandi", s12.v > p12.sunaklar[0] and s12.isi == 0.0,
			"v=%.2f isi=%.1f" % [s12.v, s12.isi])
	_dogrula("sunak ruhun enerjisini doldurdu", r12.enerji >= d.enerji_ust_siniri - 0.001, "%.1f" % r12.enerji)
	_dogrula("rakip ruh etkilenmedi", r12b.enerji <= 20.0 + d.enerji_dolumu * dt * 4.0 + 0.001, "%.1f" % r12b.enerji)
	# tutusmus odun sunakta sonar (plan 2.6), 'kurtardi' sayilmaz
	var p12c := Parkur.new(d)
	p12c.engeller.clear()
	var s12c := Sovalye.new(0, p12c.serit_u[0])
	s12c.v = p12c.sunaklar[0] - 0.1
	s12c.onceki_v = s12c.v
	s12c.isi = 100.0
	s12c.tutustu = true
	s12c.tutusma_kalan = 2.0
	for i in 4:
		s12c.guncelle(dt, g12, p12c, d, true, -100.0)
	_dogrula("tutusmus odun sunakta sonar", not s12c.tutustu and s12c.isi == 0.0 and s12c.tutusma_kalan == 0.0,
			"tutustu=%s isi=%.1f kalan=%.2f" % [s12c.tutustu, s12c.isi, s12c.tutusma_kalan])

	print("13) Kopru: havadaki sovalye sayaci baslatmaz (karar 8), yerdeki baslatir")
	var p13k := Parkur.new(d)
	var kopru: Engel = null
	for e in p13k.engeller:
		if e.tur == Engel.Tur.KOPRU and absf(e.v - 60.0) < 0.1:
			kopru = e
	_dogrula("v=60'ta kopru var", kopru != null)
	if kopru != null:
		p13k.engeller = [kopru]
		var s13k := Sovalye.new(0, p13k.serit_u[0])
		var g13k := SahteGirdi.new()
		g13k._yon = Vector2(0.0, -1.0)
		g13k._yeni["a"] = true
		s13k.v = kopru.v - kopru.boy * 0.5 - 1.5
		s13k.onceki_v = s13k.v
		var havada_sayac_temiz := true
		var havada_kare := 0
		var indi := false
		var inis_t := 0.0
		var cokme_t := -1.0
		var t13 := 0.0
		while t13 < 5.0 and not s13k.yandi:
			p13k.guncelle(dt)
			s13k.guncelle(dt, g13k, p13k, d, true, -100.0)
			t13 += dt
			if s13k.z > 0.0:
				havada_kare += 1
				if kopru.kopru_sayac[0] >= 0.0:
					havada_sayac_temiz = false
			elif not indi and havada_kare > 0:
				indi = true
				inis_t = t13
			if cokme_t < 0.0 and kopru.kopru_coktu[0]:
				cokme_t = t13
				_dogrula("cokme aninda sovalye koprunun otesinde ve yanmadi",
						s13k.v > kopru.v + kopru.boy * 0.5 and not s13k.yandi, "v=%.2f" % s13k.v)
		_dogrula("sicrarken sayac baslamadi", havada_kare > 10 and havada_sayac_temiz, "kare=%d" % havada_kare)
		_dogrula("inince sayac basladi, kopru %.1f sn sonra coktu" % d.kopru_cokme_suresi,
				indi and cokme_t > 0.0 and absf((cokme_t - inis_t) - d.kopru_cokme_suresi) < 0.05,
				"inis=%.2f cokme=%.2f" % [inis_t, cokme_t])
		# ustunde duran sovalye (mevcut test 7) hala duser
		var s13d := Sovalye.new(0, p13k.serit_u[0])
		var p13d := Parkur.new(d)
		var g13d := SahteGirdi.new()
		s13d.v = 60.0
		for i in 300:
			p13d.guncelle(dt)
			s13d.guncelle(dt, g13d, p13d, d, true, -100.0)
			if s13d.yandi:
				break
		_dogrula("koprude duran sovalye 1,5 sn sonra duser ve yanar", s13d.yandi)

	print("14) Ruh durumu: kurtarma / sondurme")
	var p14 := Parkur.new(d)
	var s14 := Sovalye.new(0, p14.serit_u[0])
	var r14 := Ruh.new(0, p14.serit_u[0])
	var g14 := SahteGirdi.new()
	s14.v = 12.0
	s14.tutustu = true
	s14.tutusma_kalan = 2.0
	r14.v = 12.0
	r14.u = s14.u
	g14._yeni["a"] = true
	r14.guncelle(dt, g14, s14, p14, d, true)
	_dogrula("kurtarma oldu ve ruh.durum == kurtarma", r14.kurtardi and r14.durum == "kurtarma", r14.durum)
	var r14b := Ruh.new(0, p14.serit_u[0])
	var s14b := Sovalye.new(0, p14.serit_u[0])
	s14b.v = 12.0
	r14b.v = 12.0
	r14b.u = p14.serit_u[0]
	g14._yeni["a"] = true
	r14b.guncelle(dt, g14, s14b, p14, d, true)
	_dogrula("sondurme oldu ve ruh.durum == sondurme", r14b.sondurdu and r14b.durum == "sondurme", r14b.durum)

	print("15) Kare, enerji dolu degilken: ruzgar_hazir_degil, enerji_yetmedi degil")
	var r15 := Ruh.new(0, p14.serit_u[0])
	var s15 := Sovalye.new(0, p14.serit_u[0])
	r15.enerji = 50.0
	g14._yeni["b"] = true
	r15.guncelle(dt, g14, s15, p14, d, true)
	_dogrula("ruzgar_hazir_degil true", r15.ruzgar_hazir_degil)
	_dogrula("enerji_yetmedi false", not r15.enerji_yetmedi)
	_dogrula("ruzgar verilmedi", not r15.ruzgar_verdi)

	print("16) Atilma beklemesi 2,0 sn")
	_dogrula("denge.atilma_beklemesi == 2.0", absf(d.atilma_beklemesi - 2.0) < 0.0001, "%.2f" % d.atilma_beklemesi)

	print("17) Parkur dizilim kurallari (plan 2.10)")
	var p13 := Parkur.new(d)
	var duvar_boy_ok := true
	var ite_ok := true
	var kopru_ok := true
	var kotu := ""
	for e in p13.engeller:
		if e.tur == Engel.Tur.ALEV_DUVARI:
			if absf(e.boy - 3.0) > 0.001:
				duvar_boy_ok = false
				kotu += " duvar v=%.0f boy=%.1f" % [e.v, e.boy]
			# 'ite' duvar (en >= 6) serit ortasini da kapatir: u=0 kutunun icinde olmali
			if e.en >= 6.0 and absf(e.u) >= e.en * 0.5:
				ite_ok = false
				kotu += " ite v=%.0f u=%.1f en=%.1f" % [e.v, e.u, e.en]
		elif e.tur == Engel.Tur.KOPRU:
			if e.boy > 5.0 or e.boy / d.kosu_hizi >= d.kopru_cokme_suresi:
				kopru_ok = false
				kotu += " kopru v=%.0f boy=%.1f" % [e.v, e.boy]
	_dogrula("her alev duvari 3 m derin", duvar_boy_ok, kotu)
	_dogrula("'ite' duvarlar (en >= 6) serit ortasini kapatir (u=0 kutu icinde)", ite_ok, kotu)
	_dogrula("kopru boyu <= 5 m ve tam hizda cokme suresinden kisa gecilir", kopru_ok, kotu)

	# u=0'da sabit 5 m/sn kosan, hic kacinmayan oyuncu: isisiz aralik 3 sn'yi gecmemeli.
	# Engel fazi bilinmedigi icin iki baslangic fazi denenir (0 ve 3 sn).
	var en_uzun_ara := 0.0
	var ara_nerede := 0.0
	for faz0 in [0.0, 3.0]:
		var p13b := Parkur.new(d)
		for e in p13b.engeller:
			e.guncelle(faz0, d)
		var v13 := 0.0
		var ara := 0.0
		while v13 < d.parkur_uzunlugu:
			p13b.guncelle(dt)
			if p13b.isi_orani(0, p13b.serit_u[0], v13, 0.0) > 0.0:
				ara = 0.0
			else:
				ara += dt
				if ara > en_uzun_ara:
					en_uzun_ara = ara
					ara_nerede = v13
			v13 += d.kosu_hizi * dt
	_dogrula("u=0 sabit kosuda isisiz aralik <= 3 sn", en_uzun_ara <= 3.0,
			"en uzun %.2f sn (v=%.0f m)" % [en_uzun_ara, ara_nerede])

	_his_testleri(d, dt)

	if hata == 0:
		print("TUM TESTLER GECTI")
	else:
		print("%d TEST BASARISIZ" % hata)
	quit(0 if hata == 0 else 1)

# --- His eklemeleri (13 Aralik, Emre karari; sayilar varsayim) ---

func _engel(p: Parkur, tur: int, v: float) -> Engel:
	for e in p.engeller:
		if e.tur == tur and absf(e.v - v) < 0.1:
			return e
	return null

# Tek engelli parkur: p, s (mavi sovalye), r (mavi ruh)
func _tek_engel(d: Denge, tur: int, v: float) -> Array:
	var p := Parkur.new(d)
	var e := _engel(p, tur, v)
	p.engeller = [e]
	return [p, e]

func _adim(p: Parkur, s: Sovalye, gs: Girdi, r: Ruh, gr: Girdi, d: Denge, dt: float) -> void:
	p.guncelle(dt)
	s.guncelle(dt, gs, p, d, true, -100.0)
	if r != null:
		r.guncelle(dt, gr, s, p, d, true)

func _his_testleri(d: Denge, dt: float) -> void:
	print("18) Buhar sicramasi: kendi sovalyesi 0,5 sn icinde buhardan gecerse 0,6 sn +%60")
	var pe := _tek_engel(d, Engel.Tur.ALEV_DUVARI, 12.0)    # duvar u -4..0, v 10,5..13,5
	var p: Parkur = pe[0]
	var su: float = p.serit_u[0]
	var s := Sovalye.new(0, su)
	var r := Ruh.new(0, su)
	var s_rakip := Sovalye.new(1, p.serit_u[1])
	var gs := SahteGirdi.new()
	var gr := SahteGirdi.new()
	var g_rakip := SahteGirdi.new()
	gs._yon = Vector2(0.0, -1.0)
	g_rakip._yon = Vector2(0.0, -1.0)
	s.u = su - 2.0
	s.v = 9.0
	s_rakip.u = p.serit_u[1] - 2.0
	s_rakip.v = 9.0
	r.u = su - 2.0
	r.v = 12.0
	gr._yeni["a"] = true
	_adim(p, s, gs, r, gr, d, dt)
	s_rakip.guncelle(dt, g_rakip, p, d, true, -100.0)
	_dogrula("ruh sondurdu, buhar kaldi", r.sondurdu and p.buharlar.size() == 1)
	_dogrula("tam zamaninda: sovalye 0,3 sn sonra girecekti -> enerjinin yarisi geri", r.tam_zamaninda
			and absf(r.enerji - (d.enerji_ust_siniri - d.sondurme_enerjisi * (1.0 - d.tam_zamaninda_iade))) < 0.5,
			"tam=%s enerji=%.1f" % [r.tam_zamaninda, r.enerji])
	var buhar_sayisi := 0
	var rakip_buhar := 0
	var aldigi_an_kalan := -1.0
	var aldigi_an_carpan := 0.0
	var hiz_olcum := 0.0
	for i in 60:
		var once_v := s.v
		_adim(p, s, gs, r, gr, d, dt)
		s_rakip.guncelle(dt, g_rakip, p, d, true, -100.0)
		if s.buhar_aldi:
			buhar_sayisi += 1
			aldigi_an_kalan = s.buhar_kalan
			aldigi_an_carpan = s.hiz_carpani(d)
		elif buhar_sayisi == 1 and hiz_olcum == 0.0:
			hiz_olcum = (s.v - once_v) / dt     # buhari aldiktan sonraki ilk kare
		if s_rakip.buhar_aldi:
			rakip_buhar += 1
	_dogrula("buhar bir kez alindi, 0,6 sn, carpan 1,6", buhar_sayisi == 1 and absf(aldigi_an_kalan - d.buhar_hiz_suresi) < 0.001
			and absf(aldigi_an_carpan - (1.0 + d.buhar_hizi)) < 0.001,
			"sayi=%d kalan=%.2f carpan=%.2f" % [buhar_sayisi, aldigi_an_kalan, aldigi_an_carpan])
	_dogrula("buhardan sonra kosu %.1f m/sn" % (d.kosu_hizi * (1.0 + d.buhar_hizi)),
			absf(hiz_olcum - d.kosu_hizi * (1.0 + d.buhar_hizi)) < 0.05, "%.2f" % hiz_olcum)
	_dogrula("rakip seridin sovalyesi buhar almaz", rakip_buhar == 0)
	_dogrula("1 sn sonra buhar bitti", p.buharlar.is_empty())

	# gec kalan sovalye: 0,9 sn sonra varir, buhar 0,5 sn'de biter; tam zamaninda da degil
	var pe2 := _tek_engel(d, Engel.Tur.ALEV_DUVARI, 12.0)
	var p2: Parkur = pe2[0]
	var s2 := Sovalye.new(0, su)
	var r2 := Ruh.new(0, su)
	s2.u = su - 2.0
	s2.v = 6.0
	r2.u = su - 2.0
	r2.v = 12.0
	var gr2 := SahteGirdi.new()
	gr2._yeni["a"] = true
	_adim(p2, s2, gs, r2, gr2, d, dt)
	_dogrula("0,9 sn uzaktaki sovalye icin tam zamaninda yok, enerji %.0f" % (d.enerji_ust_siniri - d.sondurme_enerjisi),
			r2.sondurdu and not r2.tam_zamaninda and absf(r2.enerji - (d.enerji_ust_siniri - d.sondurme_enerjisi)) < 0.5,
			"enerji=%.1f" % r2.enerji)
	var gec_buhar := false
	for i in 90:
		_adim(p2, s2, gs, r2, gr2, d, dt)
		gec_buhar = gec_buhar or s2.buhar_aldi
	_dogrula("buhar 0,5 sn sonra bitti: gec kalan sovalye bonus almaz", not gec_buhar)

	print("19) Tam zamaninda: duran ya da zaten alevin icindeki sovalye icin iade yok")
	for kip in ["duran", "icinde"]:
		var pe3 := _tek_engel(d, Engel.Tur.ALEV_DUVARI, 12.0)
		var p3: Parkur = pe3[0]
		var s3 := Sovalye.new(0, su)
		var r3 := Ruh.new(0, su)
		var g3 := SahteGirdi.new()
		var gr3 := SahteGirdi.new()
		s3.u = su - 2.0
		s3.v = 9.5 if kip == "duran" else 11.5
		if kip == "icinde":
			g3._yon = Vector2(0.0, -1.0)
		r3.u = su - 2.0
		r3.v = 12.0
		gr3._yeni["a"] = true
		_adim(p3, s3, g3, r3, gr3, d, dt)
		_dogrula("%s sovalye: sondurme var, tam zamaninda yok" % kip, r3.sondurdu and not r3.tam_zamaninda,
				"enerji=%.1f" % r3.enerji)
	# ates topu: top sovalyeye dogru gelirken (sovalye duruyor degil, kosuyor)
	var pe4 := _tek_engel(d, Engel.Tur.ATES_TOPU, 48.0)
	var p4: Parkur = pe4[0]
	var top: Engel = pe4[1]
	top.top_u = 0.0
	top.top_yon = 1.0
	var s4 := Sovalye.new(0, su)
	var r4 := Ruh.new(0, su)
	var gr4 := SahteGirdi.new()
	s4.u = su + 2.0        # top 6 m/sn ile bu yana geliyor
	s4.v = 48.0 - 2.4      # ~0,35 sn sonra top ile kesisir
	r4.u = su
	r4.v = 47.0
	gr4._yeni["a"] = true
	_adim(p4, s4, gs, r4, gr4, d, dt)
	_dogrula("ates topu da tam zamaninda sondurulebilir", r4.sondurdu and r4.tam_zamaninda, "enerji=%.1f" % r4.enerji)

	print("20) Kil payi (a): yanan duvarin kenarindan <= 0,45 m, degmeden")
	var olc := func(bosluk: float) -> Array:
		var pk: Parkur = _tek_engel(d, Engel.Tur.ALEV_DUVARI, 12.0)[0]
		var sk := Sovalye.new(0, su)
		var gk := SahteGirdi.new()
		gk._yon = Vector2(0.0, -1.0)
		sk.u = su + bosluk          # duvar u -4..0
		sk.v = 8.0
		var odul := []
		for i in 120:
			_adim(pk, sk, gk, null, null, d, dt)
			if sk.kil_payi_tur != "":
				odul.append([sk.kil_payi_tur, sk.kil_payi_kalan, sk.hiz_carpani(d), sk.isi])
		return odul
	var o1: Array = olc.call(0.3)
	_dogrula("0,3 m: tek odul 'duvar', 0,8 sn, carpan 1,25, odun isinmadi", o1.size() == 1 and o1[0][0] == "duvar"
			and absf(o1[0][1] - d.kil_payi_suresi) < 0.001 and absf(o1[0][2] - (1.0 + d.kil_payi_hizi)) < 0.001
			and o1[0][3] == 0.0, str(o1))
	_dogrula("1,0 m: odul yok", (olc.call(1.0) as Array).is_empty())
	# sonuk duvar: kil payi yok
	var pz: Parkur = _tek_engel(d, Engel.Tur.ALEV_DUVARI, 12.0)[0]
	pz.engeller[0].sondur(0, d)
	var sz := Sovalye.new(0, su)
	var gz := SahteGirdi.new()
	gz._yon = Vector2(0.0, -1.0)
	sz.u = su + 0.3
	sz.v = 8.0
	var sonuk_odul := false
	for i in 120:
		_adim(pz, sz, gz, null, null, d, dt)
		sonuk_odul = sonuk_odul or sz.kil_payi_tur != ""
	_dogrula("sondurulmus duvarda odul yok", not sonuk_odul)

	print("21) Kil payi: ayni engelden 2 sn icinde tekrar yok, sonra var")
	var pt: Parkur = _tek_engel(d, Engel.Tur.ALEV_DUVARI, 12.0)[0]
	var st := Sovalye.new(0, su)
	var gt := SahteGirdi.new()
	var gecis := func(bekle: float) -> int:
		st.u = su + 0.3
		st.v = 8.0
		st.onceki_v = 8.0
		gt._yon = Vector2.ZERO
		for i in int(round(bekle / dt)):
			_adim(pt, st, gt, null, null, d, dt)
		gt._yon = Vector2(0.0, -1.0)
		var n := 0
		for i in 90:
			_adim(pt, st, gt, null, null, d, dt)
			if st.kil_payi_tur != "":
				n += 1
		return n
	var n1: int = gecis.call(0.0)
	var n2: int = gecis.call(0.0)
	var n3: int = gecis.call(1.0)
	_dogrula("1. gecis odul, 2. (2 sn icinde) yok, 3. (2 sn sonra) var", n1 == 1 and n2 == 0 and n3 == 1,
			"%d / %d / %d" % [n1, n2, n3])

	print("22) Kil payi (b): gayzer puskurmeden <= 0,3 sn once alandan cikis")
	var gayzer_dene := func(puskurmeye: float) -> Array:
		var pg: Parkur = _tek_engel(d, Engel.Tur.GAYZER, 36.0)[0]
		pg.engeller[0].faz = d.gayzer_uyari - puskurmeye
		var sg := Sovalye.new(0, su)
		var gg := SahteGirdi.new()
		gg._yon = Vector2(0.0, -1.0)
		sg.u = su
		sg.v = 36.0       # gayzer alaninin ortasi (2,2 m): 0,22 sn'de cikar
		var odul := []
		for i in 90:
			_adim(pg, sg, gg, null, null, d, dt)
			if sg.kil_payi_tur != "":
				odul.append(sg.kil_payi_tur)
		return odul
	var og1: Array = gayzer_dene.call(0.4)     # cikis puskurmeden ~0,18 sn once
	var og2: Array = gayzer_dene.call(0.8)     # ~0,58 sn once
	_dogrula("0,18 sn once cikis: 'gayzer' odulu", og1 == ["gayzer"], str(og1))
	_dogrula("0,58 sn once cikis: odul yok", og2.is_empty(), str(og2))

	print("23) Kil payi (c): ates topunun ustunden sicrama")
	var d2: Denge = d.duplicate()
	d2.ates_topu_hizi = 0.0                    # yalnizca test: top yerinde dursun (zamanlama belirli olsun)
	var top_dene := func(sicra: bool) -> Array:
		var ptp: Parkur = _tek_engel(d2, Engel.Tur.ATES_TOPU, 48.0)[0]
		ptp.engeller[0].top_u = 0.0
		var stp := Sovalye.new(0, su)
		var gtp := SahteGirdi.new()
		gtp._yon = Vector2(0.0, -1.0)
		gtp._yeni["a"] = sicra
		stp.u = su
		stp.v = 48.0 - d2.sicrama_mesafesi * 0.5    # tepe noktasi topun ustunde
		var odul := []
		for i in 60:
			_adim(ptp, stp, gtp, null, null, d2, dt)
			if stp.kil_payi_tur != "":
				odul.append(stp.kil_payi_tur)
		return odul
	var ot1: Array = top_dene.call(true)
	_dogrula("ustunden sicradi: tek 'top' odulu", ot1 == ["top"], str(ot1))
	_dogrula("sicramadan icinden gecti: odul yok", (top_dene.call(false) as Array).is_empty())

	print("24) Hiz bonuslari ust uste binmez: en yuksek carpan")
	var pb := Parkur.new(d)
	pb.engeller.clear()
	var sb := Sovalye.new(0, pb.serit_u[0])
	var gb := SahteGirdi.new()
	gb._yon = Vector2(0.0, -1.0)
	var dene := func(ruzgar: float, buhar: float, kil: float) -> float:
		sb.ruzgar_kalan = ruzgar
		sb.buhar_kalan = buhar
		sb.kil_payi_kalan = kil
		sb.v = 20.0
		var once := sb.v
		sb.guncelle(dt, gb, pb, d, true, -100.0)
		return (sb.v - once) / dt / d.kosu_hizi
	var c_hepsi: float = dene.call(2.0, 0.6, 0.8)
	var c_rk: float = dene.call(2.0, 0.0, 0.8)
	var c_k: float = dene.call(0.0, 0.0, 0.8)
	var c_yok: float = dene.call(0.0, 0.0, 0.0)
	_dogrula("ruzgar + buhar + kil payi = x%.2f (en yuksek, toplam degil)" % (1.0 + d.buhar_hizi),
			absf(c_hepsi - (1.0 + d.buhar_hizi)) < 0.01, "%.3f" % c_hepsi)
	_dogrula("ruzgar + kil payi = x%.2f" % (1.0 + d.ruzgar_hizi), absf(c_rk - (1.0 + d.ruzgar_hizi)) < 0.01, "%.3f" % c_rk)
	_dogrula("yalniz kil payi = x%.2f" % (1.0 + d.kil_payi_hizi), absf(c_k - (1.0 + d.kil_payi_hizi)) < 0.01, "%.3f" % c_k)
	_dogrula("bonus yok = x1", absf(c_yok - 1.0) < 0.01, "%.3f" % c_yok)
