extends SceneTree

# Golge Mahzeni testi (kolsuz, sahne uzerinde, sahte girdiyle). Calistirma:
#   Godot --headless --path . --script res://betikler/mahzen_testi.gd
# Not: titresimin koldaki hissi olculemez; yalnizca kola giden istekler sayilir.

const DT := 1.0 / 60.0
const SINYALLER := ["geri_sayim_degisti", "tur_basladi", "isik_degisti", "golem_fark_etti",
		"golem_devriyeye_dondu", "golem_yakaladi", "muhur_gorundu", "muhur_vuruldu", "muhur_kirildi",
		"muhur_kapandi", "kilic_savruldu", "kalkan_vurdu", "kivilcim_birakildi", "kivilcim_bos",
		"ruh_oda_degistirdi", "takim_kazandi", "tur_bitti", "duraklatildi_degisti", "muhur_isindi", "muhur_sogudu"]

class KayitliGirdi extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	var titresimler: Array = []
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
		pass
	func bagli() -> bool:
		return true

var hata := 0
var toplam := {}          # tum testler boyunca sinyal sayaci
var sayac := {}           # son _oyun()'dan beri
var son_arg := {}

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _oyun(tohum := 7) -> Node:
	var o: Node = load("res://sahneler/golge_mahzeni.tscn").instantiate()
	o.denge = load("res://betikler/mahzen_denge.tres").duplicate()
	o.tohum = tohum
	root.add_child(o)
	o.set_process(false)
	for i in 4:
		o.girdiler[i] = KayitliGirdi.new(i)
	sayac = {}
	son_arg = {}
	for ad in SINYALLER:
		o.connect(ad, _sinyal.bind(ad))
	return o

func _sinyal(a = null, b = null, c = null) -> void:
	var args := [a, b, c].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	sayac[ad] = sayac.get(ad, 0) + 1
	toplam[ad] = toplam.get(ad, 0) + 1
	son_arg[ad] = args

func _kos(o: Node, sure: float) -> void:
	for i in int(round(sure / DT)):
		o._process(DT)

func _bas(o: Node, i: int, tus: String) -> void:
	o.girdiler[i]._yeni[tus] = true

func _oyuna_gec(o: Node) -> void:
	_kos(o, o.denge.geri_sayim + 0.1)

func _kapat(o: Node) -> void:
	o.queue_free()

# Isiklari ve golemi sakinlestirir: ruhlar kendi odalarinin bir kosesinde, isik en kucuk.
func _ruh_yerle(o: Node, t: int, yerel: Vector2, oda := -1) -> void:
	var r: MahzenRuh = o.ruhlar[t]
	var od := t if oda < 0 else oda
	var p: Vector2 = o.mahzen.dunya(od, yerel)
	r.u = p.x
	r.v = p.y
	r.oda = od

func _sov_yerle(o: Node, t: int, yerel: Vector2) -> void:
	var p: Vector2 = o.mahzen.dunya(t, yerel)
	o.sovalyeler[t].u = p.x
	o.sovalyeler[t].v = p.y

func _golem_yerle(o: Node, t: int, yerel: Vector2) -> void:
	var p: Vector2 = o.mahzen.dunya(t, yerel)
	o.golemler[t].u = p.x
	o.golemler[t].v = p.y

# Titresim listesinde tek() degeri var mi: tek() her motor icin max(tek, surekli) gonderir (K3),
# bu yuzden zayif/guclu >= beklenen, sure birebir.
func _tek_var(liste: Array, v: Vector3) -> bool:
	for x in liste:
		if x[0] >= v.x - 0.001 and x[1] >= v.y - 0.001 and absf(x[2] - v.z) < 0.001:
			return true
	return false

# Ruhu golemin uzerine koyar (golem isikta olsun; K8: yakinlik titresimi yalnizca isikta ya da kovalamada).
func _isik_golemde(o: Node, t: int, g: Golem) -> void:
	var r: MahzenRuh = o.ruhlar[t]
	r.u = g.u
	r.v = g.v
	r.oda = t

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _calis() -> void:
	var d: MahzenDenge = load("res://betikler/mahzen_denge.tres")
	_test_odalar(d)
	_test_isik()
	_test_golem_devriye_kovalama()
	_test_en_buyuk_isik()
	_test_kivilcim()
	_test_muhur()
	_test_kazanma()
	_test_yakalanma()
	_test_kalkan()
	_test_oda_sinirlari()
	_test_takilma()
	_test_sure()
	_test_duraklatma()
	_test_titresim()
	_test_karanlik_vurus()
	_test_kalkan_karanlik()
	_test_ayni_kare_bitis()
	_test_bos_yakalanma()
	_test_dokunulmazlar()
	_test_kamera_golem_sizintisi()
	_test_titresim_yeni()
	_test_k2_rakip_isik()
	_test_k3_zincir()
	_test_k8_titresim()
	_test_k7_isaret()
	_test_sovalye_odagi()
	_test_odak_isigi()
	print("15) Sinyallerin hepsi en az bir kez yayildi")
	for ad in SINYALLER:
		_dogrula("sinyal " + ad, toplam.get(ad, 0) > 0, "%d kez" % toplam.get(ad, 0))
	print("")
	print("TUM TESTLER GECTI" if hata == 0 else "%d HATA" % hata)
	quit(0 if hata == 0 else 1)

# ---------------------------------------------------------------------------

func _test_odalar(d: MahzenDenge) -> void:
	print("1) Iki oda birebir ayni; muhur yerlesimi kurallara uyuyor (20 tohum)")
	var iyi := true
	var ek := ""
	for tohum in 20:
		var m := Mahzen.new(d)
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum
		m.muhurleri_yerlestir(rng)
		for i in d.muhur_sayisi:
			var a: Muhur = m.muhurler[0][i]
			var b: Muhur = m.muhurler[1][i]
			var ya := m.yerel(0, Vector2(a.u, a.v))
			var yb := m.yerel(1, Vector2(b.u, b.v))
			if ya.distance_to(yb) > 0.0001:
				iyi = false
				ek = "tohum %d muhur %d yerel farkli" % [tohum, i]
			if m.sutunda(0, Vector2(a.u, a.v), d.muhur_sutun_payi - 0.001):
				iyi = false
				ek = "tohum %d muhur sutuna yakin" % tohum
			if ya.distance_to(d.golem_baslangic) < d.muhur_golem_payi:
				iyi = false
				ek = "tohum %d muhur golem baslangicinda" % tohum
			for j in range(i + 1, d.muhur_sayisi):
				var c: Muhur = m.muhurler[0][j]
				if Vector2(a.u, a.v).distance_to(Vector2(c.u, c.v)) < d.muhur_arasi:
					iyi = false
					ek = "tohum %d muhurler %.1f m yakin" % [tohum, Vector2(a.u, a.v).distance_to(Vector2(c.u, c.v))]
	_dogrula("muhurler iki odada ayni yerel konumda, sutuna/golem baslangicina dusmuyor, aralari >= 5 m", iyi, ek)
	var m2 := Mahzen.new(d)
	var s0 := m2.sutun_kutulari(0)
	var s1 := m2.sutun_kutulari(1)
	var ayni := s0.size() == s1.size()
	for i in s0.size():
		ayni = ayni and (s0[i].position - Vector2(m2.oda_u0[0], 0.0)).is_equal_approx(s1[i].position - Vector2(m2.oda_u0[1], 0.0))
	_dogrula("sutunlar iki odada ayni", ayni and s0.size() == 4)
	var r1 := RandomNumberGenerator.new()
	r1.seed = 1
	var r2 := RandomNumberGenerator.new()
	r2.seed = 2
	var ma := Mahzen.new(d)
	ma.muhurleri_yerlestir(r1)
	var mb := Mahzen.new(d)
	mb.muhurleri_yerlestir(r2)
	_dogrula("muhur yerleri tura gore degisiyor (farkli tohum farkli yer)",
			Vector2(ma.muhurler[0][0].u, ma.muhurler[0][0].v).distance_to(Vector2(mb.muhurler[0][0].u, mb.muhurler[0][0].v)) > 0.01)
	var o := _oyun()
	_dogrula("golem ve sovalye baslangici iki odada ayni (yerel)",
			o.mahzen.yerel(0, Vector2(o.golemler[0].u, o.golemler[0].v)).is_equal_approx(o.mahzen.yerel(1, Vector2(o.golemler[1].u, o.golemler[1].v)))
			and o.mahzen.yerel(0, Vector2(o.sovalyeler[0].u, o.sovalyeler[0].v)).is_equal_approx(o.mahzen.yerel(1, Vector2(o.sovalyeler[1].u, o.sovalyeler[1].v))))
	_kapat(o)

func _test_isik() -> void:
	print("2) Isik: R2 basili buyur (4 m/sn, en cok 7), birakinca kuculur (6 m/sn, en az denge.isik_en_kucuk)")
	var o := _oyun()
	_oyuna_gec(o)
	var r: MahzenRuh = o.ruhlar[0]
	var rmin: float = o.denge.isik_en_kucuk
	var rmax: float = o.denge.isik_en_buyuk
	var rbuy: float = o.denge.isik_buyume
	_dogrula("baslangic yaricapi = isik_en_kucuk", absf(r.yaricap - rmin) < 0.001, "%.2f" % r.yaricap)
	o.girdiler[1]._bas["r2"] = true
	_kos(o, 1.0)
	_dogrula("1 sn basili: en_kucuk + buyume", absf(r.yaricap - minf(rmax, rmin + rbuy)) < 0.1, "%.2f" % r.yaricap)
	_kos(o, 1.0)
	_dogrula("2 sn basili: 7 m'de durdu", absf(r.yaricap - 7.0) < 0.001, "%.2f" % r.yaricap)
	o.girdiler[1]._bas["r2"] = false
	_kos(o, 0.5)
	_dogrula("0,5 sn birakildi: rmax - 0,5 * kuculme", absf(r.yaricap - (rmax - 0.5 * o.denge.isik_kuculme)) < 0.12, "%.2f" % r.yaricap)
	_kos(o, 1.0)
	_dogrula("1,5 sn birakildi: isik_en_kucuk'te durdu", absf(r.yaricap - rmin) < 0.001, "%.2f" % r.yaricap)
	_dogrula("isik_degisti sinyali yayildi", sayac.get("isik_degisti", 0) > 10, "%d" % sayac.get("isik_degisti", 0))
	_kapat(o)

func _test_golem_devriye_kovalama() -> void:
	print("3) Golem: devriye -> fark etme -> hiz isikla artar -> isik kisilinca arama -> devriye")
	var o := _oyun()
	_oyuna_gec(o)
	var g: Golem = o.golemler[0]
	var d: MahzenDenge = o.denge
	# sovalye bir kosede, ruh odanin diger kosesinde: golem ruha kosar, sovalyeye degmez
	_sov_yerle(o, 0, Vector2(14.5, 1.5))
	_ruh_yerle(o, 0, Vector2(2.0, 2.0))
	var p0 := Vector2(g.u, g.v)
	_kos(o, 2.0)
	_dogrula("kucuk isikta devriyede, hiz 1,4", g.durum == "devriye" and absf(g.etkin_hiz - 1.4) < 0.001,
			"%s %.2f" % [g.durum, g.etkin_hiz])
	_dogrula("devriyede ilerliyor (2 sn'de ~2,8 m)", absf(p0.distance_to(Vector2(g.u, g.v)) - 2.8) < 0.35,
			"%.2f m" % p0.distance_to(Vector2(g.u, g.v)))
	o.girdiler[1]._bas["r2"] = true
	var fark_t := -1.0
	var t := 0.0
	var hizlar := {}
	while t < 2.0:
		o._process(DT)
		t += DT
		var r: float = o.ruhlar[0].yaricap
		if fark_t < 0.0 and g.durum == "kovalama":
			fark_t = r
		if g.durum == "kovalama":
			hizlar[snappedf(r, 0.1)] = g.etkin_hiz
	_dogrula("yaricap esigi (2,4) gecince fark etti", fark_t > 2.4 and fark_t < 2.5, "r=%.2f" % fark_t)
	_dogrula("golem_fark_etti sinyali", sayac.get("golem_fark_etti", 0) == 1 and son_arg["golem_fark_etti"] == [0])
	var beklenen := lerpf(d.golem_esik_hizi, d.golem_en_yuksek_hiz, (4.7 - 2.4) / (7.0 - 2.4))
	_dogrula("hiz isikla artiyor: r=4,7'de %.2f m/sn" % beklenen, hizlar.has(4.7) and absf(hizlar[4.7] - beklenen) < 0.08,
			"%s" % str(hizlar.get(4.7)))
	_dogrula("en buyuk isikta 6,2 m/sn (sovalyeden hizli)", absf(g.etkin_hiz - 6.2) < 0.001, "%.2f" % g.etkin_hiz)
	var hedef := Vector2(o.ruhlar[0].u, o.ruhlar[0].v)
	_dogrula("hedef ruhun konumu", g.hedef.distance_to(hedef) < 0.01)
	o.girdiler[1]._bas["r2"] = false
	_kos(o, 1.0)
	_dogrula("isik esigin altina inince arama", g.durum == "arama", g.durum)
	var bekle := 0.0
	var dondu := false
	t = 0.0
	while t < 8.0 and not dondu:
		o._process(DT)
		t += DT
		if g.durum == "arama" and g.hiz == 0.0:
			bekle += DT
		dondu = g.durum == "devriye"
	_dogrula("son gordugu yere gidip ~1,5 sn bekledi, devriyeye dondu", dondu and absf(bekle - 1.5) < 0.1,
			"bekleme %.2f sn" % bekle)
	_dogrula("golem_devriyeye_dondu sinyali", sayac.get("golem_devriyeye_dondu", 0) == 1)
	_dogrula("sovalye yakalanmadi (ruh uzakta)", o.sovalyeler[0].sersem_kalan <= 0.0)
	_kapat(o)

func _test_en_buyuk_isik() -> void:
	print("4) Birden cok isik: golem yalnizca KENDI takiminin ruhuna gider (K2: rakip ruhun buyuk isigi cekmez)")
	var o := _oyun()
	_oyuna_gec(o)
	var g: Golem = o.golemler[0]
	_sov_yerle(o, 0, Vector2(14.5, 1.5))
	_ruh_yerle(o, 0, Vector2(2.0, 2.0))
	_ruh_yerle(o, 1, Vector2(2.0, 14.0), 0)     # kirmizi ruh mavi odada
	o.ruhlar[0].yaricap = 4.0
	o.ruhlar[1].yaricap = 6.0
	_kos(o, 0.1)
	_dogrula("K2: rakip ruhun 6 m'lik isigina gitmiyor, kendi ruhunun 4 m'lik isigina gidiyor",
			g.durum == "kovalama" and g.hedef.distance_to(Vector2(o.ruhlar[0].u, o.ruhlar[0].v)) < 0.3,
			"%s %s" % [g.durum, str(g.hedef)])
	o.ruhlar[0].yaricap = 6.5
	o.girdiler[1]._bas["r2"] = true
	_kos(o, 0.1)
	_dogrula("kendi ruhu buyuyunce de ona gidiyor", g.hedef.distance_to(Vector2(o.ruhlar[0].u, o.ruhlar[0].v)) < 0.3)
	_kapat(o)

func _test_kivilcim() -> void:
	print("5) Sahte kivilcim: yalnizca rakip odada; golemi en yuksek hizla ceker; 4 sn yasar; 9 sn bekleme")
	var o := _oyun()
	_oyuna_gec(o)
	var d: MahzenDenge = o.denge
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("kendi odasinda bos puf (kivilcim yok)", o.kivilcimlar.is_empty() and sayac.get("kivilcim_bos", 0) == 1)
	# mavi ruh kirmizi odaya gecer (ortak duvardan)
	var r: MahzenRuh = o.ruhlar[0]
	o.girdiler[1]._yon = Vector2(1.0, 0.0).normalized()   # ekranda saga: +u (ve +v)
	var t := 0.0
	while r.oda == 0 and t < 5.0:
		o._process(DT)
		t += DT
	o.girdiler[1]._yon = Vector2.ZERO
	_dogrula("ruh ortak duvardan rakip odaya gecti", r.oda == 1 and sayac.get("ruh_oda_degistirdi", 0) >= 1,
			"%.1f sn" % t)
	_kos(o, 0.5)
	# kirmizi sovalye ve ruhu golemden uzakta; kirmizi ruh da en buyuk isikta (kivilcim yine kazanir)
	_sov_yerle(o, 1, Vector2(14.5, 1.5))
	_ruh_yerle(o, 1, Vector2(14.0, 2.5))
	o.ruhlar[1].yaricap = 7.0
	o.sovalyeler[1].koruma_kalan = 100.0   # sovalye odagi (Ali karari) bu testte devre disi: yalniz kivilcim olculur
	o.girdiler[3]._bas["r2"] = true
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("rakip odada kivilcim birakildi", o.kivilcimlar.size() == 1 and o.kivilcimlar[0]["oda"] == 1
			and sayac.get("kivilcim_birakildi", 0) == 1)
	var g: Golem = o.golemler[1]
	_kos(o, 0.1)
	var k: Dictionary = o.kivilcimlar[0]
	_dogrula("golem kivilcima en yuksek hizla kosuyor (7 m'lik ruh isigina ragmen)",
			g.durum == "kovalama" and g.hedef_kivilcim and absf(g.etkin_hiz - d.golem_en_yuksek_hiz) < 0.001
			and g.hedef.distance_to(Vector2(k["u"], k["v"])) < 0.01, "%.2f m/sn" % g.etkin_hiz)
	_dogrula("kivilcim cevresini aydinlatiyor", o.isik_seviyesi(1, k["u"] + 3.0, k["v"]) > 0.0)
	_kos(o, 3.0)
	_dogrula("3,1 sn'de hala yasiyor", o.kivilcimlar.size() == 1)
	_kos(o, 1.0)
	_dogrula("4 sn'de sondu", o.kivilcimlar.is_empty())
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("beklemede (4 sn) bos puf", o.kivilcimlar.is_empty() and sayac.get("kivilcim_bos", 0) == 2)
	_kos(o, d.kivilcim_beklemesi - 4.1 + 0.1)
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("9 sn sonra yeniden birakilabiliyor", o.kivilcimlar.size() == 1 and sayac.get("kivilcim_birakildi", 0) == 2)
	_dogrula("bedel: mavi oda karanlik (mavi ruh rakip odada)", o.oda_isiklari[0].is_empty())
	_kapat(o)

func _test_muhur() -> void:
	print("6) Muhur karanlikta kirilmaz; isikta 3 vurusta kirilir; vurus arasi 0,35 sn")
	var o := _oyun()
	_oyuna_gec(o)
	var d: MahzenDenge = o.denge
	var m: Muhur = o.mahzen.muhurler[0][0]
	var s: MahzenSovalye = o.sovalyeler[0]
	s.u = m.u + 0.8
	s.v = m.v
	# ruh uzakta (baska odada): muhur karanlik
	_ruh_yerle(o, 0, Vector2(8.0, 8.0), 1)
	_kos(o, 0.1)
	_dogrula("karanlikta muhur gorunmuyor", not m.aydinlik)
	for i in 4:
		_bas(o, 0, "a")
		_kos(o, 0.4)
	_dogrula("karanlikta 4 vurus: muhur saglam (vurus 0)", m.vurus == 0 and not m.kirik and sayac.get("kilic_savruldu", 0) == 4,
			"vurus %d, savurma %d" % [m.vurus, sayac.get("kilic_savruldu", 0)])
	# ruh muhrun yanina gelir: gorunur
	o.ruhlar[0].u = m.u - 0.5
	o.ruhlar[0].v = m.v + 0.5
	o.ruhlar[0].oda = 0
	_kos(o, DT)
	_dogrula("isikta muhur gorundu (sinyal)", m.aydinlik and sayac.get("muhur_gorundu", 0) >= 1)
	_bas(o, 0, "a")
	_kos(o, 0.1)
	_bas(o, 0, "a")              # 0,1 sn sonra: bekleme (0,35) bitmedi, sayilmaz
	_kos(o, 0.3)
	_dogrula("0,35 sn dolmadan ikinci vurus sayilmadi", m.vurus == 1, "vurus %d" % m.vurus)
	_bas(o, 0, "a")
	_kos(o, 0.4)
	_dogrula("ikinci vurus", m.vurus == 2 and not m.kirik)
	_bas(o, 0, "a")
	_kos(o, DT)
	_dogrula("ucuncu vurusta kirildi", m.kirik and sayac.get("muhur_kirildi", 0) == 1 and son_arg["muhur_kirildi"] == [0, 0])
	_dogrula("muhur_vuruldu 3 kez", sayac.get("muhur_vuruldu", 0) == 3)
	_dogrula("kirma sirasi kaydedildi", o.mahzen.kirma_sirasi[0] == [m])
	# menzil disi
	var m2: Muhur = o.mahzen.muhurler[0][1]
	s.u = m2.u + d.kilic_menzili + 0.3
	s.v = m2.v
	o.ruhlar[0].u = m2.u
	o.ruhlar[0].v = m2.v
	_kos(o, 0.5)
	_bas(o, 0, "a")
	_kos(o, 0.4)
	_dogrula("1,3 m disindaki aydinlik muhur vurulmuyor", m2.vurus == 0)
	_kapat(o)

func _kir(o: Node, t: int, i: int) -> void:
	var m: Muhur = o.mahzen.muhurler[t][i]
	var s: MahzenSovalye = o.sovalyeler[t]
	s.u = m.u + 0.6
	s.v = m.v
	o.ruhlar[t].u = m.u
	o.ruhlar[t].v = m.v + 0.4
	o.ruhlar[t].oda = t
	_kos(o, DT)
	for k in o.denge.muhur_vurus_sayisi:
		_bas(o, t * 2, "a")
		_kos(o, 0.4)

func _test_kazanma() -> void:
	print("7) Kendi 3 muhrunu ilk kiran kazanir; puan 5 / 2")
	var o := _oyun()
	_oyuna_gec(o)
	# golemler sovalyelerden uzak dursun diye her kirmadan once geri konur
	for i in 3:
		_golem_yerle(o, 0, Vector2(8.0, 13.0))
		_kir(o, 1, i) if i == 0 else null
		_golem_yerle(o, 0, Vector2(8.0, 13.0))
		_golem_yerle(o, 1, Vector2(8.0, 13.0))
		_kir(o, 0, i)
		if o.durum != "oyun":
			break
	_dogrula("mavi 3 muhru kirdi, oyun bitti", o.durum == "sonuc" and o.kazanan == 0,
			"durum %s, kazanan %d, kirik %d/%d" % [o.durum, o.kazanan, o.mahzen.kirik_sayisi(0), o.mahzen.kirik_sayisi(1)])
	_dogrula("puan mavi 5, kirmizi 2", o.puan == [5, 2], str(o.puan))
	_dogrula("takim_kazandi(0) ve tur_bitti([5, 2])", son_arg.get("takim_kazandi") == [0] and son_arg.get("tur_bitti") == [[5, 2]])
	# sonucta Carpi turu yeniden baslatir
	_kos(o, 1.0)
	_bas(o, 2, "a")
	_kos(o, DT)
	_dogrula("sonucta Carpi: tur yeniden basladi", o.durum == "geri_sayim" and o.mahzen.kirik_sayisi(0) == 0)
	_kapat(o)

func _test_yakalanma() -> void:
	print("8) Golem yakalarsa: sovalye 2,5 sn sersem + son kirilan muhur kapanir + golem 2 sn bekler")
	var o := _oyun()
	_oyuna_gec(o)
	var d: MahzenDenge = o.denge
	_kir(o, 0, 0)
	_kir(o, 0, 1)
	_dogrula("iki muhur kirik", o.mahzen.kirik_sayisi(0) == 2)
	var son: Muhur = o.mahzen.muhurler[0][1]
	var s: MahzenSovalye = o.sovalyeler[0]
	var g: Golem = o.golemler[0]
	var duraksama_once: int = sayac.get("golem_yakaladi", 0)
	g.u = s.u + 0.9
	g.v = s.v
	o._process(DT)
	_dogrula("yakaladi: sinyal ve sersem", sayac.get("golem_yakaladi", 0) == duraksama_once + 1 and s.sersem_kalan > 2.4)
	_dogrula("kisa duraksama (0,1 sn)", o.duraksiyor())
	_dogrula("SON kirilan muhur yeniden kapandi (digeri kirik kaldi)", not son.kirik and son.vurus == 0
			and o.mahzen.muhurler[0][0].kirik and son_arg.get("muhur_kapandi") == [0, 1])
	var p := Vector2(s.u, s.v)
	var gp := Vector2(g.u, g.v)
	o.girdiler[0]._yon = Vector2(-1.0, 0.0)
	_kos(o, 1.9)
	_dogrula("sersemken hareket edemiyor", p.distance_to(Vector2(s.u, s.v)) < 0.001)
	_dogrula("golem 2 sn yerinde bekliyor (kukreme)", gp.distance_to(Vector2(g.u, g.v)) < 0.001 and g.durum == "kukreme")
	_kos(o, 0.75)   # 0,1 sn duraksama sirasinda sersem sayaci da durur
	_dogrula("2,5 sn (+0,1 duraksama) sonra sersem bitti", s.sersem_kalan <= 0.0, "%.2f" % s.sersem_kalan)
	p = Vector2(s.u, s.v)
	_kos(o, 0.4)
	_dogrula("zincirleme yakalama yok (tek yakalanma)", sayac.get("golem_yakaladi", 0) == duraksama_once + 1)
	_dogrula("2,5 sn sonra sovalye yeniden kosuyor", p.distance_to(Vector2(s.u, s.v)) > 0.2, "%.2f m" % p.distance_to(Vector2(s.u, s.v)))
	# kirik muhur yokken: yalniz sersemleme
	var o2 := _oyun()
	_oyuna_gec(o2)
	var s2: MahzenSovalye = o2.sovalyeler[0]
	o2.golemler[0].u = s2.u - 0.9
	o2.golemler[0].v = s2.v
	o2._process(DT)
	_dogrula("kirik muhur yokken yalniz sersemleme", s2.sersem_kalan > 0.0 and o2.mahzen.kirik_sayisi(0) == 0
			and sayac.get("muhur_kapandi", 0) == 0)
	_kapat(o)
	_kapat(o2)

func _test_kalkan() -> void:
	print("9) Kalkan darbesi: 2,6 m icindeki golemi 2,5 sn %35 hiza yavaslatir; 5 sn bekleme")
	var o := _oyun()
	_oyuna_gec(o)
	var s: MahzenSovalye = o.sovalyeler[0]
	var g: Golem = o.golemler[0]
	_sov_yerle(o, 0, Vector2(8.0, 2.0))
	_ruh_yerle(o, 0, Vector2(2.0, 14.0))
	_golem_yerle(o, 0, Vector2(8.0, 4.2))
	s.yon = PI * 0.5                  # +v yonune bakiyor (golem onunde, 2,2 m)
	_kos(o, DT)
	_bas(o, 0, "b")
	_kos(o, DT)
	_dogrula("isabet: kalkan_vurdu(0, true)", son_arg.get("kalkan_vurdu") == [0, true] and g.yavas_kalan > 2.4)
	_kos(o, 0.5)
	_dogrula("golem %35 hizda (devriye 1,4 -> 0,49)", absf(g.etkin_hiz - 1.4 * 0.35) < 0.01, "%.3f" % g.etkin_hiz)
	_kos(o, 2.1)
	_dogrula("2,5 sn sonra normal hiz", absf(g.etkin_hiz - 1.4) < 0.01, "%.3f" % g.etkin_hiz)
	var once: int = sayac.get("kalkan_vurdu", 0)
	_bas(o, 0, "b")
	_kos(o, DT)
	_dogrula("5 sn dolmadan (2,6 sn) kalkan kullanilamiyor", sayac.get("kalkan_vurdu", 0) == once and s.kalkan_bekleme > 2.0)
	_kos(o, 2.5)
	_golem_yerle(o, 0, Vector2(8.0, 0.8))        # bu kez sovalyenin ARKASINDA
	s.yon = PI * 0.5
	_bas(o, 0, "b")
	_kos(o, DT)
	_dogrula("arkadaki golem: kalkan_vurdu(0, false)", son_arg.get("kalkan_vurdu") == [0, false] and g.yavas_kalan <= 0.0)
	_kapat(o)

func _test_oda_sinirlari() -> void:
	print("10) Sovalye odadan cikamaz; ruh cikar ve dogru yarida cizilir")
	var o := _oyun()
	_oyuna_gec(o)
	var d: MahzenDenge = o.denge
	var s: MahzenSovalye = o.sovalyeler[0]
	_golem_yerle(o, 0, Vector2(2.0, 14.0))
	# ekranda sag-asagi: +u (ortak duvara dogru)
	o.girdiler[0]._yon = Vector2(1.0, 1.0).normalized()
	_kos(o, 6.0)
	var sinir: float = o.mahzen.oda_rect(0).end.x - d.sovalye_yaricapi
	_dogrula("sovalye ortak duvarda durdu", s.u <= sinir + 0.0001 and s.u > sinir - 0.01, "u=%.3f sinir=%.3f" % [s.u, sinir])
	o.girdiler[0]._yon = Vector2.ZERO
	var r: MahzenRuh = o.ruhlar[0]
	o.girdiler[1]._yon = Vector2(1.0, 1.0).normalized()
	_kos(o, 3.0)
	_dogrula("ruh rakip odada", r.oda == 1 and r.u > o.mahzen.oda_u0[1], "u=%.2f" % r.u)
	var ruh_yarida := func(yari: int) -> bool:
		for f in o.odadaki_figurler(yari):
			if f["nesne"] == r:
				return true
		return false
	_dogrula("ruh sag (kirmizi) yarida cizilir, sol yarida cizilmez", ruh_yarida.call(1) and not ruh_yarida.call(0))
	var sov_yarida := false
	for f in o.odadaki_figurler(1):
		if f["nesne"] == s:
			sov_yarida = true
	_dogrula("mavi sovalye sag yarida cizilmez", not sov_yarida)
	_kos(o, 10.0)
	var alan: Rect2 = o.mahzen.toplam_rect()
	_dogrula("ruh iki odanin toplam alaninin disina cikmiyor", r.u <= alan.end.x + 0.0001 and r.v <= alan.end.y + 0.0001,
			"u=%.2f v=%.2f" % [r.u, r.v])
	o.girdiler[1]._yon = Vector2(-1.0, -1.0).normalized()
	_kos(o, 6.0)
	_dogrula("ruh geri dondu: sol yarida", r.oda == 0 and ruh_yarida.call(0) and not ruh_yarida.call(1))
	# kamera: yari t yalnizca oda t'ye bakar (kadraj merkezi oda kutusunun icinde)
	for t in 2:
		var b: Rect2 = o.oda_kutusu(t)
		var m: Vector2 = (o.yari_kam_px[t] + Vector2(960.0 * t, 0.0) + Vector2(480.0, 600.0)) / o.yari_olcek[t]
		_dogrula("yari %d kamerasi kendi odasinda" % t, b.has_point(m), "%s / %s" % [str(m), str(b)])
	_dogrula("olcek 48-72 arasinda", o.yari_olcek[0] >= 47.99 and o.yari_olcek[0] <= 72.01 and o.yari_olcek[1] >= 47.99,
			"%.1f / %.1f" % [o.yari_olcek[0], o.yari_olcek[1]])
	_kapat(o)

func _test_takilma() -> void:
	print("11) Golem ve sovalye sutunlarda takilmiyor")
	var o := _oyun()
	_oyuna_gec(o)
	var d: MahzenDenge = o.denge
	var g: Golem = o.golemler[0]
	_sov_yerle(o, 0, Vector2(15.0, 0.8))
	_ruh_yerle(o, 0, Vector2(15.0, 0.8))
	var ziyaret := {}
	var en_uzun_durma := 0.0
	var durma := 0.0
	var onceki := Vector2(g.u, g.v)
	var sutunda := false
	for i in int(60.0 / DT):
		o._process(DT)
		ziyaret[g.devriye_i] = true
		var p := Vector2(g.u, g.v)
		if p.distance_to(onceki) < 0.0001:
			durma += DT
			en_uzun_durma = maxf(en_uzun_durma, durma)
		else:
			durma = 0.0
		onceki = p
		if o.mahzen.sutunda(0, p, d.golem_yaricapi - 0.01):
			sutunda = true
	_dogrula("60 sn devriye: tum ara noktalar ziyaret edildi", ziyaret.size() == d.devriye.size(), "%d/%d" % [ziyaret.size(), d.devriye.size()])
	_dogrula("golem hic durmadi (takilma yok)", en_uzun_durma < 0.2, "en uzun durma %.2f sn" % en_uzun_durma)
	_dogrula("golem hic sutuna girmedi", not sutunda)
	# sutunun tam arkasindaki isiga kosu: sutunu dolasip yaklasir
	_golem_yerle(o, 0, Vector2(5.0, 2.0))
	_ruh_yerle(o, 0, Vector2(5.0, 8.0))           # arada (5,5) sutunu var
	o.ruhlar[0].yaricap = 7.0
	o.girdiler[1]._bas["r2"] = true
	_sov_yerle(o, 0, Vector2(14.5, 14.5))
	_kos(o, 3.0)
	var uz := Vector2(g.u, g.v).distance_to(Vector2(o.ruhlar[0].u, o.ruhlar[0].v))
	_dogrula("sutun arkasindaki isiga ulasti (3 sn)", uz < 0.8, "%.2f m" % uz)
	# sovalye sutuna capraz kosuyor: kayarak ilerler
	var s: MahzenSovalye = o.sovalyeler[0]
	_golem_yerle(o, 0, Vector2(2.0, 14.0))
	o.girdiler[1]._bas["r2"] = false
	_sov_yerle(o, 0, Vector2(3.6, 5.0))           # (5,5) sutununun solunda
	var c := Vector2(1.0, -0.15)                  # neredeyse dik carpar, biraz +v bileseni (ekranda)
	o.girdiler[0]._yon = c.normalized()
	var p0 := Vector2(s.u, s.v)
	_kos(o, 2.0)
	_dogrula("sovalye sutunda takilmadan kaydi", p0.distance_to(Vector2(s.u, s.v)) > 2.0 and not o.mahzen.sutunda(0, Vector2(s.u, s.v), d.sovalye_yaricapi - 0.01),
			"%.2f m" % p0.distance_to(Vector2(s.u, s.v)))
	_kapat(o)

func _test_sure() -> void:
	print("12) Sure dolunca (tur_suresi): cok muhur kiran kazanir; esitse berabere 2-2")
	var o := _oyun()
	_oyuna_gec(o)
	for t in 2:
		_ruh_yerle(o, t, Vector2(15.0, 0.8))
		_sov_yerle(o, t, Vector2(15.3, 0.7))
	var T: float = o.denge.tur_suresi
	_kos(o, T - 1.0)
	_dogrula("%.0f sn: oyun suruyor" % (T - 1.0), o.durum == "oyun", "%.1f kalan" % o.kalan_sure())
	_kos(o, 1.1)
	_dogrula("%.0f sn: berabere 2-2" % T, o.durum == "sonuc" and o.kazanan == 2 and o.puan == [2, 2], "%s %s" % [o.durum, str(o.puan)])
	var o2 := _oyun()
	_oyuna_gec(o2)
	_kir(o2, 1, 0)
	_golem_yerle(o2, 1, Vector2(2.0, 14.0))
	for t in 2:
		_ruh_yerle(o2, t, Vector2(15.0, 0.8))
		_sov_yerle(o2, t, Vector2(15.3, 0.7))
	_kos(o2, T + 1.0)
	_dogrula("%.0f sn: kirmizi 1-0 onde, kazandi 2-5" % T, o2.durum == "sonuc" and o2.kazanan == 1 and o2.puan == [2, 5],
			"%s %s t=%.1f kirik %d/%d dur=%s" % [o2.durum, str(o2.puan), o2.oyun_zamani, o2.mahzen.kirik_sayisi(0), o2.mahzen.kirik_sayisi(1), str(o2.duraklatildi)])
	# 1-1 esitlik: sure dolunca [2, 2] (K4: ayni kare 5-5'ten ayri)
	var o3 := _oyun()
	_oyuna_gec(o3)
	for t in 2:
		o3.golemler[t].kukreme_kalan = 99.0
	_kir(o3, 0, 0)
	_kir(o3, 1, 0)
	for t in 2:
		_ruh_yerle(o3, t, Vector2(15.0, 0.8))
		_sov_yerle(o3, t, Vector2(15.3, 0.7))
	_kos(o3, T + 1.0)
	_dogrula("1-1 esitlik, sure doldu: [2, 2]", o3.durum == "sonuc" and o3.kazanan == 2 and o3.puan == [2, 2], "%s %s" % [o3.durum, str(o3.puan)])
	_kapat(o3)
	_kapat(o)
	_kapat(o2)

func _test_duraklatma() -> void:
	print("13) Duraklatma (Options, dort koldan) ve kol kopmasi")
	var o := _oyun()
	o.sahte_kollar = [0, 1, 2, 3]
	_oyuna_gec(o)
	_bas(o, 3, "options")
	_kos(o, DT)
	var z: float = o.oyun_zamani
	_kos(o, 1.0)
	_dogrula("ruh 2'nin Options'i duraklatti, sure durdu", o.duraklatildi and absf(o.oyun_zamani - z) < 0.0001)
	_bas(o, 0, "options")
	_kos(o, 0.5)
	_dogrula("sovalye 1'in Options'i devam ettirdi", not o.duraklatildi and o.oyun_zamani > z + 0.4)
	o.sahte_kollar = [0, 1, 3]
	_kos(o, DT)
	_dogrula("kol 2 koptu: duraklatildi", o.duraklatildi)
	o.sahte_kollar = [0, 1, 2, 3]
	_bas(o, 2, "options")
	_kos(o, DT)
	_dogrula("geri takilip Options: devam", not o.duraklatildi)
	_dogrula("duraklatildi_degisti sinyali", sayac.get("duraklatildi_degisti", 0) >= 4)
	_kapat(o)

func _test_titresim() -> void:
	print("14) Titresim istekleri (golem yaklasinca, yakalanma, muhur, kivilcim)")
	var o := _oyun()
	_oyuna_gec(o)
	var s: MahzenSovalye = o.sovalyeler[0]
	var g: Golem = o.golemler[0]
	g.u = s.u - 6.0
	g.v = s.v + 1.0
	o.golemler[0].kukreme_kalan = 5.0      # yerinde dursun
	_isik_golemde(o, 0, g)                 # K8: yakinlik titresimi yalnizca golem isiktayken (ya da kovalarken)
	_kos(o, 0.1)
	var ist = o.titresim.son_istek.get(0)
	_dogrula("golem 6 m'de: sovalye kolu dusuk titresim", ist != null and ist[2] == "golem" and ist[0] > 0.05 and ist[0] < 0.2,
			str(ist))
	g.u = s.u - 2.0
	_isik_golemde(o, 0, g)
	_kos(o, 0.1)
	var ist2 = o.titresim.son_istek.get(0)
	_dogrula("golem 2 m'de: daha guclu", ist2 != null and ist2[0] > ist[0], str(ist2))
	g.u = s.u - 12.0
	_isik_golemde(o, 0, g)
	_kos(o, 0.1)
	_dogrula("golem 12 m'de: titresim yok", not o.titresim.son_istek.has(0))
	_kir(o, 0, 0)
	var kaynaklar: Array = o.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("muhur vurusu ve kirilma titresimi", kaynaklar.has("muhur_vurus") and kaynaklar.has("muhur_kirildi"), str(kaynaklar))
	g.kukreme_kalan = 0.0
	g.u = s.u + 0.9
	g.v = s.v
	o._process(DT)
	kaynaklar = o.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("yakalanma: guclu 0,5 sn", kaynaklar.has("yakalanma") and o.girdiler[0].titresimler.back() == [1.0, 1.0, 0.5],
			str(o.girdiler[0].titresimler.back()))
	_kapat(o)


# ---------------------------------------------------------------------------
# Denetim #01 testleri

# Karanlik muhurun yanina golemi uzak tutup ruhu koseye koyar; sovalye muhurden 1 m uzakta.
func _karanlik_kur(o: Node) -> Muhur:
	_oyuna_gec(o)
	o.golemler[0].kukreme_kalan = 99.0
	var m: Muhur = o.mahzen.muhurler[0][0]
	var s: MahzenSovalye = o.sovalyeler[0]
	s.u = m.u + 1.0
	s.v = m.v
	s.yon = 0.0
	_ruh_yerle(o, 0, Vector2(15.5, 15.5))
	_kos(o, DT)
	return m

func _test_karanlik_vurus() -> void:
	print("16) K1/A1: karanlikta Carpi bos savurma (yon degismez, vurus yok); isikta muhure doner ve vurur")
	var o := _oyun()
	var m := _karanlik_kur(o)
	var s: MahzenSovalye = o.sovalyeler[0]
	_dogrula("muhur karanlik (test kurulumu)", not m.aydinlik)
	_bas(o, 0, "a")
	_kos(o, DT)
	_dogrula("karanlikta Carpi: yon degismedi", absf(s.yon) < 0.001, "yon %.3f" % s.yon)
	_dogrula("karanlikta vurus 0, kilic_savruldu 1", m.vurus == 0 and sayac.get("kilic_savruldu", 0) == 1,
			"vurus %d, savurma %d" % [m.vurus, sayac.get("kilic_savruldu", 0)])
	_dogrula("menzildeki_muhur karanlik muhuru dondurmuyor", o.mahzen.menzildeki_muhur(0, Vector2(s.u, s.v), 1.3) == null)
	# ayni konumda ruh muhurun ustunde: isik var
	_kos(o, 0.4)
	o.ruhlar[0].u = m.u
	o.ruhlar[0].v = m.v
	_kos(o, DT)
	_dogrula("ruh muhurun ustunde: aydinlik", m.aydinlik)
	s.yon = 0.0
	_bas(o, 0, "a")
	_kos(o, DT)
	var hedef_yon := atan2(m.v - s.v, m.u - s.u)
	_dogrula("isikta Carpi: yon muhure dondu", absf(angle_difference(s.yon, hedef_yon)) < 0.01, "yon %.3f hedef %.3f" % [s.yon, hedef_yon])
	_dogrula("isikta vurus 1", m.vurus == 1, "vurus %d" % m.vurus)
	_kapat(o)

func _test_kalkan_karanlik() -> void:
	print("17) K10: karanlikta kalkan calisir (isabet, golem yavaslar), titresim YOK; golem isiktayken ayni darbe titresim verir")
	var o := _oyun()
	_oyuna_gec(o)
	var s: MahzenSovalye = o.sovalyeler[0]
	var g: Golem = o.golemler[0]
	_sov_yerle(o, 0, Vector2(8.0, 2.0))
	_ruh_yerle(o, 0, Vector2(2.0, 14.0))
	_golem_yerle(o, 0, Vector2(8.0, 4.0))
	s.yon = PI * 0.5
	_kos(o, DT)
	_dogrula("golem noktasi karanlik", o.isik_seviyesi(0, g.u, g.v) == 0.0)
	_bas(o, 0, "b")
	_kos(o, DT)
	_dogrula("karanlikta kalkan: kalkan_vurdu(0, true), golem yavasladi", son_arg.get("kalkan_vurdu") == [0, true] and g.yavas_kalan > 2.4,
			"%s %.2f" % [str(son_arg.get("kalkan_vurdu")), g.yavas_kalan])
	_dogrula("K10: karanlikta kalkan titresimi yok (tek_kayit'ta [0, kalkan] yok)", not o.titresim.tek_kayit.has([0, "kalkan"]),
			str(o.titresim.tek_kayit))
	_kapat(o)
	# ayni darbe, golem isiktayken: titresim var
	var o2 := _oyun()
	_oyuna_gec(o2)
	_sov_yerle(o2, 0, Vector2(8.0, 2.0))
	_golem_yerle(o2, 0, Vector2(8.0, 4.0))
	_ruh_yerle(o2, 0, Vector2(8.0, 4.5))
	o2.sovalyeler[0].yon = PI * 0.5
	_kos(o2, DT)
	_dogrula("golem noktasi aydinlik (kurulum)", o2.isik_seviyesi(0, o2.golemler[0].u, o2.golemler[0].v) > 0.0)
	_bas(o2, 0, "b")
	_kos(o2, DT)
	_dogrula("golem isiktayken kalkan darbesi: [0, kalkan] titresimi var", o2.titresim.tek_kayit.has([0, "kalkan"]),
			str(o2.titresim.tek_kayit))
	_kapat(o2)

# Iki takim da 2 muhru kirmis; ikisi de 3. muhre ayni karede son vurusu yapar.
func _test_ayni_kare_bitis() -> void:
	print("18) K4: ayni karede iki takimin 3. muhru -> 5-5 (sure dolunca esitlik 2-2 kalir, bkz. 12)")
	var o := _oyun()
	_oyuna_gec(o)
	o.golemler[0].kukreme_kalan = 99.0
	o.golemler[1].kukreme_kalan = 99.0
	for i in 2:
		_kir(o, 0, i)
		_kir(o, 1, i)
	_dogrula("iki takimin ikiser muhru kirik", o.mahzen.kirik_sayisi(0) == 2 and o.mahzen.kirik_sayisi(1) == 2 and o.durum == "oyun")
	for t in 2:
		var m: Muhur = o.mahzen.muhurler[t][2]
		o.sovalyeler[t].u = m.u + 0.6
		o.sovalyeler[t].v = m.v
		o.ruhlar[t].u = m.u
		o.ruhlar[t].v = m.v + 0.4
		o.ruhlar[t].oda = t
	_kos(o, 0.5)
	for k in o.denge.muhur_vurus_sayisi:
		_bas(o, 0, "a")
		_bas(o, 2, "a")
		_kos(o, DT)
		if k < o.denge.muhur_vurus_sayisi - 1:
			_kos(o, 0.4)
	_dogrula("ayni karede bitti: berabere 5-5", o.durum == "sonuc" and o.kazanan == 2 and o.puan == [5, 5],
			"%s kazanan %d %s" % [o.durum, o.kazanan, str(o.puan)])
	_dogrula("tur_bitti([5, 5])", son_arg.get("tur_bitti") == [[5, 5]])
	_kapat(o)

func _test_bos_yakalanma() -> void:
	print("19) Kirma sirasi bosken yakalanma: hata yok, muhur_kapandi yok")
	var o := _oyun()
	_oyuna_gec(o)
	var s: MahzenSovalye = o.sovalyeler[0]
	var g: Golem = o.golemler[0]
	_dogrula("kirma sirasi bos", o.mahzen.kirma_sirasi[0].is_empty())
	g.u = s.u + 0.9
	g.v = s.v
	o._process(DT)
	_dogrula("golem_yakaladi 1, muhur_kapandi 0, sersem", sayac.get("golem_yakaladi", 0) == 1 and sayac.get("muhur_kapandi", 0) == 0
			and s.sersem_kalan > 2.4)
	_kapat(o)

func _test_dokunulmazlar() -> void:
	print("20) Dokunulmaz 9 ve 10: kendi odada kivilcim yok; ruh rakip odadayken kendi oda karanlik")
	var o := _oyun()
	_oyuna_gec(o)
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("kendi odada Carpi: kivilcim yok, kivilcim_bos 1, birakildi 0",
			o.kivilcimlar.is_empty() and sayac.get("kivilcim_bos", 0) == 1 and sayac.get("kivilcim_birakildi", 0) == 0,
			"bos %d birakildi %d" % [sayac.get("kivilcim_bos", 0), sayac.get("kivilcim_birakildi", 0)])
	var s: MahzenSovalye = o.sovalyeler[0]
	_ruh_yerle(o, 0, Vector2(8.0, 8.0), 1)
	_kos(o, 0.5)
	var tum_karanlik := true
	for m in o.mahzen.muhurler[0]:
		if m.aydinlik:
			tum_karanlik = false
	_dogrula("ruh rakip odada: kendi odada sovalye noktasi karanlik", o.isik_seviyesi(0, s.u, s.v) == 0.0)
	_dogrula("ruh rakip odada: kendi muhurler aydinlik=false", tum_karanlik)
	_kapat(o)

# Kamera golem sizintisi: karanlikta devriye gezen golem kadraji kaydirmamali.
func _test_kamera_golem_sizintisi() -> void:
	print("21) A: kamera karanlikta devriye golemi kadraja almaz (yer sizdirmaz)")
	var o := _oyun()
	_oyuna_gec(o)
	var g: Golem = o.golemler[0]
	_sov_yerle(o, 0, Vector2(8.0, 8.0))
	_ruh_yerle(o, 0, Vector2(7.5, 8.5))
	o.ruhlar[0].yaricap = o.denge.isik_en_kucuk
	_golem_yerle(o, 0, Vector2(13.0, 8.0))
	g.durum = "devriye"
	o._isiklari_hesapla()
	_dogrula("golem noktasi karanlik (kurulum)", o.isik_seviyesi(0, g.u, g.v) == 0.0)
	var nokta: Vector2 = o.izdusum(g.u, g.v, 0.0)
	_dogrula("karanlikta devriye (5 m): golem kadrajda degil", not o.kadraj_kutusu(0).has_point(nokta))
	o.ruhlar[0].yaricap = 6.0
	o._isiklari_hesapla()
	_dogrula("golem isikta (r=6): kadrajda", o.isik_seviyesi(0, g.u, g.v) > 0.0 and o.kadraj_kutusu(0).has_point(nokta))
	o.ruhlar[0].yaricap = o.denge.isik_en_kucuk
	o._isiklari_hesapla()
	g.durum = "kovalama"
	_dogrula("karanlikta ama kovalamada: kadrajda", o.kadraj_kutusu(0).has_point(nokta))
	g.durum = "devriye"
	_golem_yerle(o, 0, Vector2(8.0 + 6.95, 8.0))
	var c1: Vector2 = o.kadraj_kutusu(0).get_center()
	_golem_yerle(o, 0, Vector2(8.0 + 7.05, 8.0))
	var c2: Vector2 = o.kadraj_kutusu(0).get_center()
	_dogrula("karanlikta golem 6,95 -> 7,05 m: kadraj merkezi kaymiyor (<0,001)", c1.distance_to(c2) < 0.001, "%.4f" % c1.distance_to(c2))
	_kapat(o)

# (g) Titresim ayrintilari: sonnet_tech'in degisikliginden sonra anlamlidir.
func _test_titresim_yeni() -> void:
	print("22) Titresim: golem_fark_etti, yakalanma ruh kolu, muhur_kapandi gecikmeli, kalkan isabet/iska")
	var d := MahzenDenge.new()
	var o := _oyun()
	_oyuna_gec(o)
	var s: MahzenSovalye = o.sovalyeler[0]
	var g: Golem = o.golemler[0]
	# K3: tek() her motor icin max(tek, surekli) gonderir. Iki durum ayri dogrulanir.
	var ozel := Vector3(0.1, 0.8, 0.3)
	# (a) golem 8 m'den (titresim_golem_mesafesi) UZAKTA: surekli titresim yok, gonderilen deger birebir tek degeri
	g.kukreme_kalan = 99.0
	g.u = s.u - (o.denge.titresim_golem_mesafesi + 4.0)
	g.v = s.v
	_isik_golemde(o, 0, g)
	_kos(o, 0.1)
	_dogrula("golem 12 m'de: surekli istek yok", not o.titresim.son_istek.has(0))
	o.girdiler[0].titresimler.clear()
	o.titresim.tek(o, 0, ozel, "deneme")
	_dogrula("uzakta: tek() birebir tek degerini gonderir",
			o.girdiler[0].titresimler.size() == 1 and o.girdiler[0].titresimler[0] == [ozel.x, ozel.y, ozel.z],
			str(o.girdiler[0].titresimler))
	_kos(o, 0.5)
	# (b) golem 1,5 m'de ve ISIKTA: surekli istek var; tek() surekli titresimin ustunde (max) gonderir
	g.u = s.u - 1.5
	g.v = s.v
	_isik_golemde(o, 0, g)
	_kos(o, 0.1)
	_dogrula("golem 1,5 m, isikta: surekli istek var", o.titresim.son_istek.has(0))
	var suren: Array = o.titresim.son_istek[0]
	o.girdiler[0].titresimler.clear()
	o.titresim.tek(o, 0, ozel, "deneme")
	var gon: Array = o.girdiler[0].titresimler[0] if not o.girdiler[0].titresimler.is_empty() else []
	_dogrula("yakinda: zayif motor surekli titresimin ustunde (max), guclu motor tek'in degeri",
			gon.size() == 3 and absf(gon[0] - maxf(ozel.x, suren[0])) < 0.001 and gon[0] > ozel.x + 0.01
			and absf(gon[1] - maxf(ozel.y, suren[1])) < 0.001 and absf(gon[2] - ozel.z) < 0.001,
			"gonderilen %s, surekli %s" % [str(gon), str(suren)])
	o.girdiler[0].titresimler.clear()
	_kos(o, 0.1)
	var tek_sirasinda_dusuk := false
	for x in o.girdiler[0].titresimler:
		if x[0] < ozel.x - 0.001 or x[1] < ozel.y - 0.001:
			tek_sirasinda_dusuk = true
	_dogrula("tek() suresince motorlar tek'in altina inmiyor", not tek_sirasinda_dusuk, str(o.girdiler[0].titresimler))
	o.girdiler[0].titresimler.clear()
	_kos(o, 0.4)
	_dogrula("tek bitince surekli istek geri geliyor", not o.girdiler[0].titresimler.is_empty(), str(o.girdiler[0].titresimler))
	_kapat(o)

	# golem_fark_etti: iki kola
	var o2 := _oyun()
	_oyuna_gec(o2)
	_sov_yerle(o2, 0, Vector2(14.5, 1.5))
	_ruh_yerle(o2, 0, Vector2(2.0, 2.0))
	o2.ruhlar[0].yaricap = 3.0
	o2.girdiler[0].titresimler.clear()
	o2.girdiler[1].titresimler.clear()
	_kos(o2, DT)
	var fe: Vector3 = o2.denge.titresim_golem_fark_etti
	_dogrula("golem_fark_etti: sovalye ve ruh koluna titresim_golem_fark_etti",
			_tek_var(o2.girdiler[0].titresimler, fe) and _tek_var(o2.girdiler[1].titresimler, fe),
			"%s / %s" % [str(o2.girdiler[0].titresimler), str(o2.girdiler[1].titresimler)])
	_kapat(o2)

	# yakalanma: ruh koluna + gecikmeli muhur_kapandi
	var o3 := _oyun()
	_oyuna_gec(o3)
	_kir(o3, 0, 0)
	var s3: MahzenSovalye = o3.sovalyeler[0]
	var g3: Golem = o3.golemler[0]
	o3.girdiler[1].titresimler.clear()
	o3.girdiler[0].titresimler.clear()
	g3.u = s3.u + 0.9
	g3.v = s3.v
	o3._process(DT)
	var yr: Vector3 = o3.denge.titresim_yakalanma_ruh
	_dogrula("yakalanma: ruh koluna titresim_yakalanma_ruh", _tek_var(o3.girdiler[1].titresimler, yr),
			str(o3.girdiler[1].titresimler))
	var mk: Vector3 = o3.denge.titresim_muhur_kapandi
	_dogrula("muhur_kapandi titresimi hemen gonderilmedi (gecikmeli)", not _tek_var(o3.girdiler[0].titresimler, mk))
	_kos(o3, o3.denge.titresim_muhur_kapandi_gecikme + 0.2)
	_dogrula("muhur_kapandi titresimi gecikmeden sonra sovalye koluna geldi", _tek_var(o3.girdiler[0].titresimler, mk),
			str(o3.girdiler[0].titresimler))
	_kapat(o3)

	# kalkan isabet / iska (K10): (a) golem isikta -> isabet ve iska titresimi ayri; (b) golem karanlikta -> titresim yok, sinyal+efekt var
	var o4 := _oyun()
	_oyuna_gec(o4)
	var s4: MahzenSovalye = o4.sovalyeler[0]
	_sov_yerle(o4, 0, Vector2(8.0, 2.0))
	_ruh_yerle(o4, 0, Vector2(2.0, 14.0))
	_golem_yerle(o4, 0, Vector2(8.0, 4.0))
	o4.golemler[0].kukreme_kalan = 99.0
	s4.yon = PI * 0.5
	_isik_golemde(o4, 0, o4.golemler[0])
	_kos(o4, DT)
	_dogrula("(a) kurulum: golem isikta", o4.isik_seviyesi(0, o4.golemler[0].u, o4.golemler[0].v) > 0.0)
	o4.girdiler[0].titresimler.clear()
	_bas(o4, 0, "b")
	_kos(o4, DT)
	var ki: Vector3 = o4.denge.titresim_kalkan_isabet
	_dogrula("(a) isiktaki golem: kalkan isabet titresimi", _tek_var(o4.girdiler[0].titresimler, ki), str(o4.girdiler[0].titresimler))
	_kos(o4, o4.denge.kalkan_beklemesi + 0.1)
	_golem_yerle(o4, 0, Vector2(8.0, 0.8))
	_isik_golemde(o4, 0, o4.golemler[0])
	s4.yon = PI * 0.5
	o4.golemler[0].kukreme_kalan = 99.0
	_kos(o4, DT)
	_dogrula("(a) iska kurulumu: golem isikta ve sovalye <1,8 m", o4.isik_seviyesi(0, o4.golemler[0].u, o4.golemler[0].v) > 0.0)
	s4.yon = PI * 0.5   # golem arkada (y=0,8 < sovalye y=2): iska
	o4.girdiler[0].titresimler.clear()
	_bas(o4, 0, "b")
	_kos(o4, DT)
	var kk: Vector3 = o4.denge.titresim_kalkan_iska
	_dogrula("(a) isiktaki golem: kalkan iska titresimi (ayri)", _tek_var(o4.girdiler[0].titresimler, kk), str(o4.girdiler[0].titresimler))
	_dogrula("(a) isabet ve iska titresimleri farkli", ki != kk)
	_kapat(o4)

	var o5 := _oyun()
	_oyuna_gec(o5)
	var s5: MahzenSovalye = o5.sovalyeler[0]
	_sov_yerle(o5, 0, Vector2(8.0, 2.0))
	_ruh_yerle(o5, 0, Vector2(2.0, 14.0))
	_golem_yerle(o5, 0, Vector2(8.0, 4.0))
	o5.golemler[0].kukreme_kalan = 99.0
	s5.yon = PI * 0.5
	_kos(o5, DT)
	_dogrula("(b) kurulum: golem karanlikta", o5.isik_seviyesi(0, o5.golemler[0].u, o5.golemler[0].v) == 0.0)
	o5.girdiler[0].titresimler.clear()
	var ev0: int = o5.efekt_olaylari.size()
	var kv0: int = sayac.get("kalkan_vurdu", 0)
	_bas(o5, 0, "b")
	_kos(o5, DT)
	var kalkan_efekt := false
	for e in o5.efekt_olaylari:
		if e.get("tur", "") == "kalkan":
			kalkan_efekt = true
	_dogrula("(b) karanlikta kalkan: titresim YOK", o5.girdiler[0].titresimler.is_empty(), str(o5.girdiler[0].titresimler))
	_dogrula("(b) karanlikta kalkan: kalkan_vurdu sinyali var", sayac.get("kalkan_vurdu", 0) == kv0 + 1)
	_dogrula("(b) karanlikta kalkan: efekt olayi var", kalkan_efekt)
	_kapat(o5)
	d = null


# ---------------------------------------------------------------------------
# Denetim #01 revizyon #1 (Ali kararlari K2, K3, K7, K8)

func _test_k2_rakip_isik() -> void:
	print("23) K2: rakip ruhun isigi golemi cekmez (isik/muhur K9 gecerli); rakip kivilcim ceker")
	var o := _oyun()
	_oyuna_gec(o)
	var g: Golem = o.golemler[0]
	_sov_yerle(o, 0, Vector2(14.5, 1.5))
	_ruh_yerle(o, 0, Vector2(2.0, 2.0))
	_ruh_yerle(o, 1, Vector2(8.0, 11.0), 0)     # kirmizi ruh mavi odada, golemden (8, 13) 2 m
	var m: Muhur = o.mahzen.muhurler[0][0]
	var rp: Vector2 = o.mahzen.dunya(0, Vector2(8.0, 11.0))
	m.u = rp.x + 0.5
	m.v = rp.y
	o.girdiler[3]._bas["r2"] = true
	var kovaladi := false
	var t := 0.0
	while t < 3.0:
		o._process(DT)
		t += DT
		if g.durum != "devriye":
			kovaladi = true
		_ruh_yerle(o, 1, Vector2(8.0, 11.0), 0)
	_dogrula("rakip ruh 7 m isikla golemde 2 m: 3 sn boyunca devriye", not kovaladi and g.durum == "devriye", g.durum)
	_dogrula("rakip ruhun yaricapi 7 (kurulum)", o.ruhlar[1].yaricap > 6.9, "%.2f" % o.ruhlar[1].yaricap)
	_dogrula("K9: o odadaki muhur rakip isikta aydinlik", m.aydinlik)
	_dogrula("golem_fark_etti yayilmadi", sayac.get("golem_fark_etti", 0) == 0)
	# rakip kivilcim: golem kovalar, en yuksek hiz
	o.girdiler[3]._bas["r2"] = false
	_bas(o, 3, "a")
	_kos(o, 0.1)
	_dogrula("kivilcim birakildi (oda 0)", o.kivilcimlar.size() == 1 and o.kivilcimlar[0]["oda"] == 0, str(o.kivilcimlar.size()))
	_dogrula("takim 1'in kivilcimi: golem0 kovalamada, hiz golem_en_yuksek_hiz",
			g.durum == "kovalama" and g.hedef_kivilcim and absf(g.etkin_hiz - o.denge.golem_en_yuksek_hiz) < 0.001,
			"%s %.2f" % [g.durum, g.etkin_hiz])
	_kapat(o)

func _test_k3_zincir() -> void:
	print("24) K3: yakalanma korumasi 2,0 sn; kukreme sonrasi devriye; 2,5 sn kendi isigini yok say, kivilcim ceker")
	var o := _oyun()
	_oyuna_gec(o)
	var d: MahzenDenge = o.denge
	_dogrula("yakalanma_korumasi 2,0", absf(d.yakalanma_korumasi - 2.0) < 0.0001)
	var s: MahzenSovalye = o.sovalyeler[0]
	var g: Golem = o.golemler[0]
	_sov_yerle(o, 0, Vector2(8.0, 3.0))
	_ruh_yerle(o, 0, Vector2(8.0, 3.0))
	o.girdiler[1]._bas["r2"] = true       # ruh 7 m isik (golemin esigin cok ustunde)
	_golem_yerle(o, 0, Vector2(8.0, 3.0 + 0.9))
	# isik buyuyene kadar golem yakalamasin diye once yakala, sonra isigin buyumesini bekle
	o._process(DT)
	_dogrula("yakalandi", sayac.get("golem_yakaladi", 0) == 1 and g.kukreme_kalan > 1.9, "%s %.2f" % [g.durum, g.kukreme_kalan])
	var t := 0.0
	var kovaladi := false
	var yakalanabilir_erken := false
	var donus_t := -1.0
	var tekrar_yakalandi := false
	while t < 4.4:
		o._process(DT)
		if not o.duraksiyor():
			pass
		t += DT
		if g.durum == "kovalama":
			kovaladi = true
		if s.yakalanabilir():
			yakalanabilir_erken = true
		if donus_t < 0.0 and sayac.get("golem_devriyeye_dondu", 0) >= 1:
			donus_t = t
		if sayac.get("golem_yakaladi", 0) > 1:
			tekrar_yakalandi = true
	_dogrula("kukreme (2,0 sn) bitince arama degil devriye + golem_devriyeye_dondu sinyali (~2,1 sn'de)",
			donus_t > 0.0 and donus_t < 2.3 and sayac.get("golem_devriyeye_dondu", 0) == 1, "t=%.2f" % donus_t)
	_dogrula("4,4 sn boyunca kendi 7 m isigina ragmen golem kovalamaya gecmedi", not kovaladi and g.durum == "devriye", g.durum)
	_dogrula("4,4 sn: sovalye yakalanabilir() false", not yakalanabilir_erken)
	_dogrula("4,4 sn: tekrar yakalanma yok", not tekrar_yakalandi)
	_kos(o, 0.25)
	_dogrula("4,65 sn: yakalanabilir() true", s.yakalanabilir(), "sersem %.2f koruma?" % s.sersem_kalan)
	_kos(o, 0.1)
	_dogrula("sayac bitince golem kendi isigina yeniden tepki verir (kovalama)", g.durum == "kovalama", g.durum)
	_kapat(o)
	# kivilcim sayac boyunca da ceker
	var o2 := _oyun()
	_oyuna_gec(o2)
	var g2: Golem = o2.golemler[0]
	_sov_yerle(o2, 0, Vector2(14.5, 1.5))
	_ruh_yerle(o2, 0, Vector2(2.0, 2.0))
	_ruh_yerle(o2, 1, Vector2(8.0, 6.0), 0)
	_golem_yerle(o2, 0, Vector2(8.0, 13.0))
	g2.kukret(o2.denge)
	g2.kukreme_kalan = 0.05
	_kos(o2, 0.2)
	_dogrula("kukreme bitti, devriyede (kurulum)", g2.durum == "devriye", g2.durum)
	_bas(o2, 3, "a")
	_kos(o2, 0.1)
	_dogrula("sakin sayac surerken kivilcim yine ceker", g2.durum == "kovalama" and g2.hedef_kivilcim, g2.durum)
	_kapat(o2)

func _test_k8_titresim() -> void:
	print("25) K8: golem yakinlik ve fark etti titresimi yalnizca golem isiktayken/kovalarken; ruh yalnizca kendi odasinda")
	# (a) golem sovalyeye 3 m'de, karanlikta ve devriyede: surekli istek yok
	var o := _oyun()
	_oyuna_gec(o)
	var g: Golem = o.golemler[0]
	_sov_yerle(o, 0, Vector2(8.0, 2.0))
	_ruh_yerle(o, 0, Vector2(14.0, 14.0))
	_golem_yerle(o, 0, Vector2(8.0, 5.0))
	g.durum = "devriye"
	_kos(o, DT)
	_dogrula("kurulum: golem karanlikta ve devriyede, 3 m", o.isik_seviyesi(0, g.u, g.v) == 0.0 and g.durum == "devriye")
	_dogrula("karanlikta devriyede 3 m: son_istek'te 0 yok", not o.titresim.son_istek.has(0), str(o.titresim.son_istek))
	# (b) ayni konum, golem isiktayken: var
	_ruh_yerle(o, 0, Vector2(8.0, 5.5))
	_kos(o, DT)
	_dogrula("kurulum: golem isikta", o.isik_seviyesi(0, g.u, g.v) > 0.0)
	_dogrula("isiktayken 3 m: son_istek'te 0 var", o.titresim.son_istek.has(0), str(o.titresim.son_istek))
	_kapat(o)
	# (c) karanlikta ama kovalamada: var (rakip kivilcim cekiyor, kivilcim 7 m'den uzakta)
	var o2 := _oyun()
	_oyuna_gec(o2)
	var g2: Golem = o2.golemler[0]
	_sov_yerle(o2, 0, Vector2(8.0, 2.0))
	_ruh_yerle(o2, 0, Vector2(14.0, 14.0))
	_golem_yerle(o2, 0, Vector2(8.0, 5.0))
	_ruh_yerle(o2, 1, Vector2(2.0, 14.0), 0)
	_bas(o2, 3, "a")
	_kos(o2, 0.2)
	_dogrula("kurulum: golem kivilcimi kovaliyor, karanlikta", g2.durum == "kovalama" and o2.isik_seviyesi(0, g2.u, g2.v) == 0.0,
			"%s %.2f" % [g2.durum, o2.isik_seviyesi(0, g2.u, g2.v)])
	_dogrula("karanlikta ama kovalamada: son_istek'te 0 var", o2.titresim.son_istek.has(0), str(o2.titresim.son_istek))
	_kapat(o2)
	# (d) golem_fark_etti: ruh rakip odadayken ruh koluna yok; kendi odasindayken var
	var o3 := _oyun()
	_oyuna_gec(o3)
	_sov_yerle(o3, 0, Vector2(14.5, 1.5))
	_ruh_yerle(o3, 0, Vector2(8.0, 8.0), 1)     # mavi ruh kirmizi odada
	_ruh_yerle(o3, 1, Vector2(8.0, 11.0), 0)    # kirmizi ruh mavi odada
	_bas(o3, 3, "a")                            # kivilcim mavi odada: golem0 fark eder
	_kos(o3, 0.1)
	_dogrula("kurulum: golem0 fark etti", sayac.get("golem_fark_etti", 0) >= 1 and son_arg.get("golem_fark_etti") == [0])
	_dogrula("ruh rakip odada: tek_kayit'ta [1, golem_fark_etti] yok", not o3.titresim.tek_kayit.has([1, "golem_fark_etti"]),
			str(o3.titresim.tek_kayit))
	_kapat(o3)
	var o4 := _oyun()
	_oyuna_gec(o4)
	_sov_yerle(o4, 0, Vector2(14.5, 1.5))
	_ruh_yerle(o4, 0, Vector2(2.0, 2.0))
	o4.ruhlar[0].yaricap = 3.0
	_kos(o4, DT)
	_dogrula("ruh kendi odasinda: tek_kayit'ta [1, golem_fark_etti] var", o4.titresim.tek_kayit.has([1, "golem_fark_etti"]),
			str(o4.titresim.tek_kayit))
	_kapat(o4)

func _test_k7_isaret() -> void:
	print("26) K7: golem devriyeye dondugunde '?' isareti cikmaz (yalnizca '!' var)")
	var o := _oyun()
	_oyuna_gec(o)
	_sov_yerle(o, 0, Vector2(14.5, 1.5))
	_ruh_yerle(o, 0, Vector2(2.0, 2.0))
	o.ruhlar[0].yaricap = 3.0
	var kat: Array = o._katmanlar
	if kat.is_empty():
		_dogrula("katman yok (atlandi)", true)
		_kapat(o)
		return
	var g: Golem = o.golemler[0]
	var fark_isareti := false
	var soru := false
	var dondu := false
	var t := 0.0
	while t < 12.0 and not dondu:
		o._process(DT)
		t += DT
		kat[0]._mahzen_parcaciklari(DT)
		var isr: String = kat[0]._goz[0]["isaret"]
		if isr == "!":
			fark_isareti = true
		if isr == "?":
			soru = true
		if t > 1.0 and not dondu and sayac.get("golem_devriyeye_dondu", 0) == 0:
			o.ruhlar[0].yaricap = o.denge.isik_en_kucuk      # isik kisilir, golem arar ve doner
			_ruh_yerle(o, 0, Vector2(2.0, 2.0))
		dondu = sayac.get("golem_devriyeye_dondu", 0) >= 1
	_dogrula("'!' fark edince gosterildi", fark_isareti)
	_dogrula("golem_devriyeye_dondu yayildi", dondu, "t=%.1f durum %s" % [t, g.durum])
	_dogrula("donusten sonra katmanin isareti '?' degil", not soru and kat[0]._goz[0]["isaret"] != "?", str(kat[0]._goz[0]["isaret"]))
	_kapat(o)

func _test_sovalye_odagi() -> void:
	print("27) Ali karari: uyanik golem isiktaki sovalyeye kosar (ruha degil)")
	var o := _oyun()
	_oyuna_gec(o)
	var g: Golem = o.golemler[0]
	_ruh_yerle(o, 0, Vector2(2.0, 2.0))          # ruh kosede, buyuk isik
	_sov_yerle(o, 0, Vector2(6.0, 5.0))          # sovalye ruhun isiginda, 5 m otede
	o.girdiler[1]._bas["r2"] = true
	var t := 0.0
	while g.durum != "kovalama" and t < 3.0:
		_ruh_yerle(o, 0, Vector2(2.0, 2.0))
		_sov_yerle(o, 0, Vector2(6.0, 5.0))
		o._process(DT)
		t += DT
	t = 0.0
	while o.ruhlar[0].yaricap < 6.0 and t < 3.0:   # isik sovalyeye (5 m) ulassin
		_ruh_yerle(o, 0, Vector2(2.0, 2.0))
		_sov_yerle(o, 0, Vector2(6.0, 5.0))
		o._process(DT)
		t += DT
	var sp: Vector2 = Vector2(o.sovalyeler[0].u, o.sovalyeler[0].v)
	_dogrula("golem kovalamada ve hedefi sovalye", g.durum == "kovalama" and g.hedef_sovalye, "%s %s" % [g.durum, g.hedef_sovalye])
	_dogrula("hedef sovalyenin konumu", g.hedef.distance_to(sp) < 0.01, str(g.hedef))
	# sovalye karanlikta: golem isiga (ruha) gider
	_sov_yerle(o, 0, Vector2(14.5, 14.5))
	_ruh_yerle(o, 0, Vector2(2.0, 2.0))
	o._process(DT)
	_dogrula("sovalye karanlikta: golem isiga gider, sovalyeye degil", g.durum == "kovalama" and not g.hedef_sovalye, "%s %s" % [g.durum, g.hedef_sovalye])
	# devriyedeki golem karanlikta/kucuk isikta sovalyeyi hedef almaz
	o.girdiler[1]._bas["r2"] = false
	_kapat(o)
	var o2 := _oyun()
	_oyuna_gec(o2)
	_ruh_yerle(o2, 0, Vector2(6.0, 5.0))
	_sov_yerle(o2, 0, Vector2(6.0, 5.5))
	_kos(o2, 1.0)
	_dogrula("kucuk isik: devriyedeki golem uyanmaz", o2.golemler[0].durum == "devriye", o2.golemler[0].durum)
	_kapat(o2)

# 28) ODAK ISIGI (13 Aralik, Emre karari; sayilar varsayim)
func _uzak_yer(o: Node, t: int, m: Muhur) -> Vector2:
	var en := Vector2.ZERO
	var en_m := -1.0
	for k in [Vector2(3.0, 3.0), Vector2(13.0, 3.0), Vector2(3.0, 13.0), Vector2(13.0, 13.0), Vector2(8.0, 8.0)]:
		var p: Vector2 = o.mahzen.dunya(t, k)
		var dd := p.distance_to(Vector2(m.u, m.v))
		if dd > en_m:
			en_m = dd
			en = p
	return en

func _odak_kur(o: Node, t: int, m: Muhur) -> void:
	var r: MahzenRuh = o.ruhlar[t]
	r.u = m.u
	r.v = m.v + 0.4
	r.oda = t

func _test_odak_isigi() -> void:
	print("28) Odak isigi: dar isikla kendi muhrunde 1 sn isinir, 0,5 sn'de sogur; isinmis muhur 2 vurusta kirilir")
	var o := _oyun()
	_oyuna_gec(o)
	var d: MahzenDenge = o.denge
	var m: Muhur = o.mahzen.muhurler[0][0]
	var s: MahzenSovalye = o.sovalyeler[0]
	_ruh_yerle(o, 1, Vector2(8.0, 8.0), 1)
	# a) isinma suresi
	_odak_kur(o, 0, m)
	var adim := 0
	while not m.isinmis and adim < 300:
		o._process(DT)
		adim += 1
	var sure := adim * DT
	_dogrula("dar isikla ustunde: %.1f sn'de isindi" % d.odak_isinma_suresi, m.isinmis
			and absf(sure - d.odak_isinma_suresi) <= DT * 2.0, "%.3f sn" % sure)
	_dogrula("muhur_isindi sinyali (0, 0)", sayac.get("muhur_isindi", 0) == 1 and son_arg["muhur_isindi"] == [0, 0])
	_dogrula("ruh koluna hafif titresim", _tek_var(o.girdiler[1].titresimler, d.titresim_muhur_isindi))
	# b) soguma: ruh uzaklasir
	var uz := _uzak_yer(o, 0, m)
	o.ruhlar[0].u = uz.x
	o.ruhlar[0].v = uz.y
	_kos(o, d.odak_soguma_suresi * 0.5)
	_dogrula("soguma suresince hala isinmis", m.isinmis and sayac.get("muhur_sogudu", 0) == 0)
	adim = 0
	while m.isinmis and adim < 300:
		o._process(DT)
		adim += 1
	sure = adim * DT + d.odak_soguma_suresi * 0.5
	_dogrula("ruh uzaklasinca %.1f sn'de sogudu" % d.odak_soguma_suresi, not m.isinmis and m.isinma == 0.0
			and absf(sure - d.odak_soguma_suresi) <= DT * 2.0 and sayac.get("muhur_sogudu", 0) == 1, "%.3f sn" % sure)
	# e) isinmis muhur 2 vurusta kirilir (normal 3)
	_odak_kur(o, 0, m)
	_kos(o, d.odak_isinma_suresi + 0.1)
	s.u = m.u + 0.8
	s.v = m.v
	var kir0: int = sayac.get("muhur_kirildi", 0)
	_bas(o, 0, "a")
	_kos(o, 0.4)
	_dogrula("isinmis muhur: 1. vurus kirmaz", m.vurus == 1 and not m.kirik and m.isinmis)
	_bas(o, 0, "a")
	_kos(o, DT)
	_dogrula("isinmis muhur %d. vurusta kirildi" % d.odak_vurus_sayisi, m.kirik and m.vurus == d.odak_vurus_sayisi
			and sayac.get("muhur_kirildi", 0) == kir0 + 1, "vurus %d" % m.vurus)
	_dogrula("kirilinca isinma sifirlandi", m.isinma == 0.0 and not m.isinmis)
	# f) isinmamis muhur yine 3 vurus ister (ruh 1 m'den uzak ama isikta)
	var m2: Muhur = o.mahzen.muhurler[0][1]
	o.ruhlar[0].u = m2.u + d.odak_mesafesi + 0.1
	o.ruhlar[0].v = m2.v
	s.u = m2.u - 0.8
	s.v = m2.v
	_kos(o, 0.5)
	for i in 2:
		_bas(o, 0, "a")
		_kos(o, 0.4)
	_dogrula("1 m disindaki dar isik isitmaz; 2 vurusta kirilmaz", m2.aydinlik and m2.isinma == 0.0 and m2.vurus == 2
			and not m2.kirik, "aydinlik %s, vurus %d" % [m2.aydinlik, m2.vurus])
	_bas(o, 0, "a")
	_kos(o, DT)
	_dogrula("isinmamis muhur 3. vurusta kirildi", m2.kirik)
	_kapat(o)

	# c) R2 ile isigi buyutunce sogur; d) R2 basiliyken hic isinmaz (ayri tur: buyuk isik golemi uyandirir)
	o = _oyun()
	_oyuna_gec(o)
	d = o.denge
	m = o.mahzen.muhurler[0][0]
	_ruh_yerle(o, 1, Vector2(8.0, 8.0), 1)
	_odak_kur(o, 0, m)
	_kos(o, d.odak_isinma_suresi + 0.1)
	var sogu0: int = sayac.get("muhur_sogudu", 0)
	_dogrula("(R2 oncesi) isindi", m.isinmis)
	o.girdiler[1]._bas["r2"] = true
	_kos(o, d.odak_soguma_suresi + 0.1)
	_dogrula("R2 ile isik buyuyunce sogudu", not m.isinmis and sayac.get("muhur_sogudu", 0) == sogu0 + 1)
	_kos(o, 1.5)
	_dogrula("R2 basiliyken isinmaz", m.isinma == 0.0 and not m.isinmis, "isinma %.2f, yaricap %.1f"
			% [m.isinma, o.ruhlar[0].yaricap])
	_kapat(o)

	# g) rakip muhur isinmaz: ruh rakip odada rakip muhrun ustunde dar isikla
	o = _oyun()
	_oyuna_gec(o)
	d = o.denge
	var rm: Muhur = o.mahzen.muhurler[1][0]
	var km: Muhur = o.mahzen.muhurler[0][0]
	o.ruhlar[0].u = rm.u
	o.ruhlar[0].v = rm.v + 0.4
	o.ruhlar[0].oda = 1
	_ruh_yerle(o, 1, Vector2(8.0, 8.0), 0)        # kirmizi ruh mavi odada (mavi muhurlerden uzak olsun)
	var kuz := _uzak_yer(o, 0, km)
	o.ruhlar[1].u = kuz.x
	o.ruhlar[1].v = kuz.y
	_kos(o, d.odak_isinma_suresi + 0.5)
	_dogrula("rakip odadaki ruh rakip muhru isitmaz", rm.aydinlik and rm.isinma == 0.0 and not rm.isinmis,
			"aydinlik %s, isinma %.2f" % [rm.aydinlik, rm.isinma])
	# kirmizi ruh mavi odada mavi muhrun ustunde: mavi muhur isinmaz
	o.ruhlar[1].u = km.u
	o.ruhlar[1].v = km.v + 0.4
	_kos(o, d.odak_isinma_suresi + 0.5)
	_dogrula("rakip ruh senin muhrunu isitmaz", km.aydinlik and km.isinma == 0.0, "isinma %.2f" % km.isinma)
	_kapat(o)
