extends Control

# Olum Dansi gostergeleri ve dusen notalar (YER TUTUCU; son hali Emirhan'in). Tek ekran.
# Takim karari (12 Aralik, Emre oyun testi: "sol ve saga odaklanip karakterleri goremiyoruz, ekran kalabalik"):
# - Yan nota seritleri YOK. Her karakterin tam ustunde TEK ince hat: o oyuncunun notalari ekranin ustunden
#   karakterin basinin ustundeki HEDEF HALKASINA duser (oyun.hedef_yeri). Halka takim renginde, ince; vurusla
#   hafif nabiz atar; karakterin durus yerine sabittir (poza gore oynamaz). Nota halkayla ust uste geldigi an basilir.
# - Notalar YARI SAYDAM (uzakta nota_alfa_uzak, halkaya yaklastikca nota_alfa_yakin), arkalarinda panel /
#   cerceve / zemin yok; zeminde kaybolmasinlar diye koyu ince konturlu. Hat icin cok silik ince kilavuz.
# - Tus simgeleri cizilmis sekil (takim karari): kare pembe, carpi mavi, daire kirmizi, ucgen yesil. Sutun yok;
#   tusu sekil + renk soyler. Kombo = yan yana iki sekil ve aralarinda kisa bag; tutma = seklin ustunde ayni
#   renkte yari saydam kuyruk; esli figur = altin halkali sekil ve iki esin notasi arasinda yatay altin bag;
#   final = dort hatta ayni anda buyuk parlayan sekil.
# - Geri bildirim karakterde (dans_katmani.gd: parlama / grilesme) ve hedef halkasinda: mukemmelde altin buyuk
#   halka patlamasi + basin ustunde KUCUK ve kisa "MUKEMMEL"; iyide kucuk halka; hata = halka kirmizi yanip soner,
#   nota soluk dusup gider. Baska karar yazisi yok.
# - Carpan karakterin yaninda kucuk rozet (x1'de yok; bag bonusunda takim renginde). Seri, isabet yuzdesi ve
#   ilerleme oyun sirasinda gosterilmez, yalniz sonuc ekraninda.
# - Ust orta: kalan sure + asama (kucuk). Ust koseler: takim puanlari (kucuk). Ilk 5 sn: her karakterin ustunde
#   "kol N" + rol etiketi ve alt ortada tek satir tus ipucu. Asama yazisi kucuk ve kisa.

const Stil = preload("res://betikler/arayuz_stil.gd")

var oyun: Node = null
var yazi: SystemFont
var yazi_ince: SystemFont

const RENK := {"a": Color("#6eaaff"), "b": Color("#ff86d6"), "daire": Color("#ff5a5a"), "ucgen": Color("#3ee39a")}
const SIRA := {"b": 0, "a": 1, "daire": 2, "ucgen": 3}   # atlas sutunu
# Kol tipi (13 Aralik, Emre istegi): Xbox oyuncusunun hattinda ayni notalar A / X / B / Y harfli dugme ve
# Xbox renkleriyle (KolAyari.XBOX_RENK); atlasin 4-7. sutunlari. Tus adlari KolAyari'nin adlarina cevrilir.
const KOL_AD := {"a": "carpi", "b": "kare", "daire": "daire", "ucgen": "ucgen"}
var _tipler := ["ps", "ps", "ps", "ps"]   # oyuncu (yuva) -> "ps" / "xbox"; her karede KolAyari'dan okunur
var _xbox := false                        # su an cizilen sekil Xbox gorunumunde mi

func _rk(tu: String) -> Color:
	return KolAyari.XBOX_RENK[KOL_AD[tu]] if _xbox else RENK[tu]

func _tipleri_oku() -> void:
	for oi in 4:
		_tipler[oi] = KolAyari.tip(oi)
const NOTA_R := 20.0                # nota seklinin yaricapi (px)
const FINAL_R := 31.0
const HALKA_R := 25.0               # hedef halkasi yaricapi (px)
const KOMBO_ARA := 26.0             # kombonun iki sekli hattin iki yaninda bu kadar
const ALTIN := Color("#ffd23a")
const SOLUK := Color("#7a7282")
const KIRMIZI := Color("#ff4a3a")

var _pq: Array = []        # ekran parcaciklari {p, h, t, omur, renk}
var _halkalar: Array = []  # halka patlamalari {oi, t, omur, renk, r0, r1, w}
var _muk_t := [-99.0, -99.0, -99.0, -99.0]     # son MUKEMMEL (oyun zamani)
var _hata_t := [-99.0, -99.0, -99.0, -99.0]    # son hata (halka kirmizi)
var _rozet_t := [-99.0, -99.0, -99.0, -99.0]   # carpan degisti (rozet nabzi)
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	yazi = Dokular.yazi_tipi(700)
	yazi_ince = Dokular.yazi_tipi(400)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# sekiller buyuk cizilip bir kez dokuya alinir, her karede kucultulmus doku basilir (FPS)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	kol_tipi_arg()
	_atlas_kur()

# Duraklatma dugmesinin adi: bagli kol tiplerine gore "Options", "Menu" ya da ikisi
static func duraklat_adi() -> String:
	var adlar := []
	for y in 4:
		var ad := KolAyari.tus_yazisi(y, "options")
		if not adlar.has(ad):
			adlar.append(ad)
	return " / ".join(PackedStringArray(adlar))

# Ekran araci / deneme: `-- --kol-tipi ps,xbox,xbox,ps` yuva sirasiyla kol tipini elle yazar (karisik kol goruntusu).
static func kol_tipi_arg() -> void:
	var argv := OS.get_cmdline_user_args()
	var i := argv.find("--kol-tipi")
	if i < 0 or i + 1 >= argv.size():
		return
	var liste := argv[i + 1].split(",")
	for y in mini(liste.size(), 4):
		var t := liste[y].strip_edges().to_lower()
		if t == "ps" or t == "xbox":
			KolAyari._elle[KolAyari.cihaz(y)] = t

# --- sekil atlasi: her tus icin 3 hal (nota, soluk nota, parlak nota) ---

const HUCRE := 128
const AR := 52.0                    # atlasta seklin yaricapi (px)
const SATIR_NOTA := 0
const SATIR_SOLUK := 1
const SATIR_PARLAK := 2
var _atlas: Texture2D = null        # null: dogrudan cizim (baslikisiz calisma ya da atlas hazir degil)

func _atlas_kur() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(HUCRE * 8, HUCRE * 9)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cizer := Node2D.new()
	cizer.draw.connect(func() -> void:
		for xb in 2:
			for tu in SIRA:
				var m := Vector2((SIRA[tu] + xb * 4) * HUCRE + HUCRE * 0.5, HUCRE * 0.5)
				var dy := Vector2(0.0, HUCRE)
				# satir 0-2 tam sekil (HUD ipuclari), 3-5 yalniz ic dolgu, 6-8 yalniz kontur+halka+sembol
				# (nota: dolgu soldugunda kontur >= 0,9 alfada kalsin diye ayri basilir)
				for k in 3:
					var tr: Color = KolAyari.XBOX_RENK[KOL_AD[tu]] if xb == 1 else RENK[tu]
					var rk: Color = SOLUK if k == 1 else tr
					var pr := 1.0 if k == 2 else 0.0
					_sekil_ham(cizer, m + dy * k, AR, tu, rk, pr, 0, xb == 1)
					_sekil_ham(cizer, m + dy * (k + 3), AR, tu, rk, pr, 1, xb == 1)
					_sekil_ham(cizer, m + dy * (k + 6), AR, tu, rk, pr, 2, xb == 1))
	vp.add_child(cizer)
	add_child(vp)
	await RenderingServer.frame_post_draw
	var tex := vp.get_texture()
	var img: Image = tex.get_image() if tex != null else null
	vp.queue_free()
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(img)

func _atlas_bas(m: Vector2, r: float, tus: String, satir: int, a: float) -> void:
	var s := HUCRE * 0.5 * r / AR
	draw_texture_rect_region(_atlas, Rect2(m.x - s, m.y - s, s * 2.0, s * 2.0),
			Rect2((SIRA[tus] + (4 if _xbox else 0)) * HUCRE, satir * HUCRE, HUCRE, HUCRE), Color(1, 1, 1, a))

func temizle() -> void:
	_pq.clear()
	_halkalar.clear()
	_muk_t = [-99.0, -99.0, -99.0, -99.0]
	_hata_t = [-99.0, -99.0, -99.0, -99.0]
	_rozet_t = [-99.0, -99.0, -99.0, -99.0]

func _process(dt: float) -> void:
	if oyun == null or oyun.dizi == null:
		return
	if not oyun.ekran_dondur:
		var odt := minf(dt, 1.0 / 20.0) if oyun.simule_edildi else 0.0
		_parca(odt)
	queue_redraw()

# --- yerlesim (test de kullanir) ---

# Oyuncunun hattinin x'i ve hedef halkasinin yeri
func hat_x(oi: int) -> float:
	return oyun.hedef_yeri(oi).x

func halka(oi: int) -> Vector2:
	return oyun.hedef_yeri(oi)

# Notanin hattaki y'si: tam vurus aninda (muzik_t == n_t) halkanin merkezinde
func nota_y(oi: int, n_t: float) -> float:
	var hy: float = halka(oi).y
	var ust: float = oyun.denge.hat_ust_y
	var kalan: float = n_t - oyun.muzik_t
	return hy - kalan / oyun.denge.nota_dusme_suresi * (hy - ust)

# Yaklasirken opaklik: tepede nota_alfa_uzak, halkada nota_alfa_yakin; tepede ilk 36 px'te belirir
func nota_alfa(oi: int, y: float) -> float:
	var d: DansDenge = oyun.denge
	var hy: float = halka(oi).y
	var p := clampf((y - d.hat_ust_y) / maxf(hy - d.hat_ust_y, 1.0), 0.0, 1.0)
	var a := lerpf(d.nota_alfa_uzak, d.nota_alfa_yakin, smoothstep(0.0, 1.0, p))
	return a * clampf((y - d.hat_ust_y) / 36.0, 0.0, 1.0)

# Ust gostergelerin kutulari (test: hatlarin ustune binmesinler)
func ust_kutular() -> Array:
	return [_kose_kutu(0), _kose_kutu(1), _orta_kutu()]

func _kose_kutu(t: int) -> Rect2:
	var en := 236.0
	return Rect2(12.0 if t == 0 else 1920.0 - 12.0 - en, 10.0, en, 58.0)

func _orta_kutu() -> Rect2:
	return Rect2(860.0, 8.0, 200.0, 40.0)

# --- yardimcilar ---

func _yaz(metin: String, yer: Vector2, c: Color, boy := 16, f: Font = null) -> float:
	var ff: Font = f if f != null else yazi
	draw_string(ff, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
	return ff.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

# Seffaf HUD (13 Aralik, Emre): kutusuz yazi, ince koyu konturla
func _yaz_k(metin: String, yer: Vector2, c: Color, boy := 16) -> float:
	draw_string_outline(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 5, Color(0, 0, 0, 0.9 * c.a))
	return _yaz(metin, yer, c, boy)

func _en(metin: String, boy: int) -> float:
	return yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _orta_x(metin: String, x: float, y: float, c: Color, boy := 16) -> void:
	_yaz(metin, Vector2(roundf(x - _en(metin, boy) * 0.5), y), c, boy)

func _golgeli(metin: String, x: float, y: float, c: Color, boy: int, kalin := 5) -> void:
	var yer := Vector2(roundf(x - _en(metin, boy) * 0.5), y)
	draw_string_outline(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, kalin, Color(0, 0, 0, c.a))
	draw_string(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

static func _alfa(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)

# --- tus sekilleri (cizim; harici gorsel yok) ---

# Kapali cokgenin kalin cercevesi (dis ve ic kontur arasi dortgenler)
func _cerceve(ci: CanvasItem, dis: PackedVector2Array, ic: PackedVector2Array, c: Color) -> void:
	var n := dis.size()
	for i in n:
		var j := (i + 1) % n
		ci.draw_colored_polygon(PackedVector2Array([dis[i], dis[j], ic[j], ic[i]]), c)
	var d2 := dis.duplicate()
	d2.append(dis[0])
	var i2 := ic.duplicate()
	i2.append(ic[0])
	ci.draw_polyline(d2, _alfa(c, 0.6), 1.0, true)
	ci.draw_polyline(i2, _alfa(c, 0.6), 1.0, true)

# Tusun sembolu (zeminsiz): merkez m, olcu r, kalinlik w
func _sembol(ci: CanvasItem, m: Vector2, r: float, tus: String, c: Color, w: float) -> void:
	match tus:
		"a":
			var s := r * 0.42
			ci.draw_line(m + Vector2(-s, -s), m + Vector2(s, s), c, w, true)
			ci.draw_line(m + Vector2(-s, s), m + Vector2(s, -s), c, w, true)
		"daire":
			ci.draw_arc(m, r * 0.47, 0.0, TAU, 32, c, w, true)
		"b":
			var s := r * 0.45
			var h := w * 0.5
			var dis := PackedVector2Array([m + Vector2(-s - h, -s - h), m + Vector2(s + h, -s - h),
				m + Vector2(s + h, s + h), m + Vector2(-s - h, s + h)])
			var ic := PackedVector2Array([m + Vector2(-s + h, -s + h), m + Vector2(s - h, -s + h),
				m + Vector2(s - h, s - h), m + Vector2(-s + h, s - h)])
			_cerceve(ci, dis, ic, c)
		"ucgen":
			var g := m + Vector2(0.0, r * 0.08)
			var R := r * 0.68
			var dis := PackedVector2Array()
			var ic := PackedVector2Array()
			var Ri := maxf(R - 2.0 * w, 1.0)
			for k in 3:
				var ac := -PI * 0.5 + TAU * k / 3.0
				dis.append(g + Vector2(cos(ac), sin(ac)) * R)
				ic.append(g + Vector2(cos(ac), sin(ac)) * Ri)
			_cerceve(ci, dis, ic, c)

# Seffaf nota sekli: cok hafif koyu ic (zemini biraz karartir, panel degil) + koyu ince konturlu renkli halka
# ve sembol. Kontur notayi taverna zemininde okunur tutar. parlak: ic takim/tus renginde hafif dolar.
# kisim: 0 tam, 1 yalniz ic dolgu, 2 yalniz kontur / halka / sembol
func _sekil_ham(ci: CanvasItem, m: Vector2, r: float, tus: String, renk: Color, parlak: float, kisim := 0,
		xb := false) -> void:
	var ic := renk.darkened(0.82).lerp(renk.darkened(0.4), parlak)
	if kisim != 2:
		ci.draw_circle(m, r, Color(ic.r, ic.g, ic.b, 0.42 + 0.3 * parlak), true, -1.0, true)
	if kisim == 1:
		return
	var hw := maxf(2.0, r * 0.11)
	var sw := maxf(2.5, r * 0.19)
	var koyu := Color(0.0, 0.0, 0.0, 0.85)
	# koyu ince kontur: halkanin disi ve ici, sembolun cevresi
	ci.draw_arc(m, r - hw * 0.5, 0.0, TAU, 64, koyu, hw + r * 0.09, true)
	if xb:
		# Xbox: ayni halka, ortada dugmenin harfi (A / X / B / Y)
		ci.draw_arc(m, r - hw * 0.5, 0.0, TAU, 64, _alfa(renk, 0.95), hw, true)
		var harf: String = KolAyari.TUS_YAZISI["xbox"][KOL_AD[tus]]
		var boy := maxi(8, int(round(r * 1.45)))
		var olcu := yazi.get_string_size(harf, HORIZONTAL_ALIGNMENT_LEFT, -1, boy)
		var yer := Vector2(m.x - olcu.x * 0.5, m.y + (yazi.get_ascent(boy) - yazi.get_descent(boy)) * 0.5)
		ci.draw_string_outline(yazi, yer, harf, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, maxi(2, int(r * 0.16)), koyu)
		ci.draw_string(yazi, yer, harf, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk.lerp(Color.WHITE, 0.18 + 0.2 * parlak))
		return
	_sembol(ci, m, r, tus, koyu, sw + r * 0.1)
	ci.draw_arc(m, r - hw * 0.5, 0.0, TAU, 64, _alfa(renk, 0.95), hw, true)
	_sembol(ci, m, r, tus, renk.lerp(Color.WHITE, 0.18 + 0.2 * parlak), sw)

func _sekil(m: Vector2, r: float, tus: String, renk: Color, a := 1.0, parlak := 0.0) -> void:
	if _atlas != null:
		var satir := SATIR_SOLUK if renk == SOLUK else (SATIR_PARLAK if parlak > 0.0 else SATIR_NOTA)
		if _kontur_a >= 0.0:
			_atlas_bas(m, r, tus, satir + 3, a)            # ic dolgu nota_alfa ile solar
			_atlas_bas(m, r, tus, satir + 6, _kontur_a)    # kontur ve sembol >= KONTUR_MIN
		else:
			_atlas_bas(m, r, tus, satir, a)
		return
	_sekil_ham(self, m, r, tus, renk, parlak, 0, _xbox)

# --- parcaciklar ve halka patlamalari ---

func _parca(dt: float) -> void:
	var kalan := []
	for q in _pq:
		q["t"] += dt
		if q["t"] < q["omur"]:
			q["p"] += q["h"] * dt
			q["h"].y += 380.0 * dt
			kalan.append(q)
	_pq = kalan
	var kalan_h := []
	for h in _halkalar:
		h["t"] += dt
		if h["t"] < h["omur"]:
			kalan_h.append(h)
	_halkalar = kalan_h
	if dt <= 0.0:
		return
	for e in oyun.efekt_olaylari:
		match e["tur"]:
			"isabet":
				var oi: int = e["oyuncu"]
				var muk: bool = e["kalite"] == 2
				var tr: Color = Figur.TAKIM_RENGI[oi / 2]
				if muk:
					_muk_t[oi] = oyun.zaman
					_halkalar.append({"oi": oi, "t": 0.0, "omur": 0.34, "renk": ALTIN, "r0": HALKA_R, "r1": HALKA_R + 34.0, "w": 5.0})
					_halkalar.append({"oi": oi, "t": 0.0, "omur": 0.24, "renk": ALTIN.lerp(Color.WHITE, 0.5), "r0": HALKA_R - 4.0, "r1": HALKA_R + 16.0, "w": 3.0})
				else:
					_halkalar.append({"oi": oi, "t": 0.0, "omur": 0.2, "renk": tr.lerp(Color.WHITE, 0.45), "r0": HALKA_R, "r1": HALKA_R + 13.0, "w": 3.0})
				var n := 8 if muk else 0
				var p := halka(oi)
				for i in n:
					var ac := TAU * (float(i) + _rng.randf() * 0.4) / n
					var hz := 200.0 * (0.6 + _rng.randf() * 0.6)
					_pq.append({"p": p, "h": Vector2(cos(ac), sin(ac) - 0.5) * hz, "t": 0.0,
						"omur": 0.28 + _rng.randf() * 0.12, "renk": ALTIN})
			"kacti", "yanlis":
				_hata_t[e["oyuncu"]] = oyun.zaman
			"tutma_bitti":
				if not e["basarili"]:
					_hata_t[e["oyuncu"]] = oyun.zaman
			"carpan":
				_rozet_t[e["oyuncu"]] = oyun.zaman

# --- cizim ---

var cizim_ms := 0.0   # _draw suresi (kayan ortalama), FPS olcumu icin

func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_ciz()
	cizim_ms = lerpf(cizim_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.1)

func _ciz() -> void:
	if oyun == null or oyun.dizi == null:
		return
	# kapanis pozu ve sonucta hat, halka ve rozet yok (sahne kapanis pozuna kalir)
	var nota_gorunur: bool = oyun.faz == "dans" or oyun.faz == "geri_sayim"
	_tipleri_oku()
	_xbox = false
	if nota_gorunur:
		for oi in 4:
			_kilavuz(oi)
		if oyun.ipucu_orani() > 0.0:
			for oi in 4:
				_etiket(oi, oyun.ipucu_orani())
		for t in 2:
			_esli_baglari(t)
		for t in 2:
			_ortak_baglari(t)
			_bag_noktalari(t)
		for oi in 4:
			_notalar(oi)
		for oi in 4:
			_hedef_halkasi(oi)
	for h in _halkalar:
		var k: float = h["t"] / h["omur"]
		var r: float = lerpf(h["r0"], h["r1"], 1.0 - pow(1.0 - k, 2.0))
		draw_arc(halka(h["oi"]), r, 0.0, TAU, 40, _alfa(h["renk"], 1.0 - k), h["w"] * (1.0 - 0.5 * k), true)
	for q in _pq:
		var c: Color = q["renk"]
		c.a = 1.0 - q["t"] / q["omur"]
		draw_rect(Rect2(q["p"] - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), c)
	if nota_gorunur:
		for oi in 4:
			_mukemmel_yazisi(oi)
		for oi in 4:
			_carpan_rozeti(oi)
	for t in 2:
		_takim_puani(t)
	_orta_ust()
	match oyun.faz:
		"geri_sayim":
			var n := int(ceil(oyun.geri_sayim))
			Stil.gotik_orta(self, str(n) if n > 0 else "DANS!", 960.0, 338.0, Color("#ffd9a0"), 112, 12)
			_golgeli("buyucu ciftleri piste cagiriyor", 960.0, 372.0, Color("#e0d0c0"), 16, 4)
		"dans":
			if oyun.muzik_t < 0.8:
				var a: float = 1.0 - oyun.muzik_t / 0.8
				Stil.gotik_orta(self, "DANS!", 960.0, 338.0, Color(1.0, 0.85, 0.5, a), 96, 12)
			_asama_afisi()
		"sonuc":
			_sonuc()
	if oyun.ipucu_orani() > 0.0:
		_tus_ipucu(oyun.ipucu_orani())
	if oyun.montaj_etiket != "":
		_yaz(oyun.montaj_etiket, oyun.montaj_yer, Color("#ffd9a0"), 20)
	# secenekli duraklatma menusu (oyunun "DuraklatmaMenusu" cocugu) varsa kendi yazimizi cizmeyiz
	if oyun.duraklatildi and not oyun.has_node("DuraklatmaMenusu"):
		Stil.panel(self, Rect2(660.0, 450.0, 600.0, 130.0), Stil.ALTIN.darkened(0.2), 18, Color(0, 0, 0, 0.85))
		Stil.gotik_orta(self, "DURAKLATILDI", 960.0, 518.0, Color("#ffd9a0"), 56, 0)
		_orta_x("%s ile devam" % duraklat_adi(), 960.0, 560.0, Color("#9a8fa8"), 18)

# Hat icin cok silik ince kilavuz (takim renginde, yukarida kaybolur)
func _kilavuz(oi: int) -> void:
	var tr: Color = Figur.TAKIM_RENGI[oi / 2]
	var x := roundf(hat_x(oi))
	var ust: float = oyun.denge.hat_ust_y
	var alt: float = halka(oi).y - HALKA_R - 3.0
	var adim := 6
	for k in adim:
		var y0 := lerpf(ust, alt, float(k) / adim)
		var y1 := lerpf(ust, alt, float(k + 1) / adim)
		draw_rect(Rect2(x - 0.5, y0, 1.0, y1 - y0), _alfa(tr, 0.05 + 0.13 * float(k) / adim))

# Hedef halkasi: basin biraz ustunde, takim renginde ince halka; vurusla hafif nabiz, basinca beyaza
# yakin parlar, hatada kirmizi yanip soner.
func _hedef_halkasi(oi: int) -> void:
	var o: DansOyuncu = oyun.oyuncular[oi]
	var m := halka(oi)
	var tr: Color = Figur.TAKIM_RENGI[o.takim]
	var nab: float = oyun.nabiz if oyun.faz != "geri_sayim" else 0.0
	var bas := 0.0
	for v in o.basis_flas.values():
		bas = maxf(bas, v / 0.12)
	var r := HALKA_R + 2.0 * nab + 2.0 * bas
	var c := tr.lerp(Color.WHITE, 0.25 + 0.3 * nab + 0.45 * bas)
	var hata: float = oyun.zaman - _hata_t[oi]
	var hs: float = oyun.denge.hata_halka_suresi
	if hata >= 0.0 and hata < hs:
		c = KIRMIZI if fmod(hata, 0.12) < 0.07 else KIRMIZI.lerp(Color.WHITE, 0.4)
	var w := 3.0
	if hata >= 0.0 and hata < hs:
		w = 4.5
	draw_arc(m, r, 0.0, TAU, 48, Color(0, 0, 0, 0.7), w + 4.0, true)
	draw_arc(m, r, 0.0, TAU, 48, c, w, true)
	# tutma surerken halka tutulan tusun renginde dolar
	if o.tutulan >= 0:
		var tu: String = o.notalar[o.tutulan]["tuslar"][0]
		_xbox = _tipler[oi] == "xbox"
		draw_arc(m, r + 4.0, 0.0, TAU, 48, _alfa(_rk(tu), 0.8), 2.0, true)
		_xbox = false

# Ilk 5 sn: karakterin ustunde (halkanin hemen ustu) "KOL N - ROL"
func _etiket(oi: int, a: float) -> void:
	var o: DansOyuncu = oyun.oyuncular[oi]
	var tr: Color = Figur.TAKIM_RENGI[o.takim]
	var m := halka(oi)
	var metin := "KOL %d  %s" % [oi + 1, "SOVALYE" if o.rol == 0 else "RUH"]
	var boy := 15
	var en := _en(metin, boy) + 16.0
	var kutu := Rect2(roundf(m.x - en * 0.5), roundf(m.y - HALKA_R - 40.0), en, 24.0)
	draw_rect(kutu, Color(tr.r * 0.22, tr.g * 0.22, tr.b * 0.22, 0.85 * a))
	draw_rect(kutu, _alfa(tr, a), false, 1.5)
	_orta_x(metin, m.x, kutu.position.y + 17.0, _alfa(tr.lerp(Color.WHITE, 0.55), a), boy)
	# o oyuncunun kendi dort dugmesi (kol tipine gore); 1. asamada olmayan tus soluk
	_xbox = _tipler[oi] == "xbox"
	var tuslar: Array = ["b", "a", "daire", "ucgen"]
	var ix := m.x - 39.0
	var iy := kutu.position.y - 18.0
	draw_rect(Rect2(roundf(m.x - 56.0), roundf(iy - 15.0), 112.0, 30.0), Color(0, 0, 0, 0.6 * a))
	for tu in tuslar:
		var aktif: bool = oyun.denge.asama_tuslari(1).has(tu)
		_sekil(Vector2(ix, iy), 11.0, tu, _rk(tu), a * (1.0 if aktif else 0.4))
		ix += 26.0
	_xbox = false

# Bir oyuncunun dusen notalari (uzaktakiler once: yakindaki ustte)
func _notalar(oi: int) -> void:
	var o: DansOyuncu = oyun.oyuncular[oi]
	var hy: float = halka(oi).y
	var ust: float = oyun.denge.hat_ust_y
	var ilk := maxi(0, o.ilk - 4)
	_xbox = _tipler[oi] == "xbox"
	for i in range(o.notalar.size() - 1, ilk - 1, -1):
		var n: Dictionary = o.notalar[i]
		var y := nota_y(oi, n["t"])
		if y < ust and n["tur"] != "tutma":
			continue
		if y > hy + 90.0 and n["tur"] != "tutma":
			continue
		var d: int = o.durum[i]
		if d == DansOyuncu.D.ISABET:
			continue
		_nota(oi, o, i, n, y, d)
	_xbox = false

# Kacan nota: soluk griye doner, halkanin altina kisa bir yol dusup kaybolur
func _kacan_alfa(oi: int, y: float) -> float:
	var hy: float = halka(oi).y
	return clampf(1.0 - (y - hy - 30.0) / 55.0, 0.0, 1.0) * 0.55

# Yaklasan notanin kontur / sembol opakligi: ic dolgu ne kadar solarsa solsun en az KONTUR_MIN (tepede yalniz
# ilk 36 px'te belirme). Kacan nota ve HUD ipuclari bu kuralin disinda (_kontur_a < 0).
const KONTUR_MIN := 0.9
var _kontur_a := -1.0

func nota_kontur_alfa(oi: int, y: float) -> float:
	return KONTUR_MIN * clampf((y - oyun.denge.hat_ust_y) / 36.0, 0.0, 1.0)

func _nota(oi: int, o: DansOyuncu, i: int, n: Dictionary, y: float, d: int) -> void:
	_kontur_a = -1.0 if d == DansOyuncu.D.KACTI else nota_kontur_alfa(oi, y)
	_nota_ic(oi, o, i, n, y, d)
	_kontur_a = -1.0

func _nota_ic(oi: int, o: DansOyuncu, i: int, n: Dictionary, y: float, d: int) -> void:
	var kacti := d == DansOyuncu.D.KACTI
	var tuslar: Array = n["tuslar"]
	var x := hat_x(oi)
	var a := _kacan_alfa(oi, y) if kacti else nota_alfa(oi, y)
	if a <= 0.01 and n["tur"] != "tutma":
		return
	match n["tur"]:
		"final":
			# dort hatta ayni anda buyuk, parlayan sekil (altin halkalar vurusla nabiz atar)
			var m := Vector2(x, y)
			var rk: Color = SOLUK if kacti else _rk(tuslar[0])
			if not kacti:
				for k in 3:
					draw_arc(m, FINAL_R + 4.0 + k * 5.0 + 2.0 * oyun.nabiz, 0.0, TAU, 40,
							_alfa(ALTIN, (0.7 - k * 0.2) * a), 3.0, true)
			_sekil(m, FINAL_R, tuslar[0], rk, a, 0.0 if kacti else 1.0)
			return
		"tutma":
			_tutma(oi, o, n, y, d, a, kacti)
			return
	if tuslar.size() > 1:
		# kombo: yan yana iki sekil, aralarinda kisa bag
		var pa := Vector2(x - KOMBO_ARA, y)
		var pb := Vector2(x + KOMBO_ARA, y)
		var kc := SOLUK if kacti else Color("#ffe6a8")
		draw_line(pa + Vector2(NOTA_R - 2.0, 0.0), pb - Vector2(NOTA_R - 2.0, 0.0), Color(0, 0, 0, 0.8 * a), 8.0, true)
		draw_line(pa + Vector2(NOTA_R - 2.0, 0.0), pb - Vector2(NOTA_R - 2.0, 0.0), _alfa(kc, a), 4.0, true)
		var kb: Dictionary = o.kombo_bas.get(i, {})
		var sirali := tuslar.duplicate()
		sirali.sort_custom(func(p, q): return SIRA[p] < SIRA[q])
		for j in 2:
			var tu: String = sirali[j]
			var p := pa if j == 0 else pb
			_sekil(p, NOTA_R, tu, SOLUK if kacti else _rk(tu), a, 1.0 if kb.has(tu) else 0.0)
		return
	var m2 := Vector2(x, y)
	if n["tur"] == "esli":
		draw_arc(m2, NOTA_R + 5.0, 0.0, TAU, 40, Color(0, 0, 0, 0.7 * a), 6.0, true)
		draw_arc(m2, NOTA_R + 5.0, 0.0, TAU, 40, _alfa(SOLUK if kacti else ALTIN, a), 3.0, true)
	_sekil(m2, NOTA_R, tuslar[0], SOLUK if kacti else _rk(tuslar[0]), a)

# Tutma: seklin ustunde ayni renkte yari saydam kuyruk (bitis ucunda kucuk nokta). Tutulurken bas halkada durur.
func _tutma(oi: int, o: DansOyuncu, n: Dictionary, y: float, d: int, a: float, kacti: bool) -> void:
	var tus: String = n["tuslar"][0]
	var x := hat_x(oi)
	var hy: float = halka(oi).y
	var ust: float = oyun.denge.hat_ust_y
	var tutuluyor := d == DansOyuncu.D.TUTULUYOR
	var bas_y := hy if tutuluyor else y
	var yb := nota_y(oi, n["bitis"])
	var uc := maxf(yb, ust)
	var rk: Color = SOLUK if kacti else _rk(tus)
	var ka := (0.75 if tutuluyor else 0.5) * (a if not tutuluyor else 1.0)
	if kacti:
		ka = a * 0.6
	if bas_y > uc:
		# kuyrugun da tepede belirmesi icin ust ucu solgun
		draw_rect(Rect2(x - 7.0, uc, 14.0, bas_y - uc), Color(0, 0, 0, 0.35 * ka))
		draw_rect(Rect2(x - 5.0, uc, 10.0, bas_y - uc), _alfa(rk, 0.55 * ka))
		draw_rect(Rect2(x - 1.5, uc, 3.0, bas_y - uc), _alfa(rk.lerp(Color.WHITE, 0.5 if tutuluyor else 0.2), 0.8 * ka))
		if yb >= ust:
			draw_circle(Vector2(x, yb), 8.0, Color(0, 0, 0, 0.7 * ka), true, -1.0, true)
			draw_circle(Vector2(x, yb), 6.0, _alfa(rk.lerp(Color.WHITE, 0.35), ka), true, -1.0, true)
	if bas_y < ust or (kacti and a <= 0.01):
		return
	var sa := 1.0 if tutuluyor else a
	_sekil(Vector2(x, bas_y), NOTA_R + (2.0 if tutuluyor else 0.0), tus, rk, sa, 1.0 if tutuluyor else 0.0)

# Esli figur notalari: iki esin notasi arasinda yatay altin bag (kesik cizgi), notalarla ayni saydamlik
func _esli_baglari(t: int) -> void:
	var si := t * 2
	var ri := t * 2 + 1
	var s: DansOyuncu = oyun.oyuncular[si]
	var r: DansOyuncu = oyun.oyuncular[ri]
	for i in range(s.ilk, s.notalar.size()):
		var n: Dictionary = s.notalar[i]
		if n["tur"] != "esli":
			continue
		var ys := nota_y(si, n["t"])
		if ys < oyun.denge.hat_ust_y:
			break
		var j := -1
		for k in r.notalar.size():
			if r.notalar[k]["tur"] == "esli" and r.notalar[k]["esli"] == n["esli"]:
				j = k
		if j < 0 or s.durum[i] == DansOyuncu.D.ISABET and r.durum[j] == DansOyuncu.D.ISABET:
			continue
		var yr := nota_y(ri, r.notalar[j]["t"])
		var kac: bool = s.durum[i] == DansOyuncu.D.KACTI or r.durum[j] == DansOyuncu.D.KACTI
		var a := nota_alfa(si, ys)
		if kac:
			a = minf(_kacan_alfa(si, ys), _kacan_alfa(ri, yr))
		if a <= 0.01:
			continue
		var c := SOLUK if kac else ALTIN
		var xs := hat_x(si)
		var xr := hat_x(ri)
		var pa := Vector2(xs, ys)
		var pb := Vector2(xr, yr)
		var yon := (pb - pa).normalized()
		pa += yon * (NOTA_R + 8.0)
		pb -= yon * (NOTA_R + 8.0)
		var boy := pa.distance_to(pb)
		var u := 0.0
		while u < boy:
			var son := minf(u + 10.0, boy)
			draw_line(pa + yon * u, pa + yon * son, Color(0, 0, 0, 0.7 * a), 6.0, true)
			draw_line(pa + yon * u, pa + yon * son, _alfa(c, a), 3.0, true)
			u += 16.0

# --- ortak notalar (13 Aralik, Emre karari; yalniz sunum, kural degismez) ---
# Dizi, iki esin AYNI ana dusen tek / kombo / tutma notalarini "ortak" isaretler (D4); takim bunlardan
# denge.bag_ortak_isabet kadarini iki esle birlikte isabetle vurunca bag bonusu acilir. Ekranda: iki esin ortak
# notalari arasinda takim renginde INCE DUZ cizgi (esli figurun kesik ALTIN bagindan ayri) ve her notada takim
# renginde ince dis halka; ciftin arasinda, hedef halkalari hizasinda bag ilerlemesi icin kucuk noktalar
# (bos / dolu). Bag acilinca noktalar kaybolur (bag gorseli devralir); hata sayaci sifirlayinca bosalir.

var _ortak_dizi: Object = null
var _ortak: Array = []      # [sovalye nota sirasi, ruh nota sirasi], zamana gore (iki takimda ayni: dizi ayni)

# Ortak nota ciftleri (iki takim ayni akislari aldigi icin siralar iki takimda da gecerli). Dizi degisince
# bir kez kurulur; kare basina nesne uretilmez.
func ortak_ciftleri() -> Array:
	if oyun == null or oyun.dizi == null or oyun.oyuncular.size() < 2:
		return []
	if _ortak_dizi != oyun.dizi:
		_ortak_dizi = oyun.dizi
		_ortak = []
		var ruh := {}
		var rn: Array = oyun.oyuncular[1].notalar
		for j in rn.size():
			if rn[j].get("ortak", false):
				ruh[snappedf(float(rn[j]["t"]), 0.0001)] = j
		var sn: Array = oyun.oyuncular[0].notalar
		for i in sn.size():
			if not sn[i].get("ortak", false):
				continue
			var k := snappedf(float(sn[i]["t"]), 0.0001)
			if ruh.has(k):
				_ortak.append([i, ruh[k]])
	return _ortak

# Ciftin bagi cizilir mi: iki nota da henuz bekliyor (biri vurulunca / kacinca bag gider)
func ortak_cizilir(t: int, c: Array) -> bool:
	var s: DansOyuncu = oyun.oyuncular[t * 2]
	var r: DansOyuncu = oyun.oyuncular[t * 2 + 1]
	return s.durum[c[0]] == DansOyuncu.D.BEKLIYOR and r.durum[c[1]] == DansOyuncu.D.BEKLIYOR

# Bag ilerlemesi (dolu nokta sayisi): 0..bag_ortak_isabet
func bag_ilerleme(t: int) -> int:
	return clampi(oyun.takim_ortak[t], 0, oyun.denge.bag_ortak_isabet)

# Noktalar yalniz bag kapaliyken gorunur (bag acikken bag gorseli devralir)
func bag_noktalari_gorunur(t: int) -> bool:
	return oyun.denge.ortak_isaret and not oyun.bag_aktif[t]

func bag_noktasi_yeri(t: int, k: int) -> Vector2:
	var d: DansDenge = oyun.denge
	var n: int = d.bag_ortak_isabet
	var m := (halka(t * 2) + halka(t * 2 + 1)) * 0.5
	return Vector2(roundf(m.x + (k - (n - 1) * 0.5) * d.bag_nokta_ara), roundf(m.y))

# Notanin yatay yari eni (kombo iki sekil yan yana)
func _ortak_yari_en(n: Dictionary) -> float:
	return (KOMBO_ARA + NOTA_R) if (n["tuslar"] as Array).size() > 1 else NOTA_R

func _ortak_halkasi(x: float, y: float, n: Dictionary, c: Color, a: float) -> void:
	var d: DansDenge = oyun.denge
	var r := NOTA_R + d.ortak_halka_payi
	if (n["tuslar"] as Array).size() > 1:
		draw_arc(Vector2(x - KOMBO_ARA, y), r, 0.0, TAU, 32, _alfa(c, a), d.ortak_halka_kalinlik, true)
		draw_arc(Vector2(x + KOMBO_ARA, y), r, 0.0, TAU, 32, _alfa(c, a), d.ortak_halka_kalinlik, true)
	else:
		draw_arc(Vector2(x, y), r, 0.0, TAU, 32, _alfa(c, a), d.ortak_halka_kalinlik, true)

func _ortak_baglari(t: int) -> void:
	var d: DansDenge = oyun.denge
	if not d.ortak_isaret:
		return
	var si := t * 2
	var ri := t * 2 + 1
	var s: DansOyuncu = oyun.oyuncular[si]
	var r: DansOyuncu = oyun.oyuncular[ri]
	var c: Color = (Figur.TAKIM_RENGI[t] as Color).lerp(Color.WHITE, 0.25)
	var xs := hat_x(si)
	var xr := hat_x(ri)
	var yon := 1.0 if xr > xs else -1.0
	for cf in ortak_ciftleri():
		var i: int = cf[0]
		var j: int = cf[1]
		if i < s.ilk - 4:
			continue
		var ns: Dictionary = s.notalar[i]
		var ys := nota_y(si, ns["t"])
		if ys < d.hat_ust_y:
			break
		if not ortak_cizilir(t, cf):
			continue
		var nr: Dictionary = r.notalar[j]
		var yr := nota_y(ri, nr["t"])
		var a := minf(nota_alfa(si, ys), nota_alfa(ri, yr))
		if a <= 0.01:
			continue
		var pa := Vector2(xs + yon * (_ortak_yari_en(ns) + d.ortak_halka_payi + 3.0), ys)
		var pb := Vector2(xr - yon * (_ortak_yari_en(nr) + d.ortak_halka_payi + 3.0), yr)
		var w: float = d.ortak_cizgi_kalinlik
		draw_line(pa, pb, Color(0, 0, 0, 0.55 * a), w + 2.0, true)
		draw_line(pa, pb, _alfa(c, d.ortak_cizgi_alfa * a), w, true)
		var ha: float = d.ortak_cizgi_alfa * maxf(a, nota_kontur_alfa(si, ys) * 0.9)
		_ortak_halkasi(xs, ys, ns, c, ha)
		_ortak_halkasi(xr, yr, nr, c, ha)

# Bag ilerlemesi: ciftin arasinda, hedef halkalari hizasinda kucuk noktalar (dolu = birlikte vurulan ortak nota)
func _bag_noktalari(t: int) -> void:
	if not bag_noktalari_gorunur(t):
		return
	var d: DansDenge = oyun.denge
	var tr: Color = Figur.TAKIM_RENGI[t]
	var dolu := bag_ilerleme(t)
	for k in d.bag_ortak_isabet:
		var m := bag_noktasi_yeri(t, k)
		draw_circle(m, d.bag_nokta_yaricap + 1.5, Color(0, 0, 0, 0.6 * d.bag_nokta_alfa), true, -1.0, true)
		if k < dolu:
			draw_circle(m, d.bag_nokta_yaricap, _alfa(tr.lerp(Color.WHITE, 0.3 + 0.3 * oyun.nabiz), d.bag_nokta_alfa), true, -1.0, true)
		else:
			draw_arc(m, d.bag_nokta_yaricap - 0.75, 0.0, TAU, 20, _alfa(tr, d.bag_nokta_alfa), 1.5, true)

# MUKEMMEL: basin ustunde (halkanin hemen ustu) KUCUK ve kisa
func _mukemmel_yazisi(oi: int) -> void:
	var gecen: float = oyun.zaman - _muk_t[oi]
	var sure: float = oyun.denge.mukemmel_yazi_suresi
	if gecen < 0.0 or gecen > sure:
		return
	var a := 1.0 if gecen < sure * 0.6 else (sure - gecen) / (sure * 0.4)
	var m := halka(oi)
	_golgeli("MUKEMMEL", m.x, roundf(m.y - HALKA_R - 10.0 - gecen * 40.0), _alfa(ALTIN, a), 14, 4)

# Carpan rozeti: karakterin yaninda (esinin olmayan tarafinda), x1'de yok; bag bonusunda takim renginde
func _carpan_rozeti(oi: int) -> void:
	var o: DansOyuncu = oyun.oyuncular[oi]
	var c: int = oyun.etkin_carpan(o)
	if c <= 1:
		return
	var bag: bool = oyun.bag_aktif[o.takim]
	var tr: Color = Figur.TAKIM_RENGI[o.takim]
	var m := rozet_yeri(oi)
	var nab: float = clampf(1.0 - (oyun.zaman - _rozet_t[oi]) / 0.35, 0.0, 1.0)
	var boy := int(18.0 + 8.0 * nab)
	var metin := "x%d" % c
	var en := _en(metin, boy) + 14.0
	var yuk := float(boy) + 8.0
	var kutu := Rect2(roundf(m.x - en * 0.5), roundf(m.y - yuk * 0.5), en, yuk)
	var cr := tr.lerp(Color.WHITE, 0.35 + 0.3 * oyun.nabiz) if bag else ALTIN
	draw_rect(kutu, Color(0, 0, 0, 0.72))
	draw_rect(kutu, cr, false, 2.0 if bag else 1.5)
	_orta_x(metin, m.x, kutu.position.y + yuk - 7.0, cr, boy)

func rozet_yeri(oi: int) -> Vector2:
	var o: DansOyuncu = oyun.oyuncular[oi]
	var y: Vector2 = oyun.figur_yeri(o)
	var es_y: Vector2 = oyun.figur_yeri(oyun.es(o))
	var dis := -1.0 if es_y.x > y.x else 1.0
	var w := OlumDansi.uv(y.x + dis * 0.95, y.y)
	var p: Vector2 = oyun.ekran(w.x, w.y, oyun.denge.pist_yuksekligi + 1.25)
	# +25 px esin tersine (disa): bag pozundaki kol rozete binmesin
	var es_p: Vector2 = oyun.ekran(OlumDansi.uv(es_y.x, es_y.y).x, OlumDansi.uv(es_y.x, es_y.y).y, oyun.denge.pist_yuksekligi + 1.25)
	return p + Vector2(25.0 if p.x >= es_p.x else -25.0, 0.0)

# Ust koseler: takim puani (kucuk, takim renginde)
func _takim_puani(t: int) -> void:
	var kutu := _kose_kutu(t)
	var tr: Color = Figur.TAKIM_RENGI[t]
	# seffaf HUD: zemin ve cerceve yok
	var ad := "%s CIFT" % oyun._ad(t)
	var puan := str(oyun.takim_puani(t))
	var ac := tr.lerp(Color.WHITE, 0.2)
	if t == 0:
		Stil.gotik_yaz(self, ad, Vector2(kutu.position.x + 14.0, kutu.position.y + 25.0), ac, 22, 3)
		_yaz_k(puan, Vector2(kutu.position.x + 14.0, kutu.position.y + 52.0), Color.WHITE, 26)
	else:
		Stil.gotik_yaz(self, ad, Vector2(kutu.end.x - 14.0 - Stil.gotik_en(ad, 22), kutu.position.y + 25.0), ac, 22, 3)
		_yaz_k(puan, Vector2(kutu.end.x - 14.0 - _en(puan, 26), kutu.position.y + 52.0), Color.WHITE, 26)

# Ust orta: kalan sure + asama (kucuk)
func _orta_ust() -> void:
	var kutu := _orta_kutu()
	# seffaf HUD: zemin ve cerceve yok
	var kalan: float = oyun.kalan_sure() if oyun.faz != "geri_sayim" else oyun.dizi.final_t
	if oyun.faz == "final" or oyun.faz == "sonuc":
		kalan = 0.0
	var dk := int(ceil(kalan))
	_yaz_k("%d:%02d" % [dk / 60, dk % 60], Vector2(kutu.position.x + 14.0, kutu.position.y + 30.0), Color("#ffe6b0"), 26)
	_yaz_k("ASAMA %d/3" % maxi(oyun.asama, 1), Vector2(kutu.position.x + 98.0, kutu.position.y + 26.0), Color("#d8c0a0"), 14)

# Asama yazisi: orta kutunun hemen altinda, kucuk ve kisa
func _asama_afisi() -> void:
	var gecen: float = oyun.zaman - oyun.asama_bildirim_t
	if gecen > 1.4 or oyun.asama <= 1:
		return
	var a := 1.0 if gecen < 1.0 else (1.4 - gecen) / 0.4
	var y := 72.0
	if oyun.asama == 2:
		# kollarda hangi tipler varsa o ikon(lar): PS ucgen ve / veya Xbox Y
		var gor := []
		for tp in ["ps", "xbox"]:
			if _tipler.has(tp):
				gor.append(tp)
		var w := _en("ASAMA 2  +", 15) + 8.0 + 24.0 * gor.size() + _en("+ TUTMA", 15)
		var x := 960.0 - w * 0.5
		x += _yaz("ASAMA 2  +", Vector2(x, y), Color(1.0, 0.85, 0.5, a), 15) + 8.0 + 11.0
		for tp in gor:
			_xbox = tp == "xbox"
			_sekil(Vector2(x, y - 5.0), 11.0, "ucgen", _rk("ucgen"), a)
			x += 24.0
		_xbox = false
		x += -24.0 + 13.0 + 6.0
		_yaz("+ TUTMA", Vector2(x, y), Color(1.0, 0.85, 0.5, a), 15)
	else:
		_golgeli("ASAMA 3  en hizli + KOMBO", 960.0, y, Color(1.0, 0.85, 0.5, a), 15, 4)

# Ilk 5 sn: alt ortada tek satir tus ipucu
# 13 Aralik (Emre): yazili ipuclari kapali (yalniz cizim; denge alanlari ve ipucu suresi ayni). true = eski hal.
const YAZILI_IPUCU := false
func _tus_ipucu(a: float) -> void:
	if not YAZILI_IPUCU:
		return
	var y := 1046.0
	# dugme sekilleri kol tipine gore her oyuncunun kendi etiketinin ustunde (_etiket); burada yalniz yazi
	var bas := "Nota halkaya gelince ayni tusa bas"
	var son := "(soluk dugme 2. asamada)"
	var w := _en(bas, 17) + 14.0 + _en(son, 14)
	var x := 960.0 - w * 0.5
	draw_rect(Rect2(x - 14.0, y - 24.0, w + 28.0, 34.0), Color(0, 0, 0, 0.72 * a))
	x += _yaz(bas, Vector2(x, y), Color(1.0, 0.92, 0.75, a), 17) + 14.0
	_yaz(son, Vector2(x, y), Color(0.75, 0.7, 0.7, a), 14)

func _sonuc() -> void:
	var s: Dictionary = oyun.sonuc
	if s.is_empty():
		return
	var kaz: int = s["kazanan"]
	var cc := Color("#ffd9a0") if kaz == 2 else (Figur.TAKIM_RENGI[kaz] as Color).lerp(Color.WHITE, 0.2)
	var sr := Rect2(560.0, 110.0, 800.0, 460.0)
	Stil.panel(self, sr, cc.darkened(0.15), 18, Color(0, 0, 0, 0.86))
	Stil.ust_susleme(self, sr, cc, 18, "†")
	Stil.gotik_orta(self, s["metin"], 960.0, 178.0, cc, 54, 0)
	Stil.susleme(self, 960.0, 204.0, Color(Stil.ALTIN, 0.7), 8, 14)
	var basliklar := ["SKOR", "EN UZUN SERI", "ISABET", "TURNUVA PUANI"]
	for t in 2:
		var x := 760.0 if t == 0 else 1160.0
		var tr: Color = Figur.TAKIM_RENGI[t]
		Stil.gotik_orta(self, oyun._ad(t), x, 246.0, tr, 34, 0)
		var degerler := [str(s["skor"][t]), str(s["en_uzun_seri"][t]), "%%%d" % roundi(s["isabet_yuzdesi"][t]),
			"+%d" % s["puanlar"][t]]
		for i in 4:
			var yy := 290.0 + i * 58.0
			_orta_x(basliklar[i], x, yy, Color("#a89ab0"), 14)
			_orta_x(degerler[i], x, yy + 30.0, Color.WHITE if i < 3 else ALTIN, 28 if i == 0 else 24)
	var yn := "ile devam" if AkisDurum.zincir else "ile yeniden"      # Akis: sonuc ekraninda Carpi = sonraki oyun
	var yx := 960.0 - (_en(yn, 16) + 28.0) * 0.5
	_xbox = _tipler[0] == "xbox"      # 0. yuvanin (mavi sovalye) kol tipine gore
	_sekil(Vector2(yx + 10.0, 544.0), 11.0, "a", _rk("a"))
	_xbox = false
	_yaz(yn, Vector2(yx + 28.0, 550.0), Color("#9a8fa8"), 16)
