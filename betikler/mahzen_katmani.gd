extends "res://betikler/karakter_katmani.gd"

# Golge Mahzeni karakter katmani: bir ekran yarisi = bir oda (yari 0 mavi, yari 1 kirmizi).
# Alev Diyari'nin karakter_katmani.gd'sini genisletir: figur cizimi, parcaciklar ve takim halkasi
# ortak. Burada: yalnizca bu odadaki figurler, karanlikta silik sovalye / yalniz golem gozleri,
# isigin yonu ruhtan gelir, oda bazli parcaciklar ve efektler.

# Golem uyari simgesi deseni; renk ve sureler oyun.denge alanlarindan (isaret_*, goz_*)
const ISARET_FARK := ["...", ".#.", ".#.", ".#.", "...", ".#."]    # '!' 3x5 (ilk satir bos pay)
# Golem basina: parla (beyaz goz), sonuk (soluk goz), isaret ("!"), isaret_t (kalan sn)
var _goz := [{"parla": 0.0, "sonuk": 0.0, "isaret": "", "isaret_t": 0.0},
		{"parla": 0.0, "sonuk": 0.0, "isaret": "", "isaret_t": 0.0}]

func _ana() -> Node:
	return kaynak if kaynak != null else self

func _goz_durumu(t: int) -> Dictionary:
	return _ana()._goz[t]

func _process(dt: float) -> void:
	if oyun == null or oyun.mahzen == null:
		return
	if kaynak == null and not oyun.ekran_dondur:
		_parcacik_guncelle(minf(dt, 1.0 / 20.0))
	queue_redraw()

func _parcacik_guncelle(dt: float) -> void:
	_parcacik_yaslan(dt)
	for gz in _goz:
		gz["parla"] = maxf(0.0, gz["parla"] - dt)
		gz["sonuk"] = maxf(0.0, gz["sonuk"] - dt)
		gz["isaret_t"] = maxf(0.0, gz["isaret_t"] - dt)
	_mahzen_parcaciklari(dt)

func _parcacik_gorunur(q: Dictionary) -> bool:
	return q.get("oda", yari) == yari

# Odaya etiketli parcacik
func _ek(oda: int, tur: int, u: float, v: float, z: float, hiz: Vector3, omur: float,
		renk := Color(0, 0, 0, 0)) -> void:
	var n := _parcalar.size()
	_parcacik_ek(tur, u, v, z, hiz, omur, renk)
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
					_ek(oda, P.KIVILCIM, u + _rng.randfn(0.0, 0.1), v + _rng.randfn(0.0, 0.1), 0.9,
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
				if o.get("isabet", true):
					for i in 18:
						var ac3 := TAU * float(i) / 18.0
						_ek(oda, P.PUF, mu + cos(ac3) * 0.3, mv + sin(ac3) * 0.3, 0.9,
								Vector3(cos(ac3) * 3.2 + f.x * 1.5, sin(ac3) * 3.2 + f.y * 1.5, 0.0), 0.35)
				else:
					# iska: yalnizca 6 gri puf, kisa omurlu
					for i in 6:
						var ac3 := TAU * float(i) / 6.0
						_ek(oda, P.PUF, mu + cos(ac3) * 0.2, mv + sin(ac3) * 0.2, 0.9,
								Vector3(cos(ac3) * 1.8 + f.x * 1.0, sin(ac3) * 1.8 + f.y * 1.0, 0.0), 0.2,
								Color("#8a8f98"))
			"muhur_gorundu":
				# gizli muhur isikta ilk belirdi: muhur_gorundu_run_sayisi runluk kisa halka
				var rn: int = oyun.denge.muhur_gorundu_run_sayisi
				var rh: float = oyun.denge.muhur_gorundu_hizi
				for i in rn:
					var ac6 := TAU * (float(i) + _rng.randf() * 0.3) / float(rn)
					_ek(oda, P.RUN, u + cos(ac6) * 0.3, v + sin(ac6) * 0.3, 0.1 + _rng.randf() * 0.5,
							Vector3(cos(ac6) * rh, sin(ac6) * rh, 0.8), 0.35)
			"muhur_isindi":
				# odak isigi (13 Aralik, yer tutucu): muhrun runlari yukari parlayarak kalkar
				for i in 10:
					var ac7 := TAU * float(i) / 10.0
					_ek(oda, P.RUN, u + cos(ac7) * 0.5, v + sin(ac7) * 0.5, 0.1,
							Vector3(cos(ac7) * 0.4, sin(ac7) * 0.4, 1.6), 0.45)
			"golem_fark_etti":
				var gz: Dictionary = _goz[oda]
				gz["parla"] = oyun.denge.goz_parlama_fark
				gz["sonuk"] = 0.0
				gz["isaret"] = "!"
				gz["isaret_t"] = oyun.denge.isaret_omru
			"golem_devriyeye_dondu":
				var gz2: Dictionary = _goz[oda]
				gz2["sonuk"] = oyun.denge.goz_sonme_donus
				gz2["parla"] = 0.0
				gz2["isaret"] = ""
				gz2["isaret_t"] = 0.0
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
		if _rng.randf() < dt * oyun.denge.kivilcim_yayim:
			_ek(k["oda"], P.KIVILCIM, k["u"], k["v"], 0.7,
					Vector3(_rng.randfn(0.0, 1.2), _rng.randfn(0.0, 1.2), 2.6), 0.55)

func _ciz() -> void:
	if oyun == null or oyun.mahzen == null:
		return
	_ol = oyun.yari_olcek[yari]
	_kp = oyun.yari_kam_px[yari]
	_parcaciklari_ciz(false)
	_odak_halkalari()
	for f in oyun.odadaki_figurler(yari):
		match f["tur"]:
			"sovalye":
				var sv: MahzenSovalye = f["nesne"]
				if _figur_ekranda(sv.u, sv.v, 0.0, 2.0, 0.75):
					_sovalye_ciz(sv)
			"ruh":
				var r: MahzenRuh = f["nesne"]
				if not _figur_ekranda(r.u, r.v, r.z, 2.1, 0.6):
					continue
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

# ODAK ISIGI (13 Aralik, yer tutucu; Kaan yeniden cizer): isinan muhrun cevresinde saat yonunde dolan
# harf halkasi; isinmisken halka tam ve yanip soner (sabit iki kademe, bulaniklik yok).
func _odak_halkalari() -> void:
	var d: MahzenDenge = oyun.denge
	var boyut := HUCRE + Vector2(0.4, 0.4)
	for m: Muhur in oyun.mahzen.muhurler[yari]:
		if m.kirik or not m.aydinlik or m.isinma <= 0.0:
			continue
		var n: int = maxi(4, d.odak_halka_hucre)
		var dolu := int(floor(m.isinma * n + 0.001))
		var yanip: bool = m.isinmis and fmod(oyun.zaman * 4.0, 1.0) < 0.5
		var yar: float = d.muhur_yaricapi * 1.25
		for i in n:
			var a := -PI * 0.5 + TAU * float(i) / float(n)
			var e := ekran(m.u + cos(a) * yar, m.v + sin(a) * yar, 0.05)
			var yer := Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE
			if i < dolu:
				var c := Color("#fff2b0") if yanip else Color("#ffc94a")
				draw_rect(Rect2(yer, boyut), Color(c.r * 0.5, c.g * 0.38, c.b * 0.1, 1.0))
				draw_char(yazi, yer + Vector2(0.2, _taban), "#" if m.isinmis else "*", BOY, c)
			else:
				draw_rect(Rect2(yer, boyut), Color(0.12, 0.09, 0.03, 0.9))
				draw_char(yazi, yer + Vector2(0.2, _taban), ".", BOY, Color("#8a6a2a"))

# Figurun ekran kutusu (golem_gozleri ayri tutulur) kendi yarisinin disindaysa _figur hic cagrilmaz.
# Kutu golge_mahzeni.gd'deki ust katman kutusundan genis: uzuv, halka ve golge payi var.
func _figur_ekranda(u: float, v: float, z: float, boy: float, en: float) -> bool:
	var fo: float = oyun.denge.figur_olcegi
	var alt := ekran(u, v, z)
	var ust := ekran(u, v, z + boy * fo)
	var gx: float = en * fo * _ol * 1.5 + 24.0
	var kutu := Rect2(alt.x - gx, ust.y - 40.0, gx * 2.0, alt.y - ust.y + 80.0)
	return Rect2(960.0 * yari, 0.0, 960.0, 1080.0).intersects(kutu)

func _isik(u: float, v: float) -> float:
	return 1.0 + oyun.denge.isik_parlama_katsayisi * oyun.isik_seviyesi(yari, u, v)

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
	return lerpf(en_cok, 0.0, clampf(seviye / oyun.denge.karanlik_esigi, 0.0, 1.0))

func _sovalye_ciz(s: MahzenSovalye) -> void:
	var L: float = oyun.isik_seviyesi(yari, s.u, s.v)
	figur_karanlik = _karanlik(L, oyun.denge.sovalye_karanlik)
	figur_halka = true
	_figur(Figur.sovalye(s, true), s.u, s.v, 0.0, s.yon, s.takim, s, true)
	figur_karanlik = 0.0

func _golem_ciz(g: Golem) -> void:
	var L: float = oyun.isik_seviyesi(yari, g.u, g.v)
	var gz := _goz_durumu(g.oda)
	if L > 0.0 or oyun.tam_aydinlik:
		if _figur_ekranda(g.u, g.v, 0.0, 2.4, 1.15):
			figur_karanlik = _karanlik(L, oyun.denge.figur_karanlik_golem)
			figur_halka = false
			_figur(Figur.golem(g), g.u, g.v, 0.0, g.yon, g.oda, g, true)
			figur_karanlik = 0.0
			figur_halka = true
			if gz["parla"] > 0.0:
				_goz_parlat(g)
	else:
		_golem_gozleri(g, gz)
	_golem_isareti(g, gz)
	_golem_yavas(g)

# Gozlerin ekran hucresi (iki goz).
func _goz_hucreleri(g: Golem) -> Array:
	var fo: float = oyun.denge.figur_olcegi
	var f := Vector2(cos(g.yon), sin(g.yon))
	var p := Vector2(-f.y, f.x)
	var kok := ekran(g.u, g.v, 0.0)
	var l := []
	for e in Figur.golem_gozleri(g):
		var w := ekran(g.u + e.y * f.x + e.x * p.x, g.v + e.y * f.y + e.x * p.y, e.z)
		var s := kok + (w - kok) * fo
		l.append(Vector2i(floori(s.x / HUCRE.x), floori(s.y / HUCRE.y)))
	return l

# Aydinlikta golem fark edince gozler 0,3 sn beyaz (figurun ustune iki hucre).
func _goz_parlat(g: Golem) -> void:
	var boyut := HUCRE + Vector2(0.4, 0.4)
	for h in _goz_hucreleri(g):
		for dx in range(-1, 2):
			var yer := Vector2(h + Vector2i(dx, 0)) * HUCRE
			draw_rect(Rect2(yer, boyut), Color(0.5, 0.5, 0.5, 1.0))
			draw_char(yazi, yer + Vector2(0.2, _taban), "@" if dx == 0 else "o", BOY, Color.WHITE)

# Gozlerin 3 ince hucre ustunde '!' (fark etti), denge.isaret_omru sn. '?' yok (Ali K7).
# Konum gozlerden turetilir: karanlikta yeni yer bilgisi vermez. Koyu hale dolgusu 0,9.
func _golem_isareti(g: Golem, gz: Dictionary) -> void:
	if gz["isaret_t"] <= 0.0 or gz["isaret"] == "":
		return
	var gh := _goz_hucreleri(g)
	var orta := Vector2i((gh[0].x + gh[1].x) / 2, mini(gh[0].y, gh[1].y))
	var desen: Array = ISARET_FARK
	var renk: Color = oyun.denge.isaret_rengi_fark
	var kok := Vector2i(orta.x - 1, orta.y - 3 - desen.size())
	var boyut := HUCRE + Vector2(0.4, 0.4)
	for y in range(-1, desen.size() + 1):
		for x in range(-1, 4):
			var dolu := _desen_dolu(desen, x, y)
			var yer := Vector2(kok + Vector2i(x, y)) * HUCRE
			if dolu:
				draw_rect(Rect2(yer, boyut), Color(renk.r * 0.45, renk.g * 0.45, renk.b * 0.45, 1.0))
				draw_char(yazi, yer + Vector2(0.2, _taban), "#", BOY, renk)
			elif _desen_dolu(desen, x - 1, y) or _desen_dolu(desen, x + 1, y) or _desen_dolu(desen, x, y - 1) \
					or _desen_dolu(desen, x, y + 1) or _desen_dolu(desen, x - 1, y - 1) or _desen_dolu(desen, x + 1, y - 1) \
					or _desen_dolu(desen, x - 1, y + 1) or _desen_dolu(desen, x + 1, y + 1):
				draw_rect(Rect2(yer, boyut), Color(0, 0, 0, 0.9))

func _desen_dolu(desen: Array, x: int, y: int) -> bool:
	if y < 0 or y >= desen.size() or x < 0 or x > 2:
		return false
	return String(desen[y])[x] == "#"

# Kalkan isabet edince golemin ustunde yavaslama suresince donen 3 '~'.
func _golem_yavas(g: Golem) -> void:
	if g.yavas_kalan <= 0.0:
		return
	var fo: float = oyun.denge.figur_olcegi
	var boyut := HUCRE + Vector2(0.4, 0.4)
	for i in 3:
		var a: float = oyun.zaman * oyun.denge.yavas_simge_hizi + TAU * i / 3.0
		var e := ekran(g.u + cos(a) * oyun.denge.yavas_simge_yaricapi, g.v + sin(a) * oyun.denge.yavas_simge_yaricapi, 2.4 * fo)
		var yer := Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE
		for dx in range(-2, 3):
			var y2 := yer + Vector2(dx, 0) * HUCRE
			var orta: bool = absi(dx) <= 1
			draw_rect(Rect2(y2, boyut), Color(0.1, 0.24, 0.34, 1.0) if orta else Color(0, 0, 0, 0.9))
			if orta:
				draw_char(yazi, y2 + Vector2(0.2, _taban), "~", BOY, Color("#c4eeff"))

# Karanlikta golemden yalnizca iki parlayan goz gorunur (dolgulu iki hucre + soluk hale).
func _golem_gozleri(g: Golem, gz: Dictionary) -> void:
	var fo: float = oyun.denge.figur_olcegi
	var f := Vector2(cos(g.yon), sin(g.yon))
	var p := Vector2(-f.y, f.x)
	var kok := ekran(g.u, g.v, 0.0)
	var boyut := HUCRE + Vector2(0.4, 0.4)
	var goz_c: Color = Color.WHITE if gz["parla"] > 0.0 else oyun.denge.goz_rengi
	var sonuk := 0.5 if gz["sonuk"] > 0.0 else 1.0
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
					draw_rect(Rect2(yer, boyut), Color(0.22, 0.34, 0.05, 1.0) * sonuk if gz["parla"] <= 0.0 else Color(0.5, 0.5, 0.5, 1.0))
					draw_char(yazi, yer + Vector2(0.2, _taban), "@" if dx == 0 else "o", BOY,
							Color(goz_c.r * sonuk, goz_c.g * sonuk, goz_c.b * sonuk, 1.0))
				elif absi(dx) <= 1 or dy == -1 or dy == 0:
					draw_rect(Rect2(yer, boyut), Color(0.06, 0.1, 0.01, 0.9))
					draw_char(yazi, yer + Vector2(0.2, _taban), ".", BOY, Color(0.5, 0.75, 0.15, 0.7))

# Sahte kivilcim (yaricap, kademe esikleri/alfalari ve son sonme: denge alanlari): titreyen parlak harf obegi (isigi golgelendirici verir).
func _kivilcim_ciz(k: Dictionary) -> void:
	var kalan: float = k["kalan"]
	var e := ekran(k["u"], k["v"], 0.7 + sin(oyun.zaman * 6.0) * 0.05)
	var h := Vector2i(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y))
	var boyut := HUCRE + Vector2(0.4, 0.4)
	var son := clampf(kalan / oyun.denge.kivilcim_sonum_suresi, 0.0, 1.0)     # son 0,6 sn soner
	var renkler := [Color("#fff6c8"), Color("#ffd65a"), Color("#ff9a2a")]
	var yar: float = oyun.denge.kivilcim_cizim_yaricapi
	var esik: Vector2 = oyun.denge.kivilcim_kademe_esikleri
	var alfa: Vector3 = oyun.denge.kivilcim_kademe_alfalari
	for dy in range(-5, 6):
		for dx in range(-9, 10):
			var r := Vector2(dx * 0.55, dy).length()
			if r > yar:
				continue
			var kat := clampi(int(r * 0.5), 0, 2)
			var c: Color = renkler[kat]
			# 3 sabit kademe (GORSEL_YON: bulaniklik / bloom yok): surekli alfa gradyani yok
			c.a = son * (alfa.x if r < esik.x else (alfa.y if r < esik.y else alfa.z))
			var yer := Vector2(h + Vector2i(dx, dy)) * HUCRE
			draw_rect(Rect2(yer, boyut), Color(c.r * 0.6, c.g * 0.42, c.b * 0.12, c.a))
			var harf := "@" if r < esik.x else ("*" if r < esik.y else "+")
			if fmod(oyun.zaman * 7.0 + dx * 0.7 + dy * 1.3, 2.0) < 0.5 and r > 0.6:
				harf = "'"
			draw_char(yazi, yer + Vector2(0.2, _taban), harf, BOY, c)

# Sersem sovalyenin basinin ustunde donen yildizlar (figurlerden sonra: golem ortmesin).
func _sersem_yildizlari(s: MahzenSovalye) -> void:
	if s.sersem_kalan <= 0.0:
		return
	var fo: float = oyun.denge.figur_olcegi
	var boyut := HUCRE + Vector2(0.4, 0.4)
	var merkezler := []
	for i in 4:
		var a: float = oyun.zaman * 5.0 + TAU * i / 4.0
		var e := ekran(s.u + cos(a) * 0.5, s.v + sin(a) * 0.5, 1.9 * fo + 0.35)
		merkezler.append(Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE)
	# once koyu hale (golem gövdesinden ayrilsin): arti isaretinin kosegi ve uc halkasi, dolgu 0,9 siyah
	for h in merkezler:
		for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
				Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)]:
			draw_rect(Rect2(h + Vector2(d) * HUCRE, boyut), Color(0, 0, 0, 0.9))
	for h in merkezler:
		for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var yer: Vector2 = h + Vector2(d) * HUCRE
			var orta: bool = d == Vector2i.ZERO
			draw_rect(Rect2(yer, boyut), Color(0.45, 0.38, 0.05, 1.0) if orta else Color(0.18, 0.15, 0.02, 0.95))
			draw_char(yazi, yer + Vector2(0.2, _taban), "*" if orta else "+", BOY, Color("#fff2a0") if orta else Color("#ffd23a"))
