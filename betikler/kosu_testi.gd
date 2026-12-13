extends SceneTree

# Hayat Kosusu testi (kolsuz, sahne uzerinde, sahte girdiyle). Calistirma:
#   Godot --headless --path . --script res://betikler/kosu_testi.gd
# Not: gercek kolun hissi, "yem" oyununun eglencesi ve tarayici performansi olculemez; yalnizca kurallar,
# sayilar ve botlarla tamamlanabilirlik.

const DT := 1.0 / 60.0
const SINYALLER := ["geri_sayim_degisti", "tur_basladi", "zipladi", "atildi", "tuzak_uyari", "tuzak_calisti",
		"tuzak_bosa_gitti", "tuzak_isabet", "tuzak_hazir", "kosucu_oldu", "yeniden_dogdu", "checkpoint",
		"yardim_kilit", "yardim_yakaladi", "catal_secildi", "kosucu_bitirdi", "takim_kazandi", "tur_bitti",
		"duraklatildi_degisti", "atilma_kenarda", "kil_payi", "ruh_hamlesi", "ruh_yari_degisti", "kandirma_odulu"]
const T := KosuTuzak.Tur

class KayitliGirdi extends Girdi:
	var _bas := {}
	var _yeni := {}
	var _y := Vector2.ZERO
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return _y
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return v
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true
	func bas(ad: String) -> void:
		_yeni[ad] = true

var hata := 0
var toplam := {}
var kayit: Array = []

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _oyun() -> Node:
	var o: Node = load("res://sahneler/hayat_kosusu.tscn").instantiate()
	o.denge = load("res://betikler/kosu_denge.tres").duplicate()
	root.add_child(o)
	o.set_process(false)
	o.get_node("Yari0/Karakterler").set_process(false)
	o.get_node("Yari1/Karakterler").set_process(false)
	o.get_node("Arayuz/Gosterge").set_process(false)
	for i in 4:
		o.girdiler[i] = KayitliGirdi.new(i)
	o.sahte_kollar = []
	o.tur_sifirla()
	kayit = []
	for ad in SINYALLER:
		o.connect(ad, _sinyal.bind(ad))
	return o

func _bitir(o: Node) -> void:
	o.queue_free()

func _sinyal(a = null, b = null, c = null, d = null) -> void:
	var args := [a, b, c, d].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	toplam[ad] = toplam.get(ad, 0) + 1
	kayit.append([ad, args])

func _kayitlar(ad: String) -> Array:
	return kayit.filter(func(k): return k[0] == ad).map(func(k): return k[1])

func _kos(o: Node, sure: float, kosul := Callable()) -> bool:
	for i in int(round(sure / DT)):
		o._process(DT)
		if kosul.is_valid() and kosul.call():
			return true
	return false

func _yarisa(o: Node) -> void:
	var n := 0
	while o.faz == "geri_sayim" and n < 1000:
		o._process(DT)
		n += 1

func _g(o: Node, i: int) -> KayitliGirdi:
	return o.girdiler[i]

func _koy(o: Node, t: int, u: float, v: float) -> void:
	var k: KosuKosucu = o.kosucular[t]
	k.yerlestir(u, v)
	k.kaya = o.parkur.zemin_bul(t, u, v, o.zaman)
	k.son_kaya = k.kaya
	k.cp = o.parkur.cp_sirasi_v(v)
	k.durum = "bekle"
	o._kamera(0.0)

func _tuzak_bul(o: Node, tur: int, n := 0) -> int:
	var say := 0
	for i in o.parkur.tuzaklar[0].size():
		var tz: KosuTuzak = o.parkur.tuzaklar[0][i]
		if tz.tur == tur and tz.grup < 0:
			if say == n:
				return i
			say += 1
	return -1

func _botlar(o: Node, kosucu: String, tuzakci: String, tohum := 1) -> void:
	for i in 4:
		o.girdiler[i] = KosuBot.new(o, i, kosucu if i % 2 == 1 else tuzakci, tohum)

func _ileri(o: Node, t: int) -> void:
	_g(o, t * 2 + 1)._y = KosuKosucu.cubuk(Vector2(0.0, 1.0))

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _calis() -> void:
	print("Hayat Kosusu testi")
	_t_seritler()
	_t_hareket()
	_t_olum()
	_t_tuzaklar()
	_t_tuzakci()
	_t_catal()
	_t_kandirma()
	_t_yardim()
	_t_parkur()
	_t_ekran()
	_t_ruh()
	_t_botlar()
	_t_puan()
	_t_sure_ve_duraklatma()
	_t_dayaniklilik()
	print("-- sinyaller")
	for ad in SINYALLER:
		_dogrula("sinyal %s" % ad, toplam.get(ad, 0) > 0, "%d kez" % toplam.get(ad, 0))
	if hata == 0:
		print("TUM TESTLER GECTI")
	else:
		print("%d HATA" % hata)
	quit(0 if hata == 0 else 1)

# --- 1. iki kopru birebir ayni (capraz eslesme) ---
func _t_seritler() -> void:
	print("-- seritler")
	var o := _oyun()
	var p: KosuParkur = o.parkur
	var ayni := true
	for i in p.kayalar.size():
		var a := p.kaya_kutu(0, i, 1.7)
		var b := p.kaya_kutu(1, i, 1.7)
		if not a.position.is_equal_approx(b.position - Vector2(p.serit_u(1) - p.serit_u(0), 0.0)) or not a.size.is_equal_approx(b.size):
			ayni = false
	for i in p.tuzaklar[0].size():
		var t0: KosuTuzak = p.tuzaklar[0][i]
		var t1: KosuTuzak = p.tuzaklar[1][i]
		var d0 := p.dugme_yeri(0, i) - Vector3(p.serit_u(0), 0, 0)
		var d1 := p.dugme_yeri(1, i) - Vector3(p.serit_u(1), 0, 0)
		if t0.tur != t1.tur or not d0.is_equal_approx(d1) or t0.kaya != t1.kaya:
			ayni = false
	_dogrula("iki kopru birebir ayni (kaya, tuzak, dugme)", ayni, "%d kaya, %d tuzak / serit" % [p.kayalar.size(), p.tuzaklar[0].size()])
	var turler := [0, 0, 0, 0]
	for tz: KosuTuzak in p.tuzaklar[0]:
		turler[tz.tur] += 1
	_dogrula("dort tuzak turu da parkurda", turler.min() > 0, "dusen %d, kutuk %d, alev %d, ruzgar %d" % turler)
	_dogrula("checkpoint sayisi 4 (+ baslangic)", p.cpler.size() == 5, "%d" % (p.cpler.size() - 1))
	_dogrula("catal sayisi >= 3", p.catallar.size() >= 3, "%d" % p.catallar.size())
	_dogrula("parkur uzunlugu 238,2 m (Ali karari 10: tuzaksiz ekstra kaya yok)", absf(p.bitis_v - 238.2) < 0.15, "%.2f m" % p.bitis_v)
	# Ali karari 8: serit basina ~14 tuzak (12-16), dort cesit, oran yaklasik 10/5/8/5'in yarisi
	var toplam: int = p.tuzaklar[0].size()
	_dogrula("serit basina tuzak 12-16 (Ali karari: ~14)", toplam >= 12 and toplam <= 16, "%d" % toplam)
	_dogrula("tuzak dagilimi dusen 4-6, kutuk 2-3, alev 3-5, ruzgar 2-3 (28'in yarisi civari)",
			turler[0] >= 4 and turler[0] <= 6 and turler[1] >= 2 and turler[1] <= 3 and turler[2] >= 3 and turler[2] <= 5
			and turler[3] >= 2 and turler[3] <= 3, "dusen %d, kutuk %d, alev %d, ruzgar %d" % turler)
	var bolum_tuzak := [0, 0, 0, 0, 0]
	for tz: KosuTuzak in p.tuzaklar[0]:
		var kv: float = (float(p.kayalar[tz.kaya]["v0"]) + float(p.kayalar[tz.kaya]["v1"])) * 0.5
		var bi := 0
		while bi < p.bolum_sinirlari.size() and kv > float(p.bolum_sinirlari[bi]):
			bi += 1
		bolum_tuzak[mini(bi, 4)] += 1
	var bolum_tuzak_ok := true
	for bt in bolum_tuzak:
		if bt < 1:
			bolum_tuzak_ok = false
	_dogrula("her bolumde en az 1 tuzak; 1. bolum ogretici (en cok 3, bolum 2'den fazla degil)",
			bolum_tuzak_ok and bolum_tuzak[0] <= 3 and bolum_tuzak[0] <= bolum_tuzak[1], str(bolum_tuzak))
	_dogrula("her catalda iki dugme, ayni tur, ortak grup", _catal_tutarli(p))
	_bitir(o)

# Her catal grubunda tam iki dugme, ayni tur, farkli kol (parkur esitligi: iki kopru ayni zaten ayrica kontrol ediliyor)
func _catal_tutarli(p: KosuParkur) -> bool:
	for c in p.catallar:
		var uyeler := []
		for tz: KosuTuzak in p.tuzaklar[0]:
			if tz.grup == int(c["grup"]):
				uyeler.append(tz)
		if uyeler.size() != 2 or uyeler[0].tur != uyeler[1].tur or uyeler[0].kol == uyeler[1].kol:
			return false
	return true

# --- 2. kosu, ziplama, atilma ---
func _t_hareket() -> void:
	print("-- hareket")
	var o := _oyun()
	var d: KosuDenge = o.denge
	_yarisa(o)
	var k: KosuKosucu = o.kosucular[0]
	_koy(o, 0, o.parkur.serit_u(0), -30.0)
	_ileri(o, 0)
	var v0 := k.v
	_kos(o, 1.0)
	var hiz := (k.v - v0) / 1.0
	_dogrula("kosu hizi ~6 m/sn", absf(hiz - d.kosu_hizi) < 0.1, "%.2f m/sn" % hiz)
	# ziplama: yukseklik ve mesafe
	v0 = k.v
	_g(o, 1).bas("a")
	var en_z := 0.0
	var n := 0
	o._process(DT)
	while not k.yerde and n < 200:
		o._process(DT)
		en_z = maxf(en_z, k.z)
		n += 1
	var mesafe := k.v - v0
	_dogrula("ziplama yuksekligi ~1,3 m", absf(en_z - d.ziplama_yuksekligi) < 0.06, "%.2f m" % en_z)
	_dogrula("ziplama mesafesi ~3,4 m", absf(mesafe - d.ziplama_mesafesi) < 0.25, "%.2f m, %.2f sn" % [mesafe, (n + 1) * DT])
	# havada yon kontrolu
	_g(o, 1).bas("a")
	o._process(DT)
	_g(o, 1)._y = KosuKosucu.cubuk(Vector2(1.0, 0.0))
	var u0 := k.u
	_kos(o, 0.2)
	_dogrula("havada yon kontrolu var", k.u - u0 > 0.8, "0,2 sn'de %.2f m yana" % (k.u - u0))
	_kos(o, 1.0)
	_koy(o, 0, o.parkur.serit_u(0), -30.0)
	_ileri(o, 0)
	_kos(o, 0.2)
	# atilma: mesafe ve bekleme
	v0 = k.v
	_g(o, 1).bas("b")
	_kos(o, d.atilma_suresi + DT * 0.5)
	var at := k.v - v0 - d.kosu_hizi * DT * 0.5
	_dogrula("atilma ~3 m", absf(at - d.atilma_mesafesi) < 0.25, "%.2f m / %.2f sn" % [at, d.atilma_suresi])
	var say := _kayitlar("atildi").size()
	_g(o, 1).bas("b")
	_kos(o, 0.5)
	_dogrula("atilma beklemesinde ikinci atilma yok", _kayitlar("atildi").size() == say)
	_kos(o, d.atilma_beklemesi - 0.5 - d.atilma_suresi + 0.05)
	_g(o, 1).bas("b")
	_kos(o, DT)
	_dogrula("1,5 sn sonra atilma yeniden var", _kayitlar("atildi").size() == say + 1)
	# havada bir kez
	_kos(o, 2.0)
	_koy(o, 0, o.parkur.serit_u(0), -30.0)
	_ileri(o, 0)
	_kos(o, 0.2)
	_g(o, 1).bas("a")
	_kos(o, 0.1)
	_g(o, 1).bas("b")
	_kos(o, 0.05)
	var hava1 := _kayitlar("atildi").size()
	_kos(o, d.atilma_beklemesi + 0.02)
	var havada_mi := not k.yerde
	_g(o, 1).bas("b")
	_kos(o, DT)
	_dogrula("havada atilma bir kez", hava1 == say + 2 and (not havada_mi or _kayitlar("atildi").size() == hava1),
			"havada kaldi mi %s" % str(havada_mi))
	_bitir(o)

# --- 3. bosluga dusme, olum, yeniden dogma ---
func _t_olum() -> void:
	print("-- olum ve yeniden dogma")
	var o := _oyun()
	var d: KosuDenge = o.denge
	var p: KosuParkur = o.parkur
	_yarisa(o)
	var k: KosuKosucu = o.kosucular[0]
	# ilk kayanin sonundan ileri yuru (ziplamadan): dusmeli
	var ilk: Dictionary = p.kayalar[p.sonraki_kaya(0.0)]
	_koy(o, 0, p.serit_u(0), float(ilk["v1"]) - 0.3)
	_ileri(o, 0)
	var t0: float = o.zaman
	_kos(o, 1.0, func(): return k.durum == "dusus")
	var dusus_t: float = o.zaman
	_g(o, 1)._y = Vector2.ZERO
	_kos(o, 3.0, func(): return k.durum == "olu")
	var olum_t: float = o.zaman
	_dogrula("bosluga dusus -> olum ~0,8 sn", absf(olum_t - dusus_t - d.dusus_suresi) < 0.05, "%.2f sn" % (olum_t - dusus_t))
	var ol := _kayitlar("kosucu_oldu")
	_dogrula("olum sinyali ve nedeni", ol.size() == 1 and ol[0][1] == "bosluk", str(ol))
	_dogrula("olum sayaci 1", k.olum_sayisi == 1)
	_dogrula("hayalet izi olunen yerde", not k.hayalet.is_empty() and absf(float(k.hayalet["v"]) - k.v) < 3.0)
	_kos(o, 3.0, func(): return k.durum == "bekle")
	var dogma_t: float = o.zaman
	_dogrula("yeniden dogma ~1 sn", absf(dogma_t - olum_t - d.olum_suresi) < 0.05, "%.2f sn" % (dogma_t - olum_t))
	var y := p.cp_yeri(0, 0)
	_dogrula("baslangic checkpoint'inde dogdu", Vector2(k.u, k.v).distance_to(y) < 0.05)
	_dogrula("dogunca dokunulmazlik ~1 sn", absf(k.dokunulmaz_kalan - d.dokunulmazlik) < 0.05, "%.2f" % k.dokunulmaz_kalan)
	_dogrula("yeniden_dogdu sinyali", _kayitlar("yeniden_dogdu").size() == 1)
	# son checkpoint'te dogar
	var cp2: Dictionary = p.kayalar[p.cpler[2]]
	_koy(o, 0, p.serit_u(0), float(cp2["v1"]) + 3.0)
	k.cp = 2
	k.oldur(o.zaman, d, "test")
	_kos(o, 4.0, func(): return k.durum == "bekle")
	_dogrula("son checkpoint'te (2.) yeniden dogar", Vector2(k.u, k.v).distance_to(p.cp_yeri(0, 2)) < 0.05,
			"v %.1f, cp v %.1f" % [k.v, p.cp_yeri(0, 2).y])
	# dokunulmazlik alevden korur
	var ai := _tuzak_bul(o, T.ALEV)
	var tz: KosuTuzak = p.tuzaklar[0][ai]
	var c := p.kaya_merkez(0, tz.kaya, o.zaman)
	_koy(o, 0, c.x, c.y)
	k.dokunulmaz_kalan = d.alev_uyari + d.alev_etki + 0.5     # uyari + etki boyunca dokunulmaz (uyari denge degerinden)
	tz.bas(0)
	var olum := k.olum_sayisi
	_kos(o, d.alev_uyari + 0.4)
	_dogrula("dokunulmazken alev oldurmez", k.olum_sayisi == olum)
	_kos(o, d.alev_etki)
	_bitir(o)

# --- 4. dort tuzak: uyari, etki, bekleme, kacis, beklemede gecis ---
func _tuzak_kur(o: Node, tur: int, n := 0) -> Array:
	var p: KosuParkur = o.parkur
	var ti := _tuzak_bul(o, tur, n)
	var tz: KosuTuzak = p.tuzaklar[0][ti]
	var c := p.kaya_merkez(0, tz.kaya, o.zaman)
	return [ti, tz, c]

func _bas_ile(o: Node, ti: int) -> void:
	var dy: Vector3 = o.parkur.dugme_yeri(0, ti)
	o.tuzakcilar[1].oda = 0
	o.tuzakcilar[1].u = dy.x - 0.5
	o.tuzakcilar[1].v = dy.y
	_g(o, 2).bas("a")
	o._process(DT)

func _t_tuzaklar() -> void:
	print("-- tuzaklar")
	var d: KosuDenge
	for tur in [T.DUSEN, T.KUTUK, T.ALEV, T.RUZGAR]:
		var o := _oyun()
		d = o.denge
		_yarisa(o)
		var p: KosuParkur = o.parkur
		var k: KosuKosucu = o.kosucular[0]
		var ad: String = KosuTuzak.AD[tur]
		var r := _tuzak_kur(o, tur)
		var ti: int = r[0]
		var tz: KosuTuzak = r[1]
		var c: Vector2 = r[2]
		# a) ustunde duran kosucu: uyari suresi, etki
		_koy(o, 0, c.x - (0.0 if tur != T.KUTUK else 0.0), c.y)
		_bas_ile(o, ti)
		_dogrula("%s: basinca uyari" % ad, tz.durum == "uyari" and _kayitlar("tuzak_uyari").size() == 1)
		var t0: float = o.zaman - DT
		var olum0 := k.olum_sayisi
		_kos(o, 2.0, func(): return tz.durum == "etkin")
		var uyari: float = o.zaman - t0
		_dogrula("%s: uyari suresi %.2f" % [ad, d.uyari(tur)], absf(uyari - d.uyari(tur)) < 0.04, "%.2f sn" % uyari)
		var e0: float = o.zaman
		_kos(o, 6.0, func(): return tz.durum == "bekleme")
		var b0: float = o.zaman
		_dogrula("%s: etki suresi %.2f" % [ad, d.etki(tur)], absf(b0 - e0 - d.etki(tur)) < 0.04, "%.2f sn" % (b0 - e0))
		_kos(o, 1.6)
		var etki_ok := false
		match tur:
			T.DUSEN, T.ALEV:
				etki_ok = k.olum_sayisi == olum0 + 1
			T.KUTUK, T.RUZGAR:
				etki_ok = _kayitlar("tuzak_isabet").size() == 1
		var ol := _kayitlar("kosucu_oldu")
		_dogrula("%s: ustundeki kosucuyu etkiler" % ad, etki_ok, "olum %d, isabet %d, neden %s" % [k.olum_sayisi - olum0,
				_kayitlar("tuzak_isabet").size(), str(ol.map(func(x): return x[1]))])
		_dogrula("%s: tuzak_calisti basani bildirir" % ad, _kayitlar("tuzak_calisti").size() == 1 and _kayitlar("tuzak_calisti")[0][2] == 1)
		# bekleme: etki bittikten sonra 4 sn, basilamaz
		_dogrula("%s: beklemede basilamaz" % ad, tz.durum == "bekleme" and not p.basilabilir(0, ti))
		_kos(o, 8.0, func(): return tz.durum == "hazir")
		_dogrula("%s: bekleme ~%.1f sn" % [ad, d.tuzak_beklemesi], absf(o.zaman - b0 - d.tuzak_beklemesi) < 0.05,
				"%.2f sn, tuzak_hazir %d" % [o.zaman - b0, _kayitlar("tuzak_hazir").size()])
		_kos(o, 3.0, func(): return k.durum == "bekle" and k.dokunulmaz_kalan <= 0.0)
		# b) uyarida kacis: ustunde dururken basilir, kosucu ileri kacar
		var kv1: float = p.kayalar[tz.kaya]["v1"]
		var sonraki: int = p.sonraki_kaya(kv1 - 0.01)
		_koy(o, 0, c.x, kv1 - 1.4)
		k.dokunulmaz_kalan = 0.0
		var olum1 := k.olum_sayisi
		var isabet1 := _kayitlar("tuzak_isabet").size()
		_bas_ile(o, ti)
		# tepki suresi 0,15 sn, sonra ziplayip sonraki kayaya kac
		_kos(o, 0.15)
		var sc := p.kaya_merkez(0, sonraki, o.zaman)
		_g(o, 1)._y = KosuKosucu.cubuk(Vector2(clampf(sc.x - k.u, -0.4, 0.4), 1.0).normalized())
		_kos(o, 0.08)
		_g(o, 1).bas("a")
		_kos(o, 0.1)
		_kos(o, 1.5, func(): return k.yerde)
		_g(o, 1)._y = Vector2.ZERO
		_kos(o, d.uyari(tur) + d.etki(tur) + 0.4)
		var kacti := k.olum_sayisi == olum1 and _kayitlar("tuzak_isabet").size() == isabet1
		_dogrula("%s: uyari icinde kacilabilir" % ad, kacti, "kaya %d, durum %s, v %.1f" % [k.kaya, k.durum, k.v])
		_dogrula("%s: bosa gitti sinyali" % ad, _kayitlar("tuzak_bosa_gitti").size() >= 1)
		# c) beklemede gecis guvenli
		_kos(o, 2.0, func(): return tz.durum == "bekleme")
		var onceki: int = p.zemin_bul(0, c.x, float(p.kayalar[tz.kaya]["v0"]) - 1.0, o.zaman)
		_koy(o, 0, c.x, float(p.kayalar[tz.kaya]["v0"]) + 0.4)
		var olum2 := k.olum_sayisi
		_bas_ile(o, ti)
		_kos(o, 1.5)
		_dogrula("%s: beklemedeyken uzerinden gecmek guvenli" % ad, k.olum_sayisi == olum2 and tz.durum == "bekleme"
				and _kayitlar("tuzak_uyari").size() == 2, "onceki kaya %d" % onceki)
		_bitir(o)

# --- 5. tuzakci: yalnizca rakibin koprusu, menzil ---
func _t_tuzakci() -> void:
	print("-- tuzakci (capraz eslesme, menzil)")
	var o := _oyun()
	o.tuzakci_kadraj = false
	var d: KosuDenge = o.denge
	var p: KosuParkur = o.parkur
	_yarisa(o)
	var ti := _tuzak_bul(o, T.DUSEN)
	# mavi tuzakci (t 0) kendi esinin (serit 0) dugmesine basamaz
	o.tuzakcilar[0].oda = 0
	var dy := p.dugme_yeri(0, ti)
	o.tuzakcilar[0].u = dy.x - 0.5
	o.tuzakcilar[0].v = dy.y
	_g(o, 0).bas("a")
	o._process(DT)
	_dogrula("kendi esinin koprusundeki dugmeye basamaz", p.tuzaklar[0][ti].durum == "hazir")
	# rakibin (serit 1) dugmesine basabilir
	o.tuzakcilar[0].oda = 1
	var dy1 := p.dugme_yeri(1, ti)
	o.tuzakcilar[0].u = dy1.x - (d.basma_menzili + 0.15)
	o.tuzakcilar[0].v = dy1.y
	_g(o, 0).bas("a")
	o._process(DT)
	o.tuzakcilar[0].u = dy1.x - (d.basma_menzili + 0.15)
	_dogrula("menzil disinda (%.2f m) basamaz" % (d.basma_menzili + 0.15), p.tuzaklar[1][ti].durum == "hazir")
	o.tuzakcilar[0].u = dy1.x - (d.basma_menzili - 0.15)
	o.tuzakcilar[0].v = dy1.y
	_g(o, 0).bas("a")
	o._process(DT)
	_dogrula("menzil icinde rakibin dugmesine basar", p.tuzaklar[1][ti].durum == "uyari")
	var cal := _kayitlar("tuzak_uyari")
	_dogrula("capraz: mavi sovalye kirmizi kadinin koprusune (serit 1) tuzak kurar", cal.size() == 1 and cal[0][0] == 1)
	# ucus hizi
	var tc: KosuTuzakci = o.tuzakcilar[1]
	tc.u = p.serit_u(tc.oda)
	tc.v = 10.0
	var u0 := Vector2(tc.u, tc.v)
	_g(o, 2)._y = KosuKosucu.cubuk(Vector2(0.0, 1.0))
	_kos(o, 0.5)
	_g(o, 2)._y = Vector2.ZERO
	_dogrula("tuzakci ucus hizi (denge: %.0f m/sn), aninda" % d.ucus_hizi, absf(Vector2(tc.u, tc.v).distance_to(u0) / 0.5 - d.ucus_hizi) < 0.6,
			"%.1f m/sn" % (Vector2(tc.u, tc.v).distance_to(u0) / 0.5))
	# oyunda tuzakci kadrajdan cikamaz
	o.tuzakci_kadraj = true
	_g(o, 2)._y = KosuKosucu.cubuk(Vector2(0.0, 1.0))
	_kos(o, 3.0)
	_g(o, 2)._y = KosuKosucu.cubuk(Vector2(-1.0, 0.0))
	_kos(o, 2.0)
	_dogrula("tuzakci kadrajdan cikamaz", o.ekranda(tc.oda, tc.u, tc.v, tc.z, 0.0), "ekran %s" % str(o.ekran(tc.oda, tc.u, tc.v, tc.z)))
	_g(o, 2)._y = Vector2.ZERO
	_bitir(o)

# --- 6. catal yol ---
func _t_catal() -> void:
	print("-- catal yol")
	var o := _oyun()
	o.tuzakci_kadraj = false
	var p: KosuParkur = o.parkur
	_yarisa(o)
	var cat: Dictionary = p.catallar[0]
	var sol: KosuTuzak = p.tuzagi(0, cat["sol"])
	var sag: KosuTuzak = p.tuzagi(0, cat["sag"])
	var ds := p.dugme_yeri(0, sol.sira)
	var dg := p.dugme_yeri(0, sag.sira)
	_dogrula("catal dugmeleri yan yana", Vector2(ds.x, ds.y).distance_to(Vector2(dg.x, dg.y)) < 2.0,
			"%.1f m" % Vector2(ds.x, ds.y).distance_to(Vector2(dg.x, dg.y)))
	o.tuzakcilar[1].u = ds.x - 0.4
	o.tuzakcilar[1].v = ds.y
	_g(o, 2).bas("a")
	o._process(DT)
	_dogrula("yalnizca secilen kol calisir", sol.durum == "uyari" and sag.durum != "uyari" and sag.durum != "etkin")
	o.tuzakcilar[1].u = dg.x + 0.4
	_g(o, 2).bas("a")
	o._process(DT)
	_dogrula("ortak bekleme: obur kol basilamaz", sag.durum != "uyari" and not p.basilabilir(0, sag.sira))
	_kos(o, 12.0, func(): return sol.durum == "hazir" and sag.durum == "hazir")
	_dogrula("bekleme bitince iki kol da hazir", p.basilabilir(0, sol.sira) and p.basilabilir(0, sag.sira), "t %.1f" % o.zaman)
	# kosucu sag kola basinca catal_secildi
	var sr := p.kaya_merkez(0, cat["sag"], o.zaman)
	_koy(o, 0, sr.x, float(cat["v0"]) + 0.3)
	_kos(o, 0.05)
	var cs := _kayitlar("catal_secildi")
	_dogrula("catal_secildi (serit 0, sag)", cs.size() == 1 and cs[0][0] == 0 and cs[0][1] == "sag", str(cs))
	# sol kol tuzagi sag koldaki kosucuyu etkilemez
	o.tuzakcilar[1].u = ds.x - 0.4
	o.tuzakcilar[1].v = ds.y
	_g(o, 2).bas("a")
	o._process(DT)
	var olum: int = o.kosucular[0].olum_sayisi
	_kos(o, 2.0)
	_dogrula("sol kol cokerken sag koldaki kosucu guvende", o.kosucular[0].olum_sayisi == olum and o.kosucular[0].canli())
	_bitir(o)

# --- 6b. kandirma odulu (13 Aralik, Emre karari; sayilar varsayim) ---
# Bosa giden tuzak + kosucu kayaya <= kandirma_mesafesi: kosucu kisa +hiz, tuzak uzun bekler (catalda ortak).
func _kandirma_bekle(o: Node, tz: KosuTuzak) -> float:
	_kos(o, 4.0, func(): return tz.durum == "bekleme")
	return o.zaman

func _t_kandirma() -> void:
	print("-- kandirma odulu")
	# a) kosucu tuzagin kayasinda ama dokunulmaz (ruh alevi etkilemez): tuzak bosa gider, odul verilir
	var o := _oyun()
	var d: KosuDenge = o.denge
	var p: KosuParkur = o.parkur
	_yarisa(o)
	var r := _tuzak_kur(o, T.ALEV)
	var ti: int = r[0]
	var tz: KosuTuzak = r[1]
	var c: Vector2 = r[2]
	var k: KosuKosucu = o.kosucular[0]
	_koy(o, 0, c.x, c.y)
	k.dokunulmaz_kalan = 20.0
	_bas_ile(o, ti)
	var b0 := _kandirma_bekle(o, tz)
	var ko := _kayitlar("kandirma_odulu")
	_dogrula("kandirma: bosa giden tuzakta odul (takim 0)", _kayitlar("tuzak_bosa_gitti").size() == 1
			and ko.size() == 1 and ko[0][0] == 0, str(ko))
	_dogrula("kandirma: hiz suresi %.1f sn" % d.kandirma_hiz_suresi,
			absf(k.hiz_odulu_kalan - d.kandirma_hiz_suresi) < 0.03, "%.2f" % k.hiz_odulu_kalan)
	_dogrula("kandirma: tuzak beklemesi %.1f sn'ye uzar" % d.kandirma_beklemesi,
			absf(tz.bekleme_kalan - d.kandirma_beklemesi) < 0.03, "%.2f" % tz.bekleme_kalan)
	_dogrula("kandirma: kosucu kolu titrer", o.titresim.tek_kayit.any(func(x): return x[0] == 1 and x[1] == "kandirma"))
	# hiz: bir kare ileri kosu
	_ileri(o, 0)
	o._process(DT)
	var hz := k.hiz.length()
	_dogrula("kandirma: kosu hizi +%%%d" % roundi(d.kandirma_hiz_orani * 100.0),
			absf(hz - d.kosu_hizi * (1.0 + d.kandirma_hiz_orani)) < 0.05, "%.2f m/sn" % hz)
	_g(o, 1)._y = Vector2.ZERO
	_kos(o, d.kandirma_hiz_suresi + 0.1)
	_ileri(o, 0)
	o._process(DT)
	hz = k.hiz.length()
	_g(o, 1)._y = Vector2.ZERO
	_dogrula("kandirma: hiz suresi bitince normal hiz", k.hiz_odulu_kalan <= 0.0 and absf(hz - d.kosu_hizi) < 0.05,
			"%.2f m/sn" % hz)
	_kos(o, 9.0, func(): return tz.durum == "hazir")
	_dogrula("kandirma: dugme ~%.1f sn bekler (normal %.1f)" % [d.kandirma_beklemesi, d.tuzak_beklemesi],
			absf(o.zaman - b0 - d.kandirma_beklemesi) < 0.05, "%.2f sn" % (o.zaman - b0))
	_bitir(o)

	# b) kosucu yakin BASKA bir kayada (0 < mesafe <= kandirma_mesafesi): odul verilir
	o = _oyun()
	d = o.denge
	p = o.parkur
	_yarisa(o)
	r = _tuzak_kur(o, T.ALEV)
	ti = r[0]
	tz = r[1]
	k = o.kosucular[0]
	var komsu := -1
	for i in p.kayalar.size():
		if i == tz.kaya or p.kayalar[i]["tip"] != "kaya":
			continue
		var m: float = o._kayaya_uzaklik(0, tz.kaya, p.kaya_merkez(0, i, o.zaman))
		if m > 0.5 and m <= d.kandirma_mesafesi - 0.5:
			komsu = i
			break
	if komsu < 0:
		_dogrula("kandirma: yakin komsu kaya bulundu", false)
	else:
		var kc := p.kaya_merkez(0, komsu, o.zaman)
		_koy(o, 0, kc.x, kc.y)
		k.dokunulmaz_kalan = 20.0
		var mes: float = o._kayaya_uzaklik(0, tz.kaya, Vector2(k.u, k.v))
		_bas_ile(o, ti)
		_kandirma_bekle(o, tz)
		_dogrula("kandirma: %.1f m'deki kosucuya da odul" % mes, _kayitlar("kandirma_odulu").size() == 1
				and k.hiz_odulu_kalan > 0.0)
	_bitir(o)

	# c) kandirma_mesafesi disinda: odul yok, normal bekleme
	o = _oyun()
	d = o.denge
	p = o.parkur
	_yarisa(o)
	k = o.kosucular[0]
	r = _tuzak_kur(o, T.ALEV)
	var ti2: int = r[0]
	var tz2: KosuTuzak = r[1]
	# tuzagin gerisinde, mesafenin biraz disinda bir kaya (kamera kosucuyu izler; dugme gorunur kalsin)
	var uzak := -1
	for i in p.kayalar.size():
		if p.kayalar[i]["tip"] != "kaya" or float(p.kayalar[i]["v1"]) > float(p.kayalar[tz2.kaya]["v0"]):
			continue
		var m2: float = o._kayaya_uzaklik(0, tz2.kaya, p.kaya_merkez(0, i, o.zaman))
		if m2 > d.kandirma_mesafesi + 0.5 and m2 < d.kandirma_mesafesi + 8.0:
			uzak = i
	if uzak < 0:
		_dogrula("kandirma: uzak kaya bulundu", false)
	else:
		var uc := p.kaya_merkez(0, uzak, o.zaman)
		_koy(o, 0, uc.x, uc.y)
		k.dokunulmaz_kalan = 20.0
		var mes2: float = o._kayaya_uzaklik(0, tz2.kaya, Vector2(k.u, k.v))
		_bas_ile(o, ti2)
		_kandirma_bekle(o, tz2)
		_dogrula("kandirma: %.1f m uzaktaki kosucuya odul yok" % mes2, _kayitlar("tuzak_bosa_gitti").size() == 1
				and _kayitlar("kandirma_odulu").is_empty() and k.hiz_odulu_kalan <= 0.0)
		_dogrula("kandirma: odulsuz tuzak normal %.1f sn bekler" % d.tuzak_beklemesi,
				absf(tz2.bekleme_kalan - d.tuzak_beklemesi) < 0.03, "%.2f" % tz2.bekleme_kalan)
	_bitir(o)

	# d) catal: odul ortak beklemeyi iki kola da uzatir
	o = _oyun()
	d = o.denge
	p = o.parkur
	_yarisa(o)
	var cat: Dictionary = p.catallar[0]
	var sol: KosuTuzak = p.tuzagi(0, cat["sol"])
	var sag: KosuTuzak = p.tuzagi(0, cat["sag"])
	k = o.kosucular[0]
	var sc := p.kaya_merkez(0, cat["sag"], o.zaman)
	_koy(o, 0, sc.x, sc.y)
	k.dokunulmaz_kalan = 20.0
	_bas_ile(o, sol.sira)
	_kandirma_bekle(o, sol)
	_dogrula("kandirma catal: odul verildi", _kayitlar("kandirma_odulu").size() == 1, "mesafe %.1f m"
			% o._kayaya_uzaklik(0, sol.kaya, Vector2(k.u, k.v)))
	_dogrula("kandirma catal: iki kol da %.1f sn bekler" % d.kandirma_beklemesi,
			absf(sol.bekleme_kalan - d.kandirma_beklemesi) < 0.03 and absf(sag.bekleme_kalan - d.kandirma_beklemesi) < 0.03
			and not p.basilabilir(0, sag.sira), "sol %.2f, sag %.2f" % [sol.bekleme_kalan, sag.bekleme_kalan])
	_bitir(o)

# --- 7. yardim: kilit ve yakalama ---
func _t_yardim() -> void:
	print("-- yardim (kilit, yakalama)")
	var o := _oyun()
	o.tuzakci_kadraj = false
	var d: KosuDenge = o.denge
	var p: KosuParkur = o.parkur
	_yarisa(o)
	var ti := _tuzak_bul(o, T.KUTUK)
	var tz: KosuTuzak = p.tuzaklar[0][ti]
	var c := p.kaya_merkez(0, tz.kaya, o.zaman)
	# mavi sovalye (t 0) esinin koprusundeki (serit 0) tuzagi kilitler
	o.tuzakcilar[0].oda = 0
	o.tuzakcilar[0].u = c.x - 2.0
	o.tuzakcilar[0].v = c.y
	_g(o, 0).bas("b")
	o._process(DT)
	_dogrula("kilit (%.0f sn, denge)" % d.kilit_suresi, tz.kilitli() and absf(tz.kilit_kalan - d.kilit_suresi) < 0.05 and _kayitlar("yardim_kilit").size() == 1)
	var dy := p.dugme_yeri(0, ti)
	o.tuzakcilar[1].u = dy.x - 0.4
	o.tuzakcilar[1].v = dy.y
	_g(o, 2).bas("a")
	o._process(DT)
	_dogrula("kilitliyken rakip basamaz", tz.durum == "hazir")
	_kos(o, d.kilit_suresi - 2.0 * DT + 0.02)
	_g(o, 2).bas("a")
	o._process(DT)
	_dogrula("kilit bitince basilabilir", tz.durum == "uyari", "t %.2f" % o.zaman)
	# rakibin koprusunde kilit yok
	var ti2 := _tuzak_bul(o, T.ALEV)
	var c2 := p.kaya_merkez(1, p.tuzaklar[1][ti2].kaya, o.zaman)
	o.tuzakcilar[1].u = c2.x - 2.0
	o.tuzakcilar[1].v = c2.y
	# (kirmizi sovalye kendi esinin koprusu serit 1'de kilitler; serit 0'da kilitleyemez)
	var c3 := p.kaya_merkez(0, p.tuzaklar[0][ti2].kaya, o.zaman)
	o.tuzakcilar[1].u = c3.x - 2.0
	o.tuzakcilar[1].v = c3.y
	_g(o, 2).bas("b")
	o._process(DT)
	_dogrula("rakibin koprusundeki tuzagi kilitleyemez", not p.tuzaklar[0][ti2].kilitli())
	# yardim beklemesi: mavi tekrar kilitleyemez
	var ti3 := _tuzak_bul(o, T.DUSEN)
	var c4 := p.kaya_merkez(0, p.tuzaklar[0][ti3].kaya, o.zaman)
	o.tuzakcilar[0].u = c4.x - 2.0
	o.tuzakcilar[0].v = c4.y
	_g(o, 0).bas("b")
	o._process(DT)
	_dogrula("yardim beklemesinde (%.0f sn) ikinci yardim yok" % d.yardim_beklemesi, not p.tuzaklar[0][ti3].kilitli())
	_bitir(o)
	# yakalama
	o = _oyun()
	d = o.denge
	p = o.parkur
	_yarisa(o)
	var k: KosuKosucu = o.kosucular[0]
	var ilk: Dictionary = p.kayalar[p.sonraki_kaya(0.0)]
	_koy(o, 0, p.serit_u(0), float(ilk["v1"]) - 0.3)
	_ileri(o, 0)
	_kos(o, 1.0, func(): return k.durum == "dusus")
	_g(o, 1)._y = Vector2.ZERO
	_kos(o, 0.2)
	o.tuzakcilar[0].oda = 0
	o.tuzakcilar[0].u = k.u - 1.5
	o.tuzakcilar[0].v = k.v
	_g(o, 0).bas("b")
	o._process(DT)
	_dogrula("dusen esi yakalar", k.durum == "yakalandi" and _kayitlar("yardim_yakaladi").size() == 1)
	_kos(o, d.yakalama_suresi + 0.1)
	_dogrula("yakalanan kosucu kayaya doner, olmez", k.yerde and k.olum_sayisi == 0 and k.kaya >= 0 and k.canli(),
			"kaya %d, z %.2f" % [k.kaya, k.z])
	_dogrula("yardim beklemesi %.0f sn (denge)" % d.yardim_beklemesi, absf(o.tuzakcilar[0].yardim_bekleme - (d.yardim_beklemesi - d.yakalama_suresi - 0.1 - DT)) < 0.05,
			"%.2f" % o.tuzakcilar[0].yardim_bekleme)
	# menzil disinda yakalayamaz
	o.tuzakcilar[0].yardim_bekleme = 0.0
	_koy(o, 0, p.serit_u(0), float(ilk["v1"]) - 0.3)
	_ileri(o, 0)
	_kos(o, 1.0, func(): return k.durum == "dusus")
	_g(o, 1)._y = Vector2.ZERO
	o.tuzakcilar[0].u = k.u - (d.yakalama_menzili + 0.5)
	o.tuzakcilar[0].v = k.v
	_g(o, 0).bas("b")
	o._process(DT)
	_dogrula("menzil disindaki dusen esi yakalayamaz", k.durum == "dusus")
	_bitir(o)

# --- 8. parkur tamamlanabilir mi ---
func _t_parkur() -> void:
	print("-- parkur")
	var o := _oyun()
	var d: KosuDenge = o.denge
	var p: KosuParkur = o.parkur
	# genis bosluklar disindaki her bosluk tek ziplamayla rahat gecilir; genis bosluklar YALNIZ zipla + havada atil
	var en_buyuk := 0.0
	var genis_say := 0
	for b in p.bosluklar():
		if b >= d.genis_bosluk - 0.01:
			genis_say += 1
		else:
			en_buyuk = maxf(en_buyuk, b)
	_dogrula("genis olmayan her bosluk ziplama mesafesinin icinde", en_buyuk < d.ziplama_mesafesi - 0.8,
			"en buyuk bosluk %.2f m, ziplama %.2f m" % [en_buyuk, d.ziplama_mesafesi])
	_dogrula("genis bosluklar kayitli (>= 3)", p.genis_bosluklar.size() >= 3 and genis_say == p.genis_bosluklar.size(),
			"%d genis bosluk, %.1f m" % [p.genis_bosluklar.size(), d.genis_bosluk])
	_dogrula("genis bosluk tek ziplamayla gecilmez, zipla + atilmayla gecilir",
			d.genis_bosluk > d.ziplama_mesafesi + 0.6 and d.genis_bosluk < d.ziplama_mesafesi + d.atilma_mesafesi - 1.0,
			"zipla %.1f, zipla+atil ~%.1f m" % [d.ziplama_mesafesi, d.ziplama_mesafesi + d.atilma_mesafesi])
	var g0: Dictionary = p.genis_bosluklar[0]
	_dogrula("ilk genis bosluk 1. bolumde ve tuzaksiz", float(g0["v1"]) < float(p.bolum_sinirlari[0])
			and p.tuzagi(0, g0["once"]) == null and p.tuzagi(0, g0["sonra"]) == null)
	var tuzakli := false
	for j in range(1, p.genis_bosluklar.size()):
		var gj: Dictionary = p.genis_bosluklar[j]
		if p.tuzagi(0, gj["sonra"]) != null:
			tuzakli = true
	_dogrula("sonraki genis bosluklar tuzakla birlikte", tuzakli)
	_bitir(o)
	# genis bosluk: yalniz ziplama yetmez (duser), zipla + havada atilma gecer
	for atil in [false, true]:
		o = _oyun()
		d = o.denge
		p = o.parkur
		_yarisa(o)
		var k: KosuKosucu = o.kosucular[0]
		var g: Dictionary = p.genis_bosluklar[0]
		var oc := p.kaya_merkez(0, g["once"], o.zaman)
		_koy(o, 0, oc.x, float(g["v0"]) - 2.0)
		_ileri(o, 0)
		_kos(o, 2.0, func(): return k.v >= float(g["v0"]) - 0.35)
		_g(o, 1).bas("a")
		_kos(o, 0.18)
		if atil:
			_g(o, 1).bas("b")
		_kos(o, 2.0, func(): return k.yerde or k.durum == "dusus" or k.durum == "olu")
		var gecti: bool = k.yerde and k.kaya == int(g["sonra"])
		if atil:
			_dogrula("genis bosluk: zipla + havada atil gecer", gecti, "kaya %d, durum %s, v %.2f" % [k.kaya, k.durum, k.v])
		else:
			_dogrula("genis bosluk: yalniz ziplama gecmez", not gecti, "durum %s, v %.2f" % [k.durum, k.v])
		_bitir(o)
	# yerde atilma bosluga tasmaz: kayanin kenarinda durur
	o = _oyun()
	d = o.denge
	p = o.parkur
	_yarisa(o)
	var k2: KosuKosucu = o.kosucular[0]
	var g2: Dictionary = p.genis_bosluklar[0]
	var oc2 := p.kaya_merkez(0, g2["once"], o.zaman)
	_koy(o, 0, oc2.x, float(g2["v0"]) - 1.2)
	_ileri(o, 0)
	_g(o, 1).bas("b")
	_kos(o, d.atilma_suresi + 0.05, func(): return _kayitlar("atilma_kenarda").size() > 0)
	_g(o, 1)._y = Vector2.ZERO        # oyuncu kenarda durup cubugu birakir
	_kos(o, 0.3)
	_dogrula("yerde atilma kenarda durur (bosluga tasmaz)", k2.yerde and k2.canli() and k2.v <= float(g2["v0"]) and k2.v > float(g2["v0"]) - 0.3,
			"v %.2f, kenar %.2f, durum %s" % [k2.v, float(g2["v0"]), k2.durum])
	_dogrula("atilma_kenarda sinyali", _kayitlar("atilma_kenarda").size() >= 1)
	_bitir(o)

# --- 8b. bolunmus ekran: sabit olcek, tam piksel kamera, kosucu kendi yarisinda ---
func _t_ekran() -> void:
	print("-- bolunmus ekran ve kamera")
	for fark in [0.0, 50.0, 150.0]:
		var o := _oyun()
		var d: KosuDenge = o.denge
		_yarisa(o)
		var c1 := _kaya_yakin(o, 1, 30.0)
		_koy(o, 1, c1.x, c1.y)
		var c0 := _kaya_yakin(o, 0, 30.0 + fark)
		_koy(o, 0, c0.x, c0.y)
		var ok := true
		for i in 90:
			o._process(DT)
			for t in 2:
				var k: KosuKosucu = o.kosucular[t]
				if k.durum != "olu" and k.durum != "dusus" and k.durum != "dogma" and not o.ekranda(t, k.u, k.v, k.z + 1.0, -60.0):
					ok = false
		_dogrula("fark %d m: iki kosucu kendi yarisinda" % int(fark), ok, "ekran %s / %s" % [
				str(o.yerel(0, o.kosucular[0].u, o.kosucular[0].v, 1.0).round()), str(o.yerel(1, o.kosucular[1].u, o.kosucular[1].v, 1.0).round())])
		_dogrula("fark %d m: olcek sabit %.0f" % [int(fark), d.kamera_olcegi], o.olcek == d.kamera_olcegi)
		_bitir(o)
	# tuzaksiz kosuda: olcek sabit, kamera her karede tam piksel, olum / dogmada sicrama yok
	var o2 := _oyun()
	_botlar(o2, "kor", "yok")
	_yarisa(o2)
	var tam := true
	var en_sicrama := 0.0
	var onceki: Array = [o2.kam[0], o2.kam[1]]
	var olcek_sabit := true
	for i in 60 * 20:
		o2._process(DT)
		for t in 2:
			if o2.kam[t] != o2.kam[t].round():
				tam = false
			en_sicrama = maxf(en_sicrama, (o2.kam[t] - onceki[t]).length())
			onceki[t] = o2.kam[t]
		if o2.olcek != o2.denge.kamera_olcegi:
			olcek_sabit = false
	_dogrula("kamera her karede tam piksel", tam)
	_dogrula("olcek hic degismez", olcek_sabit)
	_dogrula("kamera kareden kareye sicramaz", en_sicrama < 40.0, "en buyuk kayma %.1f px/kare" % en_sicrama)
	_bitir(o2)
	# olum ve yeniden dogmada kamera sicramaz
	var o3 := _oyun()
	_yarisa(o3)
	var k3: KosuKosucu = o3.kosucular[0]
	var cpk: Dictionary = o3.parkur.kayalar[o3.parkur.cpler[1]]
	_koy(o3, 0, o3.parkur.serit_u(0), float(cpk["v1"]) + 12.0)
	k3.cp = 1
	for i in 30:
		o3._process(DT)
	var kam0: Vector2 = o3.kam[0]
	k3.oldur(o3.zaman, o3.denge, "test")
	var en := 0.0
	var on: Vector2 = o3.kam[0]
	var en_d := ""
	for i in 60 * 3:
		o3._process(DT)
		if (o3.kam[0] - on).length() > en:
			en = (o3.kam[0] - on).length()
			en_d = "%s kare %d" % [k3.durum, i]
		on = o3.kam[0]
	_dogrula("olum / dogmada kamera kesmez, hizla kayar", en <= 51.0 and k3.durum != "olu", "en buyuk kayma %.1f px/kare (%s), toplam %.0f px" % [en, en_d, (o3.kam[0] - kam0).length()])
	_dogrula("dogan kosucu kendi yarisinda", o3.ekranda(0, k3.u, k3.v, 1.0, -60.0))
	_bitir(o3)

# --- 8c. sovalye ruhu: baslangic, hiz, menzil ve en yakin dugme, yari degistirme, ruh hamlesi, yardim ---
func _t_ruh() -> void:
	print("-- sovalye ruhu (baslangic, hamle, yari)")
	var o := _oyun()
	var d: KosuDenge = o.denge
	var p: KosuParkur = o.parkur
	var ilk := p.ilk_tuzak()
	for t in 2:
		var tc: KosuTuzakci = o.tuzakcilar[t]
		var r := 1 - t
		var dy := p.dugme_yeri(r, ilk)
		var m := Vector2(dy.x, dy.y).distance_to(tc.p())
		_dogrula("ruh %d rakip koprunun ilk dugmesinin yaninda baslar" % t, tc.oda == r and m <= d.basma_menzili and m > 0.5,
				"oda %d, dugmeye %.2f m" % [tc.oda, m])
	_yarisa(o)
	for t in 2:
		var tc2: KosuTuzakci = o.tuzakcilar[t]
		_dogrula("ruh %d baslangicta yarisinda gorunur" % t, o.ekranda(tc2.oda, tc2.u, tc2.v, tc2.z, 0.0))
	_dogrula("basma menzili 2-3,5 m araliginda (Ali karari: 3 m)", d.basma_menzili >= 2.0 and d.basma_menzili <= 3.5, "%.1f m" % d.basma_menzili)
	# catalda iki dugme yan yana: en yakini secilir
	var cat: Dictionary = p.catallar[0]
	var ds := p.dugme_yeri(0, p.tuzagi(0, cat["sol"]).sira)
	var dg := p.dugme_yeri(0, p.tuzagi(0, cat["sag"]).sira)
	var tc1: KosuTuzakci = o.tuzakcilar[1]
	o.tuzakci_kadraj = false
	var yer := Vector2(dg.x, dg.y) + (Vector2(dg.x, dg.y) - Vector2(ds.x, ds.y)).normalized() * 0.6
	tc1.u = yer.x
	tc1.v = yer.y
	var md: Array = o.menzildeki_dugme(1)
	_dogrula("menzildeki en yakin dugme secilir", not md.is_empty() and md[1] == p.tuzagi(0, cat["sag"]).sira, str(md))
	# ruh hamlesi: rakip koprude Kare, ~6 m, ~1,2 sn bekleme
	tc1.u = p.serit_u(0) - 2.0
	tc1.v = 30.0
	var u0 := tc1.p()
	_g(o, 2)._y = KosuKosucu.cubuk(Vector2(0.0, 1.0))
	_g(o, 2).bas("b")
	o._process(DT)
	_g(o, 2)._y = Vector2.ZERO
	_kos(o, d.hamle_suresi + 0.1)
	var yol := tc1.p().distance_to(u0)
	_dogrula("ruh hamlesi ~6 m", absf(yol - d.hamle_mesafesi) < 0.6, "%.2f m" % yol)
	_dogrula("ruh_hamlesi sinyali", _kayitlar("ruh_hamlesi").size() == 1)
	_g(o, 2)._y = KosuKosucu.cubuk(Vector2(0.0, 1.0))
	_g(o, 2).bas("b")
	o._process(DT)
	_g(o, 2)._y = Vector2.ZERO
	_dogrula("hamle beklemesinde ikinci hamle yok", _kayitlar("ruh_hamlesi").size() == 1)
	_kos(o, d.hamle_beklemesi)
	_g(o, 2)._y = KosuKosucu.cubuk(Vector2(0.0, 1.0))
	_g(o, 2).bas("b")
	o._process(DT)
	_g(o, 2)._y = Vector2.ZERO
	_dogrula("~1,2 sn sonra hamle yeniden var", _kayitlar("ruh_hamlesi").size() == 2)
	# rakip koprude Kare yardim yapmaz
	_dogrula("rakip koprude Kare kilit yapmaz", _kayitlar("yardim_kilit").size() == 0)
	_kos(o, 0.5)
	# yari degistirme: ruh ic kenara (ekranin ortasi) ucunca esinin koprusune gecer
	o.tuzakci_kadraj = true
	var tc0: KosuTuzakci = o.tuzakcilar[0]
	_g(o, 0)._y = Vector2(-1.0, 0.0)
	_kos(o, 3.0, func(): return tc0.oda == 0)
	_g(o, 0)._y = Vector2.ZERO
	_dogrula("ruh ortadaki cizgiden esinin koprusune gecer", tc0.oda == 0 and _kayitlar("ruh_yari_degisti").size() >= 1,
			"oda %d" % tc0.oda)
	_dogrula("gecen ruh yeni yarisinda gorunur", o.ekranda(0, tc0.u, tc0.v, tc0.z, 0.0), str(o.yerel(0, tc0.u, tc0.v, tc0.z).round()))
	# disa dogru uctugunda gecmez, kadrajda kalir
	_g(o, 0)._y = Vector2(-1.0, 0.0)
	_kos(o, 2.0)
	_g(o, 0)._y = Vector2.ZERO
	_dogrula("dis kenardan cikamaz, yari degistirmez", tc0.oda == 0 and o.ekranda(0, tc0.u, tc0.v, tc0.z, 0.0))
	# esinin koprusunde Kare = yardim (kilit), hamle degil
	var ti := _tuzak_bul(o, T.KUTUK)
	var c := p.kaya_merkez(0, p.tuzaklar[0][ti].kaya, o.zaman)
	o.tuzakci_kadraj = false
	tc0.u = c.x - 1.5
	tc0.v = c.y
	var h0 := _kayitlar("ruh_hamlesi").size()
	_g(o, 0).bas("b")
	o._process(DT)
	_dogrula("esinin koprusunde Kare yardim (kilit) yapar", p.tuzaklar[0][ti].kilitli() and _kayitlar("ruh_hamlesi").size() == h0)
	# esinin koprusunde Carpi tuzak kurmaz
	var u1 := _kayitlar("tuzak_uyari").size()
	var dy0 := p.dugme_yeri(0, ti)
	tc0.u = dy0.x - 0.4
	tc0.v = dy0.y
	_g(o, 0).bas("a")
	o._process(DT)
	_dogrula("esinin koprusunde Carpi tuzak kurmaz", _kayitlar("tuzak_uyari").size() == u1)
	_bitir(o)
	# kil payi: kosucu tuzak kayasindan az once ayrilirsa sinyal
	o = _oyun()
	d = o.denge
	p = o.parkur
	_yarisa(o)
	var k: KosuKosucu = o.kosucular[0]
	var tid := _tuzak_bul(o, T.DUSEN)
	var tz: KosuTuzak = p.tuzaklar[0][tid]
	var kv1: float = p.kayalar[tz.kaya]["v1"]
	var sonraki: int = p.sonraki_kaya(kv1 - 0.01)
	var cz := p.kaya_merkez(0, tz.kaya, o.zaman)
	# kayanin icinde kalan en uzak baslangic; uyari uzunsa tuzak calismadan ~0,1 sn once kenardan ayrilmak icin bekler
	var kil_mesafe := minf(d.kosu_hizi * (d.dusen_uyari - 0.1), 3.5)
	_koy(o, 0, cz.x, kv1 - kil_mesafe + 0.2)
	_bas_ile(o, tid)
	_kos(o, maxf(0.0, (d.dusen_uyari - 0.1) - (kil_mesafe - 0.2) / d.kosu_hizi - 0.02))
	var sc := p.kaya_merkez(0, sonraki, o.zaman)
	_g(o, 1)._y = KosuKosucu.cubuk(Vector2(clampf(sc.x - k.u, -0.4, 0.4), 1.0).normalized())
	_kos(o, 1.0, func(): return k.v > kv1 - 0.3)
	_g(o, 1).bas("a")
	_kos(o, 1.0, func(): return tz.durum != "uyari")
	_kos(o, 0.8)
	_dogrula("kil payi: tuzak calismadan hemen once kayadan ayrilinca kil_payi", _kayitlar("kil_payi").size() >= 1 and k.olum_sayisi == 0,
			"olum %d, durum %s" % [k.olum_sayisi, k.durum])
	_bitir(o)

func _yaris(kosucu: String, tuzakci: String, tohum := 1, catal := "", hata_s := 0.3) -> Dictionary:
	var o := _oyun()
	_botlar(o, kosucu, tuzakci, tohum)
	for i in [0, 2]:
		o.girdiler[i].zamanlama_hatasi = hata_s
	if catal != "":
		o.girdiler[1].catal_tercih = catal
		o.girdiler[3].catal_tercih = catal
	var kadraj_hata := 0
	var tuzakci_disarda := 0
	var n := 0
	var en_kucuk_olcek := 999.0
	_yarisa(o)
	while o.faz != "sonuc" and n < 60 * 200:
		o._process(DT)
		n += 1
		en_kucuk_olcek = minf(en_kucuk_olcek, o.olcek)
		for t in 2:
			var k: KosuKosucu = o.kosucular[t]
			if not k.bitirdi and k.durum != "olu" and k.durum != "dusus" and k.durum != "dogma" and not o.ekranda(t, k.u, k.v, k.z + 1.0, -10.0):
				kadraj_hata += 1
			var tc: KosuTuzakci = o.tuzakcilar[t]
			if not o.ekranda(tc.oda, tc.u, tc.v, tc.z, 0.5):
				tuzakci_disarda += 1
	var s: Dictionary = o.sonuc.duplicate()
	s["kadraj_hata"] = kadraj_hata
	s["tuzakci_disarda"] = tuzakci_disarda
	s["olcek"] = en_kucuk_olcek
	s["isabet"] = _kayitlar("tuzak_isabet").size()
	s["bas"] = _kayitlar("tuzak_uyari").size()
	s["yakala"] = _kayitlar("yardim_yakaladi").size()
	s["kilit"] = _kayitlar("yardim_kilit").size()
	s["son"] = o.zaman
	_bitir(o)
	return s

func _t_botlar() -> void:
	print("-- botlarla yaris (tamamlanabilirlik, kamera)")
	var s := _yaris("kor", "yok")
	var sureler: Array = s["sureler"]
	_dogrula("tuzaksiz hatasiz kosu bitirir", s["bitirdi"][0] and s["bitirdi"][1] and s["olumler"][0] == 0,
			"%.1f / %.1f sn, olum %s" % [sureler[0], sureler[1], str(s["olumler"])])
	_dogrula("tuzaksiz sure ~35-40 sn", sureler[0] >= 33.0 and sureler[0] <= 42.0, "%.1f sn" % sureler[0])
	_dogrula("iki kopru ayni: tuzaksiz sureler esit", absf(sureler[0] - sureler[1]) < 0.02)
	_dogrula("kamera: iki kosucu her karede kendi yarisinda", s["kadraj_hata"] == 0, "%d kare disarda, en kucuk olcek %.1f" % [s["kadraj_hata"], s["olcek"]])
	var tur_sonlari := []
	for tohum in [1, 2, 3]:
		for hata_s in [0.6, 0.3]:
			var s2 := _yaris("akilli", "akilli", tohum, "sol" if tohum == 2 else "", hata_s)
			tur_sonlari.append(s2["son"])
			print("  [bilgi] akilli kosucu vs akilli tuzakci (tohum %d, basma sapmasi +-%.1f sn): tur sonu %.1f sn, bitirdi %s, sureler %s, olum %s, basma %d, isabet %d, yakalama %d, puan %s" % [
					tohum, hata_s, s2["son"], str(s2["bitirdi"]), str(s2["sureler"]), str(s2["olumler"]), s2["bas"], s2["isabet"], s2["yakala"], str(s2["puanlar"])])
			_dogrula("tur sonuca ulasir ve kamera iki kosucuyu + tuzakcilari tutar (tohum %d, %.1f)" % [tohum, hata_s],
					not s2.is_empty() and s2.has("kazanan") and s2["kadraj_hata"] == 0 and s2["tuzakci_disarda"] == 0,
					"kadraj %d, tuzakci disarda %d, en kucuk olcek %.1f" % [s2["kadraj_hata"], s2["tuzakci_disarda"], s2["olcek"]])
	tur_sonlari.sort()
	print("  [bilgi] akilli vs akilli (tepkisiz kusursuz bot, %d tur): tur sonu ortancasi %.1f sn [%.1f..%.1f] (hedef 60-90; insan benzeri olcum: kosu_olcumu.gd)" % [
			tur_sonlari.size(), tur_sonlari[tur_sonlari.size() / 2], tur_sonlari[0], tur_sonlari[-1]])
	var s3 := _yaris("akilli", "surekli")
	_dogrula("surekli basan tuzakciya karsi da bitirilebilir (imkansiz nokta yok)", s3["bitirdi"][0] and s3["bitirdi"][1],
			"sureler %s, olum %s, basma %d, isabet %d" % [str(s3["sureler"]), str(s3["olumler"]), s3["bas"], s3["isabet"]])
	var s4 := _yaris("akilli", "yardimci")
	_dogrula("yardimci sovalyeler kilitler", s4["kilit"] > 0, "kilit %d, sureler %s" % [s4["kilit"], str(s4["sureler"])])

# --- 9. puan ---
func _t_puan() -> void:
	print("-- puan")
	var o := _oyun()
	var d: KosuDenge = o.denge
	_dogrula("puan_kipi 1 (Ali karari: 5/2, berabere 5-5)", d.puan_kipi == 1 and d.puan_basit == Vector2i(5, 2) and d.puan_berabere == 5)
	# varsayilan kip 1 (Ali karari 12 Aralik): kazanan 5, kaybeden 2, berabere 5-5; sureye bakilmaz
	var p: Array = o.puan_hesapla(0, [true, true], [40.0, 80.0], [1.0, 1.0])
	_dogrula("puan_kipi 1: ilk bitiren 5, ikinci 2 (sure farki onemsiz)", p == [5, 2], str(p))
	p = o.puan_hesapla(1, [true, true], [43.0, 40.0], [1.0, 1.0])
	_dogrula("puan_kipi 1: kirmizi kazanir 2 / 5", p == [2, 5], str(p))
	p = o.puan_hesapla(2, [true, true], [40.0, 40.0], [1.0, 1.0])
	_dogrula("puan_kipi 1: BERABERE 5-5", p == [5, 5], str(p))
	d.puan_kipi = 0
	p = o.puan_hesapla(0, [true, true], [40.0, 55.0], [1.0, 1.0])
	_dogrula("kip 0 (sureye gore): ilk bitiren 5, ikinci 15 sn fark: 3", p == [5, 3], str(p))
	p = o.puan_hesapla(1, [true, true], [43.0, 40.0], [1.0, 1.0])
	_dogrula("3 sn fark: 5 / 4", p == [4, 5], str(p))
	p = o.puan_hesapla(0, [true, true], [40.0, 100.0], [1.0, 1.0])
	_dogrula("cok fark: en az 1", p == [5, 1], str(p))
	p = o.puan_hesapla(0, [true, false], [40.0, -1.0], [1.0, 0.7])
	_dogrula("bitiremeyen, yariyi gecmis: 1", p == [5, 1], str(p))
	p = o.puan_hesapla(0, [true, false], [40.0, -1.0], [1.0, 0.3])
	_dogrula("bitiremeyen, yariyi gecmemis: 0", p == [5, 0], str(p))
	p = o.puan_hesapla(1, [false, false], [-1.0, -1.0], [0.4, 0.6])
	_dogrula("ikisi de bitiremez: ondeki 2", p == [0, 2], str(p))
	p = o.puan_hesapla(2, [true, true], [40.0, 40.0], [1.0, 1.0])
	_dogrula("ayni sure ve olum: 5-5", p == [5, 5], str(p))
	d.puan_kipi = 1
	p = o.puan_hesapla(0, [true, true], [40.0, 41.0], [1.0, 1.0])
	_dogrula("basit kip 5/2", p == [5, 2], str(p))
	d.puan_kipi = 0     # asagidaki akis testleri sureye gore kipte (kip 1 ustte kontrol edildi)
	# ayni surede bitis: az olen kazanir
	_yarisa(o)
	var bv: float = o.parkur.bitis_v
	for t in 2:
		_koy(o, t, o.parkur.serit_u(t), bv - 1.0)
		_ileri(o, t)
	o.kosucular[0].olum_sayisi = 2
	o.kosucular[1].olum_sayisi = 1
	_kos(o, 3.0, func(): return o.faz == "sonuc")
	_dogrula("ayni anda bitis: az olen (kirmizi) kazanir", o.faz == "sonuc" and o.kazanan == 1,
			"sureler %s, puan %s" % [str(o.sonuc.get("sureler")), str(o.turnuva_puani)])
	_dogrula("takim_kazandi ve tur_bitti", _kayitlar("takim_kazandi").size() == 1 and _kayitlar("tur_bitti").size() == 1)
	var kb := _kayitlar("kosucu_bitirdi")
	_dogrula("kosucu_bitirdi iki kez", kb.size() == 2)
	# sonuc ekraninda Carpi yeniden baslatir
	_kos(o, 1.0)
	_g(o, 1).bas("a")
	o._process(DT)
	_dogrula("sonucta Carpi yeniden baslatir", o.faz == "geri_sayim")
	_bitir(o)
	# biri bitirince obur yaris surer, bitiren takimin tuzakcisi tuzak kurmaya devam eder
	o = _oyun()
	_yarisa(o)
	_koy(o, 0, o.parkur.serit_u(0), bv - 2.0)
	_ileri(o, 0)
	_kos(o, 1.0, func(): return o.kosucular[0].bitirdi)
	_g(o, 1)._y = Vector2.ZERO
	_kos(o, 0.2)
	var ti := _tuzak_bul(o, T.DUSEN)
	var dy: Vector3 = o.parkur.dugme_yeri(1, ti)
	o.tuzakcilar[0].u = dy.x - 0.5
	o.tuzakcilar[0].v = dy.y
	_g(o, 0).bas("a")
	o._process(DT)
	_dogrula("biri bitirince yaris surer ve bitiren takimin tuzakcisi tuzak kurar", o.faz == "yaris"
			and o.parkur.tuzaklar[1][ti].durum == "uyari")
	_bitir(o)
	# uctan uca (puan_kipi 1, varsayilan): oyun akisindan sonuca, sonuc / turnuva_puani / tur_bitti
	var o1 := _oyun()
	_dogrula("uctan uca: varsayilan puan_kipi 1", o1.denge.puan_kipi == 1)
	_yarisa(o1)
	var bv1: float = o1.parkur.bitis_v
	for t in 2:
		_koy(o1, t, o1.parkur.serit_u(t), bv1 - 1.0)
		_ileri(o1, t)
	o1.kosucular[0].olum_sayisi = 1     # esit surede az olen (kirmizi) kazanir
	_kos(o1, 3.0, func(): return o1.faz == "sonuc")
	_dogrula("uctan uca: kazanan kirmizi, turnuva puani [2, 5]", o1.faz == "sonuc" and o1.kazanan == 1 and o1.turnuva_puani == [2, 5],
			"kazanan %s, puan %s" % [str(o1.kazanan), str(o1.turnuva_puani)])
	var tb1 := _kayitlar("tur_bitti")
	_dogrula("uctan uca: tur_bitti sonucu ayni puani tasir", tb1.size() == 1 and (tb1[0][0] as Dictionary).get("puanlar") == [2, 5],
			str(tb1))
	_bitir(o1)
	var o2 := _oyun()
	_yarisa(o2)
	for t in 2:
		_koy(o2, t, o2.parkur.serit_u(t), bv1 - 1.0)
		_ileri(o2, t)
	_kos(o2, 3.0, func(): return o2.faz == "sonuc")
	_dogrula("uctan uca: ayni karede ve esit olumle bitis BERABERE, puan [5, 5]", o2.faz == "sonuc" and o2.kazanan == 2 and o2.turnuva_puani == [5, 5],
			"kazanan %s, puan %s" % [str(o2.kazanan), str(o2.turnuva_puani)])
	_bitir(o2)
	var o3 := _oyun()
	_yarisa(o3)
	_koy(o3, 0, o3.parkur.serit_u(0), bv1 - 1.0)
	_ileri(o3, 0)
	_koy(o3, 1, o3.parkur.serit_u(1), 60.0)
	o3.zaman = o3.denge.sure_siniri - 0.5
	_kos(o3, 1.0)
	_dogrula("uctan uca: sure dolunca bitiren 5, bitiremeyen 2", o3.faz == "sonuc" and o3.turnuva_puani == [5, 2], str(o3.turnuva_puani))
	_bitir(o3)

# --- 10. sure siniri, duraklatma, kol kopmasi ---
func _t_sure_ve_duraklatma() -> void:
	print("-- sure siniri, duraklatma, kol")
	var o := _oyun()
	var d: KosuDenge = o.denge
	_yarisa(o)
	_koy(o, 0, o.parkur.serit_u(0), 60.0)
	_koy(o, 1, o.parkur.serit_u(1), 20.0)
	o.zaman = d.sure_siniri - 0.5
	_kos(o, 1.0)
	_dogrula("sure dolunca sonuc", o.faz == "sonuc" and o.sonuc["sure_doldu"])
	_dogrula("sure dolunca ondeki kazanir", o.kazanan == 0, "puan %s" % str(o.turnuva_puani))
	_bitir(o)
	o = _oyun()
	o.sahte_kollar = [0, 1, 2, 3]
	_yarisa(o)
	_g(o, 0).bas("options")
	o._process(DT)
	_dogrula("Options duraklatir", o.duraklatildi)
	var z: float = o.zaman
	var v: float = o.kosucular[0].v
	_ileri(o, 0)
	_kos(o, 1.0)
	_dogrula("duraklatmada benzetim durur", o.zaman == z and o.kosucular[0].v == v)
	_g(o, 2).bas("options")
	o._process(DT)
	_dogrula("Options devam ettirir", not o.duraklatildi)
	o.sahte_kollar = [0, 1, 3]
	o._process(DT)
	_dogrula("kol kopunca durur", o.duraklatildi)
	o.sahte_kollar = [0, 1, 2, 3]
	_g(o, 0).bas("options")
	o._process(DT)
	_dogrula("kol donunce Options ile devam", not o.duraklatildi)
	_bitir(o)

# --- 11. dayaniklilik: rastgele girdi, oyun hic donmaz ---
class RastgeleGirdi extends Girdi:
	var rng := RandomNumberGenerator.new()
	var _y := Vector2.ZERO
	func _init(p_cihaz: int, tohum: int) -> void:
		super(p_cihaz, -1)
		rng.seed = tohum
	func guncelle() -> void:
		_onceki = _basili.duplicate()
		_basili = {"a": rng.randf() < 0.12, "b": rng.randf() < 0.06}
		if rng.randf() < 0.05:
			_y = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).limit_length(1.0)
	func yon() -> Vector2:
		return _y
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true

func _t_dayaniklilik() -> void:
	print("-- dayaniklilik (rastgele girdi)")
	var o := _oyun()
	for i in 4:
		o.girdiler[i] = RastgeleGirdi.new(i, 11 + i)
	var n := 0
	var sonuc := 0
	var ilerleme := 0.0
	while n < 60 * 400:
		o._process(DT)
		n += 1
		if o.faz == "sonuc":
			sonuc += 1
			ilerleme = maxf(ilerleme, maxf(o.sonuc["ilerleme"][0], o.sonuc["ilerleme"][1]))
			# sonucta rastgele Carpi zaten yeniden baslatir
	_dogrula("400 sn rastgele girdi: oyun donmuyor, turlar bitip yeniden basliyor", sonuc > 0 and o.faz != "",
			"sonuc karesi %d, en iyi ilerleme %%%d, olum %d / %d" % [sonuc, int(ilerleme * 100.0), o.kosucular[0].olum_sayisi, o.kosucular[1].olum_sayisi])
	_bitir(o)

# v'ye en yakin tuzaksiz kayanin ortasi (ekran testleri)
func _kaya_yakin(o: Node, t: int, v: float) -> Vector2:
	var p: KosuParkur = o.parkur
	var en := -1
	var en_m := INF
	for i in p.kayalar.size():
		var k: Dictionary = p.kayalar[i]
		var m := absf((float(k["v0"]) + float(k["v1"])) * 0.5 - v) + (3.0 if p.tuzagi(t, i) != null else 0.0)
		if m < en_m:
			en_m = m
			en = i
	var c := p.kaya_merkez(t, en, o.zaman)
	if p.kayalar[en]["tip"] == "dag":
		c.x = p.serit_u(t)
	return c
