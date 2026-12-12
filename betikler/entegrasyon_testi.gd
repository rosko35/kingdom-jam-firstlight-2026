extends SceneTree

# Tur akisi, duraklatma, kol kopmasi, titresim, kisa duraksama, ses sinyalleri ve
# bolunmus ekran kamerasi testi (kolsuz, ana sahne uzerinde). Calistirma:
#   Godot --headless --path . --script res://betikler/entegrasyon_testi.gd
# Not: titresimin koldaki hissi olculemez; burada yalnizca kola giden istekler sayilir.

const DT := 1.0 / 60.0

class KayitliGirdi extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	var titresimler: Array = []    # [zayif, guclu, sure]
	var durdurma := 0
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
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
	func titret(z: float, g: float, s: float) -> void:
		if titresim_acik:
			titresimler.append([z, g, s])
	func titresimi_durdur() -> void:
		durdurma += 1
	func bagli() -> bool:
		return true

var hata := 0
var sayac := {}
var son_arg := {}

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _oyun(bolunmus: bool) -> Node:
	var d: Denge = load("res://betikler/denge.tres").duplicate()
	d.bolunmus_ekran = bolunmus
	var o: Node = load("res://sahneler/alev_diyari.tscn").instantiate()
	o.denge = d
	root.add_child(o)
	o.set_process(false)
	for i in 4:
		o.girdiler[i] = KayitliGirdi.new(i)
	for s in o.get_signal_list():
		var ad: String = s["name"]
		if ad in ["geri_sayim_degisti", "tur_basladi", "odun_isi_degisti", "odun_tutustu",
				"odun_kurtarildi", "odun_yandi", "yeni_odun", "sondurdu", "enerji_yetersiz",
				"ruzgar_verdi", "alev_birakti", "sunak_yandi", "sicradi", "indi", "atildi",
				"takim_bitirdi", "takim_yandi", "tur_bitti", "duraklatildi_degisti"]:
			o.connect(ad, _sinyal.bind(ad))
	return o

func _sinyal(a = null, b = null, c = null) -> void:
	# bind edilen ad her zaman son dolu argumandir
	var args := [a, b, c].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	sayac[ad] = sayac.get(ad, 0) + 1
	son_arg[ad] = args

func _kos(o: Node, sure: float) -> void:
	for i in int(round(sure / DT)):
		o._process(DT)

func _bas(o: Node, i: int, tus: String) -> void:
	o.girdiler[i]._yeni[tus] = true

func _oyuna_gec(o: Node) -> void:
	_kos(o, 3.1)

func _sifirla_sayac() -> void:
	sayac.clear()
	son_arg.clear()

func _initialize() -> void:
	# sahne agaci ilk karede hazir; betik hatasinda asili kalmasin diye zaman asimi
	process_frame.connect(_calis, CONNECT_ONE_SHOT)
	create_timer(60.0).timeout.connect(func() -> void:
		print("ZAMAN ASIMI: test yarida kaldi")
		quit(1))

func _calis() -> void:
	# ------------------------------------------------------------------
	print("1) Geri sayim ve tur basi sinyalleri")
	var o := _oyun(true)
	o.sahte_kollar = [0, 1]          # gelistirici 2 kolla deniyor
	_kos(o, 3.1)
	_dogrula("geri_sayim_degisti 3 kez (3,2,1)", sayac.get("geri_sayim_degisti", 0) == 3,
			str(sayac.get("geri_sayim_degisti", 0)))
	_dogrula("tur_basladi 1 kez", sayac.get("tur_basladi", 0) == 1)
	_dogrula("durum oyun", o.durum == "oyun")

	# ------------------------------------------------------------------
	print("2) Duraklatma: dort oyuncudan herhangi biri, yalniz oyun sirasinda")
	for i in 4:
		_bas(o, i, "options")
		_kos(o, DT)
		_dogrula("oyuncu %d Options -> duraklatildi=%s" % [i, i % 2 == 0], o.duraklatildi == (i % 2 == 0))
	_dogrula("duraklatildi_degisti 4 kez", sayac.get("duraklatildi_degisti", 0) == 4)
	var z0: float = o.zaman
	o.duraklat(true)
	_kos(o, 0.5)
	_dogrula("duraklatilmisken zaman ilerlemez", is_equal_approx(o.zaman, z0))
	o.duraklat(false)
	var o2 := _oyun(true)
	_bas(o2, 3, "options")
	_kos(o2, DT)
	_dogrula("geri sayimda Options duraklatmaz", not o2.duraklatildi)

	# ------------------------------------------------------------------
	print("3) Kol kopmasi: yalnizca tur basinda bagli olan kol")
	_dogrula("izlenen kollar = tur basinda bagli olanlar [0,1]", o._izlenen_kollar == [0, 1],
			str(o._izlenen_kollar))
	_kos(o, 0.2)
	_dogrula("hic bagli olmayan kol (2,3) duraklatmaz", not o.duraklatildi)
	o.sahte_kollar = [1]
	_kos(o, DT)
	_dogrula("bagli kol 0 kopunca duraklar", o.duraklatildi)
	_bas(o, 1, "options")
	_kos(o, DT)
	_kos(o, 0.2)
	_dogrula("diger kolla devam edilebilir (kopuk kol ayni kopmayla tekrar durdurmaz)", not o.duraklatildi)
	o.sahte_kollar = [0, 1]
	_kos(o, DT)
	o.sahte_kollar = [0]
	_kos(o, DT)
	_dogrula("geri takilip yeniden kopunca yine duraklar", o.duraklatildi)
	o.duraklat(false)
	o2.girdiler[3]._yeni.clear()      # sahte girdide basis kendiliginden silinmez
	o2.sahte_kollar = []
	_kos(o2, 3.5)
	_dogrula("hic kol yokken (klavye) oyun duraklamaz", not o2.duraklatildi and o2.durum == "oyun")

	# ------------------------------------------------------------------
	print("4) Titresim: tutusma kesik kesik, sovalye ve ruh; kurtarinca kesilir")
	var o3 := _oyun(true)
	o3.sahte_kollar = [0, 1, 2, 3]
	_oyuna_gec(o3)
	var s: Sovalye = o3.sovalyeler[0]
	var r: Ruh = o3.ruhlar[0]
	s.v = 5.0
	r.v = 5.0
	r.u = s.u
	o3.lav_v = -30.0
	o3.sovalyeler[1].v = 9.0          # kirmizi lavdan uzakta kalsin, lavi da one cekmesin
	o3.ruhlar[1].v = 9.0
	s.isi = 100.0
	s.tutustu = true
	s.tutusma_kalan = o3.denge.tutusma_suresi
	var acik_kare := 0
	var kapali_kare := 0
	var gecis := 0
	var onceki := ""
	var ruh_da := true
	for i in 120:                     # 2 sn
		o3._process(DT)
		var ist: Array = o3.titresim.son_istek.get(0, [0.0, 0.0, "yok"])
		var ist_r: Array = o3.titresim.son_istek.get(1, [0.0, 0.0, "yok"])
		if ist[2] != ist_r[2]:
			ruh_da = false
		if ist[2] == "tutusma":
			acik_kare += 1
		elif ist[2] == "tutusma_ara":
			kapali_kare += 1
		if ist[2] != onceki:
			gecis += 1
			onceki = ist[2]
	_dogrula("tutusmada acik ve kapali araliklar var", acik_kare > 20 and kapali_kare > 20,
			"acik %d kare, kapali %d kare / 120" % [acik_kare, kapali_kare])
	_dogrula("~0,15 sn'de bir degisiyor (2 sn'de ~13 gecis)", gecis >= 10 and gecis <= 16, "%d gecis" % gecis)
	_dogrula("ruh kolu da ayni titresimi aliyor", ruh_da)
	var g0: KayitliGirdi = o3.girdiler[0]
	var g1: KayitliGirdi = o3.girdiler[1]
	var guclu := g0.titresimler.filter(func(x): return x[1] >= 0.99).size()
	_dogrula("sovalye koluna guclu titresim gitti", guclu >= 5, "%d istek" % guclu)
	_dogrula("ruh koluna guclu titresim gitti", g1.titresimler.filter(func(x): return x[1] >= 0.99).size() >= 5)
	var durdur_once := g0.durdurma
	_bas(o3, 1, "a")                  # ruh odunu kurtarir
	_kos(o3, DT * 2)
	_dogrula("kurtarildi", not s.tutustu and sayac.get("odun_kurtarildi", 0) == 1)
	_dogrula("kurtarilinca tutusma titresimi kesildi",
			not o3.titresim.son_istek.has(0) and not o3.titresim.son_istek.has(1),
			"durdurma %d -> %d" % [durdur_once, g0.durdurma])

	print("5) Titresim: lav yakinken sovalye, mesafe azaldikca artar")
	o3.zaman = maxf(o3.zaman, o3.denge.lav_gecikmesi)
	s.isi = 0.0
	var gucler := []
	for uz in [11.0, 8.0, 4.0, 1.5]:
		o3.lav_v = s.v - uz
		o3._process(DT)
		var ist: Array = o3.titresim.son_istek.get(0, [0.0, 0.0, "yok"])
		gucler.append(ist[0])
		_dogrula("lav %.1f m: kaynak lav" % uz, ist[2] == "lav", str(ist))
	_dogrula("mesafe azaldikca guc artiyor", gucler[0] < gucler[1] and gucler[1] < gucler[2] and gucler[2] < gucler[3],
			str(gucler))
	_dogrula("lav titresimi ruha gitmiyor", not o3.titresim.son_istek.has(1))
	o3.lav_v = s.v - 13.0
	o3._process(DT)
	_dogrula("12 m'den uzakta lav titresimi yok", not o3.titresim.son_istek.has(0))

	print("6) Titresim: duraklatilmis oyun ve yanan takim titremez")
	o3.lav_v = s.v - 3.0
	o3.duraklat(true)
	o3._process(DT)
	var hepsi_kapali := true
	for i in 4:
		if o3.girdiler[i].titresim_acik:
			hepsi_kapali = false
	_dogrula("duraklatinca dort kolun titresimi kapali", hepsi_kapali and o3.titresim.son_istek.is_empty())
	var sayi := g0.titresimler.size()
	g0.titret(1.0, 1.0, 1.0)
	_dogrula("kapaliyken gelen titresim istegi kola gitmiyor", g0.titresimler.size() == sayi)
	o3.duraklat(false)
	_kos(o3, 0.3)
	_dogrula("devam edince lav titresimi geri geldi", o3.titresim.son_istek.has(0))
	o3.lav_v = s.v + 0.5               # mavi lavda yanar
	_kos(o3, 0.3)
	_dogrula("mavi yandi", s.yandi and sayac.get("takim_yandi", 0) == 1)
	_dogrula("yanan takimin iki kolu da kapali",
			not o3.girdiler[0].titresim_acik and not o3.girdiler[1].titresim_acik)
	_dogrula("rakip takimin kollari acik", o3.girdiler[2].titresim_acik and o3.girdiler[3].titresim_acik)

	# ------------------------------------------------------------------
	print("7) Kisa duraksama (hit-stop)")
	var o4 := _oyun(true)
	_oyuna_gec(o4)
	var s4: Sovalye = o4.sovalyeler[1]
	s4.v = 5.0
	o4.ruhlar[1].v = 5.0
	s4.isi = 99.9
	s4.tutusma_kalan = 0.0
	# kizgin zeminde duruyormus gibi: bir kare isit
	s4.isi = 100.0
	s4.tutustu = true
	s4.tutusma_kalan = o4.denge.tutusma_suresi
	o4._process(DT)
	_dogrula("tutusma duraksama baslatti", o4.duraksiyor())
	var zt: float = o4.zaman
	var tk: float = s4.tutusma_kalan
	var kare := 0
	while o4.duraksiyor() and kare < 60:
		o4._process(DT)
		kare += 1
	_dogrula("duraksamada zaman ve tutusma sayaci durdu",
			is_equal_approx(o4.zaman, zt) and is_equal_approx(s4.tutusma_kalan, tk))
	_dogrula("~0,1 sn surdu (6 kare)", kare >= 5 and kare <= 7, "%d kare" % kare)
	o4._process(DT)
	_dogrula("sonra kendiliginden devam etti", o4.zaman > zt)
	o4.duraksat()
	o4.duraklat(true)
	_dogrula("duraklatma duraksamayi iptal eder", not o4.duraksiyor())
	o4.duraksat()
	_dogrula("duraklatilmisken duraksama baslamaz", not o4.duraksiyor())
	o4.duraklat(false)
	o4.lav_v = o4.sovalyeler[0].v + 0.5
	o4._process(DT)
	_dogrula("takim lavda yaninca duraksama", o4.duraksiyor())

	# ------------------------------------------------------------------
	print("8) Ses sinyalleri")
	_sifirla_sayac()
	var o5 := _oyun(true)
	_oyuna_gec(o5)
	var s5: Sovalye = o5.sovalyeler[0]
	var r5: Ruh = o5.ruhlar[0]
	o5.lav_v = -60.0
	_bas(o5, 0, "a")
	_kos(o5, DT)
	_dogrula("sicradi", sayac.get("sicradi", 0) == 1)
	_kos(o5, 1.0)
	_dogrula("indi", sayac.get("indi", 0) == 1)
	_bas(o5, 0, "b")
	_kos(o5, DT)
	_dogrula("atildi", sayac.get("atildi", 0) == 1)
	_dogrula("atilma isitti -> odun_isi_degisti", sayac.get("odun_isi_degisti", 0) >= 1)
	_kos(o5, 1.5)
	# ruh alev duvarini (v=12, u=-2) sondurur
	s5.v = 10.0
	s5.u = o5.parkur.serit_u[0] + 3.0
	r5.v = 12.0
	r5.u = o5.parkur.serit_u[0] - 2.0
	r5.enerji = o5.denge.enerji_ust_siniri
	_bas(o5, 1, "a")
	_kos(o5, DT)
	_dogrula("sondurdu", sayac.get("sondurdu", 0) == 1)
	r5.enerji = 0.0
	_bas(o5, 1, "a")
	_kos(o5, DT)
	_dogrula("enerji_yetersiz", sayac.get("enerji_yetersiz", 0) == 1)
	r5.enerji = o5.denge.enerji_ust_siniri
	_bas(o5, 1, "b")
	_kos(o5, DT)
	_dogrula("ruzgar_verdi", sayac.get("ruzgar_verdi", 0) == 1)
	# ruh tasidigi koru rakip seride birakir
	r5.tasiyor = true
	r5.tasima_kalan = 5.0
	r5.u = o5.parkur.serit_u[1] - 2.0
	r5.v = s5.v
	_bas(o5, 1, "r2")
	_kos(o5, DT)
	_dogrula("alev_birakti", sayac.get("alev_birakti", 0) == 1)
	# odun tutusur, kurtarilmaz: yanar, diz coker, yeni odun
	s5.isi = 100.0
	s5.tutustu = true
	s5.tutusma_kalan = 0.05
	r5.u = s5.u + 10.0
	_kos(o5, 0.3)
	_dogrula("odun_tutustu", sayac.get("odun_tutustu", 0) == 1)
	_dogrula("odun_yandi", sayac.get("odun_yandi", 0) == 1)
	_dogrula("odun_kurtarildi yok", sayac.get("odun_kurtarildi", 0) == 0)
	_kos(o5, o5.denge.yeni_odun_beklemesi + 0.2)
	_dogrula("yeni_odun", sayac.get("yeni_odun", 0) == 1)
	# sunak ve bitis
	s5.isi = 0.0
	s5.u = o5.parkur.serit_u[0]
	s5.v = 79.8
	r5.u = s5.u
	r5.v = s5.v
	o5.girdiler[0]._yon = Vector2(0.0, -1.0)
	_kos(o5, 0.2)
	_dogrula("sunak_yandi(0, 0)", sayac.get("sunak_yandi", 0) == 1 and son_arg.get("sunak_yandi", []) == [0, 0],
			str(son_arg.get("sunak_yandi", [])))
	s5.v = 239.8
	r5.v = s5.v
	_kos(o5, 0.2)
	_dogrula("takim_bitirdi(0, 1)", sayac.get("takim_bitirdi", 0) == 1 and son_arg.get("takim_bitirdi", []) == [0, 1],
			str(son_arg.get("takim_bitirdi", [])))
	o5.lav_v = o5.sovalyeler[1].v + 0.5
	_kos(o5, 0.3)
	_dogrula("takim_yandi(1)", sayac.get("takim_yandi", 0) == 1 and son_arg.get("takim_yandi", []) == [1])
	_dogrula("tur_bitti(puanlar)", sayac.get("tur_bitti", 0) == 1 and son_arg.get("tur_bitti", [[]])[0] == o5.puan,
			str(son_arg.get("tur_bitti", [])))
	var sayi_once: int = sayac.get("sondurdu", 0) + sayac.get("odun_isi_degisti", 0)
	_kos(o5, 0.5)
	_dogrula("tur bittikten sonra olay sinyali yok",
			sayac.get("sondurdu", 0) + sayac.get("odun_isi_degisti", 0) == sayi_once)

	# ------------------------------------------------------------------
	print("9) Bolunmus ekran kamerasi: her yari kendi sovalyesini (ve ruhunu) kadrajda tutar")
	var o6 := _oyun(true)
	_oyuna_gec(o6)
	o6.duraklat(true)                  # simulasyon dursun, kamera calisir
	var durumlar := [
		["ayni hiza v=40", 40.0, 40.0, false],
		["mavi 20 m onde", 60.0, 40.0, false],
		["kirmizi 32 m onde", 100.0, 132.0, false],
		["mavi ruh rakip seritte", 30.0, 30.0, true],
		["basta v=0", 0.0, 0.0, false],
		["bitiste v=240", 240.0, 236.0, false],
	]
	for dd in durumlar:
		for t in 2:
			o6.sovalyeler[t].v = dd[1 + t]
			o6.sovalyeler[t].u = o6.parkur.serit_u[t]
			o6.ruhlar[t].v = dd[1 + t] - 1.5
			o6.ruhlar[t].u = o6.parkur.serit_u[t]
		if dd[3]:
			o6.ruhlar[0].u = o6.parkur.serit_u[1] - 1.0
			o6.ruhlar[0].v = o6.sovalyeler[0].v + 2.0
			o6.sovalyeler[0].u = o6.parkur.serit_u[0] + 3.0
		o6.lav_v = minf(dd[1], dd[2]) - 12.0
		_kos(o6, 2.0)
		var ek := ""
		var iyi := true
		for t in 2:
			var ol: float = o6.yari_olcek[t]
			var kp: Vector2 = o6.yari_kam_px[t]
			var yari := Rect2(960.0 * t, 0.0, 960.0, 1080.0)
			for kim in [o6.sovalyeler[t], o6.ruhlar[t]]:
				var ayak: Vector2 = o6._izdusum(kim.u, kim.v, 0.0) * ol - kp
				var bas: Vector2 = o6._izdusum(kim.u, kim.v, 2.2) * ol - kp
				if not (yari.grow(-20.0).has_point(ayak) and yari.grow(-20.0).has_point(bas)):
					iyi = false
					ek += " t%d %s disarda %s" % [t, "sovalye" if kim is Sovalye else "ruh", str(ayak)]
			if kp != kp.round():
				iyi = false
				ek += " kam_px tam sayi degil"
			ek += " olcek%d=%.1f" % [t, ol]
		_dogrula(dd[0], iyi, ek)
	# (12 Aralik: tek ekran da yakinlasti; bolunmus ekran artik kendi sinirlarina gore denetlenir)
	_dogrula("olcek bolunmus ekran sinirlari icinde",
			o6.yari_olcek[0] >= o6.denge.bolunmus_uzak - 0.01 and o6.yari_olcek[0] <= o6.denge.bolunmus_yakin + 0.01,
			"%.1f" % o6.yari_olcek[0])
	# lav yakin: yari uzaklasir, lav kadraja girer
	o6.zaman = o6.denge.lav_gecikmesi + 1.0
	o6.sovalyeler[1].v = 100.0
	o6.ruhlar[1].v = 99.0
	o6.lav_v = 92.0
	_kos(o6, 2.0)
	var lav_px: Vector2 = o6._izdusum(o6.sovalyeler[1].u, o6.lav_v, 0.0) * o6.yari_olcek[1] - o6.yari_kam_px[1]
	_dogrula("lav 8 m gerideyken kirmizi yarida gorunur", Rect2(960, 0, 960, 1080).has_point(lav_px),
			"lav %s olcek %.1f" % [str(lav_px), o6.yari_olcek[1]])
	# yanan takimin yarisi sovalyenin kaldigi yeri gosterir
	o6.sovalyeler[0].yandi = true
	o6.sovalyeler[0].v = 50.0
	o6.ruhlar[0].v = 80.0
	_kos(o6, 2.0)
	var yp: Vector2 = o6._izdusum(o6.sovalyeler[0].u, 50.0, 0.0) * o6.yari_olcek[0] - o6.yari_kam_px[0]
	_dogrula("yanan mavinin yarisi kaldigi yeri gosterir", Rect2(0, 0, 960, 1080).grow(-40.0).has_point(yp), str(yp))
	# sarsinti yari bazinda
	o6.sovalyeler[0].yandi = false
	_kos(o6, 2.0)                      # kadraj yeni yere otursun
	o6._sars(1, 8.0)
	var once0: Vector2 = o6.yari_kam_px[0]
	var once1: Vector2 = o6.yari_kam_px[1]
	o6.zaman += 0.37
	o6._kamera(DT)
	_dogrula("sarsinti yalnizca kendi yarisini oynatir",
			o6.yari_kam_px[0].distance_to(once0) < 1.5 and o6.yari_kam_px[1].distance_to(once1) >= 1.0,
			"%s / %s" % [str(o6.yari_kam_px[0] - once0), str(o6.yari_kam_px[1] - once1)])
	_dogrula("iki zemin dikdortgeni toplam 1920x1080, ayri malzeme",
			o6._zeminler.size() == 2 and o6._zeminler[0].size + Vector2(o6._zeminler[1].size.x, 0.0) == Vector2(1920, 2160) - Vector2(0, 1080)
			and o6._malzemeler[0] != o6._malzemeler[1])

	print("10) bolunmus_ekran=false: tek ekran aynen")
	var o7 := _oyun(false)
	_oyuna_gec(o7)
	_kos(o7, 1.0)
	_dogrula("tek zemin 1920x1080, tek karakter katmani",
			o7._zeminler.size() == 1 and o7._zeminler[0].size == Vector2(1920, 1080) and o7._katmanlar.size() == 1)
	_dogrula("tek ekran olcegi kamera_yakin ile sinirli",
			o7.olcek <= o7.denge.kamera_yakin + 0.01, "%.1f" % o7.olcek)
	var varsayilan: Denge = load("res://betikler/denge.tres")
	_dogrula("varsayilan: bolunmus ekran kapali", not varsayilan.bolunmus_ekran)

	# ------------------------------------------------------------------
	print("11) Tek ekran kamerasi: iki sovalye ve ruhlari kadrajda, olabildigince yakin")
	var o8 := _oyun(false)
	_oyuna_gec(o8)
	o8.duraklat(true)                  # simulasyon dursun, kamera calisir
	var alan: Rect2 = o8.TEK_ALAN
	var ekran := Rect2(0, 0, 1920, 1080)
	# [ad, mavi v, kirmizi v, mavi ruh (du, dv), kirmizi ruh (du, dv)]
	var kameralar := [
		["ayni hiza v=40", 40.0, 40.0, Vector2(-0.8, -1.5), Vector2(-0.8, -1.5)],
		["mavi 12 m onde", 52.0, 40.0, Vector2(-0.8, -1.5), Vector2(-0.8, -1.5)],
		["mavi 24 m onde (lav siniri)", 64.0, 40.0, Vector2(-0.8, -1.5), Vector2(-0.8, -1.5)],
		["ruh sinirda: mavi ruh 12 m onde", 40.0, 40.0, Vector2(0.0, 12.0), Vector2(-0.8, -1.5)],
		["ruh sinirda: mavi ruh 12 m disari yana", 40.0, 40.0, Vector2(-12.0, 0.0), Vector2(-0.8, -1.5)],
		["ruh sinirda: kirmizi ruh 12 m geride", 40.0, 40.0, Vector2(-0.8, -1.5), Vector2(0.0, -12.0)],
		["ruh sinirda: kirmizi ruh 12 m disari yana", 40.0, 40.0, Vector2(-0.8, -1.5), Vector2(12.0, 0.0)],
		["en kotu: 24 m fark + ondeki ruh 12 m onde", 64.0, 40.0, Vector2(0.0, 12.0), Vector2(0.0, -12.0)],
	]
	var olcekler := {}
	for kk in kameralar:
		var ruh_fark := [kk[3], kk[4]]
		for t in 2:
			o8.sovalyeler[t].u = o8.parkur.serit_u[t]
			o8.sovalyeler[t].v = kk[1 + t]
			var rf: Vector2 = ruh_fark[t]
			o8.ruhlar[t].u = o8.sovalyeler[t].u + rf.x
			o8.ruhlar[t].v = o8.sovalyeler[t].v + rf.y
		o8.lav_v = minf(kk[1], kk[2]) - 12.0
		_kos(o8, 3.0)
		var ek := "olcek %.1f" % o8.olcek
		var iyi := true
		var alanda := true
		for t in 2:
			var sk: Sovalye = o8.sovalyeler[t]
			var rk: Ruh = o8.ruhlar[t]
			var noktalar := [["s%d ayak" % t, sk.u, sk.v, 0.0], ["s%d bas" % t, sk.u, sk.v, 2.5],
					["r%d alt" % t, rk.u, rk.v, rk.z - 1.0], ["r%d ust" % t, rk.u, rk.v, rk.z + 0.8]]
			for n in noktalar:
				var p: Vector2 = o8._izdusum(n[1], n[2], n[3]) * o8.olcek - o8.kam_px
				if not ekran.has_point(p):
					iyi = false
					ek += "  %s EKRAN DISI %s" % [n[0], str(p.round())]
				elif not alan.has_point(p):
					alanda = false
					ek += "  %s gosterge bandinda %s" % [n[0], str(p.round())]
		olcekler[kk[0]] = o8.olcek
		_dogrula(kk[0] + ": dort karakter ekranda", iyi, ek)
		_dogrula(kk[0] + ": gostergelerin altinda kalmiyor", alanda, ek)
	_dogrula("ayni hizada en yakin olcek (%.0f)" % o8.denge.kamera_yakin,
			absf(olcekler["ayni hiza v=40"] - o8.denge.kamera_yakin) < 0.5, "%.1f" % olcekler["ayni hiza v=40"])
	_dogrula("fark acildikca uzaklasir: 0 > 12 > 24 m",
			olcekler["ayni hiza v=40"] > olcekler["mavi 12 m onde"] and olcekler["mavi 12 m onde"] > olcekler["mavi 24 m onde (lav siniri)"],
			"%.1f / %.1f / %.1f" % [olcekler["ayni hiza v=40"], olcekler["mavi 12 m onde"], olcekler["mavi 24 m onde (lav siniri)"]])
	# ondeki sovalyenin onunde ~2 engel: 12 m ilerideki serit ortasi ekranda
	var on: Sovalye = o8.sovalyeler[0]
	o8.sovalyeler[0].v = 40.0
	o8.ruhlar[0].u = on.u - 0.8
	o8.ruhlar[0].v = 38.5
	o8.ruhlar[1].u = o8.sovalyeler[1].u - 0.8
	o8.ruhlar[1].v = 38.5
	_kos(o8, 3.0)
	var ileri_px: Vector2 = o8._izdusum(on.u, on.v + o8.denge.kamera_ileri, 0.0) * o8.olcek - o8.kam_px
	_dogrula("sovalyenin %.0f m onundeki yol kadrajda" % o8.denge.kamera_ileri, alan.has_point(ileri_px), str(ileri_px.round()))
	# lav yakin: kadraja girer
	o8.zaman = o8.denge.lav_gecikmesi + 1.0
	o8.lav_v = 34.0
	_kos(o8, 3.0)
	var lav_ekran: Vector2 = o8._izdusum(o8.sovalyeler[1].u, o8.lav_v, 0.0) * o8.olcek - o8.kam_px
	_dogrula("lav 6 m gerideyken kadrajda", ekran.has_point(lav_ekran), "%s olcek %.1f" % [str(lav_ekran.round()), o8.olcek])

	print("12) Tek ekran kamerasi: ani ziplama ve titreme yok")
	# fark 0'dan 24 m'ye 8 m/sn ile acilir (atilma hizinda), sonra kapanir; her kare olculur
	o8.zaman = 0.0
	o8.lav_v = 0.0
	for t in 2:
		o8.sovalyeler[t].v = 40.0
		o8.ruhlar[t].v = 38.5
	_kos(o8, 3.0)
	var en_buyuk_olcek_adimi := 0.0
	var en_buyuk_kayma := 0.0
	var disari := 0
	var onceki_ol: float = o8.olcek
	var arka: Sovalye = o8.sovalyeler[1]          # dunyada duran sovalye: ekrandaki kaymasi yalnizca kameradan
	var onceki_kp: Vector2 = o8._izdusum(arka.u, arka.v, 0.0) * o8.olcek - o8.kam_px
	for i in 360:                       # 6 sn: 3 sn acilir, 3 sn kapanir
		var fark := 24.0 * (float(i) / 180.0 if i < 180 else float(360 - i) / 180.0)
		o8.sovalyeler[0].v = 40.0 + fark
		o8.ruhlar[0].v = 38.5 + fark
		o8._process(DT)
		en_buyuk_olcek_adimi = maxf(en_buyuk_olcek_adimi, absf(o8.olcek - onceki_ol))
		var arka_px: Vector2 = o8._izdusum(arka.u, arka.v, 0.0) * o8.olcek - o8.kam_px
		en_buyuk_kayma = maxf(en_buyuk_kayma, arka_px.distance_to(onceki_kp))
		onceki_ol = o8.olcek
		onceki_kp = arka_px
		for t in 2:
			var sk: Sovalye = o8.sovalyeler[t]
			for z in [0.0, 2.5]:
				if not ekran.has_point(o8._izdusum(sk.u, sk.v, z) * o8.olcek - o8.kam_px):
					disari += 1
	_dogrula("fark acilip kapanirken sovalyeler hic ekran disina cikmadi", disari == 0, "%d nokta-kare" % disari)
	_dogrula("olcek kare basina en cok %.2f px/birim degisti (< 1,5)" % en_buyuk_olcek_adimi, en_buyuk_olcek_adimi < 1.5)
	_dogrula("duran sovalye ekranda kare basina en cok %.1f px kaydi (< 12; ani ziplama yok)" % en_buyuk_kayma, en_buyuk_kayma < 12.0)
	# titreme: simulasyon akarken (ruh suzulurken, sovalye serit icinde hafif kayarken) olcek sabit
	o8.duraklat(false)
	for t in 2:
		o8.sovalyeler[t].v = 30.0 + (12.0 if t == 0 else 0.0)   # 12 m fark: olcek sinirda degil (v=60 koprudur, coker)
		o8.ruhlar[t].v = o8.sovalyeler[t].v - 1.5
	o8.lav_v = 0.0
	o8.zaman = 0.0
	_kos(o8, 3.0)
	var ol_min: float = o8.olcek
	var ol_max: float = o8.olcek
	for i in 180:
		o8.sovalyeler[0].u = o8.parkur.serit_u[0] + sin(i * 0.2) * 0.4
		o8._process(DT)
		ol_min = minf(ol_min, o8.olcek)
		ol_max = maxf(ol_max, o8.olcek)
	_dogrula("ruh suzulurken ve sovalye 0,4 m kayarken olcek sabit (titreme yok)", ol_max - ol_min < 0.01,
			"%.2f - %.2f" % [ol_min, ol_max])

	print("")
	if hata == 0:
		print("TUM TESTLER GECTI")
	else:
		print("%d TEST BASARISIZ" % hata)
	# sahneleri birakip bir kare bekle (yarim kalan atlas cizimleri temizlensin), sonra cik
	for c in root.get_children():
		c.queue_free()
	await process_frame
	await process_frame
	quit(0 if hata == 0 else 1)
