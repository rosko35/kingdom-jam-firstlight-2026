class_name KosuParkur
extends RefCounted

# Hayat Kosusu parkuru: iki dagi baglayan, boslukta SUZULEN KAYALARDAN kopru. Iki serit BIREBIR ayni
# (takim karari): kaya dizilimi tek sablon, serit basina yalniz tuzaklarin durumu ayridir; sallanan
# kayalar ayni saatle salinir. 5 bolum, araya checkpoint kayalari (genis, ruh fenerli).
# 1. bolum ogretir (tek tek tuzak, genis kaya), ortalar birlestirir ve catal yol getirir, sonuncusu
# sikistirir (dar kaya, art arda tuzak). Tuzaksiz kisimlarda ziplama bosluklari ve sallanan kayalar.
# Dizilim yer tutucu seviye verisidir (Ali / takim degistirebilir); sayisal kurallar kosu_denge.gd'de.

const T := KosuTuzak.Tur

var d: KosuDenge
# Kaya sablonu: v0, v1, u (serit merkezine gore), en, tip ("dag" / "kaya" / "cp"), sal (yanal salinim
# genligi), periyot, faz, catal ("" / "sol" / "sag"), tuzak (sablon tuzak indeksi ya da -1)
var kayalar: Array = []
var tuzak_sablon: Array = []          # KosuTuzak (sablon; serit kopyalari tuzaklar[s])
var tuzaklar := [[], []]
var cpler: Array = []                 # checkpoint kaya indeksleri; 0 = baslangic dagi
var catallar: Array = []              # {grup, v0, v1, sol: kaya, sag: kaya}
var bitis_v := 0.0                    # bitis cizgisi
var bitis_kaya := -1
var bolum_sinirlari: Array = []       # her bolumun sonu (checkpoint kayasinin ortasi), cizim / ipucu
var genis_bosluklar: Array = []       # takim karari (zipla + atil): {v0: kalkis kenari, v1: inis kenari, once, sonra}

var _v := 0.0                         # dizerken imlec (son kayanin sonu)
var _grup := 0

func _init(p_d: KosuDenge) -> void:
	d = p_d
	_diz()
	sifirla()

func serit_u(s: int) -> float:
	return (-0.5 if s == 0 else 0.5) * d.serit_aralik

# Iki seridin tuzaklari sablondan yeniden kopyalanir (tur basi)
func sifirla() -> void:
	tuzaklar = [[], []]
	for s in 2:
		for i in tuzak_sablon.size():
			var k: KosuTuzak = (tuzak_sablon[i] as KosuTuzak).kopya()
			k.serit = s
			k.sira = i
			tuzaklar[s].append(k)

# ---------------------------------------------------------------------------
# Dizilim
# ---------------------------------------------------------------------------

func _ekle(v0: float, v1: float, u: float, en: float, tip := "kaya", sal := 0.0, periyot := 3.0, faz := 0.0) -> int:
	kayalar.append({"v0": v0, "v1": v1, "u": u, "en": en, "tip": tip, "sal": sal, "periyot": periyot,
		"faz": faz, "catal": "", "tuzak": -1})
	return kayalar.size() - 1

func _tuzak(kaya: int, tur: int, dugme: Vector3, yon := Vector2.ZERO) -> int:
	var tz := KosuTuzak.new(tur, kaya, dugme)
	tz.yon = yon
	tuzak_sablon.append(tz)
	kayalar[kaya]["tuzak"] = tuzak_sablon.size() - 1
	return tuzak_sablon.size() - 1

# Duz kaya: onceki kayadan 'bosluk' sonra, 'boy' uzunlukta. tur >= 0 ise ustunde tuzak ve dugmesi
# (dugme kayanin sol yaninda suzulur). yon: ruzgarin firlatma yonu / kutugun ilk savrulma yonu.
func _k(bosluk: float, boy: float, u: float, en: float, tur := -1, yon := Vector2.ZERO,
		sal := 0.0, periyot := 3.0, faz := 0.0) -> int:
	var v0 := _v + bosluk
	var once := kayalar.size() - 1
	var i := _ekle(v0, v0 + boy, u, en, "kaya", sal, periyot, faz)
	if bosluk >= d.genis_bosluk - 0.01:
		genis_bosluklar.append({"v0": _v, "v1": v0, "once": once, "sonra": i})
	_v = v0 + boy
	if tur >= 0:
		if tur == T.KUTUK and yon == Vector2.ZERO:
			yon = Vector2(1.0, 0.0)
		_tuzak(i, tur, Vector3(u - en * 0.5 - 1.2, v0 + boy * 0.5, 1.4), yon)
	return i

# Checkpoint kayasi: genis, tuzaksiz, ustunde ruh feneri
func _cp(bosluk: float, boy: float) -> void:
	var v0 := _v + bosluk
	var i := _ekle(v0, v0 + boy, 0.0, 7.0, "cp")
	cpler.append(i)
	bolum_sinirlari.append(v0 + boy * 0.5)
	_v = v0 + boy

# Catal yol (onayli ek fikir): yol ikiye ayrilir, iki kolda ayni tur tuzak; iki ayri dugme, ORTAK bekleme.
# Dugmeler iki kolun arasindaki boslugun ustunde, kolun sonuna yakin ve yan yana (1,2 m arayla) durur:
# tuzakci aralarinda bekleyip son anda birini secer, kosucu da hangi kola girecegini son anda secer.
func _catal(bosluk: float, boy: float, tur: int, en := 2.8, ara := 1.6) -> void:
	var v0 := _v + bosluk
	var yan := (ara + en) * 0.5
	var sol := _ekle(v0, v0 + boy, -yan, en)
	var sag := _ekle(v0, v0 + boy, yan, en)
	kayalar[sol]["catal"] = "sol"
	kayalar[sag]["catal"] = "sag"
	var dv := v0 + boy - 0.8
	var a := _tuzak(sol, tur, Vector3(-0.6, dv, 2.3), Vector2(-1.0, 0.0))
	var b := _tuzak(sag, tur, Vector3(0.6, dv, 2.3), Vector2(1.0, 0.0))
	for ti in [a, b]:
		tuzak_sablon[ti].grup = _grup
	tuzak_sablon[a].kol = "sol"
	tuzak_sablon[b].kol = "sag"
	catallar.append({"grup": _grup, "v0": v0, "v1": v0 + boy, "sol": sol, "sag": sag})
	_grup += 1
	_v = v0 + boy

func _diz() -> void:
	kayalar.clear()
	tuzak_sablon.clear()
	cpler.clear()
	catallar.clear()
	bolum_sinirlari.clear()
	genis_bosluklar.clear()
	var G2 := d.genis_bosluk
	# Baslangic dagi (kopru buradan baslar); 0. checkpoint
	var bas := _ekle(-d.dag_derinligi, 0.0, 0.0, d.serit_yari * 2.0, "dag")
	cpler.append(bas)
	_v = 0.0
	var Y := Vector2(1.0, 0.0)     # yana (+u)
	var Ys := Vector2(-1.0, 0.0)   # yana (-u)
	var G := Vector2(0.0, -1.0)    # geriye

	# Serit basina 14 tuzak (Ali karari 12 Aralik: 28 -> ~14; dort cesit korunur, oran yaklasik 5/2/5/2 = dusen/kutuk/alev/ruzgar).
	# Genis bosluk sonrasi tuzakli inis kayalari ve dort catal yol oldugu gibi kalir; kayalar ve parkur uzunlugu (238,2 m) ayni.

	# 1. bolum: ogretir. Genis kayalar, tuzaklar tek tek ve aralarinda bos kaya.
	_k(1.5, 5.0, 0.0, 5.0)
	_k(1.5, 4.0, 0.0, 5.0, T.DUSEN)
	_k(1.5, 4.0, 0.0, 4.5)
	# genis bosluk (takim karari: zipla + atil) burada, tuzaksiz iki kaya arasinda ogretilir
	_k(G2, 4.5, 0.0, 5.0)
	_k(1.5, 4.0, 0.0, 5.0)
	_k(1.5, 3.0, 0.5, 4.0)
	_k(1.5, 4.0, 0.0, 5.0, T.ALEV)
	_k(1.5, 3.0, -0.5, 4.0)
	_cp(2.0, 6.0)

	# 2. bolum: birlestirir; ilk catal yol
	_k(1.8, 3.0, 0.0, 4.0)
	_catal(1.8, 5.0, T.DUSEN)
	_k(1.8, 3.0, 0.0, 4.0)
	_k(1.6, 3.0, -1.0, 3.5)
	_k(G2, 4.0, 0.0, 4.5, T.KUTUK, Ys)        # genis bosluk + tuzak
	_k(1.6, 3.0, 0.8, 3.5)
	_k(1.8, 2.5, 0.0, 3.0)
	_cp(2.0, 6.0)

	# 3. bolum: sallanan kayalar ve ikinci catal
	_k(2.0, 2.5, 0.0, 3.0, -1, Vector2.ZERO, 1.4, 3.2, 0.0)
	_k(1.8, 2.5, 0.0, 3.0, -1, Vector2.ZERO, 1.4, 3.2, PI)
	_k(1.8, 4.0, 0.0, 4.5, T.RUZGAR, G)
	_catal(1.8, 5.0, T.ALEV)
	_k(1.8, 3.0, 0.0, 4.0)
	_k(1.6, 4.0, 0.0, 4.0)
	_k(1.8, 2.5, 0.0, 2.6, -1, Vector2.ZERO, 1.2, 2.6, 0.5)
	_k(1.8, 4.0, 0.0, 4.0)
	_cp(2.0, 6.0)

	# 4. bolum: daha dar kayalar, ucuncu catal
	_k(G2, 3.5, 0.0, 3.5, T.RUZGAR, Ys)       # genis bosluk + tuzak
	_k(1.6, 3.0, 0.6, 3.5)
	_catal(1.8, 5.0, T.DUSEN, 2.4)
	_k(1.8, 3.5, 0.0, 3.5)
	_k(1.8, 2.5, 0.0, 2.6, -1, Vector2.ZERO, 1.3, 2.8, 1.5)
	_k(1.8, 3.0, 0.0, 3.5)
	_k(1.6, 3.0, -0.6, 3.5)
	_cp(2.0, 6.0)

	# 5. bolum: sikistirir. Dar kayalar, son catal.
	_k(1.8, 3.0, 0.0, 3.0)
	_k(1.4, 3.0, 0.5, 3.0)
	_k(G2, 3.5, 0.0, 3.0, T.KUTUK, Y)         # genis bosluk + tuzak
	_k(1.8, 2.2, 0.0, 2.4, -1, Vector2.ZERO, 1.2, 2.4, 0.0)
	_catal(1.8, 4.5, T.ALEV, 2.2)
	_k(1.6, 3.0, 0.0, 3.0)
	_k(1.4, 3.0, 0.4, 3.0)

	# Bitis dagi
	var bv := _v + 1.8
	bitis_kaya = _ekle(bv, bv + d.dag_derinligi, 0.0, d.serit_yari * 2.0, "dag")
	bitis_v = bv + d.bitis_payi

# ---------------------------------------------------------------------------
# Sorgular (u, v mutlak; serit merkezi eklenir)
# ---------------------------------------------------------------------------

func kaya_kayma(i: int, zaman: float) -> float:
	var k: Dictionary = kayalar[i]
	var a: float = k["sal"]
	if a == 0.0:
		return 0.0
	return a * sin(TAU * zaman / float(k["periyot"]) + float(k["faz"]))

func tuzagi(s: int, i: int) -> KosuTuzak:
	var ti: int = kayalar[i]["tuzak"]
	return tuzaklar[s][ti] if ti >= 0 else null

# Kaya ustunun yuksekligi (dusen kaya iner)
func kaya_ust(s: int, i: int) -> float:
	var tz := tuzagi(s, i)
	if tz == null:
		return 0.0
	return -tz.kaya_inisi(d)

# (u0, v0, en, boy) mutlak
func kaya_kutu(s: int, i: int, zaman: float) -> Rect2:
	var k: Dictionary = kayalar[i]
	var u: float = serit_u(s) + float(k["u"]) + kaya_kayma(i, zaman)
	var en: float = k["en"]
	return Rect2(u - en * 0.5, k["v0"], en, float(k["v1"]) - float(k["v0"]))

func kaya_merkez(s: int, i: int, zaman: float) -> Vector2:
	return kaya_kutu(s, i, zaman).get_center()

# Noktanin altindaki (ustu en yuksek) kaya; yoksa -1. pay: kutunun her yana genisletilmesi.
func zemin_bul(s: int, u: float, v: float, zaman: float, pay := 0.0) -> int:
	var en_iyi := -1
	var en_ust := -INF
	for i in kayalar.size():
		var k: Dictionary = kayalar[i]
		if v < float(k["v0"]) - pay - 0.01 or v > float(k["v1"]) + pay + 0.01:
			continue
		var r := kaya_kutu(s, i, zaman).grow(pay)
		if r.has_point(Vector2(u, v)) or (u >= r.position.x and u <= r.end.x and v >= r.position.y and v <= r.end.y):
			var ust := kaya_ust(s, i)
			if ust > en_ust:
				en_ust = ust
				en_iyi = i
	return en_iyi

# v'den sonraki ilk kaya (yol bulma: bot ve test)
func sonraki_kaya(v: float) -> int:
	var en := -1
	var en_v := INF
	for i in kayalar.size():
		var k: Dictionary = kayalar[i]
		if float(k["v0"]) > v + 0.01 and float(k["v0"]) < en_v:
			en_v = k["v0"]
			en = i
	return en

# Parkurdaki ilk tuzagin (en kucuk v) indeksi: tuzakci rakip koprude bunun dugmesinin yaninda baslar
func ilk_tuzak() -> int:
	var en := -1
	var en_v := INF
	for i in tuzak_sablon.size():
		var dv: float = (tuzak_sablon[i] as KosuTuzak).dugme.y
		if dv < en_v:
			en_v = dv
			en = i
	return en

func dugme_yeri(s: int, ti: int) -> Vector3:
	var tz: KosuTuzak = tuzaklar[s][ti]
	return Vector3(serit_u(s) + tz.dugme.x, tz.dugme.y, tz.dugme.z)

# Tuzak basilabilir mi: hazir, kilitsiz ve (catal ise) grubunun obur kolu da hazir
func basilabilir(s: int, ti: int) -> bool:
	var tz: KosuTuzak = tuzaklar[s][ti]
	if tz.durum != "hazir" or tz.kilitli():
		return false
	if tz.grup >= 0:
		for o: KosuTuzak in tuzaklar[s]:
			if o.grup == tz.grup and o.durum != "hazir":
				return false
	return true

# Basma: grubun obur kolu (ortak bekleme) calismadan, basilanin bitisine kadar bekler
func bas(s: int, ti: int, takim: int) -> bool:
	if not basilabilir(s, ti):
		return false
	var tz: KosuTuzak = tuzaklar[s][ti]
	tz.bas(takim)
	if tz.grup >= 0:
		var toplam := d.uyari(tz.tur) + d.etki(tz.tur) + d.tuzak_beklemesi
		for o: KosuTuzak in tuzaklar[s]:
			if o != tz and o.grup == tz.grup:
				o.grup_beklet(toplam)
	return true

# Kutugun yeri (u, v merkez, z) ve v boyunca yari uzunlugu. Sarkac kayanin ortasinda, u-z duzleminde.
func kutuk_yeri(s: int, ti: int, zaman := 0.0) -> Dictionary:
	var tz: KosuTuzak = tuzaklar[s][ti]
	var r := kaya_kutu(s, tz.kaya, zaman)
	var c := r.get_center()
	var tepe := d.kutuk_alt + d.kutuk_kol
	var sin_en := clampf((r.size.x * 0.5 + 0.6) / d.kutuk_kol, 0.0, 0.95)
	var aci := tz.kutuk_aci(d, zaman) * asin(sin_en)
	return {"u": c.x + sin(aci) * d.kutuk_kol, "v": c.y, "z": tepe - cos(aci) * d.kutuk_kol,
		"yari": r.size.y * 0.5 - 0.15, "pivot": Vector3(c.x, c.y, tepe), "aci": aci}

func ilerleme(v: float) -> float:
	return clampf(v / bitis_v, 0.0, 1.0)

# v'ye gore gecilmis son checkpoint sirasi (cpler indeksi)
func cp_sirasi_v(v: float) -> int:
	var son := 0
	for j in range(1, cpler.size()):
		var k: Dictionary = kayalar[cpler[j]]
		if v >= (float(k["v0"]) + float(k["v1"])) * 0.5:
			son = j
	return son

# Checkpoint'te yeniden dogma yeri (serit merkezi, kayanin ortasi)
func cp_yeri(s: int, j: int) -> Vector2:
	var k: Dictionary = kayalar[cpler[j]]
	if j == 0:
		return Vector2(serit_u(s), -2.0)
	return Vector2(serit_u(s) + float(k["u"]), (float(k["v0"]) + float(k["v1"])) * 0.5)

# Ardisik iki kaya arasindaki en buyuk bosluk (test: ziplama mesafesinin icinde mi)
func bosluklar() -> Array:
	var l := []
	var sirali := []
	for i in kayalar.size():
		sirali.append(i)
	sirali.sort_custom(func(a, b): return kayalar[a]["v0"] < kayalar[b]["v0"])
	var son_v1 := -INF
	for i in sirali:
		var k: Dictionary = kayalar[i]
		if son_v1 > -INF and float(k["v0"]) > son_v1:
			l.append(float(k["v0"]) - son_v1)
		son_v1 = maxf(son_v1, float(k["v1"]))
	return l
