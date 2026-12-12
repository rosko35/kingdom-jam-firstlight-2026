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
	print("1) Bos parkurda ileri kosu")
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
		gr._yon = Vector2(0.0, -1.0) if r.v < s.v + 1.0 else Vector2.ZERO
		gr._yeni["a"] = s.tutustu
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

	print("5) Ruh alevi sondurur, enerji 25 duser")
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
	_dogrula("enerji 25 dustu", once - r5.enerji > 24.0, "fark=%.1f" % (once - r5.enerji))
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

	print("10) Karsi seride alev birakma (plan 12)")
	var p10 := Parkur.new(d)
	var s10 := Sovalye.new(0, p10.serit_u[0])
	var r10 := Ruh.new(0, p10.serit_u[0])
	var g10 := SahteGirdi.new()
	# ruhu 1. bolumun ilk alev duvarinin yanina getir
	s10.v = 12.0
	r10.v = 12.0
	r10.u = p10.serit_u[0]
	var engel_sayisi := p10.engeller.size()
	g10._yeni["a"] = true
	r10.guncelle(1.0 / 60.0, g10, s10, p10, d, true)
	_dogrula("sonduren ruh alevi tasir", r10.tasiyor, "tasiyor=%s" % r10.tasiyor)

	# kendi seridinde birakmak islemez
	g10._yeni["r2"] = true
	r10.guncelle(1.0 / 60.0, g10, s10, p10, d, true)
	_dogrula("kendi seridine birakilamaz",
			r10.tasiyor and p10.engeller.size() == engel_sayisi)

	# karsi seride gecip birak
	r10.u = p10.serit_u[1] - 1.0
	s10.u = p10.serit_u[0] + 3.5            # bag sinirini zorlamasin
	g10._yeni["r2"] = true
	r10.guncelle(1.0 / 60.0, g10, s10, p10, d, true)
	_dogrula("karsi seride birakilir",
			not r10.tasiyor and p10.engeller.size() == engel_sayisi + 1,
			"engel %d -> %d" % [engel_sayisi, p10.engeller.size()])

	var yeni_e: Engel = p10.engeller[p10.engeller.size() - 1]
	_dogrula("birakilan alev yalnizca karsi seritte",
			yeni_e.durum(1, d) > 0.0 and yeni_e.durum(0, d) == 0.0)
	_dogrula("birakilan alev rakip odunu isitir",
			p10.isi_orani(1, yeni_e.u + p10.serit_u[1], yeni_e.v, 0.0) > 0.0)
	_dogrula("birakilan alev kendi seridini isitmaz",
			p10.isi_orani(0, yeni_e.u + p10.serit_u[0], yeni_e.v, 0.0) == 0.0)

	# rakip ruh sondurebilir
	_dogrula("rakip ruh birakilan alevi sondurebilir", yeni_e.sondurulebilir(1, d))

	# omru dolunca silinir
	var ts := 0.0
	while ts < d.birakilan_alev_omru + 0.5 and p10.engeller.size() > engel_sayisi:
		p10.guncelle(1.0 / 60.0)
		ts += 1.0 / 60.0
	_dogrula("birakilan alev omru dolunca silinir",
			p10.engeller.size() == engel_sayisi, "ts=%.1f" % ts)

	print("11) Tasinan kor kendiliginden soner")
	var r11 := Ruh.new(0, p10.serit_u[0])
	r11.tasiyor = true
	r11.tasima_kalan = d.tasima_omru
	var g11 := SahteGirdi.new()
	var ts2 := 0.0
	while ts2 < d.tasima_omru + 1.0 and r11.tasiyor:
		r11.guncelle(1.0 / 60.0, g11, s10, p10, d, true)
		ts2 += 1.0 / 60.0
	_dogrula("tasinan kor %.0f sn sonra soner" % d.tasima_omru,
			not r11.tasiyor and ts2 > d.tasima_omru - 0.5, "ts=%.1f" % ts2)

	if hata == 0:
		print("TUM TESTLER GECTI")
	else:
		print("%d TEST BASARISIZ" % hata)
	quit(0 if hata == 0 else 1)
