extends "res://betikler/karakter_katmani.gd"

# Golge Mahzeni karakter katmani: bir ekran yarisi = bir oda (yari 0 mavi, yari 1 kirmizi).
# Alev Diyari'nin karakter_katmani.gd'sini genisletir: figur cizimi, parcaciklar ve takim halkasi
# ortak. Burada: yalnizca bu odadaki figurler, karanlikta silik sovalye / yalniz golem gozleri,
# isigin yonu ruhtan gelir, oda bazli parcaciklar ve efektler.

const GOZ_RENGI := Color("#d4ff5a")

func _process(dt: float) -> void:
	if oyun == null or oyun.mahzen == null:
		return
	if kaynak == null and not oyun.ekran_dondur:
		_parcacik_guncelle(minf(dt, 1.0 / 20.0))
	queue_redraw()

func _parcacik_guncelle(dt: float) -> void:
	_parcacik_yaslan(dt)
	_mahzen_parcaciklari(dt)

func _parcacik_gorunur(q: Dictionary) -> bool:
	return q.get("oda", yari) == yari

# Odaya etiketli parcacik
func _ek(oda: int, tur: int, u: float, v: float, z: float, hiz: Vector3, omur: float) -> void:
	var n := _parcalar.size()
	_parcacik_ek(tur, u, v, z, hiz, omur)
	if _parcalar.size() > n:
		_parcalar[n]["oda"] = oda

func _mahzen_parcaciklari(dt: float) -> void:
	# tek seferlik olaylar (golge_mahzeni.gd her kare doldurur)
	for o in oyun.efekt_olaylari:
		var oda: int = o["oda"]
		var u: float = o["u"]
		var v: float = o["v"]
		match o["tur"]:
			"muhur_vurus":
				for i in 14:
					_ek(oda, P.KIVILCIM, u + _rng.randfn(0.0, 0.1), v + _rng.randfn(0.0, 0.1), 0.15,
							Vector3(_rng.randfn(0.0, 1.6), _rng.randfn(0.0, 1.6), 2.0 + _rng.randf() * 2.0), 0.45)
				for i in 6:
					_ek(oda, P.RUN, u + _rng.randfn(0.0, 0.3), v + _rng.randfn(0.0, 0.3), 0.1,
							Vector3(_rng.randfn(0.0, 0.6), _rng.randfn(0.0, 0.6), 1.2), 0.5)
			"muhur_kirildi":
				for i in 28:
					var ac := TAU * float(i) / 28.0
					var hz := 2.0 + _rng.randf() * 2.5
					_ek(oda, P.RUN, u, v, 0.15, Vector3(cos(ac) * hz, sin(ac) * hz, 1.0 + _rng.randf() * 1.5), 0.7)
				for i in 16:
					_ek(oda, P.KIVILCIM, u, v, 0.3, Vector3(_rng.randfn(0.0, 2.0), _rng.randfn(0.0, 2.0), 3.5), 0.6)
			"muhur_kapandi":
				# kiriklar geri toplanir: halkadan merkeze akan run parcaciklari
				for i in 20:
					var ac2 := TAU * float(i) / 20.0
					var r := 1.4
					_ek(oda, P.RUN, u + cos(ac2) * r, v + sin(ac2) * r, 0.6,
							Vector3(-cos(ac2) * r / 0.5, -sin(ac2) * r / 0.5, -1.0), 0.5)
			"kalkan":
				var f := Vector2(cos(o["yon"]), sin(o["yon"]))
				var mu := u + f.x * 0.9
				var mv := v + f.y * 0.9
				for i in 18:
					var ac3 := TAU * float(i) / 18.0
					_ek(oda, P.PUF, mu + cos(ac3) * 0.3, mv + sin(ac3) * 0.3, 0.9,
							Vector3(cos(ac3) * 3.2 + f.x * 1.5, sin(ac3) * 3.2 + f.y * 1.5, 0.0), 0.35)
			"kivilcim":
				for i in 22:
					var ac4 := TAU * float(i) / 22.0
					_ek(oda, P.KIVILCIM, u, v, 0.8, Vector3(cos(ac4) * 3.0, sin(ac4) * 3.0, 2.5), 0.5)
			"kivilcim_bos":
				for i in 6:
					_ek(oda, P.DUMAN, u + _rng.randfn(0.0, 0.15), v + _rng.randfn(0.0, 0.15), o.get("z", 1.0),
							Vector3(_rng.randfn(0.0, 0.3), _rng.randfn(0.0, 0.3), 0.6), 0.6)
			"yakalanma":
				for i in 20:
					var ac5 := TAU * float(i) / 20.0
					_ek(oda, P.TOZ, u + cos(ac5) * 0.4, v + sin(ac5) * 0.4, 0.1,
							Vector3(cos(ac5) * 3.0, sin(ac5) * 3.0, 0.6), 0.45)
	if not oyun.simule_edildi:
		return
	# surekli: golem adim tozu, kivilcim sacan sahte isik
	for t in 2:
		var g: Golem = oyun.golemler[t]
		if g.adim_atti:
			var f2 := Vector2(cos(g.yon), sin(g.yon))
			for i in 7:
				var yan := _rng.randfn(0.0, 0.3)
				_ek(t, P.TOZ, g.u - f2.y * yan, g.v + f2.x * yan, 0.05,
						Vector3(_rng.randfn(0.0, 0.8), _rng.randfn(0.0, 0.8), 0.3 + _rng.randf() * 0.4), 0.4)
	for k in oyun.kivilcimlar:
		if _rng.randf() < dt * 30.0:
			_ek(k["oda"], P.KIVILCIM, k["u"], k["v"], 0.7,
					Vector3(_rng.randfn(0.0, 1.2), _rng.randfn(0.0, 1.2), 2.6), 0.55)

func _ciz() -> void:
	if oyun == null or oyun.mahzen == null:
		return
	_ol = oyun.yari_olcek[yari]
	_kp = oyun.yari_kam_px[yari]
	_parcaciklari_ciz(false)
	for f in oyun.odadaki_figurler(yari):
		match f["tur"]:
			"sovalye":
				_sovalye_ciz(f["nesne"])
			"ruh":
				var r: MahzenRuh = f["nesne"]
				figur_karanlik = 0.0
				figur_halka = true
				_figur(Figur.ruh(r), r.u, r.v, r.z, r.yon, r.takim, r, false)
			"golem":
				_golem_ciz(f["nesne"])
			"kivilcim":
				_kivilcim_ciz(f["nesne"])
	figur_karanlik = 0.0
	figur_halka = true
	_parcaciklari_ciz(true)
	_sersem_yildizlari(oyun.sovalyeler[yari])

func _isik(u: float, v: float) -> float:
	return 1.0 + 1.4 * oyun.isik_seviyesi(yari, u, v)

# Isik odadaki en yakin isik kaynagindan gelir; isik yoksa yukaridan.
func _isik_yonu(wu: float, wv: float, _wz: float, kok: Vector2, _tutustu: bool) -> Vector2:
	var en := {}
	var en_d := INF
	for i in oyun.oda_isiklari[yari]:
		var dd := Vector2(i["u"] - wu, i["v"] - wv).length()
		if dd < en_d:
			en = i
			en_d = dd
	if en.is_empty():
		return Vector2(0.0, -1.0)
	var L := ekran(en["u"], en["v"], 1.2) - kok
	if L.length() < 1.0:
		return Vector2(0.0, -1.0)
	return L.normalized()

func _karanlik(seviye: float, en_cok: float) -> float:
	if oyun.tam_aydinlik:
		return 0.0
	return lerpf(en_cok, 0.0, clampf(seviye / 0.3, 0.0, 1.0))

func _sovalye_ciz(s: MahzenSovalye) -> void:
	var L: float = oyun.isik_seviyesi(yari, s.u, s.v)
	figur_karanlik = _karanlik(L, oyun.denge.sovalye_karanlik)
	figur_halka = true
	_figur(Figur.sovalye(s, true), s.u, s.v, 0.0, s.yon, s.takim, s, true)
	figur_karanlik = 0.0

func _golem_ciz(g: Golem) -> void:
	var L: float = oyun.isik_seviyesi(yari, g.u, g.v)
	if L > 0.0 or oyun.tam_aydinlik:
		figur_karanlik = _karanlik(L, 0.7)
		figur_halka = false
		_figur(Figur.golem(g), g.u, g.v, 0.0, g.yon, g.oda, g, true)
		figur_karanlik = 0.0
		figur_halka = true
	else:
		_golem_gozleri(g)

# Karanlikta golemden yalnizca iki parlayan goz gorunur (dolgulu iki hucre + soluk hale).
func _golem_gozleri(g: Golem) -> void:
	var fo: float = oyun.denge.figur_olcegi
	var f := Vector2(cos(g.yon), sin(g.yon))
	var p := Vector2(-f.y, f.x)
	var kok := ekran(g.u, g.v, 0.0)
	var boyut := HUCRE + Vector2(0.4, 0.4)
	for e in Figur.golem_gozleri(g):
		var w := ekran(g.u + e.y * f.x + e.x * p.x, g.v + e.y * f.y + e.x * p.y, e.z)
		var s := kok + (w - kok) * fo
		var h := Vector2i(floori(s.x / HUCRE.x), floori(s.y / HUCRE.y))
		# 3x2 parlak cekirdek, cevresinde soluk hale (bulaniklik yok: tek tek hucreler)
		for dy in range(-2, 2):
			for dx in range(-2, 3):
				var yer := Vector2(h + Vector2i(dx, dy)) * HUCRE
				var cekirdek := absi(dx) <= 1 and (dy == -1 or dy == 0)
				if cekirdek:
					draw_rect(Rect2(yer, boyut), Color(0.22, 0.34, 0.05, 1.0))
					draw_char(yazi, yer + Vector2(0.2, _taban), "@" if dx == 0 else "o", BOY, GOZ_RENGI)
				elif absi(dx) <= 1 or dy == -1 or dy == 0:
					draw_rect(Rect2(yer, boyut), Color(0.06, 0.1, 0.01, 0.9))
					draw_char(yazi, yer + Vector2(0.2, _taban), ".", BOY, Color(0.5, 0.75, 0.15, 0.7))

# Sahte kivilcim: titreyen parlak harf obegi (isigi golgelendirici verir).
func _kivilcim_ciz(k: Dictionary) -> void:
	var kalan: float = k["kalan"]
	var e := ekran(k["u"], k["v"], 0.7 + sin(oyun.zaman * 6.0) * 0.05)
	var h := Vector2i(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y))
	var boyut := HUCRE + Vector2(0.4, 0.4)
	var son := clampf(kalan / 0.6, 0.0, 1.0)     # son 0,6 sn soner
	var renkler := [Color("#fff6c8"), Color("#ffd65a"), Color("#ff9a2a")]
	for dy in range(-5, 6):
		for dx in range(-9, 10):
			var r := Vector2(dx * 0.55, dy).length()
			if r > 5.2:
				continue
			var kat := clampi(int(r * 0.5), 0, 2)
			var c: Color = renkler[kat]
			c.a = son * (1.0 - r * 0.15)
			var yer := Vector2(h + Vector2i(dx, dy)) * HUCRE
			draw_rect(Rect2(yer, boyut), Color(c.r * 0.6, c.g * 0.42, c.b * 0.12, c.a))
			var harf := "@" if r < 1.2 else ("*" if r < 2.8 else "+")
			if fmod(oyun.zaman * 7.0 + dx * 0.7 + dy * 1.3, 2.0) < 0.5 and r > 0.6:
				harf = "'"
			draw_char(yazi, yer + Vector2(0.2, _taban), harf, BOY, c)

# Sersem sovalyenin basinin ustunde donen yildizlar (figurlerden sonra: golem ortmesin).
func _sersem_yildizlari(s: MahzenSovalye) -> void:
	if s.sersem_kalan <= 0.0:
		return
	var fo: float = oyun.denge.figur_olcegi
	var boyut := HUCRE + Vector2(0.4, 0.4)
	for i in 4:
		var a: float = oyun.zaman * 5.0 + TAU * i / 4.0
		var e := ekran(s.u + cos(a) * 0.5, s.v + sin(a) * 0.5, 1.9 * fo)
		var h := Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE
		for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var yer := h + Vector2(d) * HUCRE
			var orta: bool = d == Vector2i.ZERO
			draw_rect(Rect2(yer, boyut), Color(0.45, 0.38, 0.05, 1.0) if orta else Color(0.18, 0.15, 0.02, 0.95))
			draw_char(yazi, yer + Vector2(0.2, _taban), "*" if orta else "+", BOY, Color("#fff2a0") if orta else Color("#ffd23a"))
