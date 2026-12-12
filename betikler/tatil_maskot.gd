class_name TatilMaskot
extends RefCounted

# Dukkan sahiplerinin YER TUTUCU cizimi (ASCII degil, _draw sekilleri; acilista bir kez dokuya pisirilir).
# Kanzi (cicekci): lacivert goril, sari yuz / gobek / el. Indy (kolyeci): beyaz, uzun govdeli kedi, boynunda
# mor kulaklik, renkli patiler (mor, sari; alttaki mavi ve yesil tezgahin arkasinda kalir), kuyruk ucu siyah.
# Ikisi de jam'i duzenleyen ekibin maskotu (referans gorsellere BENZEYEN, bizim elimizden cikan basit cizim;
# Kaan yeniden cizer, kullanim izni jam ekibinden alinacak: CLAUDE.md "Oyun 3" acik noktalar).
# Tezgahin arkasinda belden yukarisi gorunur: tuvalin alt kenari tezgahin ust cizgisine oturur.
# Haller: bekle, selam (iki kare: el sallama), satis (Kanzi basparmak / Indy siritan), red (Kanzi saskin /
# Indy somurtuk), sevinc (bolum bitince).

const EN := 160          # cizim birimi (tuval)
const BOY := 176
const OLCEK := 0.6       # VARSAYIM: ekranda tuvalin bu kati (~96 x 106 px; tentenin altina sigar)
const HALLER := ["bekle", "selam1", "selam2", "satis", "red", "sevinc"]

# --- Kanzi renkleri ---
const K_LAC := Color("#2e4f96")
const K_LAC_A := Color("#4a6cb4")
const K_SARI := Color("#f4c534")
const K_SARI_K := Color("#c8901a")
const K_KONTUR := Color("#0c1230")
# --- Indy renkleri ---
const I_BEYAZ := Color("#f7f4ef")
const I_GOLGE := Color("#d6d0da")
const I_KONTUR := Color("#2a2230")
const I_KULAK := Color("#eaa48e")
const I_MOR := Color("#6e2aa6")
const I_MOR_A := Color("#b27ae6")
const I_MOR_K := Color("#2e0e4e")
const I_PATI := [Color("#8a3ae0"), Color("#f2b42a"), Color("#3a8ae6"), Color("#3ac67a")]
const YANAK := Color(1.0, 0.55, 0.62, 0.55)
const AGIZ := Color("#6a1420")
const DIL := Color("#ef6a80")

static func ciz(ci: CanvasItem, maskot: int, hal: String, o: Vector2, k: float, yazi: Font) -> void:
	if maskot == 0:
		_kanzi(ci, hal, o, k, yazi)
	else:
		_indy(ci, hal, o, k, yazi)

# --- yardimcilar (o: tuval koku, k: olcek) ---

static func _p(o: Vector2, k: float, x: float, y: float) -> Vector2:
	return o + Vector2(x, y) * k

static func _elips(ci: CanvasItem, m: Vector2, r: Vector2, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(m + Vector2(cos(a) * r.x, sin(a) * r.y))
	ci.draw_colored_polygon(pts, c)

static func _kapsul(ci: CanvasItem, a: Vector2, b: Vector2, r: float, c: Color) -> void:
	ci.draw_line(a, b, c, r * 2.0, true)
	ci.draw_circle(a, r, c, true, -1.0, true)
	ci.draw_circle(b, r, c, true, -1.0, true)

# Kalin cizgi yay (aci radyan, y asagi)
static func _yay(ci: CanvasItem, m: Vector2, r: float, a0: float, a1: float, c: Color, w: float) -> void:
	ci.draw_arc(m, r, a0, a1, 20, c, w, true)

# ======================================================================
# Kanzi (goril)
# ======================================================================

static func _kanzi_kollar(hal: String) -> Array:
	# [omuz, dirsek, el] x 2 (sol, sag; izleyiciye gore) tuval biriminde
	match hal:
		"selam1":
			return [[Vector2(28, 116), Vector2(16, 146), Vector2(36, 166)], [Vector2(132, 116), Vector2(150, 84), Vector2(146, 46)]]
		"selam2":
			return [[Vector2(28, 116), Vector2(16, 146), Vector2(36, 166)], [Vector2(132, 116), Vector2(154, 88), Vector2(158, 52)]]
		"satis":
			return [[Vector2(28, 116), Vector2(26, 148), Vector2(52, 134)], [Vector2(132, 116), Vector2(134, 148), Vector2(108, 134)]]
		"red":
			return [[Vector2(28, 116), Vector2(16, 146), Vector2(36, 166)], [Vector2(132, 116), Vector2(130, 128), Vector2(100, 104)]]
		"sevinc":
			return [[Vector2(28, 112), Vector2(14, 70), Vector2(22, 30)], [Vector2(132, 112), Vector2(146, 70), Vector2(138, 30)]]
	return [[Vector2(28, 116), Vector2(16, 146), Vector2(38, 166)], [Vector2(132, 116), Vector2(144, 146), Vector2(122, 166)]]

static func _kanzi(ci: CanvasItem, hal: String, o: Vector2, k: float, yazi: Font) -> void:
	var kol := _kanzi_kollar(hal)
	var zip := -6.0 if hal == "sevinc" else 0.0
	var ok := o + Vector2(0.0, zip * k)
	# 1) kontur gecisi (her parca biraz buyuk, koyu)
	var kw := 3.0
	for gecis in 2:
		var lac := K_KONTUR if gecis == 0 else K_LAC
		var sari := K_KONTUR if gecis == 0 else K_SARI
		var e := (kw if gecis == 0 else 0.0)
		_elips(ci, _p(ok, k, 80, 134), Vector2(64 + e, 48 + e) * k, lac)                 # omuzlar / govde
		_elips(ci, _p(ok, k, 80, 36), Vector2(15 + e, 12 + e) * k, lac)                  # tepe tutamı
		_elips(ci, _p(ok, k, 40, 68), Vector2(10 + e, 11 + e) * k, lac)                  # kulaklar
		_elips(ci, _p(ok, k, 120, 68), Vector2(10 + e, 11 + e) * k, lac)
		_elips(ci, _p(ok, k, 80, 68), Vector2(41 + e, 39 + e) * k, lac)                  # bas
		for i in 2:
			var a: Array = kol[i]
			_kapsul(ci, _p(ok, k, a[0].x, a[0].y), _p(ok, k, a[1].x, a[1].y), (13 + e) * k, lac)
			_kapsul(ci, _p(ok, k, a[1].x, a[1].y), _p(ok, k, a[2].x, a[2].y), (11 + e) * k, lac)
		_elips(ci, _p(ok, k, 80, 146), Vector2(34 + e, 30 + e) * k, sari)                # gobek
		_elips(ci, _p(ok, k, 80, 62), Vector2(31 + e, 17 + e) * k, sari)                 # goz cevresi
		_elips(ci, _p(ok, k, 80, 86), Vector2(28 + e, 20 + e) * k, sari)                 # agiz cevresi
		_elips(ci, _p(ok, k, 40, 68), Vector2(5, 6) * k, sari if gecis == 1 else lac)    # kulak ici
		_elips(ci, _p(ok, k, 120, 68), Vector2(5, 6) * k, sari if gecis == 1 else lac)
		# eller (sari)
		for i in 2:
			var el: Vector2 = kol[i][2]
			_kanzi_el(ci, hal, i, _p(ok, k, el.x, el.y), k, sari, e)
	# 2) govde parlakligi (sol ust), gobek golgesi
	_elips(ci, _p(ok, k, 56, 116), Vector2(14, 8) * k, K_LAC_A)
	_yay(ci, _p(ok, k, 80, 150), 18 * k, 0.4, 2.7, K_SARI_K, 2.0 * k)
	# 3) yuz
	var gk := 8.0
	var bk := 4.0
	match hal:
		"red":
			gk = 11.0
			bk = 3.0
	if hal == "sevinc":
		# kapali mutlu gozler (^ ^)
		_yay(ci, _p(ok, k, 68, 62), 7 * k, PI + 0.3, TAU - 0.3, K_KONTUR, 3.0 * k)
		_yay(ci, _p(ok, k, 92, 62), 7 * k, PI + 0.3, TAU - 0.3, K_KONTUR, 3.0 * k)
	else:
		for x in [68.0, 92.0]:
			ci.draw_circle(_p(ok, k, x, 59), (gk + 1.5) * k, K_KONTUR, true, -1.0, true)
			ci.draw_circle(_p(ok, k, x, 59), gk * k, Color.WHITE, true, -1.0, true)
			var bx := 1.0 if hal != "satis" else 0.0
			ci.draw_circle(_p(ok, k, x + bx, 60), bk * k, Color("#101018"), true, -1.0, true)
	# kaslar
	if hal == "red":
		ci.draw_line(_p(ok, k, 56, 42), _p(ok, k, 76, 44), K_KONTUR, 3.0 * k, true)
		ci.draw_line(_p(ok, k, 84, 44), _p(ok, k, 104, 40), K_KONTUR, 3.0 * k, true)
	else:
		ci.draw_line(_p(ok, k, 58, 46), _p(ok, k, 76, 48), K_KONTUR, 3.0 * k, true)
		ci.draw_line(_p(ok, k, 84, 48), _p(ok, k, 102, 46), K_KONTUR, 3.0 * k, true)
	# burun delikleri
	ci.draw_circle(_p(ok, k, 75, 77), 2.4 * k, K_KONTUR, true, -1.0, true)
	ci.draw_circle(_p(ok, k, 85, 77), 2.4 * k, K_KONTUR, true, -1.0, true)
	# agiz
	match hal:
		"satis", "sevinc":
			var pts := PackedVector2Array()
			for i in 17:
				var a := PI * i / 16.0
				pts.append(_p(ok, k, 80 + cos(a) * 15, 86 + sin(a) * 12))
			ci.draw_colored_polygon(pts, AGIZ)
			_elips(ci, _p(ok, k, 80, 94), Vector2(8, 3.5) * k, DIL)
			ci.draw_line(_p(ok, k, 65, 86), _p(ok, k, 95, 86), K_KONTUR, 2.5 * k, true)
		"red":
			_elips(ci, _p(ok, k, 80, 92), Vector2(7.5, 9) * k, K_KONTUR)
			_elips(ci, _p(ok, k, 80, 93), Vector2(5, 6.5) * k, AGIZ)
			ci.draw_string(yazi, _p(ok, k, 128, 34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * k), K_LAC_A)
			ci.draw_string_outline(yazi, _p(ok, k, 128, 34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * k), int(3 * k), K_KONTUR)
			ci.draw_string(yazi, _p(ok, k, 128, 34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * k), K_LAC_A)
		_:
			_yay(ci, _p(ok, k, 80, 80), 13 * k, 0.45, PI - 0.45, K_KONTUR, 3.0 * k)
	if hal == "sevinc":
		_yildiz(ci, _p(ok, k, 12, 70), 6 * k, K_SARI)
		_yildiz(ci, _p(ok, k, 150, 64), 5 * k, K_SARI)

static func _kanzi_el(ci: CanvasItem, hal: String, i: int, m: Vector2, k: float, c: Color, e: float) -> void:
	var acik := hal == "sevinc" or (i == 1 and (hal == "selam1" or hal == "selam2"))
	ci.draw_circle(m, (12 + e) * k, c, true, -1.0, true)
	if acik:
		# acik avuc: dort parmak yukari
		for f in 4:
			var x := -9.0 + f * 6.0
			_kapsul(ci, m + Vector2(x, -6) * k, m + Vector2(x * 1.25, -18) * k, (3.2 + e * 0.6) * k, c)
		_kapsul(ci, m + Vector2(-10 if i == 1 else 10, 2) * k, m + Vector2(-18 if i == 1 else 18, -4) * k, (3.2 + e * 0.6) * k, c)
	elif hal == "satis":
		# basparmak yukari
		_kapsul(ci, m + Vector2(0, -8) * k, m + Vector2(0, -24) * k, (4.5 + e * 0.6) * k, c)

static func _yildiz(ci: CanvasItem, m: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0 - PI * 0.5
		var rr := r if i % 2 == 0 else r * 0.4
		pts.append(m + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, c)

# ======================================================================
# Indy (beyaz, uzun govdeli kedi)
# ======================================================================

static func _indy_kollar(hal: String) -> Array:
	# [omuz, el] x 2 (sol mor, sag sari)
	match hal:
		"selam1":
			return [[Vector2(62, 114), Vector2(60, 166)], [Vector2(100, 114), Vector2(130, 62)]]
		"selam2":
			return [[Vector2(62, 114), Vector2(60, 166)], [Vector2(100, 114), Vector2(140, 72)]]
		"satis":
			return [[Vector2(62, 114), Vector2(70, 150)], [Vector2(100, 114), Vector2(92, 150)]]
		"red":
			return [[Vector2(62, 114), Vector2(84, 134)], [Vector2(100, 114), Vector2(76, 134)]]
		"sevinc":
			return [[Vector2(62, 112), Vector2(36, 48)], [Vector2(100, 112), Vector2(126, 48)]]
	return [[Vector2(62, 114), Vector2(60, 166)], [Vector2(100, 114), Vector2(102, 166)]]

static func _indy(ci: CanvasItem, hal: String, o: Vector2, k: float, yazi: Font) -> void:
	var kol := _indy_kollar(hal)
	var zip := -6.0 if hal == "sevinc" else 0.0
	var ok := o + Vector2(0.0, zip * k)
	var kw := 3.0
	# kuyruk (govdenin arkasinda): beyaz, ucu siyah
	var kuyruk := [Vector2(104, 160), Vector2(132, 140), Vector2(148, 110), Vector2(150, 84), Vector2(142, 62)]
	var sal := 6.0 if hal == "sevinc" else 0.0
	for gecis in 2:
		for i in kuyruk.size() - 1:
			var a: Vector2 = kuyruk[i] + Vector2(sal * i / 4.0, 0)
			var b: Vector2 = kuyruk[i + 1] + Vector2(sal * (i + 1) / 4.0, 0)
			var c := I_KONTUR if gecis == 0 else (Color("#16121a") if i >= 2 else I_BEYAZ)
			_kapsul(ci, _p(ok, k, a.x, a.y), _p(ok, k, b.x, b.y), (8.0 - i * 0.8 + (kw if gecis == 0 else 0.0)) * k, c)
	for gecis in 2:
		var bz := I_KONTUR if gecis == 0 else I_BEYAZ
		var e := kw if gecis == 0 else 0.0
		# govde: uzun yuvarlatilmis dikdortgen
		ci.draw_rect(Rect2(_p(ok, k, 52 - e, 104), Vector2(56 + e * 2, 80) * k), bz)
		_elips(ci, _p(ok, k, 80, 108), Vector2(28 + e, 20 + e) * k, bz)
		# kollar (beyaz, uclari renkli)
		for i in 2:
			var a: Array = kol[i]
			_kapsul(ci, _p(ok, k, a[0].x, a[0].y), _p(ok, k, a[1].x, a[1].y), (8 + e) * k, bz)
		# kulaklar
		for s in [-1.0, 1.0]:
			var t := PackedVector2Array([_p(ok, k, 80 + s * (22 - e * 0.3), 44), _p(ok, k, 80 + s * (34 + e), 14 - e),
				_p(ok, k, 80 + s * (44 + e), 54)])
			ci.draw_colored_polygon(t, bz)
		# bas
		_elips(ci, _p(ok, k, 80, 66), Vector2(42 + e, 34 + e) * k, bz)
		# sac tutami
		var tutam := PackedVector2Array([_p(ok, k, 70, 36), _p(ok, k, 86 + e * 0.3, 16 - e), _p(ok, k, 90, 36)])
		ci.draw_colored_polygon(tutam, bz)
	# kulak ici
	for s in [-1.0, 1.0]:
		var ic := PackedVector2Array([_p(ok, k, 80 + s * 26, 44), _p(ok, k, 80 + s * 34, 22), _p(ok, k, 80 + s * 40, 50)])
		ci.draw_colored_polygon(ic, I_KULAK)
	# govde golgesi ve gogus tuyleri
	ci.draw_line(_p(ok, k, 70, 128), _p(ok, k, 76, 140), I_GOLGE, 2.0 * k, true)
	ci.draw_line(_p(ok, k, 80, 130), _p(ok, k, 84, 142), I_GOLGE, 2.0 * k, true)
	ci.draw_line(_p(ok, k, 90, 128), _p(ok, k, 88, 140), I_GOLGE, 2.0 * k, true)
	# renkli pati uclari
	for i in 2:
		var a: Array = kol[i]
		var yon: Vector2 = (a[1] - a[0]).normalized()
		var uc: Vector2 = a[1]
		_kapsul(ci, _p(ok, k, uc.x - yon.x * 9, uc.y - yon.y * 9), _p(ok, k, uc.x, uc.y), 8 * k, I_PATI[i])
		if hal == "selam1" or hal == "selam2" or hal == "sevinc":
			# pati yastiklari
			ci.draw_circle(_p(ok, k, uc.x, uc.y), 3.2 * k, Color("#f4b0a0"), true, -1.0, true)
	# kulaklik: boyun cevresinde mor bant + iki kulaklik
	_yay(ci, _p(ok, k, 80, 88), 30 * k, 0.15, PI - 0.15, I_MOR_K, 9.0 * k)
	_yay(ci, _p(ok, k, 80, 88), 30 * k, 0.15, PI - 0.15, I_MOR, 5.0 * k)
	for x in [52.0, 108.0]:
		ci.draw_circle(_p(ok, k, x, 100), 14 * k, I_MOR_K, true, -1.0, true)
		ci.draw_circle(_p(ok, k, x, 100), 11.5 * k, I_MOR, true, -1.0, true)
		ci.draw_arc(_p(ok, k, x, 100), 7 * k, 0.0, TAU, 24, I_MOR_A, 2.5 * k, true)
	# yuz
	match hal:
		"satis", "sevinc":
			# kapali, gulen gozler
			_yay(ci, _p(ok, k, 66, 66), 7 * k, PI + 0.4, TAU - 0.4, I_KONTUR, 3.0 * k)
			_yay(ci, _p(ok, k, 94, 66), 7 * k, PI + 0.4, TAU - 0.4, I_KONTUR, 3.0 * k)
			ci.draw_circle(_p(ok, k, 56, 76), 6 * k, YANAK, true, -1.0, true)
			ci.draw_circle(_p(ok, k, 104, 76), 6 * k, YANAK, true, -1.0, true)
		"red":
			# somurtuk: yari kapali goz kapaklari, catik kas
			for x in [66.0, 94.0]:
				_elips(ci, _p(ok, k, x, 66), Vector2(6.5, 7) * k, I_KONTUR)
				ci.draw_rect(Rect2(_p(ok, k, x - 8, 56), Vector2(16, 9) * k), I_BEYAZ)
				ci.draw_line(_p(ok, k, x - 8, 65), _p(ok, k, x + 8, 65), I_KONTUR, 3.0 * k, true)
			ci.draw_line(_p(ok, k, 58, 54), _p(ok, k, 72, 58), I_KONTUR, 2.5 * k, true)
			ci.draw_line(_p(ok, k, 102, 54), _p(ok, k, 88, 58), I_KONTUR, 2.5 * k, true)
		_:
			for x in [66.0, 94.0]:
				_elips(ci, _p(ok, k, x, 66), Vector2(6.5, 8.5) * k, I_KONTUR)
				ci.draw_circle(_p(ok, k, x + 2, 62), 2.4 * k, Color.WHITE, true, -1.0, true)
	# burun
	ci.draw_colored_polygon(PackedVector2Array([_p(ok, k, 76, 74), _p(ok, k, 84, 74), _p(ok, k, 80, 79)]), I_KONTUR)
	# agiz
	match hal:
		"satis":
			# siritan: genis, disli
			ci.draw_rect(Rect2(_p(ok, k, 68, 81), Vector2(24, 8) * k), I_KONTUR)
			ci.draw_rect(Rect2(_p(ok, k, 70, 82), Vector2(20, 5) * k), Color.WHITE)
			for x in [75.0, 80.0, 85.0]:
				ci.draw_line(_p(ok, k, x, 82), _p(ok, k, x, 87), I_GOLGE, 1.2 * k, true)
		"sevinc":
			_elips(ci, _p(ok, k, 80, 86), Vector2(7, 6) * k, I_KONTUR)
			_elips(ci, _p(ok, k, 80, 88), Vector2(4.5, 3) * k, DIL)
		"red":
			_yay(ci, _p(ok, k, 80, 90), 6 * k, PI + 0.5, TAU - 0.5, I_KONTUR, 2.5 * k)
		_:
			_yay(ci, _p(ok, k, 76, 79), 4 * k, 0.2, PI - 0.2, I_KONTUR, 2.2 * k)
			_yay(ci, _p(ok, k, 84, 79), 4 * k, 0.2, PI - 0.2, I_KONTUR, 2.2 * k)
	# biyiklar
	for s in [-1.0, 1.0]:
		ci.draw_line(_p(ok, k, 80 + s * 20, 76), _p(ok, k, 80 + s * 42, 72), I_KONTUR, 1.4 * k, true)
		ci.draw_line(_p(ok, k, 80 + s * 20, 80), _p(ok, k, 80 + s * 42, 82), I_KONTUR, 1.4 * k, true)
	if hal == "sevinc":
		_kalp(ci, _p(ok, k, 20, 40), 7 * k, Color("#ff6aa8"))
		_kalp(ci, _p(ok, k, 146, 30), 6 * k, Color("#ff6aa8"))
	if hal == "red":
		# kucuk kara bulut
		for p in [Vector2(122, 22), Vector2(132, 18), Vector2(140, 24), Vector2(130, 27)]:
			ci.draw_circle(_p(ok, k, p.x, p.y), 6 * k, Color("#4a4458"), true, -1.0, true)

static func _kalp(ci: CanvasItem, m: Vector2, r: float, c: Color) -> void:
	ci.draw_colored_polygon(kalp_noktalari(m, r), c)

# Cizilmis kalp (arayuz ve maskotlar ortak)
static func kalp_noktalari(m: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		pts.append(m + Vector2(x, -y) * r / 16.0)
	return pts

# --- Altin para (Emre 13 Aralik: ASCII degil, yuvarlak cizilmis para). Haritada dokuya pisirilir (kareler:
# yatay olcek = donme), ruhun tasidigi / akan altin ve HUD sayaci ayni cizimin kucuk hali. YER TUTUCU (Kaan).
const PARA_DOLGU := Color("#FFC24A")
const PARA_ACIK := Color("#FFE49A")
const PARA_KOYU := Color("#E08A1E")
const PARA_KONTUR := Color("#4a2408")

static func elips_noktalari(m: Vector2, rx: float, ry: float, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / float(n)
		p.append(m + Vector2(cos(a) * rx, sin(a) * ry))
	return p

# m merkez, r yaricap, sx yatay olcek (0..1; donme), a saydamlik
static func para_ciz(ci: CanvasItem, m: Vector2, r: float, sx := 1.0, a := 1.0) -> void:
	var s := maxf(absf(sx), 0.12)
	var k := func(c: Color) -> Color: return Color(c.r, c.g, c.b, c.a * a)
	ci.draw_colored_polygon(elips_noktalari(m, (r + 1.6) * s + 0.6, r + 1.6), k.call(PARA_KONTUR))
	# kenar (koyu altin) ve yuz
	ci.draw_colored_polygon(elips_noktalari(m, r * s, r), k.call(PARA_KOYU))
	ci.draw_colored_polygon(elips_noktalari(m + Vector2(-0.06 * r * s, -0.04 * r), r * 0.86 * s, r * 0.86), k.call(PARA_DOLGU))
	# ic acik halka
	var halka := elips_noktalari(m, r * 0.64 * s, r * 0.64, 24)
	halka.append(halka[0])
	ci.draw_polyline(halka, k.call(PARA_ACIK), maxf(1.0, r * 0.1), true)
	# ortada yildiz isareti
	if r >= 6.0 and s > 0.35:
		var yp := PackedVector2Array()
		for i in 10:
			var aci := -PI * 0.5 + PI * i / 5.0
			var rr := r * (0.4 if i % 2 == 0 else 0.17)
			yp.append(m + Vector2(cos(aci) * rr * s, sin(aci) * rr))
		ci.draw_colored_polygon(yp, k.call(PARA_KOYU))
	# kucuk parlama vurgusu (sol ust)
	ci.draw_colored_polygon(elips_noktalari(m + Vector2(-0.38 * r * s, -0.4 * r), r * 0.16 * s + 0.4, r * 0.12 + 0.4, 12),
			k.call(Color(1.0, 0.98, 0.9, 0.9)))
