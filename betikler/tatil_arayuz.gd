extends Control

# Vice City Tatili gostergeleri (YER TUTUCU; son hali Emirhan'in). Tek ekran.
# - Baslik "VICE CITY TATILI": kendi cizimimiz (kalin, egik, pembe -> turkuaz gecisli harfler, koyu mor kontur).
#   Hicbir gercek oyunun yazi tipi, logosu ya da HUD gorseli kullanilmaz; yazi tipi projenin tek aralikli kalin yazisi.
# - GOREV KARTLARI: takim basina iki kart alt alta (asagida "GOREV KARTLARI" aciklamasi).
# - Giris (3 sn): buyuk baslik + cadinin talimati yerine kisa yazi. Ara sahne Emirhan'in.
# - "GOREV TAMAM" seridi (iki takim da bitince), sonuc paneli (PUAN YOK), duraklatma yazisi, alt satir ipucu.

var oyun: Node = null
var yazi: SystemFont
var yazi_ince: SystemFont

# Palet (takim karari; TatilMalzeme). Baslik gecisi macenta -> mercan -> turuncu -> sari, kontur koyu mor.
const PEMBE := TatilMalzeme.MACENTA
const TURKUAZ := TatilMalzeme.MERCAN
const MOR_K := Color("#1e0838")
const ALTIN := TatilMalzeme.SICAK_SARI
const BASLIK_GECIS := [TatilMalzeme.MACENTA, TatilMalzeme.MERCAN_PEMBE, TatilMalzeme.MERCAN, TatilMalzeme.TURUNCU, TatilMalzeme.SICAK_SARI]
const KART_ZEMIN := Color(0.231, 0.078, 0.42, 0.9)   # koyu mor (kucuk aksan: kart zemini)
var cizim_ms := 0.0

func _ready() -> void:
	yazi = Dokular.yazi_tipi(800)
	yazi_ince = Dokular.yazi_tipi(400)
	_kart_yazilari()
	_portre_pisir()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	kol_tipi_arg()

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

func temizle() -> void:
	_tik_zamani.clear()

func _process(_dt: float) -> void:
	if oyun == null or oyun.sovalyeler.is_empty():
		return
	queue_redraw()

# --- yardimcilar ---

func _en(metin: String, boy: int, f: Font = null) -> float:
	return (f if f != null else yazi).get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _yaz(metin: String, yer: Vector2, c: Color, boy := 16, f: Font = null) -> float:
	var ff: Font = f if f != null else yazi
	draw_string(ff, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
	return _en(metin, boy, ff)

func _golgeli(metin: String, x: float, y: float, c: Color, boy: int, kalin := 5) -> void:
	var yer := Vector2(roundf(x - _en(metin, boy) * 0.5), y)
	draw_string_outline(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, kalin, Color(0, 0, 0, c.a))
	draw_string(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

static func _alfa(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)

func _kalp(m: Vector2, r: float, c: Color) -> void:
	var pts := TatilMaskot.kalp_noktalari(m, r)
	var dis := TatilMaskot.kalp_noktalari(m, r + 2.0)
	draw_colored_polygon(dis, Color(0, 0, 0, c.a * 0.8))
	draw_colored_polygon(pts, c)

# Baslik: kalin, egik (italik kayma), harf harf pembe -> turkuaz, koyu mor kalin kontur ve golge.
# Kendi cizimimiz (yazi tipi projenin tek aralikli kalin yazisi), hicbir oyun logosunun kopyasi degil.
func baslik_ciz(metin: String, merkez: Vector2, boy: int, a := 1.0) -> void:
	var en := _en(metin, boy)
	var kayma := Transform2D(Vector2(1.0, 0.0), Vector2(-0.24, 1.0), Vector2(merkez.x - en * 0.5 + boy * 0.12, merkez.y))
	draw_set_transform_matrix(kayma)
	var n := metin.length()
	var x := 0.0
	# golge
	draw_string_outline(yazi, Vector2(5.0, 6.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, int(boy * 0.22), Color(0, 0, 0, 0.55 * a))
	draw_string_outline(yazi, Vector2.ZERO, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, int(boy * 0.22), _alfa(MOR_K, a))
	draw_string_outline(yazi, Vector2.ZERO, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, int(boy * 0.09), _alfa(Color("#fff0e4"), a))
	for i in n:
		var ch := metin[i]
		var k := float(i) / maxf(1.0, float(n - 1))
		var c := _gecis(k)
		draw_string(yazi, Vector2(x, 0.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, _alfa(c, a))
		# harfin ust yarisina ince acik serit (parlama, bulaniklik yok)
		x += _en(ch, boy)
	draw_set_transform_matrix(Transform2D.IDENTITY)

# --- cizim ---

func _draw() -> void:
	if oyun == null or oyun.sovalyeler.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	match oyun.faz:
		"giris":
			_giris()
		"oyun":
			_kartlar()
			_alt_ipucu()
		"tamam":
			_kartlar()
			_tamam_seridi()
		"sonuc":
			_sonuc()
	# secenekli duraklatma menusu (oyunun "DuraklatmaMenusu" cocugu) varsa kendi yazimizi ve karartmamizi cizmeyiz
	if oyun.duraklatildi and not oyun.has_node("DuraklatmaMenusu"):
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.45))
		_golgeli("DURAKLATILDI", 960.0, 540.0, Color.WHITE, 48)
		_golgeli("%s ile devam" % duraklat_adi(), 960.0, 590.0, Color("#d0c0e0"), 18, 4)
	cizim_ms = lerpf(cizim_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.1)

func _giris() -> void:
	var g: float = oyun.faz_t
	var a := clampf(g / 0.35, 0.0, 1.0)
	draw_rect(Rect2(0, 330, 1920, 330), Color(0.11, 0.035, 0.2, 0.7 * a))
	draw_rect(Rect2(0, 330, 1920, 3), _alfa(PEMBE, a))
	draw_rect(Rect2(0, 657, 1920, 3), _alfa(TURKUAZ, a))
	baslik_ciz("VICE CITY TATILI", Vector2(960.0, 478.0), 96, a)
	_golgeli("Cadi: \"Bugun turnuva yok. Esinizi mutlu edin.\"", 960.0, 560.0, _alfa(Color("#fff0e4"), a), 26, 5)
	_golgeli("MOLA BOLUMU  -  YARIS YOK, PUAN YOK", 960.0, 610.0, _alfa(Color("#ffd8a8"), a), 18, 4)
	var kalan := int(ceil(oyun.denge.giris_suresi - g))
	if kalan > 0:
		_golgeli(str(kalan), 960.0, 300.0, _alfa(Color.WHITE, a), 40, 6)

# --- GOREV KARTLARI (Emre 13 Aralik duzeltmesi: referanstaki "gorev karti" duzeni) ---
# Takim basina IKI kart alt alta (cicek ustte, kolye altta); mavi sol ust, kirmizi sag ust. Duz, hafif yuvarlak koseli
# koyu lacivert panel (~%88); cerceve / neon kontur / kalin yan serit / yuvarlak rozet YOK; ust kenarda ince pembe-mor
# gecis cizgisi. 1. satir: kucuk KARE portre (mercan zemin, bizim sovalyenin bustu, takim renginde tuy; dokuya
# pisirilir) + kalin, dar, buyuk harfli beyaz baslik + kucuk takim renkli nokta. 2. satir: pembe nokta + kalp +
# "Esin bunu takdir edecek". 3. satir: duz beyaz, orantili aciklama (1-2 satir) ve kucuk sari altin sayaci.
# Etkin gorev tam opak; siradaki soluk; biten gorevde portrenin ustunde tik ve kart soluk.

const KART_ZEMIN2 := Color(0.106, 0.141, 0.251, 0.88)    # ~#1B2440 (Vice City easter egg: seffaf HUD turunun disinda, Emre 13 Aralik)
const KART_EN2 := 420.0
const KART_ARA := 8.0
const KART_PAY := 12.0
const PORTRE := 38.0
const BASLIK_BOY := 30
const GOVDE_BOY := 17
const SAYAC_BOY := 15

var baslik_yazi: SystemFont
var govde_yazi: SystemFont
var _portre_dokulari: Array = []    # takim basina Texture2D (baslikisiz calismada bos: dogrudan cizilir)
var _tik_zamani := {}               # "t:gorev" -> oyun zamani

func _kart_yazilari() -> void:
	baslik_yazi = SystemFont.new()
	baslik_yazi.font_names = PackedStringArray(["Impact", "Haettenschweiler", "Arial Narrow", "Arial"])
	baslik_yazi.font_weight = 800
	govde_yazi = SystemFont.new()
	govde_yazi.font_names = PackedStringArray(["Segoe UI", "Arial", "Helvetica"])
	govde_yazi.font_weight = 400

# Turkce metin; yazi tipinde glif yoksa ASCII karsiligi
func _tr(metin: String, ascii: String, f: Font) -> String:
	for i in metin.length():
		if not f.has_char(metin.unicode_at(i)):
			return ascii
	return metin

func _gorev_metni(gorev: int) -> Dictionary:
	if gorev == 1:
		return {"baslik": _tr("HANIMA ÇİÇEK", "HANIMA CICEK", baslik_yazi),
			"aciklama": _tr("Kanzi'nin çiçekçisinden eşine çiçek al.", "Kanzi'nin cicekcisinden esine cicek al.", govde_yazi),
			"urun": "cicek"}
	return {"baslik": _tr("EŞİNE KOLYE AL", "ESINE KOLYE AL", baslik_yazi),
		"aciklama": _tr("Indy'nin tezgâhından eşine bir kolye al.", "Indy'nin tezgahindan esine bir kolye al.", govde_yazi),
		"urun": "kolye"}

# Aciklamayi kart enine gore kelime kelime satirlara bol
func _sar(metin: String, en: float) -> PackedStringArray:
	var satirlar := PackedStringArray()
	var satir := ""
	for k in metin.split(" "):
		var dene := k if satir == "" else satir + " " + k
		if satir != "" and govde_yazi.get_string_size(dene, HORIZONTAL_ALIGNMENT_LEFT, -1, GOVDE_BOY).x > en:
			satirlar.append(satir)
			satir = k
		else:
			satir = dene
	if satir != "":
		satirlar.append(satir)
	return satirlar

func _kart_boyu(gorev: int) -> float:
	var n := _sar(_gorev_metni(gorev)["aciklama"], KART_EN2 - KART_PAY * 2.0).size()
	return KART_PAY + PORTRE + 28.0 + n * 22.0 + 22.0 + 6.0

# Takimin gorev kartinin dikdortgeni (gorev 1 ustte, 2 altta)
func kart_kutusu(t: int, gorev := 1) -> Rect2:
	var x := 24.0 if t == 0 else 1920.0 - 24.0 - KART_EN2
	var y := 16.0
	if gorev == 2:
		y += _kart_boyu(1) + KART_ARA
	return Rect2(x, y, KART_EN2, _kart_boyu(gorev))

func _kartlar() -> void:
	for t in 2:
		for gorev in [1, 2]:
			_kart(t, gorev)
		# yalnizca oyun surerken: bitiren cift digerini bekliyor (GOREV TAMAM aninda gorunmez)
		var s: TatilSovalye = oyun.sovalyeler[t]
		if s.bitti() and oyun.faz == "oyun":
			var r := kart_kutusu(t, 2)
			var m := _tr("Diğer çift bekleniyor...", "Diger cift bekleniyor...", govde_yazi)
			draw_string(govde_yazi, Vector2(r.position.x + 4.0, r.end.y + 22.0), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
					Color(1, 1, 1, 0.8))

func _kart(t: int, gorev: int) -> void:
	var s: TatilSovalye = oyun.sovalyeler[t]
	var r := kart_kutusu(t, gorev)
	var bitti: bool = s.gorev > gorev
	var etkin: bool = s.gorev == gorev
	var a := 1.0 if etkin else (0.55 if bitti else 0.62)
	# duz panel, hafif yuvarlak kose; ustte ince pembe-mor cizgi
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(KART_ZEMIN2.r, KART_ZEMIN2.g, KART_ZEMIN2.b, KART_ZEMIN2.a * (0.75 + 0.25 * a))
	sb.set_corner_radius_all(5)
	sb.anti_aliasing = true
	draw_style_box(sb, r)
	var cy := r.position.y + 1.0
	var cizgi := PackedVector2Array([Vector2(r.position.x + 4.0, cy), Vector2(r.end.x - 4.0, cy),
		Vector2(r.end.x - 4.0, cy + 2.0), Vector2(r.position.x + 4.0, cy + 2.0)])
	var cr := PackedColorArray([_alfa(TatilMalzeme.MERCAN_PEMBE, a), _alfa(TatilMalzeme.MOR, a),
		_alfa(TatilMalzeme.MOR, a), _alfa(TatilMalzeme.MERCAN_PEMBE, a)])
	draw_polygon(cizgi, cr)
	var metin := _gorev_metni(gorev)
	var x0 := r.position.x + KART_PAY
	var y0 := r.position.y + KART_PAY
	# 1. satir: kare portre + baslik + takim noktasi
	var pr := Rect2(x0, y0, PORTRE, PORTRE)
	if _portre_dokulari.size() == 2:
		draw_texture_rect(_portre_dokulari[t], pr, false, Color(1, 1, 1, a))
	else:
		_portre_ciz(self, pr, t, a)
	var bx := x0 + PORTRE + 10.0
	var by := y0 + PORTRE * 0.5 + BASLIK_BOY * 0.36
	draw_string(baslik_yazi, Vector2(bx, by), metin["baslik"], HORIZONTAL_ALIGNMENT_LEFT, -1, BASLIK_BOY, Color(1, 1, 1, a))
	var ben := baslik_yazi.get_string_size(metin["baslik"], HORIZONTAL_ALIGNMENT_LEFT, -1, BASLIK_BOY).x
	draw_circle(Vector2(bx + ben + 12.0, by - BASLIK_BOY * 0.32), 5.0, _alfa(Figur.TAKIM_RENGI[t], a), true, -1.0, true)
	# 2. satir: pembe nokta + kalp + yazi
	var y2 := y0 + PORTRE + 24.0
	var pembe := TatilMalzeme.MERCAN_PEMBE
	draw_circle(Vector2(x0 + 4.0, y2 - 6.0), 2.5, _alfa(pembe, a), true, -1.0, true)
	draw_colored_polygon(TatilMalzeme_kalp(Vector2(x0 + 17.0, y2 - 6.0), 7.0), _alfa(pembe, a))
	var takdir := _tr("Eşin bunu takdir edecek", "Esin bunu takdir edecek", govde_yazi)
	draw_string(govde_yazi, Vector2(x0 + 30.0, y2), takdir, HORIZONTAL_ALIGNMENT_LEFT, -1, GOVDE_BOY,
			Color(1.0, 0.86, 0.9, a))
	# 3. satir: aciklama (1-2 satir)
	var y3 := y2 + 26.0
	for satir in _sar(metin["aciklama"], KART_EN2 - KART_PAY * 2.0):
		draw_string(govde_yazi, Vector2(x0, y3), satir, HORIZONTAL_ALIGNMENT_LEFT, -1, GOVDE_BOY, Color(1, 1, 1, a))
		y3 += 22.0
	# altin sayaci (yalnizca etkin gorev)
	if etkin:
		var fiyat: int = oyun.denge.fiyat(metin["urun"])
		var sayac := "%d / %d" % [mini(s.altin, fiyat), fiyat]
		var sx := x0
		if s.hediye == metin["urun"]:
			sayac = _tr("ELDE  -  eşine götür", "ELDE  -  esine gotur", govde_yazi)
		else:
			# sayac simgesi: haritadaki altinla ayni yuvarlak para (kucuk)
			TatilMaskot.para_ciz(self, Vector2(x0 + 7.0, y3 - 7.0), 6.5)
			sx = x0 + 19.0
		var sc := Color("#9dffb8") if (s.hediye == metin["urun"] or s.altin >= fiyat) else TatilMalzeme.SICAK_SARI
		draw_string(govde_yazi, Vector2(sx, y3 - 2.0), sayac, HORIZONTAL_ALIGNMENT_LEFT, -1, SAYAC_BOY, sc)
	# bitti: portrenin ustunde kucuk tik (ilk kez gorundugunde kisa buyume)
	if bitti:
		var anahtar := "%d:%d" % [t, gorev]
		if not _tik_zamani.has(anahtar):
			_tik_zamani[anahtar] = oyun.zaman
		var k := clampf((oyun.zaman - _tik_zamani[anahtar]) / 0.18, 0.0, 1.0)
		var m := pr.get_center()
		var rr := 13.0 * (0.6 + 0.4 * k)
		draw_circle(m, rr, Color("#1f8a4c"), true, -1.0, true)
		draw_polyline(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(-2, 5), m + Vector2(7, -6)]) , Color.WHITE, 3.0, true)

static func TatilMalzeme_kalp(m: Vector2, r: float) -> PackedVector2Array:
	return TatilMaskot.kalp_noktalari(m, r)

# Portre: mercan zemin ustunde sovalye bustu (migfer, siper yarigi, takim renginde tuy, omuzluklar, kusak).
# Birim kare (0..1) uzerinde cizilir; dokuya pisirilir, pisirme yoksa dogrudan.
static func _portre_ciz(ci: CanvasItem, r: Rect2, t: int, a := 1.0) -> void:
	var o := r.position
	var k := r.size.x
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * k
	var tr: Color = Figur.TAKIM_RENGI[t]
	var zemin := Color("#F58A86")
	var zirh := Color("#c7ccd6")
	var zirh_k := Color("#7d8594")
	var koyu := Color("#1d1f2a")
	ci.draw_rect(r, Color(zemin.r, zemin.g, zemin.b, a))
	# zeminde hafif acik ust bant
	ci.draw_rect(Rect2(o, Vector2(k, k * 0.35)), Color(1.0, 0.72, 0.68, 0.45 * a))
	# omuzlar ve govde (takim renginde tunik + kusak)
	ci.draw_colored_polygon(PackedVector2Array([P.call(0.08, 1.0), P.call(0.14, 0.78), P.call(0.32, 0.7), P.call(0.68, 0.7),
		P.call(0.86, 0.78), P.call(0.92, 1.0)]), Color(tr.r, tr.g, tr.b, a))
	ci.draw_colored_polygon(PackedVector2Array([P.call(0.06, 1.0), P.call(0.1, 0.8), P.call(0.3, 0.72), P.call(0.28, 1.0)]),
		Color(zirh_k.r, zirh_k.g, zirh_k.b, a))
	ci.draw_colored_polygon(PackedVector2Array([P.call(0.94, 1.0), P.call(0.9, 0.8), P.call(0.7, 0.72), P.call(0.72, 1.0)]),
		Color(zirh_k.r, zirh_k.g, zirh_k.b, a))
	ci.draw_line(P.call(0.3, 1.0), P.call(0.66, 0.72), Color(1.0, 0.88, 0.5, a), k * 0.06)
	# boyun
	ci.draw_rect(Rect2(P.call(0.42, 0.6), Vector2(k * 0.16, k * 0.14)), Color(zirh_k.r, zirh_k.g, zirh_k.b, a))
	# migfer
	ci.draw_rect(Rect2(P.call(0.3, 0.3), Vector2(k * 0.4, k * 0.36)), Color(zirh.r, zirh.g, zirh.b, a))
	ci.draw_circle(P.call(0.5, 0.31), k * 0.2, Color(zirh.r, zirh.g, zirh.b, a), true, -1.0, true)
	ci.draw_rect(Rect2(P.call(0.3, 0.3), Vector2(k * 0.06, k * 0.36)), Color(zirh_k.r, zirh_k.g, zirh_k.b, a))
	ci.draw_rect(Rect2(P.call(0.33, 0.4), Vector2(k * 0.34, k * 0.07)), Color(koyu.r, koyu.g, koyu.b, a))
	ci.draw_rect(Rect2(P.call(0.49, 0.47), Vector2(k * 0.03, k * 0.14)), Color(zirh_k.r, zirh_k.g, zirh_k.b, a))
	# tuy (takim renginde)
	ci.draw_colored_polygon(PackedVector2Array([P.call(0.46, 0.14), P.call(0.56, 0.02), P.call(0.86, 0.06),
		P.call(0.9, 0.22), P.call(0.62, 0.16)]), Color(tr.r, tr.g, tr.b, a))
	ci.draw_colored_polygon(PackedVector2Array([P.call(0.56, 0.06), P.call(0.84, 0.09), P.call(0.86, 0.14), P.call(0.6, 0.11)]),
		Color(tr.lerp(Color.WHITE, 0.45).r, tr.lerp(Color.WHITE, 0.45).g, tr.lerp(Color.WHITE, 0.45).b, a))

# Portreleri bir kez buyuk cizip kucultur (kenarlar yumusak), sonra her karede doku basilir
func _portre_pisir() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var b := 128
	var vp := SubViewport.new()
	vp.size = Vector2i(b * 2, b)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cizer := Node2D.new()
	cizer.draw.connect(func() -> void:
		for t in 2:
			_portre_ciz(cizer, Rect2(t * b, 0, b, b), t))
	vp.add_child(cizer)
	add_child(vp)
	await RenderingServer.frame_post_draw
	var tex := vp.get_texture()
	var img: Image = tex.get_image() if tex != null else null
	vp.queue_free()
	if img == null or img.is_empty():
		return
	var liste := []
	for t in 2:
		var p := img.get_region(Rect2i(t * b, 0, b, b))
		p.resize(int(PORTRE), int(PORTRE), Image.INTERPOLATE_LANCZOS)
		liste.append(ImageTexture.create_from_image(p))
	_portre_dokulari = liste

# 13 Aralik (Emre): yazili ipuclari kapali (yalniz cizim; denge alanlari ve ipucu suresi ayni). true = eski hal.
const YAZILI_IPUCU := false
func _alt_ipucu() -> void:
	if not YAZILI_IPUCU:
		return
	var a: float = oyun.ipucu_orani()
	if a <= 0.0:
		return
	var metin := "Ruh altin toplar, sovalye tezgahtan alir ve esine verir. Yaris yok, puan yok."
	var en := _en(metin, 17)
	draw_rect(Rect2(960.0 - en * 0.5 - 14.0, 1022.0, en + 28.0, 34.0), Color(0, 0, 0, 0.72 * a))
	_yaz(metin, Vector2(960.0 - en * 0.5, 1046.0), Color(1.0, 0.92, 0.96, a), 17)

# Iki takim da bitince: ekranin ortasinda pembe -> turkuaz serit
func _tamam_seridi() -> void:
	var g: float = oyun.faz_t
	var k := clampf(g / 0.3, 0.0, 1.0)
	var yuk := 190.0 * k
	var y0 := 470.0 - yuk * 0.5
	var pts := PackedVector2Array([Vector2(0, y0), Vector2(1920, y0), Vector2(1920, y0 + yuk), Vector2(0, y0 + yuk)])
	var renk := PackedColorArray([_alfa(PEMBE, 0.86), _alfa(TURKUAZ, 0.86), _alfa(TURKUAZ.darkened(0.3), 0.86),
		_alfa(PEMBE.darkened(0.3), 0.86)])
	draw_polygon(pts, renk)
	draw_rect(Rect2(0, y0 - 4.0, 1920, 4.0), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(0, y0 + yuk, 1920, 4.0), Color(0, 0, 0, 0.7))
	if k < 1.0:
		return
	var buyu := 1.0 + 0.12 * maxf(0.0, 1.0 - (g - 0.3) / 0.25)
	baslik_ciz("GOREV TAMAM", Vector2(960.0, 486.0), int(92 * buyu))
	# kalpler basligin iki yaninda (alt yaziyla cakismaz)
	for i in 3:
		var oy := sin(oyun.zaman * 4.0 + i) * 4.0
		_kalp(Vector2(560.0 - i * 60.0, 452.0 + oy), 14.0 - i * 2.0, Color("#fff0e4"))
		_kalp(Vector2(1360.0 + i * 60.0, 452.0 + oy), 14.0 - i * 2.0, Color("#fff0e4"))
	_golgeli("Iki cift de hediyelerini verdi. Esler cok mutlu.", 960.0, 556.0, Color.WHITE, 22, 5)

func _sonuc() -> void:
	draw_rect(Rect2(520.0, 150.0, 880.0, 430.0), KART_ZEMIN)
	draw_rect(Rect2(520.0, 150.0, 880.0, 430.0), PEMBE, false, 3.0)
	draw_rect(Rect2(523.0, 153.0, 874.0, 424.0), _alfa(TURKUAZ, 0.6), false, 1.0)
	baslik_ciz("VICE CITY TATILI", Vector2(960.0, 246.0), 64)
	_golgeli("MOLA BITTI", 960.0, 306.0, Color("#fff0e4"), 30)
	_golgeli("Bu bolumde puan yok. Kimse kaybetmedi.", 960.0, 344.0, Color("#ffd8a8"), 18, 4)
	var sureler: Array = oyun.sonuc.get("sureler", [-1.0, -1.0])
	for t in 2:
		var x := 760.0 if t == 0 else 1160.0
		var tr: Color = Figur.TAKIM_RENGI[t]
		_golgeli("%s CIFT" % ("MAVI" if t == 0 else "KIRMIZI"), x, 404.0, tr, 26)
		_kalp(Vector2(x - 70.0, 438.0), 9.0, PEMBE)
		_yaz("cicek + kolye", Vector2(x - 52.0, 445.0), Color("#ffa0a8"), 16)
		var sure: float = sureler[t]
		_golgeli("%d sn" % roundi(sure) if sure >= 0.0 else "-", x, 486.0, Color.WHITE, 22, 4)
	var a := 0.6 + 0.4 * sin(oyun.zaman * 4.0)
	# dugme adi kol tipine gore; iki sovalyenin kolu farkliysa notr ad
	var dugme := KolAyari.tus_yazisi(0, "carpi") if KolAyari.tip(0) == KolAyari.tip(2) else "Alt dugme"
	_golgeli("%s ile %s" % [dugme, "devam" if AkisDurum.zincir else "yeniden"], 960.0, 552.0, Color(1.0, 0.92, 0.75, a), 18, 4)

# Baslik harf gecisi (paletin bes sicak rengi, soldan saga)
static func _gecis(k: float) -> Color:
	var n := BASLIK_GECIS.size() - 1
	var x := clampf(k, 0.0, 1.0) * n
	var i := mini(int(x), n - 1)
	return (BASLIK_GECIS[i] as Color).lerp(BASLIK_GECIS[i + 1], x - i)
