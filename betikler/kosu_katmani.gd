extends "res://betikler/karakter_katmani.gd"

# Hayat Kosusu karakter ve efekt katmani. BOLUNMUS EKRAN: her yarinin kendi katmani var (yari = kopru).
# Katman DUNYA PIKSELINE cizer ve kendini o yarinin kamerasi kadar kaydirir (position = -kam, tam piksel):
# harf hucreleri dunyaya civilidir, kamera kayinca harfler titremez / bulanmaz (takim karari, sabit olcek).
# Parcaciklar ve olaylar birinci katmanda islenir; ikinci katman onlari okur (kaynak), her parcacik ait
# oldugu koprunun yarisinda cizilir.
# Cizilenler: ayakli ruh kadin (kosucu), HAYALET sovalye (tuzakci; ici bos parlak kenarli zirh, gozler,
# duman kuyrugu, hizli ucusta silik goruntuler), kutuk sarkaclari, checkpoint fenerleri, kayalarin ruh
# fenerleri ve yukselen isik zerreleri, izleyen ruhlar (kosucuyu izler, olumde dagilir), olulerin kapisi
# (baslangic) ve HAYATA DONUS kapisi (bitis, sicak altin isik), ASCII parcaciklar.
# Tuzak dugmeleri, imlecler, bekleme gostergeleri ve dugme-tuzak cizgisi ASCII DEGIL (takim karari):
# _draw ile temiz sekiller; turun simgesi bir kez dokuya pisirilir (Olum Dansi gibi).
# Not: ust sinifin uye adlariyla cakismamak icin adlar "k_" onekli.

const TOZ_R := [Color("#2a2838"), Color("#6a6680"), Color("#bcb6d0")]
const RUH_R := [Color("#0e3a2c"), Color("#5ad8a8"), Color("#eafff6")]
const BEYAZ_R := [Color("#404858"), Color("#c8d4e4"), Color("#ffffff")]
const GRI_R := [Color("#3a3a44"), Color("#7a7a88"), Color("#a0a0b0")]
const UYARI_RENK := Color("#dff6ff")          # soguk beyaz (sicak renk yalnizca bitis kapisinda)
const ALTIN := Color("#ffd23a")
# tuzak turlerinin simge renkleri (takim renklerinden ve birbirinden ayri): dusen, kutuk, alev, ruzgar
const TUR_RENK := [Color("#b89cff"), Color("#ff8ad8"), Color("#5affc8"), Color("#d8f4ff")]
const TUR_AD := ["DUSEN KAYA", "KUTUK", "RUH ALEVI", "RUZGAR"]
const KURU_ODUN := ["#14161a", "#343840", "#666c78", "#a4acb8", "#e4eaf2"]   # kutuk: agarmis olu odun
const FENER := ["  _  ", " [*] ", " |#| ", " [_] ", "  |  ", "  |  ", "  |  ", " _|_ "]
const RUH_FENERI := [" * ", "(o)", " | ", " | "]
const IZLEYEN := [" .-. ", "(o o)", " )|( ", "  ~  "]
const ZH := Vector2(6.0, 10.0)
const YARI_BOY := Vector2(960.0, 1080.0)

var k_pq: Array = []                 # parcaciklar {s, u, v, z, h, t, omur, g, r, agir}
var k_rng := RandomNumberGenerator.new()
var k_isinlar: Array = []            # yardim isigi {s, a: Vector3, b: Vector3, t, omur, takim}
var k_flas := {}                     # dugme basma parlamasi: "s:i" -> kalan sn
var k_toz_birikim := [0.0, 0.0]
var k_zerre_birikim := [0.0, 0.0]
var k_yazilar: Array = []            # dunyada kisa yazilar {s, metin, u, v, z, t, omur, renk, boy}
var k_kenar: Array = []              # yari degistirme izi {s, y, t, takim, giris}
var k_sutun: Array = []              # yeniden dogma isik sutunu {s, u, v, t, takim}
var k_kil: Array = []                # kil payi agir cekim izi {s, iz: Array, t, takim}
var k_vurus := [0.0, 0.0]            # serit -> isabet parlamasi (sn; duraksama aninda kosucu beyaz parlar ve ruh zerrelerine dagilir)
var k_izleyen: Array = [[], []]      # serit -> izleyen ruhlar {u, v, z, faz, kac: Vector2, korku}
var k_montaj: Array = []             # yalnizca ekran araci: poz montaji {tur, durum, t, u, v, yazi}
var k_dugme_montaj := false         # yalnizca ekran araci: dugme durumlari montaji
var k_ikon: Array = []               # tur -> pisirilmis simge dokusu (bos = dogrudan cizim)
var k_kilit_ikon: Texture2D = null
var _parkur_ref: KosuParkur = null
var _s := 0                          # bu karenin cizdigi kopru
var _ci: CanvasItem                  # o an cizilen tuval (temiz sekiller dogrusal suzgecli alt dugumlere)
var _alt: Node2D                     # dugme-tuzak cizgileri (figurlerin arkasinda)
var _ust: Node2D                     # dugmeler, sayaclar, yazilar, ipuclari (figurlerin onunde)
var _pisirildi := false

func _ready() -> void:
	super()
	k_rng.seed = 77
	_ci = self
	kol_tiplerini_oku()
	# temiz sekiller dogrusal suzgecle (ASCII hucreleri en yakin komsu kalir; harfler bulanmaz)
	_alt = Node2D.new()
	_alt.show_behind_parent = true
	_alt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_alt.draw.connect(_alt_ciz)
	add_child(_alt)
	_ust = Node2D.new()
	_ust.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ust.draw.connect(_ust_ciz)
	add_child(_ust)

func temizle() -> void:
	k_pq.clear()
	k_isinlar.clear()
	k_flas.clear()
	k_yazilar.clear()
	k_kenar.clear()
	k_sutun.clear()
	k_kil.clear()
	_parcalar.clear()
	k_toz_birikim = [0.0, 0.0]
	k_zerre_birikim = [0.0, 0.0]
	_parkur_ref = null

func _ana() -> Node:
	return kaynak if kaynak != null else self

func _process(dt: float) -> void:
	if oyun == null or oyun.parkur == null:
		return
	if kaynak == null:
		if not _pisirildi:
			_pisirildi = true
			if DisplayServer.get_name() != "headless":
				_ikonlari_pisir()
		if _parkur_ref != oyun.parkur:
			_izleyenleri_kur()
		if not oyun.ekran_dondur:
			# isabet duraksamasinda parcaciklar yavas akar (vurus okunur, oyun saati durur)
			var odt := minf(dt, 1.0 / 20.0) if oyun.simule_edildi else (minf(dt, 1.0 / 20.0) * 0.5 if oyun.duraksama > 0.0 and not oyun.duraklatildi else 0.0)
			_olaylar()
			_surekli(odt)
			_parca_guncelle(odt, minf(dt, 1.0 / 20.0))
	if yari >= 0:
		position = -oyun.kam[yari]
		_s = yari
		_ol = oyun.olcek
		_kp = Vector2.ZERO
		cizim_alani = Rect2(oyun.kam[yari], YARI_BOY)
	queue_redraw()
	_alt.queue_redraw()
	_ust.queue_redraw()

# --- isik (soguk, yukaridan-soldan; ruh isiklari asagida) ---

func _isik(_u: float, _v: float) -> float:
	return 1.25

func _isik_yonu(_wu: float, _wv: float, _wz: float, _kok: Vector2, _tutustu: bool) -> Vector2:
	return Vector2(-0.5, -1.0).normalized()

# --- simge pisirme (Olum Dansi gibi: bir kez SubViewport'ta cizilir, sonra doku basilir) ---

const IKON_BOY := 96

func _ikonlari_pisir() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(IKON_BOY * 5, IKON_BOY)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var tuval := Node2D.new()
	tuval.draw.connect(func() -> void:
		for i in 4:
			_simge(tuval, i, Vector2(IKON_BOY * (i + 0.5), IKON_BOY * 0.5), IKON_BOY * 0.36, Color.WHITE, 3.0)
		_kilit_sekli(tuval, Vector2(IKON_BOY * 4.5, IKON_BOY * 0.5), IKON_BOY * 0.36, Color.WHITE, 3.0))
	vp.add_child(tuval)
	add_child(vp)
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	var hepsi := ImageTexture.create_from_image(img)
	var liste: Array = []
	for i in 5:
		var at := AtlasTexture.new()
		at.atlas = hepsi
		at.region = Rect2(IKON_BOY * i, 0, IKON_BOY, IKON_BOY)
		liste.append(at)
	k_kilit_ikon = liste[4]
	liste.resize(4)
	k_ikon = liste

# Turun simgesi (beyaz; disinda koyu kontur). ci: cizilen tuval, c: merkez, r: yaricap.
static func _simge(ci: CanvasItem, tur: int, c: Vector2, r: float, renk: Color, kontur: float) -> void:
	var koyu := Color(0.0, 0.0, 0.0, renk.a)
	for gecis in 2:
		var cr := koyu if gecis == 0 else renk
		var ek := kontur if gecis == 0 else 0.0
		match tur:
			KosuTuzak.Tur.DUSEN:
				# kaya parcasi ve asagi ok
				var tas := PackedVector2Array()
				for k in 7:
					var a := TAU * float(k) / 7.0 + 0.3
					var rr := r * (0.42 + 0.08 * sin(float(k) * 2.7))
					tas.append(c + Vector2(cos(a) * rr * 1.1, sin(a) * rr * 0.85 - r * 0.36))
				if gecis == 0:
					ci.draw_polyline(tas + PackedVector2Array([tas[0]]), cr, ek * 2.0, true)
				ci.draw_colored_polygon(tas, cr)
				ci.draw_line(c + Vector2(0.0, r * 0.12), c + Vector2(0.0, r * 0.62), cr, r * 0.16 + ek, true)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.30 - ek, r * 0.50 - ek * 0.5),
						c + Vector2(r * 0.30 + ek, r * 0.50 - ek * 0.5), c + Vector2(0.0, r * 0.92 + ek)]), cr)
			KosuTuzak.Tur.KUTUK:
				# iki askiyla sarkan kutuk ve savrulma yayi
				ci.draw_line(c + Vector2(-r * 0.55, -r * 0.75), c + Vector2(-r * 0.32, r * 0.05), cr, r * 0.09 + ek, true)
				ci.draw_line(c + Vector2(r * 0.55, -r * 0.75), c + Vector2(r * 0.32, r * 0.05), cr, r * 0.09 + ek, true)
				ci.draw_line(c + Vector2(-r * 0.62, r * 0.18), c + Vector2(r * 0.62, r * 0.18), cr, r * 0.40 + ek, true)
				ci.draw_circle(c + Vector2(-r * 0.62, r * 0.18), r * 0.20 + ek * 0.5, cr)
				ci.draw_circle(c + Vector2(r * 0.62, r * 0.18), r * 0.20 + ek * 0.5, cr)
				ci.draw_arc(c + Vector2(0.0, -r * 0.35), r * 1.05, PI * 0.30, PI * 0.70, 12, cr, r * 0.08 + ek, true)
			KosuTuzak.Tur.ALEV:
				# ruh alevi: iki dilli damla
				var dil := PackedVector2Array()
				for k in 17:
					var tt := float(k) / 16.0
					var a := TAU * tt
					var rr := r * 0.55
					var y := sin(a) * rr * 0.9 + r * 0.25
					var x := cos(a) * rr * (0.75 if sin(a) > 0.0 else 0.75 * (1.0 + sin(a) * 0.4))
					if sin(a) < 0.0:
						y = r * 0.25 + sin(a) * r * (0.85 + 0.25 * cos(a * 2.0))
					dil.append(c + Vector2(x, y) + (Vector2(x, y).normalized() * ek if gecis == 0 else Vector2.ZERO))
				ci.draw_colored_polygon(dil, cr)
				if gecis == 1:
					var ic := PackedVector2Array()
					for k in 13:
						var a := TAU * float(k) / 12.0
						var y := r * 0.36 + (sin(a) * r * 0.26 if sin(a) > 0.0 else sin(a) * r * 0.48)
						ic.append(c + Vector2(cos(a) * r * 0.24, y))
					ci.draw_colored_polygon(ic, Color(0.0, 0.0, 0.0, 0.55 * renk.a))
			KosuTuzak.Tur.RUZGAR:
				# uc kivrimli ruzgar cizgisi
				for k in 3:
					var y := (float(k) - 1.0) * r * 0.42
					var boy := r * (1.25 - absf(float(k) - 1.0) * 0.25)
					var nok := PackedVector2Array()
					for j in 10:
						var tt := float(j) / 9.0
						nok.append(c + Vector2(-boy * 0.6 + tt * boy * 1.1, y + sin(tt * PI * 1.5) * r * 0.10))
					var uc: Vector2 = nok[nok.size() - 1]
					for j in 6:
						var a := -PI * 0.5 + float(j) / 5.0 * PI * 1.3
						nok.append(uc + Vector2(cos(a) - 0.0, sin(a) + 1.0) * r * 0.16 - Vector2(0.0, r * 0.16))
					ci.draw_polyline(nok, cr, r * 0.13 + ek, true)

# Kilit (asma kilit) sekli
static func _kilit_sekli(ci: CanvasItem, c: Vector2, r: float, renk: Color, kontur: float) -> void:
	for gecis in 2:
		var cr := Color(0, 0, 0, renk.a) if gecis == 0 else renk
		var ek := kontur if gecis == 0 else 0.0
		ci.draw_arc(c + Vector2(0.0, -r * 0.12), r * 0.36, PI, TAU, 14, cr, r * 0.16 + ek, true)
		ci.draw_rect(Rect2(c + Vector2(-r * 0.58 - ek, -r * 0.14 - ek), Vector2(r * 1.16 + ek * 2.0, r * 0.84 + ek * 2.0)), cr)
		if gecis == 1:
			ci.draw_circle(c + Vector2(0.0, r * 0.22), r * 0.12, Color(0, 0, 0, 0.8 * renk.a))
			ci.draw_line(c + Vector2(0.0, r * 0.22), c + Vector2(0.0, r * 0.46), Color(0, 0, 0, 0.8 * renk.a), r * 0.08)

func _simge_bas(tur: int, c: Vector2, r: float, renk: Color) -> void:
	var a: Node = _ana()
	if not a.k_ikon.is_empty():
		var boy := r / 0.36
		_ci.draw_texture_rect(a.k_ikon[tur], Rect2(c - Vector2(boy, boy) * 0.5, Vector2(boy, boy)), false, renk)
	else:
		_simge(_ci, tur, c, r, renk, maxf(1.5, r * 0.08))

func _kilit_bas(c: Vector2, r: float, renk: Color) -> void:
	var a: Node = _ana()
	if a.k_kilit_ikon != null:
		var boy := r / 0.36
		_ci.draw_texture_rect(a.k_kilit_ikon, Rect2(c - Vector2(boy, boy) * 0.5, Vector2(boy, boy)), false, renk)
	else:
		_kilit_sekli(_ci, c, r, renk, maxf(1.5, r * 0.08))

# --- izleyen ruhlar (parkur boyunca, koprunun iki yaninda; kosucuyu izler, olumde dagilir) ---

func _izleyenleri_kur() -> void:
	_parkur_ref = oyun.parkur
	var p: KosuParkur = oyun.parkur
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var liste := []
	var v := -8.0
	while v < p.bitis_v + 12.0:
		var yan := -1.0 if r.randf() < 0.6 else 1.0
		liste.append({"du": yan * r.randf_range(4.5, 8.0), "v": v + r.randf_range(-2.0, 2.0),
			"z": r.randf_range(-2.6, 0.6) if yan > 0.0 else r.randf_range(-1.6, 1.2), "faz": r.randf() * TAU})
		v += r.randf_range(4.0, 7.5)
	for s in 2:
		var l := []
		for q in liste:
			l.append({"u": p.serit_u(s) + float(q["du"]), "v": q["v"], "z": q["z"], "faz": q["faz"],
				"kac": Vector2.ZERO, "korku": 0.0})
		k_izleyen[s] = l

# --- parcaciklar ---

func _pe(s: int, u: float, v: float, z: float, hiz: Vector3, omur: float, harfler: Array, renkler: Array, agir := false) -> void:
	if k_pq.size() > 420:
		k_pq.pop_front()
	k_pq.append({"s": s, "u": u, "v": v, "z": z, "h": hiz, "t": 0.0, "omur": omur, "g": harfler, "r": renkler, "agir": agir})

func _patlama(s: int, u: float, v: float, z: float, n: int, hiz: float, omur: float, harfler: Array, renkler: Array,
		yukari := 1.2, agir := false) -> void:
	for i in n:
		var ac := TAU * (float(i) + k_rng.randf() * 0.5) / float(n)
		var hz := hiz * (0.6 + k_rng.randf() * 0.6)
		_pe(s, u, v, z, Vector3(cos(ac) * hz, sin(ac) * hz, yukari * (0.4 + k_rng.randf())),
				omur * (0.7 + k_rng.randf() * 0.5), harfler, renkler, agir)

static func _renk3(c: Color) -> Array:
	return [c.darkened(0.6), c, c.lerp(Color.WHITE, 0.6)]

func _yazi_ekle(s: int, metin: String, u: float, v: float, z: float, omur: float, renk: Color, boy := 15) -> void:
	k_yazilar.append({"s": s, "metin": metin, "u": u, "v": v, "z": z, "t": 0.0, "omur": omur, "renk": renk, "boy": boy})

func _parca_guncelle(dt: float, gercek_dt: float) -> void:
	var kalan := []
	for q in k_pq:
		q["t"] += dt
		if q["t"] >= q["omur"]:
			continue
		var h: Vector3 = q["h"]
		q["u"] += h.x * dt
		q["v"] += h.y * dt
		q["z"] += h.z * dt
		if q["agir"]:
			h.z -= 9.0 * dt
			q["h"] = h
		kalan.append(q)
	k_pq = kalan
	for i in range(k_isinlar.size() - 1, -1, -1):
		k_isinlar[i]["t"] += dt
		if k_isinlar[i]["t"] >= k_isinlar[i]["omur"]:
			k_isinlar.remove_at(i)
	for an in k_flas.keys():
		k_flas[an] -= dt
		if k_flas[an] <= 0.0:
			k_flas.erase(an)
	# yazilar, kenar izleri, isik sutunlari ve kil payi izi gercek zamanla yaslanir (duraksamada da okunur)
	for l in [k_yazilar, k_kenar, k_sutun, k_kil]:
		for e in l:
			e["t"] += gercek_dt
	for s2 in 2:
		k_vurus[s2] = maxf(0.0, k_vurus[s2] - gercek_dt)
	k_yazilar = k_yazilar.filter(func(e): return e["t"] < e["omur"])
	k_kenar = k_kenar.filter(func(e): return e["t"] < 0.7)
	k_sutun = k_sutun.filter(func(e): return e["t"] < 1.0)
	k_kil = k_kil.filter(func(e): return e["t"] < 0.6)
	# izleyen ruhlar: korkunca kacar, sonra yavasca yerine doner
	for s in 2:
		for q in k_izleyen[s]:
			q["faz"] += dt
			if q["korku"] > 0.0:
				q["korku"] = maxf(0.0, q["korku"] - dt)
			var kac: Vector2 = q["kac"]
			q["kac"] = kac * exp(-dt * (0.6 if q["korku"] > 0.0 else 1.4))

# Bu karenin olaylari: her biri kendine ait sekil ve renk
func _olaylar() -> void:
	for e in oyun.efekt_olaylari:
		var t: int = e["takim"]
		var s: int = e.get("serit", t)
		var u: float = e["u"]
		var v: float = e["v"]
		var z: float = e["z"]
		var tc: Color = Figur.TAKIM_RENGI[t]
		match e["tur"]:
			"atilma":
				for i in 10:
					_pe(s, u + k_rng.randfn(0.0, 0.2), v + k_rng.randfn(0.0, 0.2), z + 0.1 + k_rng.randf() * 0.4,
							Vector3(k_rng.randfn(0.0, 0.6), k_rng.randfn(0.0, 0.6), 0.5), 0.35, ["%", "*", ":", "."], _renk3(tc))
			"zipla":
				for i in 6:
					var ac := TAU * float(i) / 6.0
					_pe(s, u + cos(ac) * 0.15, v + sin(ac) * 0.15, z + 0.05, Vector3(cos(ac) * 1.2, sin(ac) * 1.2, 0.1), 0.25,
							[".", "'"], TOZ_R)
			"inis":
				for i in 8:
					var ac := TAU * float(i) / 8.0
					_pe(s, u + cos(ac) * 0.2, v + sin(ac) * 0.2, z + 0.05, Vector3(cos(ac) * 1.6, sin(ac) * 1.6, 0.2), 0.3,
							["o", "o", "."], TOZ_R)
			"kenar":
				# yerde atilma kenarda durdu: ucurum dudaginda kucuk tas kirintisi asagi duser
				for i in 6:
					_pe(s, u + k_rng.randfn(0.0, 0.25), v + k_rng.randfn(0.0, 0.25), z, Vector3(k_rng.randfn(0.0, 0.4),
							k_rng.randfn(0.0, 0.4), 0.4), 0.7, [".", ":"], TOZ_R, true)
			"olum":
				# ruh dagilmasi: takim renginde ve soluk yesil zerreler yukari dagilir; bir kismi nehre duser
				_patlama(s, u, v, z + 0.9, 26, 1.6, 1.1, ["@", "*", "+", ":", "."], _renk3(tc.lerp(Color.WHITE, 0.3)), 2.2)
				_patlama(s, u, v, z + 0.5, 14, 0.9, 1.4, ["o", "~", "."], RUH_R, 1.8)
				for i in 10:
					_pe(s, u + k_rng.randfn(0.0, 0.3), v + k_rng.randfn(0.0, 0.3), z, Vector3(k_rng.randfn(0.0, 0.3),
							k_rng.randfn(0.0, 0.3), -4.0 - k_rng.randf() * 3.0), 1.2, [".", "o", "~"], RUH_R)
				_izleyenleri_korkut(s, u, v)
			"dogma":
				# yeniden dogma: isik zerreleri iceri toplanir + isik sutunu
				for i in 22:
					var ac := TAU * float(i) / 22.0
					var r := 1.6
					_pe(s, u + cos(ac) * r, v + sin(ac) * r, z + 0.2 + k_rng.randf() * 1.4,
							Vector3(-cos(ac) * r * 2.4, -sin(ac) * r * 2.4, 0.3), 0.4, [".", "+", "*", "@"], _renk3(tc))
				k_sutun.append({"s": s, "u": u, "v": v, "t": 0.0, "takim": t})
			"checkpoint":
				_patlama(s, u, v, 2.2, 22, 2.0, 1.0, ["*", "+", "'", "."], _renk3(tc.lerp(Color.WHITE, 0.2)), 3.0, true)
				_yazi_ekle(s, "FENER YANDI", u, v, 3.0, 1.2, tc.lerp(Color.WHITE, 0.4), 15)
			"bitis":
				_patlama(s, u, v, 1.0, 40, 2.4, 1.4, ["*", "@", "+", "."], _renk3(ALTIN), 4.0, true)
				_yazi_ekle(s, "HAYATA DONDU!", u, v, 3.0, 2.5, ALTIN, 20)
			"bas":
				k_flas["%d:%d" % [e["serit"], e["sira"]]] = 0.35
				_patlama(s, u, v, z, 12, 1.8, 0.45, ["*", "+", "'"], _renk3(tc.lerp(Color.WHITE, 0.4)), 1.5, true)
			"bas_bos", "yardim_bos":
				for i in 4:
					_pe(s, u + k_rng.randfn(0.0, 0.2), v + k_rng.randfn(0.0, 0.2), z, Vector3(k_rng.randfn(0.0, 0.3),
							k_rng.randfn(0.0, 0.3), 0.6), 0.6, [".", ":"], GRI_R)
			"bosa":
				# tuzak bosa gitti: tuzakcinin ustunde gri tepki
				for i in 8:
					_pe(s, u + k_rng.randfn(0.0, 0.25), v + k_rng.randfn(0.0, 0.25), z + 0.4, Vector3(k_rng.randfn(0.0, 0.4),
							k_rng.randfn(0.0, 0.4), -0.6), 0.8, ["~", ".", "."], GRI_R)
				_yazi_ekle(s, "BOSA GITTI", u, v, z + 1.25, 1.1, Color("#aab0c0"), 15)
			"hamle":
				var yon: Vector2 = e.get("yon", Vector2.ZERO)
				var mes: float = oyun.denge.hamle_mesafesi
				for i in 14:
					var f := float(i) / 13.0
					_pe(s, u + yon.x * mes * f + k_rng.randfn(0.0, 0.12), v + yon.y * mes * f + k_rng.randfn(0.0, 0.12),
							z + k_rng.randfn(0.0, 0.2), Vector3(0.0, 0.0, 0.3), 0.25 + 0.25 * f, ["~", "-", "."],
							_renk3(tc.lerp(Color("#d8e0ff"), 0.5)))
			"yari_cikis", "yari_giris":
				k_kenar.append({"s": s, "y": e["ekran_y"], "t": 0.0, "takim": t, "giris": e["tur"] == "yari_giris"})
				if e["tur"] == "yari_giris":
					_patlama(s, u, v, z, 14, 1.4, 0.5, ["*", "~", "."], _renk3(tc.lerp(Color.WHITE, 0.4)), 0.5)
			"kilit":
				var tcz: KosuTuzakci = oyun.tuzakcilar[t]
				k_isinlar.append({"s": s, "a": Vector3(tcz.u, tcz.v, tcz.z + 0.3), "b": Vector3(u, v, z), "t": 0.0, "omur": 0.5, "takim": t})
				_patlama(s, u, v, 0.4, 18, 2.6, 0.6, ["#", "=", "+"], _renk3(tc), 0.6)
				_yazi_ekle(s, "KILITLENDI", u, v, 1.6, 1.0, tc.lerp(Color.WHITE, 0.4), 15)
			"yakalama":
				var tcy: KosuTuzakci = oyun.tuzakcilar[t]
				k_isinlar.append({"s": s, "a": Vector3(tcy.u, tcy.v, tcy.z + 0.3), "b": Vector3(u, v, z + 0.8), "t": 0.0, "omur": 0.6, "takim": t})
				_patlama(s, u, v, z + 0.8, 24, 1.8, 0.7, ["*", "o", "+", "."], _renk3(tc.lerp(Color.WHITE, 0.5)), 1.5)
				_yazi_ekle(s, "YAKALADI!", u, v, z + 2.4, 1.0, tc.lerp(Color.WHITE, 0.4), 16)
			"tuzak_etkin":
				_tuzak_efekti(s, e)
			"isabet":
				k_vurus[s] = 0.3
				# tuzak ani: kosucu ruh zerrelerine dagilir gibi parcalanir (yalniz gorsel)
				_patlama(s, u, v, z + 0.9, 18, 2.2, 0.7, ["*", "%", "+", "'"], _renk3(Figur.TAKIM_RENGI[s].lerp(Color.WHITE, 0.5)), 1.4)
				_patlama(s, u, v, z + 0.6, 10, 1.2, 0.9, ["o", ".", "~"], RUH_R, 1.0)
			"kutuk_isabet":
				_patlama(s, u, v, z, 18, 2.4, 0.5, ["*", "#", "+", "'"], [Color("#343840"), Color("#a4acb8"), Color("#f4f8ff")], 1.2, true)
			"ruzgar_isabet":
				for i in 14:
					_pe(s, u + k_rng.randfn(0.0, 0.3), v + k_rng.randfn(0.0, 0.3), z + k_rng.randf() * 1.4,
							Vector3(k_rng.randfn(0.0, 0.5), k_rng.randfn(0.0, 0.5), 1.5), 0.5, ["~", "-", "="], BEYAZ_R)
			"kil_payi":
				# kil payi: kisa agir cekim hissi (silik izler), kivilcim halkasi ve kucuk yazi; oyun saati bozulmaz
				var k: KosuKosucu = oyun.kosucular[s]
				k_kil.append({"s": s, "iz": k.iz.duplicate(true), "t": 0.0, "takim": s})
				_patlama(s, u, v, z + 0.9, 16, 2.0, 0.5, ["*", "+", "'"], _renk3(Color("#e8fbff")), 0.8)
				_yazi_ekle(s, "KIL PAYI!", u, v, z + 2.5, 0.9, Color("#e8fbff"), 17)
			"kandirma":
				# kandirma odulu (13 Aralik, yer tutucu): kisa yazi + takim renginde hiz kivilcimi; hiz izi _surekli'de
				_patlama(s, u, v, z + 0.9, 12, 1.6, 0.45, ["*", "+", "'"], _renk3(tc.lerp(Color.WHITE, 0.5)), 0.6)
				_yazi_ekle(s, "KANDIRDIN!", u, v, z + 2.5, 1.0, tc.lerp(Color.WHITE, 0.55), 17)

func _izleyenleri_korkut(s: int, u: float, v: float) -> void:
	for q in k_izleyen[s]:
		var d := Vector2(float(q["u"]) - u, float(q["v"]) - v)
		if d.length() < 14.0:
			q["kac"] = d.normalized() * (6.0 - d.length() * 0.3)
			q["korku"] = 2.5

func _tuzak_efekti(s: int, e: Dictionary) -> void:
	var u: float = e["u"]
	var v: float = e["v"]
	var tz: KosuTuzak = oyun.parkur.tuzaklar[s][e["sira"]]
	var r: Rect2 = oyun.parkur.kaya_kutu(s, tz.kaya, oyun.zaman)
	match tz.tur:
		KosuTuzak.Tur.DUSEN:
			# kaya kopar: kenarlardan toz ve tas kirintisi asagi saclir
			for i in 26:
				var pu := r.position.x + k_rng.randf() * r.size.x
				var pv := r.position.y + k_rng.randf() * r.size.y
				_pe(s, pu, pv, 0.1 + k_rng.randf() * 0.3, Vector3(k_rng.randfn(0.0, 0.6), k_rng.randfn(0.0, 0.6), 0.6 + k_rng.randf()),
						0.7, ["#", "%", ":", "."], TOZ_R, true)
		KosuTuzak.Tur.ALEV:
			_patlama(s, u, v, 0.3, 16, 1.4, 0.8, ["^", "*", "'", "."], RUH_R, 4.0)
		KosuTuzak.Tur.RUZGAR:
			for i in 16:
				var pu2 := r.position.x + k_rng.randf() * r.size.x
				var pv2 := r.position.y + k_rng.randf() * r.size.y
				_pe(s, pu2, pv2, 0.2 + k_rng.randf() * 0.8, Vector3(tz.yon.x * 7.0, tz.yon.y * 7.0, 1.2), 0.45, ["-", "~", "="], BEYAZ_R)
		KosuTuzak.Tur.KUTUK:
			pass

# Surekli kaynaklar: kosu tozu, dusus, tuzakci dumani, ruh alevi, kutuk izi, fener zerreleri
func _surekli(dt: float) -> void:
	if dt <= 0.0:
		return
	var p: KosuParkur = oyun.parkur
	for t in 2:
		var k: KosuKosucu = oyun.kosucular[t]
		if k.durum == "kosu":
			k_toz_birikim[t] += dt * 14.0
			while k_toz_birikim[t] >= 1.0:
				k_toz_birikim[t] -= 1.0
				var geri := Vector2(cos(k.yon), sin(k.yon)) * -0.25
				_pe(t, k.u + geri.x + k_rng.randfn(0.0, 0.12), k.v + geri.y, k.z + 0.05,
						Vector3(k_rng.randfn(0.0, 0.3) + geri.x * 2.0, geri.y * 2.0, 0.4), 0.32, [":", "."], TOZ_R)
		# kandirma odulu suresince kosucunun arkasinda kisa hiz izi (yer tutucu)
		if k.hiz_odulu_kalan > 0.0 and k.canli() and k.hiz.length() > 0.5 and k_rng.randf() < dt * 30.0:
			var ger := -k.hiz.normalized()
			_pe(t, k.u + ger.x * 0.4 + k_rng.randfn(0.0, 0.1), k.v + ger.y * 0.4 + k_rng.randfn(0.0, 0.1), k.z + 0.3 + k_rng.randf() * 0.9,
					Vector3(ger.x * 3.0, ger.y * 3.0, 0.0), 0.22, ["-", "=", "-"], _renk3(Figur.TAKIM_RENGI[t].lerp(Color.WHITE, 0.45)))
		if k.durum == "dusus" and k_rng.randf() < dt * 30.0:
			_pe(t, k.u, k.v, k.z + 0.8, Vector3(k_rng.randfn(0.0, 0.3), k_rng.randfn(0.0, 0.3), 2.0), 0.6, [".", "'"],
					_renk3(Figur.TAKIM_RENGI[t]))
		var tc: KosuTuzakci = oyun.tuzakcilar[t]
		if k_rng.randf() < dt * 12.0:
			_pe(tc.oda, tc.u + k_rng.randfn(0.0, 0.15), tc.v + k_rng.randfn(0.0, 0.15), tc.z - 1.0,
					Vector3(-tc.hiz.x * 0.15, -tc.hiz.y * 0.15, -0.5), 0.6, ["~", ".", "."], _renk3(Figur.TAKIM_RENGI[t].lerp(Color("#9aa4c0"), 0.5)))
		# ruh fenerlerinden yukselen isik zerreleri (yalniz gorunen fenerler)
		k_zerre_birikim[t] += dt * 3.0
		while k_zerre_birikim[t] >= 1.0:
			k_zerre_birikim[t] -= 1.0
			var fy := _fenerler(t)
			if fy.is_empty():
				break
			var f: Vector3 = fy[k_rng.randi() % fy.size()]
			_pe(t, f.x + k_rng.randfn(0.0, 0.2), f.y + k_rng.randfn(0.0, 0.2), f.z + 0.6,
					Vector3(k_rng.randfn(0.0, 0.08), k_rng.randfn(0.0, 0.08), 0.6 + k_rng.randf() * 0.4), 2.2, [".", "'", ".", " "], RUH_R)
	for s in 2:
		for tz: KosuTuzak in p.tuzaklar[s]:
			if tz.durum != "etkin":
				continue
			var r := p.kaya_kutu(s, tz.kaya, oyun.zaman)
			if tz.tur == KosuTuzak.Tur.ALEV and k_rng.randf() < dt * 40.0:
				_pe(s, r.position.x + k_rng.randf() * r.size.x, r.position.y + k_rng.randf() * r.size.y, 0.4 + k_rng.randf(),
						Vector3(0.0, 0.0, 2.6), 0.5, ["'", "*", "."], RUH_R)
			elif tz.tur == KosuTuzak.Tur.KUTUK and k_rng.randf() < dt * 50.0:
				var ky := p.kutuk_yeri(s, tz.sira, oyun.zaman)
				_pe(s, ky["u"], float(ky["v"]) + k_rng.randf_range(-1.0, 1.0) * float(ky["yari"]), ky["z"],
						Vector3.ZERO, 0.22, ["=", "-", "."], [Color("#343840"), Color("#a4acb8"), Color("#f4f8ff")])

# Kayalardaki ruh fenerleri: her ucuncu tuzaksiz kayanin on-sol kosesinde (gorunenler)
func _fenerler(s: int) -> Array:
	var p: KosuParkur = oyun.parkur
	var l := []
	for i in p.kayalar.size():
		var k: Dictionary = p.kayalar[i]
		if k["tip"] != "kaya" or i % 3 != 1 or int(k["tuzak"]) >= 0:
			continue
		var r := p.kaya_kutu(s, i, oyun.zaman)
		var f := Vector3(r.position.x + 0.3, r.position.y + 0.4, 0.0)
		if oyun.ekranda(s, f.x, f.y, f.z, 40.0):
			l.append(f)
	return l

# --- cizim (dunya pikselinde) ---

func _ciz() -> void:
	if oyun == null or oyun.parkur == null or yari < 0:
		return
	_ol = oyun.olcek
	_kp = Vector2.ZERO
	_s = yari
	cizim_alani = Rect2(oyun.kam[yari], YARI_BOY)
	if k_dugme_montaj:
		return
	if not k_montaj.is_empty():
		_montaj_ciz()
		return
	var a: Node = _ana()
	var p: KosuParkur = oyun.parkur
	var s := _s
	# 1) arka: izleyen ruhlar (koprunun arkasindakiler)
	_izleyenleri_ciz(true)
	# 2) dugme-tuzak cizgileri: _alt_ciz (figurlerin arkasinda)
	_parcalari_ciz(a, false)
	_hayalet_ciz(s)
	# 3) derinlige gore sirali: figurler, kutuklar, fenerler, kapilar
	var liste := []
	var k: KosuKosucu = oyun.kosucular[s]
	if k.durum != "olu":
		liste.append({"tur": "kosucu", "n": s, "d": k.u - k.v})
	for t in 2:
		var tc: KosuTuzakci = oyun.tuzakcilar[t]
		if tc.oda == s:
			liste.append({"tur": "tuzakci", "n": t, "d": tc.u - tc.v + 0.6})
	for i in p.tuzaklar[s].size():
		var tz: KosuTuzak = p.tuzaklar[s][i]
		if tz.tur == KosuTuzak.Tur.KUTUK:
			var c := p.kaya_merkez(s, tz.kaya, oyun.zaman)
			if _gorunur(c.x, c.y, 2.0, 260.0):
				liste.append({"tur": "kutuk", "n": i, "d": c.x - c.y})
	for j in range(1, p.cpler.size()):
		var cy := p.cp_yeri(s, j)
		if _gorunur(cy.x, cy.y, 1.0, 120.0):
			liste.append({"tur": "fener", "n": j, "d": cy.x + 2.6 - cy.y})
	for f in _fenerler(s):
		liste.append({"tur": "ruh_feneri", "n": f, "d": f.x - f.y})
	var su := p.serit_u(s)
	if _gorunur(su, -1.0, 2.0, 420.0):
		liste.append({"tur": "olu_kapisi", "n": 0, "d": su - (-1.0)})
	if _gorunur(su, p.bitis_v + 1.5, 2.0, 520.0):
		liste.append({"tur": "kapi", "n": 0, "d": su - (p.bitis_v + 1.5)})
	liste.sort_custom(func(x, y): return x["d"] < y["d"])
	for f in liste:
		match f["tur"]:
			"kosucu":
				_kosucu_ciz(f["n"])
			"tuzakci":
				_tuzakci_ciz(f["n"])
			"kutuk":
				_kutuk_ciz(s, f["n"])
			"fener":
				_fener_ciz(s, f["n"])
			"ruh_feneri":
				_ruh_feneri_ciz(f["n"])
			"olu_kapisi":
				_olu_kapisi_ciz(s)
			"kapi":
				_kapi_ciz(s)
	_izleyenleri_ciz(false)
	_parcalari_ciz(a, true)
	for e in a.k_sutun:
		if e["s"] == s:
			_sutun_ciz(e)
	# 4) dugmeler, sayaclar, yazilar: _ust_ciz (ASCII degil, figurlerin onunde)
	for ib in a.k_isinlar:
		if ib["s"] == s:
			_isin_ciz(ib)

# Dugme-tuzak cizgileri: figurlerin arkasinda, dogrusal suzgecli alt dugum
func _alt_ciz() -> void:
	if oyun == null or oyun.parkur == null or yari < 0 or not k_montaj.is_empty():
		return
	_ci = _alt
	for i in oyun.parkur.tuzaklar[_s].size():
		_dugme_cizgisi(_s, i)
	_ci = self

# Dugmeler, sayaclar, yazilar, kenar izleri ve ipuclari: figurlerin onunde, dogrusal suzgecli ust dugum
func _ust_ciz() -> void:
	if k_dugme_montaj and oyun != null:
		_ci = _ust
		_dugme_montaj_ciz()
		_ci = self
		return
	if oyun == null or oyun.parkur == null or yari < 0 or not k_montaj.is_empty():
		return
	_ci = _ust
	var a: Node = _ana()
	var s := _s
	for i in oyun.parkur.tuzaklar[s].size():
		_dugme_ciz(s, i)
	for t in 2:
		if ROZET_GOSTER and oyun.tuzakcilar[t].oda == s:
			_rozetler(t)
	for e in a.k_yazilar:
		if e["s"] == s:
			_dunya_yazisi(e)
	for e in a.k_kenar:
		if e["s"] == s:
			_kenar_izi(e)
	if IPUCU_GOSTER:
		_ipuclari_ciz()
	_ci = self

func _gorunur(u: float, v: float, z: float, pay: float) -> bool:
	return cizim_alani.grow(pay).has_point(ekran(u, v, z))

func _hucre(e: Vector2) -> Vector2:
	return Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE

# Toplu basim: Godot ardisik cizim komutlarini ayni dokuyla birlestirir; rect + harf ikilisi her hucrede
# doku degistirdigi icin her hucre ayri cizim cagrisi oluyordu (1500-2900 cagri/kare). Burada bir ogenin
# (figur, kutuk, parcacik kumesi) butun dolgulari once, butun harfleri sonra basilir: goruntu ayni, cagri
# sayisi hucre sayisindan 2'ye iner. Ayni hucreye ikinci yazim gelirse once bosaltilir (boyama sirasi
# korunur). Her ogenin sonunda ve ust sinifin dogrudan cizdigi bir seyden once _bosalt() cagrilir.
var _b_rect: Array = []
var _b_rrenk: Array = []
var _b_yer := PackedVector2Array()
var _b_harf := PackedStringArray()
var _b_hrenk: Array = []
var _b_boy := PackedInt32Array()
var _b_hucre := {}

func _bt(r: Rect2, dolgu: Color, hy: Vector2, harf: String, c: Color, boy := BOY) -> void:
	if _b_hucre.has(r.position):
		_bosalt()
	_b_hucre[r.position] = true
	if dolgu.a > 0.0:
		_b_rect.append(r)
		_b_rrenk.append(dolgu)
	if harf != " ":
		_b_yer.append(hy)
		_b_harf.append(harf)
		_b_hrenk.append(c)
		_b_boy.append(boy)

func _bosalt() -> void:
	for i in _b_rect.size():
		draw_rect(_b_rect[i], _b_rrenk[i])
	for i in _b_harf.size():
		draw_char(yazi, _b_yer[i], _b_harf[i], _b_boy[i], _b_hrenk[i])
	_b_rect.clear()
	_b_rrenk.clear()
	_b_yer.clear()
	_b_harf.clear()
	_b_hrenk.clear()
	_b_boy.clear()
	_b_hucre.clear()

func _harf(yer: Vector2, harf: String, c: Color, dolgu: Color) -> void:
	_bt(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), dolgu, yer + Vector2(0.2, _taban), harf, c)

func _parcalari_ciz(a: Node, ust: bool) -> void:
	var alan := cizim_alani.grow(12.0)
	for q in a.k_pq:
		if q["s"] != _s or (q["z"] > 0.6) != ust:
			continue
		var e := ekran(q["u"], q["v"], q["z"])
		if not alan.has_point(e):
			continue
		var yas: float = clampf(q["t"] / q["omur"], 0.0, 1.0)
		var g: Array = q["g"]
		var r: Array = q["r"]
		var c: Color = (r[2] as Color).lerp(r[1], yas).lerp(r[0], yas * yas)
		c.a = 1.0 - yas * yas
		var harf: String = g[clampi(int(yas * g.size()), 0, g.size() - 1)]
		if harf == " ":
			continue
		var dolgu := Color(c.r * 0.3, c.g * 0.3, c.b * 0.3, c.a * 0.8)
		var h := _hucre(e)
		var obek := 2 if yas < 0.25 else 1
		for oy in obek:
			for ox in obek:
				_harf(h + Vector2(ox, oy) * HUCRE, harf, c, dolgu)
	_bosalt()

func _kosucu_ciz(t: int) -> void:
	var k: KosuKosucu = oyun.kosucular[t]
	var d: KosuDenge = oyun.denge
	var durum := k.durum
	var uz := KosuFigur.olcekle(KosuFigur.kadin(durum, k.adim, k.dogma_t, k.vz, t), d.kosucu_olcegi)
	# kosu hissi: ziplamada uzar, iniste basilir
	if k.kalkis_t < 0.14 and not k.yerde:
		uz = KosuFigur.esnet(uz, 1.0 + 0.16 * (1.0 - k.kalkis_t / 0.14))
	elif k.inis_t < 0.12 and k.yerde:
		uz = KosuFigur.esnet(uz, 1.0 - 0.2 * (1.0 - k.inis_t / 0.12))
	var tr: Color = Figur.TAKIM_RENGI[t]
	# atilma: arkasinda silik iz
	if durum == "atilma":
		var n := k.iz.size()
		for j in [n - 4, n - 7]:
			if j >= 0:
				var q: Dictionary = k.iz[j]
				_silik_figur(uz, q["u"], q["v"], q["z"], q["yon"], tr.lerp(Color.WHITE, 0.3), 0.35 if j == n - 4 else 0.2)
	# kil payi: iki silik goruntu (agir cekim hissi)
	for e in _ana().k_kil:
		if e["s"] == t:
			var iz: Array = e["iz"]
			var a := 1.0 - float(e["t"]) / 0.6
			for j in [iz.size() - 6, iz.size() - 12]:
				if j >= 0:
					var q2: Dictionary = iz[j]
					var uz2 := KosuFigur.olcekle(KosuFigur.kadin(q2["durum"], q2["adim"], 0.0, 0.0, t), d.kosucu_olcegi)
					_silik_figur(uz2, q2["u"], q2["v"], q2["z"], q2["yon"], Color("#e8fbff"), 0.4 * a)
	figur_halka = k.z > -0.3 and durum != "dusus"
	figur_ton = Color(0, 0, 0, 0)
	figur_kontur = Color(0, 0, 0, 0)
	figur_gri = 0.0
	if durum == "dusus":
		# bosluga duserken sise karisir (asagidaki ruh nehrine akar)
		var kk := clampf(1.0 - k.dusus_kalan / d.dusus_suresi, 0.0, 1.0)
		figur_ton = Color(0.30, 0.85, 0.65, 0.25 + 0.6 * kk)
	elif durum == "dogma":
		var kd := clampf(k.olum_kalan / (d.olum_suresi * 0.55), 0.0, 1.0)
		var pr := tr.lerp(Color.WHITE, 0.6)
		figur_ton = Color(pr.r, pr.g, pr.b, 0.85 * kd)
		figur_kontur = Color(tr.r, tr.g, tr.b, kd)
	elif durum == "yakalandi":
		var pr2 := tr.lerp(Color.WHITE, 0.5)
		figur_ton = Color(pr2.r, pr2.g, pr2.b, 0.4)
	elif _ana().k_vurus[t] > 0.0:
		# isabet ani: beyaz parlar, govdeden ruh zerreleri kopar (duraksamada da okunur)
		var kv: float = _ana().k_vurus[t] / 0.3
		figur_ton = Color(0.92, 1.0, 0.97, 0.85 * kv)
		figur_kontur = Color(1, 1, 1, kv)
		var e0 := ekran(k.u, k.v, k.z + 0.9).round()
		draw_arc(e0, 30.0 + 50.0 * (1.0 - kv), 0.0, TAU, 32, Color(0.9, 1.0, 0.96, 0.8 * kv), 3.0)
		for j in 10:
			var aci := float(j) * TAU / 10.0 + float(t)
			var r := 18.0 + 46.0 * (1.0 - kv)
			_harf(_hucre(e0 + Vector2(cos(aci), sin(aci) * 0.8) * r), "o" if j % 2 == 0 else "*",
					Color(0.85, 1.0, 0.93, kv), Color(0.1, 0.35, 0.28, 0.6 * kv))
	elif k.dokunulmaz_kalan > 0.0 and fmod(oyun.anim, 0.2) < 0.1:
		figur_ton = Color(1, 1, 1, 0.45)
		figur_kontur = Color(tr.r, tr.g, tr.b, 1.0)
	# dusen kosucu kopru hizasinin cok altina cizilmez; orada sise karisarak kaybolur
	var cz := maxf(k.z, -2.0) if durum == "dusus" else k.z
	_bosalt()
	_figur(uz, k.u, k.v, cz, k.yon, t, k, true)
	figur_halka = true
	figur_ton = Color(0, 0, 0, 0)
	figur_kontur = Color(0, 0, 0, 0)

# Silik goruntu (atilma izi, kil payi, hizli ucan ruh): uzuvlarin eksenleri boyunca tek tek harf, dolgusuz
func _silik_figur(uz: Array, u: float, v: float, z: float, yon: float, renk: Color, alfa: float, harf := ":") -> void:
	if alfa <= 0.01:
		return
	var f := Vector2(cos(yon), sin(yon))
	var pp := Vector2(-f.y, f.x)
	var goruldu := {}
	var c := Color(renk.r, renk.g, renk.b, alfa)
	for l in uz:
		var a3: Vector3 = l["a"]
		var b3: Vector3 = l["b"]
		var ea := ekran(u + a3.y * f.x + a3.x * pp.x, v + a3.y * f.y + a3.x * pp.y, z + a3.z)
		var eb := ekran(u + b3.y * f.x + b3.x * pp.x, v + b3.y * f.y + b3.x * pp.y, z + b3.z)
		var n := maxi(1, int(ea.distance_to(eb) / HUCRE.y))
		for j in n + 1:
			var q := ea.lerp(eb, float(j) / float(n))
			var h := Vector2i(floori(q.x / HUCRE.x), floori(q.y / HUCRE.y))
			if goruldu.has(h):
				continue
			goruldu[h] = true
			draw_char(yazi, Vector2(h) * HUCRE + Vector2(0.2, _taban), harf, BOY, c)

# HAYALET sovalye: ici bos (kenar hucreleri parlak, ic hucreler cok soluk), migferde parlayan gozler,
# asagi dogru incelip dagilan duman kuyrugu; kayalarin icinden gecerken titrer; hizli ucusta silik goruntu.
func _tuzakci_ciz(t: int) -> void:
	var tc: KosuTuzakci = oyun.tuzakcilar[t]
	var d: KosuDenge = oyun.denge
	var oran := 1.0 - tc.poz_kalan / 0.35 if tc.durum == "bas" else 0.0
	var uz := KosuFigur.olcekle(KosuFigur.sovalye_ruhu(tc.durum, tc.faz, oran), d.tuzakci_olcegi)
	var tr: Color = Figur.TAKIM_RENGI[t]
	var ana := tr.lerp(Color("#e0e8ff"), 0.45)
	var alfa := 1.0
	# kayanin hizasindan gecerken titrer
	if oyun.parkur.zemin_bul(tc.oda, tc.u, tc.v, oyun.zaman) >= 0 and fmod(oyun.anim, 0.12) < 0.05:
		alfa = 0.55
	# yari degistirince kisa belirme
	if tc.yari_gecis_t < 0.35:
		alfa *= 0.4 + 0.6 * tc.yari_gecis_t / 0.35
	# hizli ucus / hamle: silik goruntuler
	if tc.hiz.length() > 8.0 or tc.durum == "hamle":
		var n := tc.iz.size()
		for j in [n - 3, n - 6, n - 9]:
			if j >= 0:
				var q: Dictionary = tc.iz[j]
				_silik_figur(uz, q["u"], q["v"], q["z"], q["yon"], ana, 0.30 * float(n - j) / 9.0 + 0.1, "~")
	_hayalet_figur(uz, tc.u, tc.v, tc.z, tc.yon, tr, ana, alfa)

func _hayalet_figur(uzuvlar: Array, wu: float, wv: float, wz: float, yon: float, tr: Color, ana: Color, alfa: float) -> void:
	var f := Vector2(cos(yon), sin(yon))
	var pp := Vector2(-f.y, f.x)
	var kok := ekran(wu, wv, wz)
	if not cizim_alani.grow(140.0).has_point(kok):
		return
	# hucre -> [kenar orani (1 = kenar), tur, parlak, z]
	var hucre := {}
	var oran_y := HUCRE.x / HUCRE.y
	for uz in uzuvlar:
		var a3: Vector3 = uz["a"]
		var b3: Vector3 = uz["b"]
		var ea := ekran(wu + a3.y * f.x + a3.x * pp.x, wv + a3.y * f.y + a3.x * pp.y, wz + a3.z)
		var eb := ekran(wu + b3.y * f.x + b3.x * pp.x, wv + b3.y * f.y + b3.x * pp.y, wz + b3.z)
		var rpx := maxf(float(uz["r"]) * _ol * 0.95, 1.2)
		# sivrilen uzuv (rb): b ucunda yaricap ayri; kutu icin buyugu
		var rpx_b := maxf(float(uz["rb"]) * _ol * 0.95, 0.9) if uz.has("rb") else rpx
		var esik := maxf(rpx, rpx_b) * 0.85
		var kat := 0
		if uz.has("kat"):
			kat = 1 if uz["kat"] == "pelerin" else 2
		var tur: int = uz["tur"]
		var parlak: bool = uz["parlak"] > 0.0
		var zort := (a3.z + b3.z) * 0.5
		var ax := ea.x
		var ay := ea.y * oran_y
		var vx := eb.x - ea.x
		var vy := (eb.y - ea.y) * oran_y
		var l2 := maxf(vx * vx + vy * vy, 0.000001)
		var cx0 := floori((minf(ea.x, eb.x) - esik) / HUCRE.x)
		var cx1 := floori((maxf(ea.x, eb.x) + esik) / HUCRE.x)
		var cy0 := floori((minf(ea.y, eb.y) - esik / oran_y) / HUCRE.y)
		var cy1 := floori((maxf(ea.y, eb.y) + esik / oran_y) / HUCRE.y)
		for hy in range(cy0, cy1 + 1):
			var py := (float(hy) + 0.5) * HUCRE.y * oran_y - ay
			for hx in range(cx0, cx1 + 1):
				var px := (float(hx) + 0.5) * HUCRE.x - ax
				var tt := clampf((px * vx + py * vy) / l2, 0.0, 1.0)
				var ddx := px - vx * tt
				var ddy := py - vy * tt
				var m := sqrt(ddx * ddx + ddy * ddy)
				var es_t := lerpf(rpx, rpx_b, tt) * 0.85
				if m > es_t:
					continue
				var ke := m / maxf(es_t, 0.001)
				var h := Vector2i(hx, hy)
				var eski: Array = hucre.get(h, [])
				if kat == 1 and not eski.is_empty() and eski[4] != 1:
					continue
				if kat != 1 and not eski.is_empty() and eski[4] == 1:
					eski = []
				# goz her zaman ustte; yoksa daha "ic" (kucuk ke) olan kazanir: kenar = hicbir uzvun icinde olmayan
				if eski.is_empty() or tur == Figur.Tur.GOZ or (eski[1] != Figur.Tur.GOZ and ke < eski[0]):
					hucre[h] = [ke, tur, parlak, lerpf(a3.z, b3.z, tt) if kat != 0 else zort, kat, tt]
	var koyu := Color(0.01, 0.02, 0.05, 0.42 * alfa)
	for h in hucre:
		var hv: Array = hucre[h]
		var ke: float = hv[0]
		var tur: int = hv[1]
		var yer := Vector2(h) * HUCRE
		var c: Color
		var harf: String
		if tur == Figur.Tur.GOZ:
			c = Color("#eafcff")
			c.a = alfa
			_bt(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), Color(0.82, 0.97, 1.0, 0.9 * alfa), yer + Vector2(0.2, _taban), "=", c)
			continue
		if hv[4] == 1:
			# yirtik pelerin: yari saydam dolgu, dikey seritli; uca dogru seyrelir ve solar
			var tu: float = hv[5]
			if tu > 0.7 and fmod(float(h.x * 5 + h.y * 3), 3.0) < (tu - 0.7) * 6.0:
				continue
			c = ana.lerp(tr, 0.25)
			var koyuluk := 0.75 if (h.x & 1) == 0 else 1.0
			c = Color(c.r * koyuluk, c.g * koyuluk, c.b * koyuluk, alfa * (0.85 - 0.35 * tu))
			_bt(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), Color(c.r * 0.5, c.g * 0.55, c.b * 0.65, 0.7 * alfa * (1.0 - 0.5 * tu)),
					yer + Vector2(0.2, _taban), "l" if ke > 0.6 else ("|" if (h.x & 1) == 0 else "!"), c)
			continue
		if tur == Figur.Tur.RUH:
			# duman kuyrugu: asagi indikce seyrelir ve dalgalanir
			var zz: float = hv[3]
			var sey := clampf(1.0 + zz * 0.7, 0.15, 1.0)
			if fmod(float(h.x * 7 + h.y * 13) + oyun.anim * 6.0, 5.0) > 4.0 * sey + 0.6:
				continue
			c = ana
			c.a = alfa * (0.25 + 0.55 * sey) * (0.6 + 0.4 * ke)
			_bt(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), Color(0, 0, 0, 0), yer + Vector2(0.2, _taban), "~" if ke > 0.5 else ".", c)
			continue
		if ke > 0.55 or hv[2]:
			# kenar: parlak, hayalet zirhin hatti
			c = (tr.lerp(Color.WHITE, 0.55) if tur == Figur.Tur.TAKIM else ana.lerp(Color.WHITE, 0.25 + 0.4 * ke))
			c.a = alfa * (0.75 + 0.25 * ke)
			harf = "#" if tur == Figur.Tur.TAKIM else ("%" if ke > 0.8 else "=")
			_bt(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), Color(c.r * 0.25, c.g * 0.3, c.b * 0.4, 0.5 * alfa), yer + Vector2(0.2, _taban), harf, c)
		else:
			# ic: ici bos; yalnizca cok soluk dolgu ve seyrek nokta (arkasi gorunur)
			c = ana
			c.a = 0.7 * alfa
			_bt(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), Color(ana.r * 0.42, ana.g * 0.48, ana.b * 0.60, 0.62 * alfa), yer + Vector2(0.2, _taban), ":" if (h.x + h.y) % 2 == 0 else ".", c)
	_bosalt()

# Olunen yerde soluk hayalet izi (onayli ek fikir; yalniz gorsel)
const HAYALET := ["  .-.  ", " ( o ) ", "  )|(  ", " / | \\ ", "  / \\  ", " ~ ~ ~ "]
func _hayalet_ciz(t: int) -> void:
	var k: KosuKosucu = oyun.kosucular[t]
	if k.hayalet.is_empty():
		return
	var yas: float = oyun.zaman - float(k.hayalet["t"])
	var omur: float = oyun.denge.hayalet_omru
	if yas > omur:
		return
	var a := clampf(1.0 - yas / omur, 0.0, 1.0) * 0.95
	var tr: Color = Figur.TAKIM_RENGI[t].lerp(Color("#cfe8ff"), 0.45)
	var p := ekran(k.hayalet["u"], k.hayalet["v"], clampf(float(k.hayalet["z"]), -1.0, 2.0) + 0.2 + yas * 0.25)
	var buyut := 2
	var gen := HAYALET[0].length() * HUCRE.x * buyut
	var sol := _hucre(p - Vector2(gen * 0.5, HAYALET.size() * HUCRE.y * buyut))
	for sy in HAYALET.size():
		var satir: String = HAYALET[sy]
		for sx in satir.length():
			var ch := satir[sx]
			if ch == " ":
				continue
			var c := tr
			c.a = a * (0.7 + 0.3 * sin(oyun.anim * 4.0 + sy))
			for oy in buyut:
				for ox in buyut:
					var yer := sol + Vector2(sx * buyut + ox, sy * buyut + oy) * HUCRE
					_bt(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), Color(c.r * 0.2, c.g * 0.2, c.b * 0.25, a * 0.5), yer + Vector2(0.2, _taban), ch, c)
	_bosalt()

# Izleyen ruhlar: soluk, yari saydam kalabalik; gozleri kosucuya doner; olumde dagilir.
# arka = true: koprunun arkasindakiler (kosucudan once cizilir)
func _izleyenleri_ciz(arka: bool) -> void:
	var k: KosuKosucu = oyun.kosucular[_s]
	var su: float = oyun.parkur.serit_u(_s)
	for q in _ana().k_izleyen[_s]:
		var u: float = float(q["u"]) + (q["kac"] as Vector2).x
		if (u < su) != arka:
			continue
		var v: float = float(q["v"]) + (q["kac"] as Vector2).y
		var z: float = float(q["z"]) + sin(float(q["faz"]) * 0.9) * 0.25 + (q["kac"] as Vector2).length() * 0.2
		var e := ekran(u, v, z)
		if not cizim_alani.grow(30.0).has_point(e):
			continue
		var korku: float = q["korku"]
		var a := 0.42 * (1.0 - 0.6 * clampf(korku, 0.0, 1.0))
		var c := Color(0.62, 0.95, 0.85, a)
		# goz yonu: kosucunun ekrandaki yerine bakar
		var ke := ekran(k.u, k.v, k.z + 1.2) - e
		var gx := clampi(int(signf(ke.x) * (1.0 if absf(ke.x) > 40.0 else 0.0)), -1, 1)
		var sol := _hucre(e - Vector2(IZLEYEN[0].length() * HUCRE.x * 0.5, IZLEYEN.size() * HUCRE.y))
		for sy in IZLEYEN.size():
			var satir: String = IZLEYEN[sy]
			for sx in satir.length():
				var ch := satir[sx]
				if sy == 1:
					# "(o o)" -> gozler bakis yonune kayar
					ch = ["(", "o", " ", "o", ")"][sx] if gx == 0 else (["(", "o", "o", " ", ")"][sx] if gx < 0 else ["(", " ", "o", "o", ")"][sx])
					if korku > 0.0 and (ch == "o"):
						ch = "O"
				if ch == " ":
					continue
				var cc := c
				if ch == "o" or ch == "O":
					cc = Color(0.85, 1.0, 0.95, a * 1.6)
				draw_char(yazi, sol + Vector2(sx, sy) * HUCRE + Vector2(0.2, _taban), ch, BOY, cc)

# Kutuk sarkaci: kayanin iki ucunda direk, ustte kiris, iki zincir ve agir kutuk (agarmis olu odun).
# Cevre nesnesi oldugu icin zemin izgarasinda (6x10, 10 px harf) kendi kapsul taramasiyla cizilir.
func _kutuk_ciz(s: int, i: int) -> void:
	var p: KosuParkur = oyun.parkur
	var tz: KosuTuzak = p.tuzaklar[s][i]
	var ky := p.kutuk_yeri(s, i, oyun.zaman)
	var pv: Vector3 = ky["pivot"]
	var yari_b: float = ky["yari"]
	var r := p.kaya_kutu(s, tz.kaya, oyun.zaman)
	var ust := p.kaya_ust(s, tz.kaya)
	var dv0 := r.position.y - pv.y + 0.15
	var dv1 := r.end.y - pv.y - 0.15
	var ku: float = float(ky["u"]) - pv.x
	var kz: float = float(ky["z"])
	var T := Figur.Tur
	var uyari: bool = tz.durum == "uyari"
	var flas: bool = uyari and fmod(oyun.anim, 0.16) < 0.08
	var e := func(dv: float, du: float, dz: float) -> Vector2:
		return ekran(pv.x + du, pv.y + dv, ust + dz)
	var kap: Array = [
		[e.call(dv0, 0.0, 0.0), e.call(dv0, 0.0, pv.z + 0.2), 0.09, T.TAS],
		[e.call(dv1, 0.0, 0.0), e.call(dv1, 0.0, pv.z + 0.2), 0.09, T.TAS],
		[e.call(dv0, 0.0, pv.z + 0.15), e.call(dv1, 0.0, pv.z + 0.15), 0.08, T.TAS],
	]
	for zx in [-yari_b * 0.75, yari_b * 0.75]:
		kap.append([e.call(zx, 0.0, pv.z), e.call(zx, ku, kz), 0.03, T.CELIK])
	kap.append([e.call(-yari_b, ku, kz), e.call(yari_b, ku, kz), oyun.denge.kutuk_yaricapi, T.ODUN])
	var hucre := {}
	for k in kap:
		_kapsul_b(hucre, k[0], k[1], maxf(float(k[2]) * _ol * 0.95, 2.4), k[3])
	for h in hucre:
		var hv: Array = hucre[h]
		var br: float = hv[0]
		var tur: int = hv[1]
		var rampa: Array = KURU_ODUN if tur == T.ODUN else Figur.RAMPA[tur]
		var harfler: Array = Figur.HARF[tur]
		var c := Color(rampa[clampi(int(br * 4.99), 0, 4)])
		if flas and tur == T.ODUN:
			c = c.lerp(TUR_RENK[1], 0.6)
		var dolgu := Color(c.r * 0.45, c.g * 0.45, c.b * 0.45, 1.0)
		var yer := Vector2(h) * ZH
		_bt(Rect2(yer, ZH), dolgu, yer + Vector2(0.0, _taban_b), harfler[clampi(int(br * harfler.size()), 0, harfler.size() - 1)], c, 10)
	_bosalt()

# Dunya pikselinde kalin cizgi (kapsul) 6x10 izgaraya: eksene yakin hucre koyu, isik yonundeki kenar parlak
func _kapsul_b(hucre: Dictionary, a: Vector2, b: Vector2, rpx: float, tur: int) -> void:
	var v := b - a
	var l2 := maxf(v.length_squared(), 0.0001)
	var x0 := floori((minf(a.x, b.x) - rpx) / ZH.x)
	var x1 := floori((maxf(a.x, b.x) + rpx) / ZH.x)
	var y0 := floori((minf(a.y, b.y) - rpx) / ZH.y)
	var y1 := floori((maxf(a.y, b.y) + rpx) / ZH.y)
	var al := cizim_alani.grow(12.0)
	if x1 * ZH.x < al.position.x or x0 * ZH.x > al.end.x or y1 * ZH.y < al.position.y or y0 * ZH.y > al.end.y:
		return
	var esik := rpx + ZH.x * 0.45
	for hy in range(y0, y1 + 1):
		var py := (float(hy) + 0.5) * ZH.y
		for hx in range(x0, x1 + 1):
			var q := Vector2((float(hx) + 0.5) * ZH.x, py) - a
			var t := clampf(q.dot(v) / l2, 0.0, 1.0)
			var d := q - v * t
			var m := d.length()
			if m > esik:
				continue
			var kenar := clampf(m / esik, 0.0, 1.0)
			var yuz := 0.0 if m < 0.001 else maxf(0.0, -d.y / m * 0.8 - d.x / m * 0.2)
			var br := clampf(0.3 + 0.35 * (1.0 - kenar) + 0.45 * yuz * kenar, 0.0, 1.0)
			hucre[Vector2i(hx, hy)] = [br, tur]

# Satir sablonunu ince hucreye bas
func _sablon(satirlar: Array, e: Vector2, b: int, renk_f: Callable) -> void:
	var sol := _hucre(e - Vector2(satirlar[0].length() * HUCRE.x * b * 0.5, satirlar.size() * HUCRE.y * b))
	for sy in satirlar.size():
		var satir: String = satirlar[sy]
		for sx in satir.length():
			var ch := satir[sx]
			if ch == " ":
				continue
			var c: Color = renk_f.call(ch)
			for oy in b:
				for ox in b:
					_harf(sol + Vector2(sx * b + ox, sy * b + oy) * HUCRE, ch, c, Color(c.r * 0.25, c.g * 0.25, c.b * 0.25, 0.95 * c.a))
	_bosalt()

# Checkpoint ruh feneri: kayanin yaninda direk ve fener; gecilince kosucunun renginde yanar
func _fener_ciz(s: int, j: int) -> void:
	var p: KosuParkur = oyun.parkur
	var k: KosuKosucu = oyun.kosucular[s]
	var cy := p.cp_yeri(s, j)
	var yandi := k.cp >= j
	var tr: Color = Figur.TAKIM_RENGI[s]
	var anim: float = oyun.anim
	_sablon(FENER, ekran(cy.x + 2.6, cy.y, 0.0), 2, func(ch: String) -> Color:
		if ch == "*" or ch == "#":
			return tr.lerp(Color.WHITE, 0.35 + 0.15 * sin(anim * 5.0)) if yandi else Color("#4a7a6a")
		return Color("#6a7080"))

# Kayadaki kucuk ruh feneri (mavi-yesil alev)
func _ruh_feneri_ciz(f: Vector3) -> void:
	var anim: float = oyun.anim
	_sablon(RUH_FENERI, ekran(f.x, f.y, f.z), 1, func(ch: String) -> Color:
		if ch == "*":
			return Color("#8affe0").lerp(Color("#5ab8ff"), 0.5 + 0.5 * sin(anim * 3.0 + f.y))
		if ch == "o":
			return Color("#c8fff0")
		return Color("#56606e"))

# Olulerin kapisi (baslangic): kemik direkler, kafatasli lento; soguk ve karanlik
func _olu_kapisi_ciz(s: int) -> void:
	var p: KosuParkur = oyun.parkur
	var u0 := p.serit_u(s)
	var T := Figur.Tur
	var uz := []
	uz.append(KosuFigur._s(Vector3(0.0, -2.9, 0.0), Vector3(0.0, -2.7, 3.6), 0.34, T.TAS))
	uz.append(KosuFigur._s(Vector3(0.0, 2.9, 0.0), Vector3(0.0, 2.7, 3.6), 0.34, T.TAS))
	uz.append(KosuFigur._s(Vector3(0.0, -3.3, 3.8), Vector3(0.0, 3.3, 3.8), 0.30, T.TAS))
	# kafatasi ve gozleri
	uz.append(KosuFigur._s(Vector3(0.0, 0.0, 4.25), Vector3(0.0, 0.0, 4.45), 0.36, T.TAS))
	uz.append(KosuFigur._s(Vector3(0.10, -0.14, 4.35), Vector3(0.10, -0.14, 4.36), 0.08, T.GOZ, 1.0))
	uz.append(KosuFigur._s(Vector3(0.10, 0.14, 4.35), Vector3(0.10, 0.14, 4.36), 0.08, T.GOZ, 1.0))
	figur_halka = false
	_figur(uz, u0, -1.0, 0.0, 0.0, s, oyun.kosucular[s], true)
	figur_halka = true

# HAYATA DONUS kapisi (bitis): altin direkler ve kemer, kapidan yukselen SICAK ALTIN isik
# (soguk dunyadaki tek sicak renk; bulaniklik yok, isik harf sutunlari)
func _kapi_ciz(s: int) -> void:
	var p: KosuParkur = oyun.parkur
	var u0 := p.serit_u(s)
	var v0: float = p.bitis_v + 1.5
	# isik sutunlari: kapinin icinden yukari yukselen altin harfler (yavas akar)
	for j in 9:
		var du := -2.2 + float(j) * 0.55
		var aa := 0.5 + 0.3 * sin(oyun.anim * 2.0 + float(j))
		var son := Vector2i(-99999, -99999)
		for zz in range(0, 26):
			var z := float(zz) * 0.32
			var e := ekran(u0 + du, v0, z)
			var h := Vector2i(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y))
			if h == son:
				continue
			son = h
			var c := ALTIN.lerp(Color("#fff8d0"), 0.4)
			c.a = aa * (1.0 - float(zz) / 26.0) * (0.55 if fmod(float(zz) * 0.7 - oyun.anim * 3.0 + float(j), 2.0) < 1.0 else 0.25)
			draw_char(yazi, Vector2(h) * HUCRE + Vector2(0.2, _taban), "|" if zz % 2 == 0 else "'", BOY, c)
	var T := Figur.Tur
	var uz := []
	uz.append(KosuFigur._s(Vector3(0.0, -2.8, 0.0), Vector3(0.0, -2.8, 3.6), 0.30, T.ALTIN))
	uz.append(KosuFigur._s(Vector3(0.0, 2.8, 0.0), Vector3(0.0, 2.8, 3.6), 0.30, T.ALTIN))
	uz.append(KosuFigur._s(Vector3(0.0, -3.1, 3.7), Vector3(0.0, 0.0, 4.6), 0.26, T.ALTIN, 0.6))
	uz.append(KosuFigur._s(Vector3(0.0, 0.0, 4.6), Vector3(0.0, 3.1, 3.7), 0.26, T.ALTIN, 0.6))
	figur_halka = false
	_figur(uz, u0, v0, 0.0, 0.0, s, oyun.kosucular[s], true)
	figur_halka = true

# Yeniden dogma isik sutunu (takim renginde, yukaridan iner)
func _sutun_ciz(e: Dictionary) -> void:
	var t: float = e["t"]
	var tr: Color = Figur.TAKIM_RENGI[e["takim"]].lerp(Color.WHITE, 0.4)
	var son := Vector2i(-99999, -99999)
	for zz in 30:
		var z := float(zz) * 0.25
		if z > 7.5 * (1.0 - t):
			break
		for du in [-0.2, 0.0, 0.2]:
			var p := ekran(float(e["u"]) + du, float(e["v"]), z)
			var h := Vector2i(floori(p.x / HUCRE.x), floori(p.y / HUCRE.y))
			if h == son:
				continue
			son = h
			var c := tr
			c.a = (1.0 - t) * (0.9 - float(zz) / 40.0)
			_bt(Rect2(Vector2(h) * HUCRE, HUCRE + Vector2(0.4, 0.4)), Color(tr.r * 0.3, tr.g * 0.3, tr.b * 0.3, c.a * 0.6), Vector2(h) * HUCRE + Vector2(0.2, _taban), "|", c)
	_bosalt()

# Dugmeden tuzagin kayasina TEMIZ cizgi (ASCII degil): kullanan tuzakcinin renginde ince cizgi, kaya
# ustunde turun renginde hedef baklavasi; uyarida cizgi boyunca beyaz kesikler kayaya akar.
func _dugme_cizgisi(s: int, i: int) -> void:
	var p: KosuParkur = oyun.parkur
	var tz: KosuTuzak = p.tuzaklar[s][i]
	var dy := p.dugme_yeri(s, i)
	if not _gorunur(dy.x, dy.y, dy.z, 120.0):
		return
	var c2 := p.kaya_merkez(s, tz.kaya, oyun.zaman)
	var ust := p.kaya_ust(s, tz.kaya)
	if ust < -1.5:
		return
	var a := ekran(dy.x, dy.y, dy.z)
	var b := ekran(c2.x, c2.y, ust + 0.05)
	var tr: Color = Figur.TAKIM_RENGI[1 - s]
	var aktif := tz.durum == "uyari" or tz.durum == "etkin"
	var c := tr.lerp(Color.WHITE, 0.3)
	c.a = 0.85 if aktif else (0.3 if tz.durum == "bekleme" or tz.kilitli() else 0.6)
	_ci.draw_line(a, b, Color(0, 0, 0, c.a * 0.7), 4.0, true)
	_ci.draw_line(a, b, c, 2.0, true)
	if aktif:
		var l := a.distance_to(b)
		var yon := (b - a) / maxf(l, 0.001)
		var bas := fmod(oyun.anim * 220.0, 26.0)
		var x := bas
		while x < l:
			_ci.draw_line(a + yon * x, a + yon * minf(x + 10.0, l), Color(1, 1, 1, 0.95), 3.0, true)
			x += 26.0
	# kaya ustunde hedef baklavasi (turun renginde)
	var tc: Color = TUR_RENK[tz.tur]
	tc.a = 0.95 if aktif else 0.7
	var bb := PackedVector2Array([b + Vector2(0, -7), b + Vector2(12, 0), b + Vector2(0, 7), b + Vector2(-12, 0), b + Vector2(0, -7)])
	_ci.draw_polyline(bb, Color(0, 0, 0, 0.7), 4.0, true)
	_ci.draw_polyline(bb, tc, 2.0, true)

# Tuzak dugmesi (ASCII degil): koyu disk + turun simgesi + kullanan tuzakcinin renginde halka.
# Durumlar bir bakista: HAZIR parlak; MENZILDE buyur, beyaz dis halka ve kumanda "X" ipucu; UYARI / ETKIN
# halka beyaz yanip soner, disk turun renginde dolar, simge titrer; BEKLEME gri disk + dolan daire
# sayaci; KILITLI gri + esin renginde asma kilit ve kilit sayaci.
func _dugme_ciz(s: int, i: int) -> void:
	var p: KosuParkur = oyun.parkur
	var tz: KosuTuzak = p.tuzaklar[s][i]
	var dy := p.dugme_yeri(s, i)
	if not _gorunur(dy.x, dy.y, dy.z, 40.0):
		return
	var e := ekran(dy.x, dy.y, dy.z).round()
	var kullanan := 1 - s
	var tcz: KosuTuzakci = oyun.tuzakcilar[kullanan]
	var secili := false
	if tcz.oda == s:
		var md: Array = oyun.menzildeki_dugme(kullanan)
		secili = not md.is_empty() and md[1] == i
	var durum := tz.durum
	if durum == "hazir" and not p.basilabilir(s, i):
		durum = "bekleme"          # catalin obur kolu calisiyor: ortak bekleme
	var kilit := tz.kilit_kalan / maxf(oyun.denge.kilit_suresi, 0.01) if tz.kilitli() else 0.0
	_dugme_sekli(e, tz.tur, durum, tz.oran(oyun.denge), secili, kilit, tz.kol, kullanan, s, k_flas_var(s, i))
	if tz.kilitli():
		var c2 := p.kaya_merkez(s, tz.kaya, oyun.zaman)
		_kilit_bas(ekran(c2.x, c2.y, p.kaya_ust(s, tz.kaya) + 0.9).round(), 16.0, Figur.TAKIM_RENGI[s].lerp(Color.WHITE, 0.25))

# Dugmenin sekli (oyun ve dugme montaji ortak). kullanan: dugmeye basan tuzakcinin takimi;
# esin: kilidi koyan (kosan) takim. kilit: kilidin kalan orani (0 = kilitsiz).
func _dugme_sekli(e: Vector2, tur: int, durum: String, oran: float, secili: bool, kilit: float, kol: String,
		kullanan: int, esin: int, flas: bool) -> void:
	var tr: Color = Figur.TAKIM_RENGI[kullanan]
	var tc: Color = TUR_RENK[tur]
	var aktif := durum == "uyari" or durum == "etkin"
	var hazir := durum == "hazir" and kilit <= 0.0
	var r := 20.0
	if secili:
		r = 25.0 + 1.5 * sin(oyun.anim * 8.0)
	if flas:
		r += 4.0
	_ci.draw_circle(e + Vector2(0, 3), r + 3.0, Color(0, 0, 0, 0.45))
	var disk := Color(0.05, 0.06, 0.10, 0.92)
	var simge := tc
	var halka := tr.lerp(Color.WHITE, 0.15)
	var halka_k := 3.5
	if aktif:
		var yan := fmod(oyun.anim, 0.14) < 0.07
		disk = Color(tc.r * 0.45, tc.g * 0.45, tc.b * 0.45, 0.95)
		simge = Color.WHITE
		halka = Color.WHITE if yan else tc
		halka_k = 5.0
		e += Vector2(sin(oyun.anim * 70.0), cos(oyun.anim * 83.0)) * 1.5
	elif not hazir:
		disk = Color(0.08, 0.08, 0.10, 0.9)
		simge = Color(0.42, 0.44, 0.50, 0.9)
		halka = Color(0.30, 0.31, 0.36, 0.9)
		halka_k = 2.5
	_ci.draw_circle(e, r, disk)
	_ci.draw_arc(e, r, 0.0, TAU, 40, halka, halka_k, true)
	_simge_bas(tur, e, r * 0.62, simge)
	# uyari: disin etrafinda daralan halka (etkiye kalan sure)
	if durum == "uyari":
		_ci.draw_arc(e, r + 4.0 + 10.0 * (1.0 - oran), 0.0, TAU, 40, Color(1, 1, 1, 0.5 + 0.5 * oran), 2.0, true)
	# bekleme: dolan daire sayaci (ustten saat yonunde)
	if durum == "bekleme" and kilit <= 0.0:
		_ci.draw_arc(e, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * oran, 40, tr.lerp(Color.WHITE, 0.3), 3.0, true)
		_ci.draw_arc(e, r + 5.0, -PI * 0.5 + TAU * oran, PI * 1.5, 40, Color(0.2, 0.2, 0.24, 0.8), 3.0, true)
	# kilit: esin (kosan takimin) renginde asma kilit ve kalan sure
	if kilit > 0.0:
		var hc: Color = Figur.TAKIM_RENGI[esin].lerp(Color.WHITE, 0.25)
		_kilit_bas(e + Vector2(r * 0.65, -r * 0.55), r * 0.55, hc)
		_ci.draw_arc(e, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * kilit, 40, hc, 3.0, true)
	# catal kolu: yon oku
	if kol != "":
		var ok_y := -1.0 if kol == "sol" else 1.0
		var ok_m := e + Vector2(ok_y * (r + 9.0), 0.0)
		_ci.draw_colored_polygon(PackedVector2Array([ok_m + Vector2(ok_y * 7.0, 0.0), ok_m + Vector2(-ok_y * 3.0, -6.0),
				ok_m + Vector2(-ok_y * 3.0, 6.0)]), halka)
	# menzilde: beyaz dis halka + kumanda Carpi ipucu (cizilmis X; basilamiyorsa soluk)
	if secili:
		_ci.draw_arc(e, r + 9.0, 0.0, TAU, 44, Color(1, 1, 1, 0.9 if hazir else 0.4), 2.5, true)
		var xp := e + Vector2(r + 10.0, -r - 8.0)
		# simge dugmeye basan sovalye ruhunun kol tipine gore (PS Carpi / Xbox A: ayni konumdaki dugme)
		_tus_ikon(kullanan * 2, "carpi", xp, 24, 1.0, not hazir)

# Dugme montaji (ekran araci): her tur x her durum
func _dugme_montaj_ciz() -> void:
	var durumlar := ["hazir", "menzilde", "uyari", "etkin", "bekleme", "kilitli"]
	var o0 := cizim_alani.position
	_ci.draw_rect(cizim_alani, Color("#0a0a12"))
	for j in durumlar.size():
		_ci.draw_string(yazi, o0 + Vector2(150.0 + j * 130.0 - 40.0, 60.0), durumlar[j].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#c0c8d8"))
	for tur in 4:
		var y := 130.0 + tur * 120.0
		_ci.draw_string(yazi, o0 + Vector2(10.0, y + 5.0), TUR_AD[tur], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TUR_RENK[tur])
		for j in durumlar.size():
			var d: String = durumlar[j]
			var e := (o0 + Vector2(150.0 + j * 130.0, y)).round()
			var dd := "hazir" if d == "menzilde" or d == "kilitli" else d
			_dugme_sekli(e, tur, dd, 0.4, d == "menzilde", 0.6 if d == "kilitli" else 0.0, "", 1, 0, false)

func k_flas_var(s: int, i: int) -> bool:
	return _ana().k_flas.has("%d:%d" % [s, i])

# Yardim isigi: sovalye ruhundan hedefe takim renginde isin
func _isin_ciz(ib: Dictionary) -> void:
	var a := ekran(ib["a"].x, ib["a"].y, ib["a"].z)
	var b := ekran(ib["b"].x, ib["b"].y, ib["b"].z)
	var tr: Color = Figur.TAKIM_RENGI[ib["takim"]]
	var yas: float = ib["t"] / ib["omur"]
	var n := int(a.distance_to(b) / HUCRE.x)
	var son := Vector2i(-99999, -99999)
	for j in range(n + 1):
		var f := float(j) / maxf(1.0, float(n))
		if f > yas * 2.0:
			break
		var q := a.lerp(b, f)
		q.y += sin(f * 10.0 - oyun.anim * 20.0) * 3.0
		var h := Vector2i(floori(q.x / HUCRE.x), floori(q.y / HUCRE.y))
		if h == son:
			continue
		son = h
		var c := tr.lerp(Color.WHITE, 0.5)
		c.a = 1.0 - yas * yas
		_harf(Vector2(h) * HUCRE, "*" if j % 3 == 0 else "~", c, Color(tr.r * 0.3, tr.g * 0.3, tr.b * 0.3, c.a * 0.9))
	_bosalt()

# Tuzakcinin yaninda iki kucuk sayac: yardim (Y) ya da hamle beklemesi (yalnizca bulundugu kopruye gore)
func _rozetler(t: int) -> void:
	var tc: KosuTuzakci = oyun.tuzakcilar[t]
	var tr: Color = Figur.TAKIM_RENGI[t]
	var govde := ekran(tc.u, tc.v, tc.z + 0.3).round()
	# Rozet dugme halkasina ve yari gecis oklarina (ic kenar) binmesin: iki yandan, en uzak kalani sec
	var yan := _rozet_yani(govde)
	var p := govde + Vector2(34.0 * yan, -14.0)
	var d: KosuDenge = oyun.denge
	var oran: float
	var metin: String
	if tc.rakip_kopruda():
		oran = 1.0 - tc.hamle_bekleme / maxf(d.hamle_beklemesi, 0.01)
		metin = "HAMLE"
	else:
		oran = 1.0 - tc.yardim_bekleme / maxf(d.yardim_beklemesi, 0.01)
		metin = "YARDIM"
	var hazir := oran >= 1.0
	_ci.draw_circle(p, 9.0, Color(0.05, 0.06, 0.1, 0.85))
	_ci.draw_arc(p, 9.0, -PI * 0.5, -PI * 0.5 + TAU * oran, 24, tr.lerp(Color.WHITE, 0.4) if hazir else Color(0.55, 0.57, 0.64), 3.0, true)
	_tus_ikon(t * 2, "kare", p, 14, 1.0, not hazir)      # HAMLE / YARDIM tusu: o ruhun kol tipine gore
	var yc := tr.lerp(Color.WHITE, 0.4) if hazir else Color(0.55, 0.57, 0.64)
	if yan > 0.0:
		_ci.draw_string(yazi, p + Vector2(13.0, 5.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, yc)
	else:
		var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		_ci.draw_string(yazi, p + Vector2(-13.0 - en, 5.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, yc)

# Rozetin hayaletin hangi yaninda duracagi: -1 sol, +1 sag. Yakindaki dugme halkalarindan ve
# yarinin ic kenarindaki gecis oklarindan (kenara ~120 px) en uzak kalan yan secilir; esitlikte sol.
func _rozet_yani(govde: Vector2) -> float:
	var s := _s
	var ic_x := cizim_alani.end.x if s == 0 else cizim_alani.position.x
	var en_iyi := -1.0
	var en_puan := -INF
	for yan in [-1.0, 1.0]:
		var c: Vector2 = govde + Vector2(34.0 * yan, -14.0)
		var uc: Vector2 = c + Vector2(70.0 * yan, 0.0)       # yazinin ucu
		var puan := minf(absf(c.x - ic_x), absf(uc.x - ic_x)) - 120.0
		puan = minf(puan, 0.0) * 3.0                        # ic kenar bolgesine girmek agir sayilir
		var sol_x := minf(c.x - 10.0, uc.x)
		var sag_x := maxf(c.x + 10.0, uc.x)
		puan = minf(puan, minf(sol_x - (cizim_alani.position.x + 6.0), (cizim_alani.end.x - 6.0) - sag_x) * 3.0)  # dis kenardan tasmasin
		for i in oyun.parkur.tuzaklar[s].size():
			var dy: Vector3 = oyun.parkur.dugme_yeri(s, i)
			var e := ekran(dy.x, dy.y, dy.z)
			var yakin := minf(c.distance_to(e), Vector2(uc.x, uc.y).distance_to(e)) - 40.0
			puan = minf(puan, yakin)
		if puan > en_puan + 0.5:
			en_puan = puan
			en_iyi = yan
	return en_iyi

func _dunya_yazisi(e: Dictionary) -> void:
	var t: float = e["t"] / e["omur"]
	var p := ekran(e["u"], e["v"], float(e["z"]) + t * 0.6).round()
	var c: Color = e["renk"]
	c.a = 1.0 - maxf(0.0, t - 0.6) / 0.4
	# 13 Aralik (Emre): oyunun tek yazi tipi Grenze Gotisch; gotik buyuk harf okunmaz -> Bas Harf Buyuk, Turkce
	var boy: int = int(e["boy"]) + 6
	var gf: Font = _GOTIK_STIL.gotik_yazi()
	var metin: String = _DUNYA_METIN.get(e["metin"], _GOTIK_STIL.gotik(e["metin"]))
	var en := gf.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var o := p + Vector2(roundf(-en * 0.5), 0.0)
	_ci.draw_string_outline(gf, o, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 6, Color(0, 0, 0, 0.85 * c.a))
	_ci.draw_string(gf, o, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

const _GOTIK_STIL = preload("res://betikler/arayuz_stil.gd")
const _DUNYA_METIN := {"FENER YANDI": "Fener Yandı", "HAYATA DONDU!": "Hayata Döndü!", "BOSA GITTI": "Boşa Gitti",
	"KILITLENDI": "Kilitlendi", "YAKALADI!": "Yakaladı!", "KIL PAYI!": "Kıl Payı!", "KANDIRDIN!": "Kandırdın!"}

# Yari degistirme izi: ic kenarda (ekranin ortasi) takim renginde parlayan cubuk ve ok
func _kenar_izi(e: Dictionary) -> void:
	var t: float = e["t"] / 0.7
	var tr: Color = Figur.TAKIM_RENGI[e["takim"]].lerp(Color.WHITE, 0.35)
	tr.a = 1.0 - t
	var x := cizim_alani.end.x - 12.0 if _s == 0 else cizim_alani.position.x + 12.0
	var y: float = cizim_alani.position.y + float(e["y"])
	_ci.draw_rect(Rect2(Vector2(x - 3.0, y - 70.0), Vector2(6.0, 140.0)), tr)
	var ic := -1.0 if _s == 0 else 1.0          # yarinin icine dogru
	var yon := ic if e["giris"] else -ic         # giriste oklar ice, cikista kenara bakar
	for j in 2:
		var ox: float
		if e["giris"]:
			ox = x + ic * (16.0 + float(j) * 14.0 + t * 24.0)
		else:
			ox = x + ic * (44.0 - float(j) * 14.0 - t * 24.0)
		var ok := PackedVector2Array([Vector2(ox, y - 12.0), Vector2(ox + yon * 10.0, y), Vector2(ox, y + 12.0)])
		_ci.draw_polyline(ok, tr, 3.0, true)

# Ilk saniyelerde kim kime karsi: kosucunun ve tuzakcinin ustunde rol ve tuslar
func _ipuclari_ciz() -> void:
	var a: float = oyun.ipucu_orani()
	if a <= 0.0:
		return
	var s := _s
	var tr: Color = Figur.TAKIM_RENGI[s].lerp(Color.WHITE, 0.35)
	var k: KosuKosucu = oyun.kosucular[s]
	# "KOS!" yalniz yaris basladiginda; geri sayimda baslik yalniz "X KADIN"
	var baslik: String = "%s KADIN: KOS!" % oyun.AD[s] if oyun.faz == "yaris" else "%s KADIN" % oyun.AD[s]
	_ipucu_son = Rect2()
	_ipucu([baslik, "{carpi} zipla   {kare} atil", "genis bosluk: zipla + havada atil"],
			ekran(k.u, k.v, k.z + 2.4), tr, a, Color(0, 0, 0, 0), false, s * 2 + 1)
	for t in 2:
		var tc: KosuTuzakci = oyun.tuzakcilar[t]
		if tc.oda != s:
			continue
		var tt: Color = Figur.TAKIM_RENGI[t].lerp(Color.WHITE, 0.35)
		var rk: Color = Figur.TAKIM_RENGI[1 - t].lerp(Color.WHITE, 0.35)
		if tc.rakip_kopruda():
			_ipucu(["%s SOVALYE RUHU" % oyun.AD[t], "%s KADINA TUZAK KUR" % oyun.AD[1 - t],
					"{carpi} dugmeye bas   {kare} ruh hamlesi", "esine yardim: ortadaki cizgiden gec"], ekran(tc.u, tc.v, -0.2), tt, a, rk, true, t * 2)
		else:
			_ipucu(["%s SOVALYE RUHU" % oyun.AD[t], "{kare} esine yardim"], ekran(tc.u, tc.v, -0.2), tt, a, Color(0, 0, 0, 0), true, t * 2)

# 13 Aralik (Emre): yazili tus ipuclari kalkti; HAMLE / YARDIM rozetlerinin yerini beceri karolari aldi
# (kosu_arayuz.gd > _karolar). Geri acmak icin bu iki bayrak.
const IPUCU_GOSTER := false
const ROZET_GOSTER := false
var _ipucu_son := Rect2()       # ayni yaridaki onceki ipucu paneli (ust uste binmesin)
const IPUCU_ARA := 7.0

func _ipucu(satirlar: Array, p: Vector2, c: Color, a: float, ikinci := Color(0, 0, 0, 0), alta := false, yuva := -1) -> void:
	var boy := 14
	var ara := boy + 7          # satir araligi (ikonlar sigsin diye 3 yerine 5)
	var en := 0.0
	for s in satirlar:
		en = maxf(en, _satir_en(s, boy))
	var yuk := satirlar.size() * ara
	var sol := Vector2(p.x - en * 0.5, p.y + boy if alta else p.y - yuk).round()
	var al := cizim_alani
	sol.x = clampf(sol.x, al.position.x + 10.0, al.end.x - en - 10.0)
	sol.y = clampf(sol.y, al.position.y + 96.0, al.end.y - yuk - 10.0)
	var kutu := Rect2(sol + Vector2(-5.0, -boy + 1.0), Vector2(en + 10.0, yuk + 4.0))
	# onceki panelle kesisiyorsa (yatay ortusme + dikey yakinlik) altina 7 px bosluk birakarak it
	if _ipucu_son.size.x > 0.0 and kutu.position.x < _ipucu_son.end.x and kutu.end.x > _ipucu_son.position.x \
			and kutu.position.y < _ipucu_son.end.y + IPUCU_ARA and kutu.end.y > _ipucu_son.position.y - IPUCU_ARA:
		var dy := _ipucu_son.end.y + IPUCU_ARA - kutu.position.y
		if kutu.end.y + dy > al.end.y - 10.0:
			dy = _ipucu_son.position.y - IPUCU_ARA - kutu.end.y        # alta sigmiyorsa ustune
		kutu.position.y += dy
		sol.y += dy
	_ipucu_son = kutu
	_ci.draw_rect(kutu, Color(0, 0, 0, 0.72 * a))
	for j in satirlar.size():
		var cc := c
		if j == 1 and ikinci.a > 0.0:
			cc = ikinci
		elif j >= 1 and satirlar.size() > 1:
			cc = Color("#d8dce8")
		cc.a = a
		_satir_ciz(satirlar[j], sol + Vector2(0.0, j * ara), boy, cc, yuva)

# --- Kol tipine gore tus ikonlari (PS / Xbox; KolAyari) ---
# Tipler sahne acilirken bir kez okunur (taraf secimi menusu once calisir); ekran araci yeniden okutabilir.
var kol_tip: Array = ["ps", "ps", "ps", "ps"]     # yuva -> "ps" / "xbox"
var _tus_doku := {}                               # "tip/ad/boy" -> ImageTexture (128 px ikon bir kez kucultulur)
const PS_RENK := {"carpi": Color("#7ab8ff"), "kare": Color("#ff8ad0"), "daire": Color("#ff6a6a"), "ucgen": Color("#6ad8a0")}
const IKON_BOSLUK := 3.0

func kol_tiplerini_oku() -> void:
	for y in 4:
		kol_tip[y] = KolAyari.tip(y)

func tus_rengi(tip: String, ad: String) -> Color:
	if tip == "xbox":
		return KolAyari.XBOX_RENK.get(ad, Color.WHITE)
	return PS_RENK.get(ad, Color.WHITE)

# Ikonun istenen boyda (px) kucultulmus dokusu; yoksa null
func tus_doku(tip: String, ad: String, boy: int) -> Texture2D:
	var anahtar := "%s/%s/%d" % [tip, ad, boy]
	if _tus_doku.has(anahtar):
		return _tus_doku[anahtar]
	var sonuc: Texture2D = null
	var kaynak := KolAyari.ikon_tip(tip, ad)
	if kaynak != null:
		var im := kaynak.get_image()
		if im != null:
			if im.is_compressed():
				im.decompress()
			im.resize(boy, boy, Image.INTERPOLATE_LANCZOS)
			sonuc = ImageTexture.create_from_image(im)
	_tus_doku[anahtar] = sonuc
	return sonuc

# Koyu disk ustunde ikon (merkez: ekran pikseli). soluk: basilamiyor / beklemede.
func _tus_ikon(yuva: int, ad: String, merkez: Vector2, boy: int, a := 1.0, soluk := false) -> void:
	var tip: String = kol_tip[yuva]
	var c := Color(0.5, 0.51, 0.56) if soluk else tus_rengi(tip, ad)
	c.a = a
	merkez = merkez.round()
	_ci.draw_circle(merkez, boy * 0.5 + 1.0, Color(0.05, 0.06, 0.1, 0.95 * a))
	var d := tus_doku(tip, ad, boy)
	if d != null:
		_ci.draw_texture(d, merkez - Vector2(boy, boy) * 0.5, c)
	else:                                        # ikon yoksa yazi (yedek)
		var m := KolAyari.tus_yazisi_tip(tip, ad).left(1)
		_ci.draw_string(yazi, merkez + Vector2(-4.0, 5.0), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, c)

# Ipucu satiri: "{carpi} zipla   {kare} atil" -> yazi arasina kucuk ikon. Parcalar: [metin, ikon, metin, ...]
func _satir_parcalari(s: String) -> PackedStringArray:
	return s.replace("}", "{").split("{")

func _satir_en(s: String, boy: int) -> float:
	if not s.contains("{"):
		return yazi.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var en := 0.0
	var pr := _satir_parcalari(s)
	for i in pr.size():
		if i % 2 == 1:
			en += boy + 6.0 + IKON_BOSLUK
		elif pr[i] != "":
			en += yazi.get_string_size(pr[i], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	return en

func _satir_ciz(s: String, p: Vector2, boy: int, c: Color, yuva: int) -> void:
	if not s.contains("{") or yuva < 0:
		_ci.draw_string(yazi, p, s.replace("{", "").replace("}", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
		return
	var x := p.x
	var pr := _satir_parcalari(s)
	var ib := boy + 6
	for i in pr.size():
		if i % 2 == 1:
			_tus_ikon(yuva, pr[i], Vector2(x + ib * 0.5, p.y - boy * 0.36), ib, c.a)
			x += ib + IKON_BOSLUK
		elif pr[i] != "":
			_ci.draw_string(yazi, Vector2(x, p.y), pr[i], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
			x += yazi.get_string_size(pr[i], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

# Ekran araci: pozlari izgarada ciz (bu yarinin kayitlari)
func _montaj_ciz() -> void:
	draw_rect(cizim_alani, Color("#0a0a12"))
	for f in k_montaj:
		var t: int = f["t"]
		var u: float = f["u"]
		var v: float = f["v"]
		figur_ton = Color(0, 0, 0, 0)
		figur_kontur = Color(0, 0, 0, 0)
		if f["tur"] == "kadin":
			figur_halka = true
			var uz := KosuFigur.olcekle(KosuFigur.kadin(f["durum"], 1.3, 0.3, 2.0, t), oyun.denge.kosucu_olcegi)
			_figur(uz, u, v, 0.0, -PI * 0.25, t, oyun.kosucular[t], true)
		else:
			var uz2 := KosuFigur.olcekle(KosuFigur.sovalye_ruhu(f["durum"], 1.0, 0.5), oyun.denge.tuzakci_olcegi)
			var tr: Color = Figur.TAKIM_RENGI[t]
			_hayalet_figur(uz2, u, v, 1.6, -PI * 0.25, tr, tr.lerp(Color("#e0e8ff"), 0.45), 1.0)
		var e := ekran(u, v, 0.0)
		draw_string(yazi, e + Vector2(-50.0, 60.0), "%s: %s" % [f["tur"], f["durum"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#c0c8d8"))
	figur_halka = true
	figur_ton = Color(0, 0, 0, 0)
	figur_kontur = Color(0, 0, 0, 0)
