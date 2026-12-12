extends Node2D

# Karakterleri, bag cizgisini ve dunyaya bagli gostergeleri ASCII hucresine cizer.
# Hucre 3,6x6 px (zemin 6x10'dan ince): figur ayrintili, zemin kaba.

const HUCRE := Vector2(3.2, 5.4)
const BOY := 6
const IX := 0.70710678
const IY := 0.35355339

var oyun: Node = null
var yazi: SystemFont
var _taban := 0.0
var _parcalar: Array = []     # ASCII parcaciklar: duman, buhar, kivilcim
var _rng := RandomNumberGenerator.new()

enum P { DUMAN, BUHAR, KIVILCIM }

const P_HARF := {
	P.DUMAN: [".", "-", "~", "~", "=", "\u2248"],
	P.BUHAR: [".", "o", "O", "*", "%", "@"],
	P.KIVILCIM: [".", "'", "+", "*", "#"],
}
const P_RENK := {
	P.DUMAN: [Color("#2a2730"), Color("#6b6572"), Color("#a8a2b2")],
	P.BUHAR: [Color("#8fb6d8"), Color("#d8e8f6"), Color("#ffffff")],
	P.KIVILCIM: [Color("#ff4a12"), Color("#ffb13c"), Color("#fff0b4")],
}

func _ready() -> void:
	yazi = Dokular.yazi_tipi(700)
	_taban = (HUCRE.y - yazi.get_height(BOY)) / 2.0 + yazi.get_ascent(BOY)
	z_index = 10

func izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * 0.8660254)

func ekran(u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * oyun.olcek - oyun.kam_px

func _process(dt: float) -> void:
	if oyun == null or oyun.parkur == null:
		return
	_parcacik_guncelle(minf(dt, 1.0 / 20.0))
	queue_redraw()

func _parcacik_ek(tur: int, u: float, v: float, z: float, hiz: Vector3, omur: float) -> void:
	if _parcalar.size() > 420:
		return
	_parcalar.append({"tur": tur, "u": u, "v": v, "z": z,
			"h": hiz, "t": 0.0, "omur": omur})

func _parcacik_guncelle(dt: float) -> void:
	var kalan := []
	for q in _parcalar:
		q["t"] += dt
		if q["t"] >= q["omur"]:
			continue
		var h: Vector3 = q["h"]
		q["u"] += h.x * dt
		q["v"] += h.y * dt
		q["z"] += h.z * dt
		if q["tur"] == P.KIVILCIM:
			h.z -= 9.0 * dt
			q["h"] = h
		kalan.append(q)
	_parcalar = kalan
	if oyun == null or oyun.parkur == null:
		return
	# isinan odun tuter (plan 8: isi 60'i gecince ince duman), yanan odun kivilcim sacar
	for t in 2:
		var s: Sovalye = oyun.sovalyeler[t]
		if s.yandi:
			continue
		var fy := Vector2(cos(s.yon), sin(s.yon))
		var ou: float = s.u - fy.x * 0.2
		var ov: float = s.v - fy.y * 0.2
		var oz: float = s.z + 1.25
		if s.tutustu:
			if _rng.randf() < dt * 26.0:
				_parcacik_ek(P.DUMAN, ou, ov, oz + 1.2,
						Vector3(_rng.randfn(0.0, 0.3), _rng.randfn(0.0, 0.3), 1.5), 1.5)
			if _rng.randf() < dt * 18.0:
				_parcacik_ek(P.KIVILCIM, ou, ov, oz + 0.4,
						Vector3(_rng.randfn(0.0, 1.0), _rng.randfn(0.0, 1.0), 3.2), 0.7)
		elif s.isi > oyun.denge.duman_esigi:
			var p: float = (s.isi - oyun.denge.duman_esigi) / (oyun.denge.isi_ust_siniri - oyun.denge.duman_esigi)
			if _rng.randf() < dt * 10.0 * p:
				_parcacik_ek(P.DUMAN, ou, ov, oz,
						Vector3(_rng.randfn(0.0, 0.2), _rng.randfn(0.0, 0.2), 1.1), 1.3)
		# ruhun sondurmesi: beyaz buhar patlamasi (plan 8)
		var r: Ruh = oyun.ruhlar[t]
		if r.patlama:
			for i in 16:
				var ac := TAU * float(i) / 16.0
				var hiz := 2.4 + _rng.randf() * 2.2
				_parcacik_ek(P.BUHAR, r.patlama_yeri.x, r.patlama_yeri.y, 0.5,
						Vector3(cos(ac) * hiz, sin(ac) * hiz, 1.6 + _rng.randf()), 0.55)

func temizle() -> void:
	_parcalar.clear()

func _draw() -> void:
	if oyun == null or oyun.parkur == null:
		return
	if oyun == null:
		return
	_parcaciklari_ciz()
	for t in 2:
		var s: Sovalye = oyun.sovalyeler[t]
		var r: Ruh = oyun.ruhlar[t]
		_bag_cizgisi(s, r, t)
		_figur(Figur.ruh(r), r.u, r.v, r.z, r.yon, t, r, false)
		_figur(Figur.sovalye(s), s.u, s.v, s.z, s.yon, t, s, true)
		_isi_gostergesi(s, t)
		_enerji_halkasi(r, t)

func _parcaciklari_ciz() -> void:
	for q in _parcalar:
		var yas: float = clampf(q["t"] / q["omur"], 0.0, 1.0)
		var g: Array = P_HARF[q["tur"]]
		var renkler: Array = P_RENK[q["tur"]]
		var i := 0
		var c: Color
		match q["tur"]:
			P.DUMAN:
				i = clampi(int(yas * (g.size() - 1)), 0, g.size() - 1)
				c = renkler[1].lerp(renkler[0], yas)
				c.a = 0.85 * (1.0 - yas)
			P.BUHAR:
				i = clampi(int(yas * (g.size() - 1)), 0, g.size() - 1)
				c = renkler[2].lerp(renkler[0], yas)
				c.a = 0.95 * (1.0 - yas * yas)
			_:
				i = clampi(int((1.0 - yas) * (g.size() - 1)), 0, g.size() - 1)
				c = renkler[2].lerp(renkler[0], yas)
				c.a = 1.0 - yas * 0.6
		var e := ekran(q["u"], q["v"], q["z"])
		var h := Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE
		draw_char(yazi, h + Vector2(0.3, _taban), g[i], BOY, c)

func _isik(u: float, v: float) -> float:
	# kabaca: lav ne kadar yakinsa o kadar sicak isik
	return clampf(1.0 + 1.6 * exp(-maxf(v - oyun.lav_v, 0.0) * 0.16), 0.0, 2.4)

func _figur(uzuvlar: Array, wu: float, wv: float, wz: float, yon: float, takim: int,
		sahip: Object, sovalye_mi: bool) -> void:
	var f := Vector2(cos(yon), sin(yon))
	var p := Vector2(-f.y, f.x)
	var isik := _isik(wu, wv)
	var fo: float = oyun.denge.figur_olcegi
	var kok := ekran(wu, wv, wz)
	var isi := 0.0
	var tutustu := false
	if sovalye_mi:
		isi = sahip.isi
		tutustu = sahip.tutustu

	# Ekran uzayinda isik yonu: asil kaynak arkadaki lav, odun yaniyorsa yukaridan alev.
	var L := ekran(wu, oyun.lav_v, 0.0) - kok
	if L.length() < 1.0:
		L = Vector2(0.0, 1.0)
	L = L.normalized()
	if tutustu:
		L = (L * 0.3 + (ekran(wu, wv, wz + 1.6) - kok).normalized()).normalized()

	# Derinlik: ekranda asagida duran one gelir, yani (du - dv) buyuk olan yakindir.
	var sirali := []
	for uz in uzuvlar:
		var a: Vector3 = uz["a"]
		var b: Vector3 = uz["b"]
		var da := (a.y * f.x + a.x * p.x) - (a.y * f.y + a.x * p.y)
		var db := (b.y * f.x + b.x * p.x) - (b.y * f.y + b.x * p.y)
		sirali.append({"uz": uz, "d": (da + db) * 0.5})
	sirali.sort_custom(func(x, y): return x["d"] < y["d"])

	var hucreler := {}
	var sira := 0
	for kayit in sirali:
		sira += 1
		var uz: Dictionary = kayit["uz"]
		var a2: Vector3 = uz["a"]
		var b2: Vector3 = uz["b"]
		var ea := kok + (ekran(wu + a2.y * f.x + a2.x * p.x, wv + a2.y * f.y + a2.x * p.y, wz + a2.z) - kok) * fo
		var eb := kok + (ekran(wu + b2.y * f.x + b2.x * p.x, wv + b2.y * f.y + b2.x * p.y, wz + b2.z) - kok) * fo
		var rpx: float = uz["r"] * oyun.olcek * 0.95 * fo
		if rpx < 0.8:
			rpx = 0.8
		var uzunluk := maxf(ea.distance_to(eb), 0.001)
		var adim := maxi(2, int(uzunluk / maxf(rpx * 0.55, 1.7)))
		var yr := int(ceil(rpx / HUCRE.y)) + 1
		var xr := int(ceil(rpx / HUCRE.x)) + 1
		for i in adim + 1:
			var nokta := ea.lerp(eb, float(i) / float(adim))
			var mh := Vector2i(floori(nokta.x / HUCRE.x), floori(nokta.y / HUCRE.y))
			for dy in range(-yr, yr + 1):
				for dx in range(-xr, xr + 1):
					var h := mh + Vector2i(dx, dy)
					var merkez := (Vector2(h) + Vector2(0.5, 0.5)) * HUCRE
					var dd := Vector2(merkez.x - nokta.x, (merkez.y - nokta.y) * (HUCRE.x / HUCRE.y))
					var mesafe := dd.length()
					if mesafe > rpx * 0.8:
						continue
					# koyu kutle + dar parlak kenar; kenarin isigi goren yuzu parlar
					var nrm := dd / maxf(mesafe, 0.001)
					var yuz := maxf(0.0, nrm.dot(L))
					var kenar := pow(clampf(mesafe / maxf(rpx * 0.8, 0.001), 0.0, 1.0), 2.0)
					var br := clampf((0.26 + 0.74 * kenar * (0.35 + 0.65 * yuz)) * (0.62 + 0.30 * isik),
							0.0, 1.0)
					if uz["parlak"] > 0.0:
						br = maxf(br, 0.45 + 0.55 * kenar)
					var onceki = hucreler.get(h)
					if onceki != null and onceki["s"] == sira and onceki["br"] >= br:
						continue
					hucreler[h] = {"br": br, "tur": uz["tur"], "s": sira}

	var solgun := 1.0 if sovalye_mi else 0.80
	# figur zeminden ayrissin: bir hucrelik koyu hale + ayak altinda temas golgesi
	var hale := {}
	for h in hucreler:
		for yon2 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k: Vector2i = h + yon2
			if not hucreler.has(k):
				hale[k] = true
	var yer_golge := ekran(wu, wv, 0.0)
	draw_rect(Rect2(yer_golge - Vector2(12.0, 4.5), Vector2(24.0, 9.0)), Color(0, 0, 0, 0.45))
	for h in hale:
		draw_rect(Rect2(Vector2(h) * HUCRE, HUCRE + Vector2(0.4, 0.4)), Color(0, 0, 0, 0.55))
	for h in hucreler:
		var d: Dictionary = hucreler[h]
		var c := Figur.renk(d["tur"], d["br"], takim, isi, tutustu)
		c.a = solgun
		var yer := Vector2(h) * HUCRE
		var dc := c
		dc.a = solgun * 0.42
		draw_rect(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), dc * 0.5)
		draw_char(yazi, yer + Vector2(0.2, _taban), Figur.harf(d["tur"], d["br"]), BOY, c)

func _bag_cizgisi(s: Sovalye, r: Ruh, takim: int) -> void:
	# Plan 8: ince parlak cizgi; gerildikce titrer ve rengi acilir
	var a := ekran(s.u, s.v, s.z + 1.3)
	var b := ekran(r.u, r.v, r.z)
	var n := int(a.distance_to(b) / HUCRE.x)
	if n <= 1:
		return
	var c: Color = Figur.TAKIM_RENGI[takim]
	c = c.lerp(Color.WHITE, 0.8 if r.gergin else 0.3)
	c.a = 0.75 if r.gergin else 0.4
	for i in range(1, n):
		var t := float(i) / float(n)
		var nokta := a.lerp(b, t)
		if r.gergin:
			nokta.y += sin(t * 18.0 + r.faz * 20.0) * 1.6
		var h := Vector2(floori(nokta.x / HUCRE.x), floori(nokta.y / HUCRE.y)) * HUCRE
		draw_char(yazi, h + Vector2(0.3, _taban), "." if not r.gergin else ":", BOY, c)

func _isi_gostergesi(s: Sovalye, takim: int) -> void:
	# Plan 10: sovalyenin basinin ustunde dunyaya bagli kucuk cubuk
	if s.yandi:
		return
	var merkez := ekran(s.u, s.v, s.z + 2.45)
	var genislik := 15
	var oran: float = s.isi / oyun.denge.isi_ust_siniri
	var dolu := int(round(oran * genislik))
	var yanip := s.tutustu and fmod(oyun.zaman, 0.22) < 0.11
	var sol := merkez + Vector2(-genislik * 0.5 * HUCRE.x - 10.0, -4.0)
	draw_rect(Rect2(sol, Vector2(genislik * HUCRE.x + 20.0, HUCRE.y + 8.0)),
			Color(0, 0, 0, 0.72 if s.tutustu else 0.5))
	if s.tutustu:
		var cc := Color("#ffd27a") if yanip else Color("#ff3a12")
		draw_rect(Rect2(sol, Vector2(genislik * HUCRE.x + 20.0, HUCRE.y + 8.0)), cc, false, 2.0)
	for i in genislik:
		var c: Color = Color("#2a2630")
		if i < dolu:
			c = Color("#4aa8ff").lerp(Color("#ff3a16"), oran)
		if s.tutustu:
			c = Color("#ffd27a") if yanip else Color("#ff4a12")
		var yer := merkez + Vector2((i - genislik * 0.5) * HUCRE.x, 0.0)
		draw_char(yazi, yer + Vector2(0.3, _taban), "#" if i < dolu or s.tutustu else "-", BOY, c)
	if s.tutustu:
		var sayi := "ODUN YANIYOR  %.1f" % maxf(s.tutusma_kalan, 0.0)
		var en := yazi.get_string_size(sayi, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(yazi, merkez + Vector2(-en * 0.5, -9.0), sayi, HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
				Color("#fff0b4") if yanip else Color("#ff6a2a"))
	elif s.isi > oyun.denge.duman_esigi:
		draw_string(yazi, merkez + Vector2(genislik * 0.5 * HUCRE.x + 2.0, _taban), "!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ff9a2a"))

func _enerji_halkasi(r: Ruh, takim: int) -> void:
	# Plan 10: ruhun cevresinde halka; dolunca parlar
	var merkez := ekran(r.u, r.v, r.z + 0.25)
	var oran: float = r.enerji / oyun.denge.enerji_ust_siniri
	var n := 16
	var yaricap := 13.0
	var dolu: bool = oyun.denge.enerji_ust_siniri - r.enerji < 0.01
	for i in n:
		var a := TAU * float(i) / float(n) - PI * 0.5
		if float(i) / float(n) > oran:
			continue
		var yer := merkez + Vector2(cos(a) * yaricap * 1.3, sin(a) * yaricap * 0.62)
		var c: Color = Figur.TAKIM_RENGI[takim]
		c = c.lerp(Color.WHITE, 0.6 if dolu else 0.15)
		c.a = 0.95 if dolu else 0.6
		var h := Vector2(floori(yer.x / HUCRE.x), floori(yer.y / HUCRE.y)) * HUCRE
		draw_char(yazi, h + Vector2(0.3, _taban), "@" if dolu else "*", BOY, c)
