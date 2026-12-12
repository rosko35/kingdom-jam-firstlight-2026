extends Node2D

# Karakterleri, bag cizgisini ve dunyaya bagli gostergeleri ASCII hucresine cizer.
# Hucre 3,6x6 px (zemin 6x10'dan ince): figur ayrintili, zemin kaba.

const HUCRE := Vector2(3.2, 5.4)
const BOY := 6
const IX := 0.70710678
const IY := 0.35355339

var oyun: Node = null
# Bolunmus ekran: hangi yarinin kamerasiyla cizilir (-1 = tek ekran).
var yari := -1
# Bolunmus ekranin ikinci katmani parcaciklari kendisi hesaplamaz, bundan okur.
var kaynak: Node = null
var _ol := 48.0
var _kp := Vector2.ZERO
var yazi: SystemFont
var _taban := 0.0
var _parcalar: Array = []     # ASCII parcaciklar: duman, buhar, kivilcim
var _rng := RandomNumberGenerator.new()
var cizim_ms := 0.0           # _draw suresi (kayan ortalama), FPS olcumu icin

enum P { DUMAN, BUHAR, KIVILCIM, TOZ, PUF, RUN }

# Alt siniflar (Golge Mahzeni) icin: 0 = normal, 1 = tamamen karanlik (yalniz koyu siluet).
var figur_karanlik := 0.0
# false: ayak altinda takim halkasi / temas golgesi cizilmez (golem).
var figur_halka := true
# > 0: figur ic dolgusu bu kadar kademeye yuvarlanir (daha az cizim cagrisi). 0 = eski davranis.
var dolgu_kademesi := 0

const P_HARF := {
	P.RUN: ["@", "#", "*", "+", ":", "."],  # Golge Mahzeni: muhur kiriklari
	P.DUMAN: [".", "-", "~", "~", "=", "\u2248"],
	P.BUHAR: [".", "o", "O", "*", "%", "@"],
	P.KIVILCIM: [".", "'", "+", "*", "#"],
	P.TOZ: ["%", "*", "~", ":", "."],       # plan 8 "Toz": atilma izi, yasladikca incelir
	P.PUF: ["o", "o", "o", "."],            # sicrama kalkisi: kucuk beyaz puf halkasi
}
const P_RENK := {
	P.RUN: [Color("#3a1a6a"), Color("#a070ff"), Color("#f0e0ff")],
	P.DUMAN: [Color("#2a2730"), Color("#6b6572"), Color("#a8a2b2")],
	P.BUHAR: [Color("#8fb6d8"), Color("#d8e8f6"), Color("#ffffff")],
	P.KIVILCIM: [Color("#ff4a12"), Color("#ffb13c"), Color("#fff0b4")],
	P.TOZ: [Color("#4a3a30"), Color("#9a8470"), Color("#e8d8c0")],
	P.PUF: [Color("#9aa4b0"), Color("#dfe6ee"), Color("#ffffff")],
}
var _onceki_z := [0.0, 0.0]   # sicrama kalkisini yakalamak icin

func _ready() -> void:
	yazi = Dokular.yazi_tipi(700)
	_taban = (HUCRE.y - yazi.get_height(BOY)) / 2.0 + yazi.get_ascent(BOY)
	z_index = 10

func izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * 0.8660254)

func ekran(u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * _ol - _kp

func _process(dt: float) -> void:
	if oyun == null or oyun.parkur == null:
		return
	if kaynak == null and not oyun.ekran_dondur:
		_parcacik_guncelle(minf(dt, 1.0 / 20.0))
	queue_redraw()

func _parcacik_ek(tur: int, u: float, v: float, z: float, hiz: Vector3, omur: float) -> void:
	if _parcalar.size() > 420:
		return
	_parcalar.append({"tur": tur, "u": u, "v": v, "z": z,
			"h": hiz, "t": 0.0, "omur": omur})

func _parcacik_guncelle(dt: float) -> void:
	_parcacik_yaslan(dt)
	_parcacik_uret(dt)

# Parcaciklari hareket ettirir, omru dolanlari atar (Alev Diyari ve Golge Mahzeni ortak).
func _parcacik_yaslan(dt: float) -> void:
	var kalan := []
	var liste: Array = kaynak._parcalar if kaynak != null else _parcalar
	for q in liste:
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

# Alev Diyari'nin parcacik kaynaklari (odun dumani, atilma tozu, sicrama pufu, buhar).
func _parcacik_uret(dt: float) -> void:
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
		if oyun.simule_edildi:
			# atilma: arkada kisa omurlu toz izi (plan 8 "Toz: kosu, inis, atilma")
			if s.atilma_kalan > 0.0:
				var oran := dt * 150.0             # ~150 parcacik/sn (0,25 sn atilmada ~38), kare hizindan bagimsiz
				var n := int(oran) + int(_rng.randf() < oran - floorf(oran))
				for i in n:
					var yan := _rng.randfn(0.0, 0.22)
					_parcacik_ek(P.TOZ, s.u - fy.x * 0.35 - fy.y * yan, s.v - fy.y * 0.35 + fy.x * yan,
							0.08 + _rng.randf() * 0.55,
							Vector3(-fy.x * 1.6 + _rng.randfn(0.0, 0.3), -fy.y * 1.6 + _rng.randfn(0.0, 0.3),
							0.4 + _rng.randf() * 0.5), 0.30 + _rng.randf() * 0.15)
			# sicrama kalkisi: ayak altinda kucuk beyaz puf halkasi
			if _onceki_z[t] <= 0.0 and s.z > 0.0:
				for i in 10:
					var ac := TAU * (float(i) + _rng.randf() * 0.4) / 10.0
					_parcacik_ek(P.PUF, s.u + cos(ac) * 0.25, s.v + sin(ac) * 0.25, 0.04,
							Vector3(cos(ac) * 1.7, sin(ac) * 1.7, 0.25), 0.32)
			_onceki_z[t] = s.z
		# ruhun sondurmesi: beyaz buhar patlamasi (plan 8)
		var r: Ruh = oyun.ruhlar[t]
		if r.patlama and oyun.simule_edildi:
			for i in 16:
				var ac := TAU * float(i) / 16.0
				var hiz := 2.4 + _rng.randf() * 2.2
				_parcacik_ek(P.BUHAR, r.patlama_yeri.x, r.patlama_yeri.y, 0.5,
						Vector3(cos(ac) * hiz, sin(ac) * hiz, 1.6 + _rng.randf()), 0.55)

func temizle() -> void:
	_parcalar.clear()

func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_ciz()
	cizim_ms = lerpf(cizim_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.1)

func _ciz() -> void:
	if oyun == null or oyun.parkur == null:
		return
	if oyun == null:
		return
	if yari >= 0:
		_ol = oyun.yari_olcek[yari]
		_kp = oyun.yari_kam_px[yari]
	else:
		_ol = oyun.olcek
		_kp = oyun.kam_px
	_parcaciklari_ciz(false)
	for t in 2:
		var s: Sovalye = oyun.sovalyeler[t]
		var r: Ruh = oyun.ruhlar[t]
		if not _gorunur(s.u, s.v) and not _gorunur(r.u, r.v):
			continue
		_bag_cizgisi(s, r, t)
		_figur(Figur.ruh(r), r.u, r.v, r.z, r.yon, t, r, false)
		_figur(Figur.sovalye(s), s.u, s.v, s.z, s.yon, t, s, true)
		_isi_gostergesi(s, t)
		_enerji_halkasi(r, t)
	_parcaciklari_ciz(true)

# ust = false: duman, buhar, kivilcim (figurlerin arkasinda); true: toz ve puf (figurlerden sonra:
# atilma izi ve kalkis pufu sovalyenin kameraya bakan tarafinda kalir, halka/golge ortmesin).
func _parcaciklari_ciz(ust: bool) -> void:
	var liste: Array = kaynak._parcalar if kaynak != null else _parcalar
	for q in liste:
		var tur: int = q["tur"]
		if (tur == P.TOZ or tur == P.PUF) != ust:
			continue
		if not _parcacik_gorunur(q):
			continue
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
			P.BUHAR, P.PUF:
				i = clampi(int(yas * (g.size() - 1)), 0, g.size() - 1)
				c = renkler[2].lerp(renkler[0], yas)
				c.a = 0.95 * (1.0 - yas * yas)
			P.TOZ:
				i = clampi(int(yas * (g.size() - 1)), 0, g.size() - 1)
				c = renkler[2].lerp(renkler[0], yas)
				c.a = 0.95 * (1.0 - yas * yas)
			_:
				i = clampi(int((1.0 - yas) * (g.size() - 1)), 0, g.size() - 1)
				c = renkler[2].lerp(renkler[0], yas)
				c.a = 1.0 - yas * 0.6
		var e := ekran(q["u"], q["v"], q["z"])
		var h := Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE
		if ust:
			# toz ve puf parlak zeminde (alev, kizgin zemin) kaybolmasin: once ayni tonun
			# koyu dolgusu, ustune harf (GORSEL_YON: hucre once dolgu, sonra harf).
			# Tek ince hucre 1920'de seçilmiyor: genc parcacik 2x2 hucrelik obek, yaslaninca tek hucre.
			var d := Color(c.r * 0.4, c.g * 0.4, c.b * 0.4, c.a * 0.85)
			var obek := 2 if yas < 0.55 else 1
			for oy in obek:
				for ox in obek:
					var hh := h + Vector2(ox, oy) * HUCRE
					draw_rect(Rect2(hh, HUCRE + Vector2(0.4, 0.4)), d)
					draw_char(yazi, hh + Vector2(0.3, _taban), g[i], BOY, c)
			continue
		draw_char(yazi, h + Vector2(0.3, _taban), g[i], BOY, c)

# Alt sinif bir parcacigi bu katmanda gizleyebilir (Golge Mahzeni: baska odadaki parcacik).
func _parcacik_gorunur(_q: Dictionary) -> bool:
	return true

# Ekran uzayinda isigin geldigi yon (birim vektor). Alev Diyari: arkadaki lav; odun yaniyorsa yukaridan alev.
func _isik_yonu(wu: float, _wv: float, wz: float, kok: Vector2, tutustu: bool) -> Vector2:
	var L := ekran(wu, oyun.lav_v, 0.0) - kok
	if L.length() < 1.0:
		L = Vector2(0.0, 1.0)
	L = L.normalized()
	if tutustu:
		L = (L * 0.3 + (ekran(wu, _wv, wz + 1.6) - kok).normalized()).normalized()
	return L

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
	var L := _isik_yonu(wu, wv, wz, kok, tutustu)

	# Derinlik: ekranda asagida duran one gelir, yani (du - dv) buyuk olan yakindir.
	var sirali := []
	for uz in uzuvlar:
		var a: Vector3 = uz["a"]
		var b: Vector3 = uz["b"]
		var da := (a.y * f.x + a.x * p.x) - (a.y * f.y + a.x * p.y)
		var db := (b.y * f.x + b.x * p.x) - (b.y * f.y + b.x * p.y)
		sirali.append({"uz": uz, "d": (da + db) * 0.5})
	sirali.sort_custom(func(x, y): return x["d"] < y["d"])

	# Uzuvlarin ekran geometrisi once hesaplanir: figurun hucre kutusu bilinsin,
	# hucreler sozluk yerine duz dizilerde tutulsun (bolunmus ekranda figur buyuk, hiz gerekli).
	var geo := []
	var kmin := Vector2(INF, INF)
	var kmax := Vector2(-INF, -INF)
	for kayit in sirali:
		var uz: Dictionary = kayit["uz"]
		var a2: Vector3 = uz["a"]
		var b2: Vector3 = uz["b"]
		var ea := kok + (ekran(wu + a2.y * f.x + a2.x * p.x, wv + a2.y * f.y + a2.x * p.y, wz + a2.z) - kok) * fo
		var eb := kok + (ekran(wu + b2.y * f.x + b2.x * p.x, wv + b2.y * f.y + b2.x * p.y, wz + b2.z) - kok) * fo
		var rpx: float = uz["r"] * _ol * 0.95 * fo
		if rpx < 0.8:
			rpx = 0.8
		var yr := int(ceil(rpx / HUCRE.y)) + 1
		var xr := int(ceil(rpx / HUCRE.x)) + 1
		var pay := Vector2((xr + 2) * HUCRE.x, (yr + 2) * HUCRE.y)
		kmin = kmin.min(ea.min(eb) - pay)
		kmax = kmax.max(ea.max(eb) + pay)
		geo.append([ea, eb, rpx, xr, yr, uz])
	if geo.is_empty():
		return
	if yari >= 0 and not Rect2(960.0 * yari, 0.0, 960.0, 1080.0).intersects(Rect2(kmin, kmax - kmin)):
		return
	var x0 := floori(kmin.x / HUCRE.x)
	var y0 := floori(kmin.y / HUCRE.y)
	var gen := floori(kmax.x / HUCRE.x) - x0 + 1
	var yuk := floori(kmax.y / HUCRE.y) - y0 + 1
	var h_br := PackedFloat32Array()
	h_br.resize(gen * yuk)
	var h_tur := PackedInt32Array()
	h_tur.resize(gen * yuk)
	var h_sira := PackedInt32Array()     # 0 = bos hucre
	h_sira.resize(gen * yuk)
	h_sira.fill(0)
	var oran_y := HUCRE.x / HUCRE.y
	var isik_k := 0.62 + 0.30 * isik

	var sira := 0
	# Her uzuv bir kapsul (yuvarlak uclu kalin cizgi). Hucre basina kapsulun eksenine uzaklik
	# tek kez hesaplanir (eskiden eksen boyunca adim adim diskler tek tek taraniyordu: ayni
	# hucre 3-4 kez geziliyordu). Uzaklik olcusunde y, hucre en/boy oraniyla sikistirilir.
	var x_son := x0 + gen - 1
	var y_son := y0 + yuk - 1
	for g in geo:
		sira += 1
		var ea: Vector2 = g[0]
		var eb: Vector2 = g[1]
		var rpx: float = g[2]
		var uz: Dictionary = g[5]
		var tur: int = uz["tur"]
		var parlak: bool = uz["parlak"] > 0.0
		var esik := rpx * 0.8
		var esik2 := esik * esik
		var esik_b := maxf(esik, 0.001)
		var ey := esik / oran_y
		var ax := ea.x
		var ay := ea.y * oran_y
		var vx := eb.x - ea.x
		var vy := (eb.y - ea.y) * oran_y
		var l2 := maxf(vx * vx + vy * vy, 0.000001)
		var cx0 := maxi(x0, floori((minf(ea.x, eb.x) - esik) / HUCRE.x))
		var cx1 := mini(x_son, floori((maxf(ea.x, eb.x) + esik) / HUCRE.x))
		var cy0 := maxi(y0, floori((minf(ea.y, eb.y) - ey) / HUCRE.y))
		var cy1 := mini(y_son, floori((maxf(ea.y, eb.y) + ey) / HUCRE.y))
		for hy in range(cy0, cy1 + 1):
			var py := (float(hy) + 0.5) * HUCRE.y * oran_y - ay
			var satir := (hy - y0) * gen - x0
			for hx in range(cx0, cx1 + 1):
				var px := (float(hx) + 0.5) * HUCRE.x - ax
				var t := clampf((px * vx + py * vy) / l2, 0.0, 1.0)
				var ddx := px - vx * t
				var ddy := py - vy * t
				var m2 := ddx * ddx + ddy * ddy
				if m2 > esik2:
					continue
				var mesafe := sqrt(m2)
				# koyu kutle + dar parlak kenar; kenarin isigi goren yuzu parlar
				var md := maxf(mesafe, 0.001)
				var yuz := maxf(0.0, (ddx * L.x + ddy * L.y) / md)
				var kenar := mesafe / esik_b
				kenar *= kenar
				var br := clampf((0.26 + 0.74 * kenar * (0.35 + 0.65 * yuz)) * isik_k, 0.0, 1.0)
				if parlak:
					br = maxf(br, 0.45 + 0.55 * kenar)
				var ix := satir + hx
				if h_sira[ix] == sira and h_br[ix] >= br:
					continue
				h_br[ix] = br
				h_tur[ix] = tur
				h_sira[ix] = sira

	# Zeminden ayrisma kipi (denge.karakter_belirginlik): 0 eski, 1 = A neon kenar, 2 = B kontur
	var kip: int = oyun.denge.karakter_belirginlik
	var solgun := 1.0 if sovalye_mi else 0.80
	var takim_renk: Color = Figur.TAKIM_RENGI[takim]
	var yer_golge := ekran(wu, wv, 0.0)
	if not figur_halka:
		pass
	elif kip == 2:
		# plan 8 "Takim halkasi": ayak altinda takim renginde ince halka (ruhta yere dusen izdusumu)
		_takim_halkasi(wu, wv, takim, (0.46 if sovalye_mi else 0.36) * fo)
	else:
		# figur zeminden ayrissin: ayak altinda temas golgesi
		draw_rect(Rect2(yer_golge - Vector2(12.0, 4.5), Vector2(24.0, 9.0)), Color(0, 0, 0, 0.45))
	# bir hucrelik koyu hale; B'de koseler de dahil ve neredeyse opak (zemini karartip ayirir)
	var hale_renk := Color(0, 0, 0, 0.9 if kip == 2 else 0.55)
	var boyut := HUCRE + Vector2(0.4, 0.4)
	# A: dis kenar hucreleri parlak takim renginde, koyu takim tonu dolgu ustunde (bulaniklik yok)
	var neon := takim_renk.lerp(Color.WHITE, 0.28)
	var neon_dolgu := Color(takim_renk.r * 0.35, takim_renk.g * 0.35, takim_renk.b * 0.35, 1.0)
	# yalnizca ekranda (bolunmus ekranda kendi yarisinda) kalan hucreler cizilir
	var sol_px := 960.0 * yari if yari >= 0 else 0.0
	var sag_px := sol_px + (960.0 if yari >= 0 else 1920.0)
	var xa := maxi(1, floori(sol_px / HUCRE.x) - 1 - x0)
	var xb := mini(gen - 1, floori(sag_px / HUCRE.x) + 1 - x0)
	var ya := maxi(1, -1 - y0)
	var yb := mini(yuk - 1, floori(1080.0 / HUCRE.y) + 1 - y0)
	# Hale: ayni satirdaki bitisik hale hucreleri tek dikdortgen (cizim cagrisi az, gorunum ayni).
	for yy in range(ya, yb):
		var bas := -1
		for xx in range(xa, xb + 1):
			var hale := false
			if xx < xb:
				var ix := yy * gen + xx
				if h_sira[ix] == 0:
					hale = h_sira[ix - 1] != 0 or h_sira[ix + 1] != 0 or h_sira[ix - gen] != 0 or h_sira[ix + gen] != 0
					if not hale and kip == 2:
						hale = h_sira[ix - gen - 1] != 0 or h_sira[ix - gen + 1] != 0 \
								or h_sira[ix + gen - 1] != 0 or h_sira[ix + gen + 1] != 0
			if hale and bas < 0:
				bas = xx
			elif not hale and bas >= 0:
				draw_rect(Rect2(Vector2(x0 + bas, y0 + yy) * HUCRE,
						Vector2((xx - bas) * HUCRE.x + 0.4, boyut.y)), hale_renk)
				bas = -1
	# Dolgu ayni satirda ayni renkteyse tek dikdortgen; harfler hucre hucre.
	# dolgu_kademesi > 0 (Golge Mahzeni): koyu ic dolgu bu kadar kademeye yuvarlanir, seritler uzar.
	var onbellek := {}
	for yy in range(ya, yb):
		var bas := -1
		var bas_renk := Color()
		for xx in range(xa, xb + 1):
			var ix := yy * gen + xx
			var dolgu := Color(0, 0, 0, 0)
			var dolu := xx < xb and h_sira[ix] != 0
			var harf := ""
			var harf_renk := Color()
			if dolu:
				var br: float = h_br[ix]
				if kip == 1 and (h_sira[ix - 1] == 0 or h_sira[ix + 1] == 0
						or h_sira[ix - gen] == 0 or h_sira[ix + gen] == 0):
					dolgu = neon_dolgu
					harf = Figur.harf(h_tur[ix], maxf(br, 0.85))
					harf_renk = neon
				else:
					# renk ve harf, parlaklik 64 kademeye yuvarlanip figur basina bir kez hesaplanir
					var anahtar: int = h_tur[ix] * 64 + int(br * 63.0 + 0.5)
					var hazir: Array = onbellek.get(anahtar, [])
					if hazir.is_empty():
						var bq := float(anahtar % 64) / 63.0
						var c := Figur.renk(h_tur[ix], bq, takim, isi, tutustu)
						c.a = solgun
						var dc := c
						if kip == 2:
							# opak koyu ic dolgu: zemin harfleri figurun arkasindan gorunmez (ruh biraz saydam kalir)
							dc = Color(c.r * 0.3, c.g * 0.3, c.b * 0.3, 1.0 if sovalye_mi else 0.86)
							c.a = 1.0 if sovalye_mi else 0.95
						else:
							dc.a = solgun * 0.42
							dc *= 0.5
						if figur_karanlik > 0.0:
							# Golge Mahzeni: isik disinda silik siluet (parlak uzuvlar, or. golem gozu, sonmez)
							var kk := 1.0 - figur_karanlik * (0.35 if h_tur[ix] == Figur.Tur.GOZ else 1.0)
							c = Color(c.r * kk, c.g * kk, c.b * kk, c.a)
							dc = Color(dc.r * kk, dc.g * kk, dc.b * kk, dc.a)
						if dolgu_kademesi > 0:
							var q := float(dolgu_kademesi)
							dc = Color(snappedf(dc.r, 1.0 / q / 4.0), snappedf(dc.g, 1.0 / q / 4.0),
									snappedf(dc.b, 1.0 / q / 4.0), dc.a)
						hazir = [c, dc, Figur.harf(h_tur[ix], bq)]
						onbellek[anahtar] = hazir
					dolgu = hazir[1]
					harf = hazir[2]
					harf_renk = hazir[0]
			if bas >= 0 and (not dolu or dolgu != bas_renk):
				draw_rect(Rect2(Vector2(x0 + bas, y0 + yy) * HUCRE,
						Vector2((xx - bas) * HUCRE.x + 0.4, boyut.y)), bas_renk)
				bas = -1
			if dolu:
				if bas < 0:
					bas = xx
					bas_renk = dolgu
		# harfler dolgunun ustune (ayni satirin dolgusu bittikten sonra)
		for xx in range(xa, xb):
			var ix := yy * gen + xx
			if h_sira[ix] == 0:
				continue
			var br2: float = h_br[ix]
			var yer := Vector2(x0 + xx, y0 + yy) * HUCRE
			if kip == 1 and (h_sira[ix - 1] == 0 or h_sira[ix + 1] == 0
					or h_sira[ix - gen] == 0 or h_sira[ix + gen] == 0):
				draw_char(yazi, yer + Vector2(0.2, _taban), Figur.harf(h_tur[ix], maxf(br2, 0.85)), BOY, neon)
				continue
			var hz: Array = onbellek[h_tur[ix] * 64 + int(br2 * 63.0 + 0.5)]
			draw_char(yazi, yer + Vector2(0.2, _taban), hz[2], BOY, hz[0])


# B: yerde, karakterin altinda takim renginde ince halka. Hucreler karakter izgarasina oturur;
# harf, halkanin o noktadaki ekran egimine gore secilir (- / | \).
func _takim_halkasi(wu: float, wv: float, takim: int, yaricap: float) -> void:
	var renk: Color = Figur.TAKIM_RENGI[takim].lerp(Color.WHITE, 0.35)
	var t_renk: Color = Figur.TAKIM_RENGI[takim]
	# dolgu ayni tonun %40i (GORSEL_YON: once dolgu, ustune harf)
	var golge := Color(t_renk.r * 0.4, t_renk.g * 0.4, t_renk.b * 0.4, 1.0)
	var boyut := HUCRE + Vector2(0.4, 0.4)
	var merkez := ekran(wu, wv, 0.0)
	# halkanin ici koyu: temas golgesi
	# dunyadaki R yaricapli daire ekranda R x R/2 yari eksenli elips olur
	# (golge de hucre hucre: kutu degil, elipsin icine dusen hucreler)
	var yari_eksen := Vector2(yaricap, yaricap * 0.5) * _ol * 0.8
	var gx0 := floori((merkez.x - yari_eksen.x) / HUCRE.x)
	var gx1 := floori((merkez.x + yari_eksen.x) / HUCRE.x)
	var gy0 := floori((merkez.y - yari_eksen.y) / HUCRE.y)
	var gy1 := floori((merkez.y + yari_eksen.y) / HUCRE.y)
	for gy in range(gy0, gy1 + 1):
		var dy := ((gy + 0.5) * HUCRE.y - merkez.y) / maxf(yari_eksen.y, 0.001)
		for gx in range(gx0, gx1 + 1):
			var dx := ((gx + 0.5) * HUCRE.x - merkez.x) / maxf(yari_eksen.x, 0.001)
			if dx * dx + dy * dy <= 1.0:
				draw_rect(Rect2(Vector2(gx, gy) * HUCRE, boyut), Color(0, 0, 0, 0.38))
	var cizildi := {}
	var n := maxi(32, int(yaricap * _ol * 2.5))
	for i in n:
		var a := TAU * float(i) / float(n)
		var e := ekran(wu + cos(a) * yaricap, wv + sin(a) * yaricap, 0.0)
		var h := Vector2i(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y))
		if cizildi.has(h):
			continue
		cizildi[h] = true
		# teget: d/da (cos a, sin a) -> ekranda (u,v) tegetinin izdusumu
		var tu := -sin(a)
		var tv := cos(a)
		var te := Vector2((tu + tv) * IX, (tu - tv) * IY)
		var harf := "="
		var eg := absf(te.y) / maxf(absf(te.x), 0.001)
		if eg > 2.2:
			harf = "|"
		elif eg > 0.45:
			harf = "/" if te.x * te.y < 0.0 else "\\"
		var yer := Vector2(h) * HUCRE
		draw_rect(Rect2(yer, boyut), golge)
		draw_char(yazi, yer + Vector2(0.2, _taban), harf, BOY, renk)

# Bolunmus ekranda yarinin disinda kalan figur hic cizilmez (kirpma zaten tasmayi keser).
func _gorunur(u: float, v: float) -> bool:
	if yari < 0:
		return true
	var e := ekran(u, v, 1.0)
	return Rect2(960.0 * yari - 260.0, -260.0, 960.0 + 520.0, 1080.0 + 520.0).has_point(e)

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
