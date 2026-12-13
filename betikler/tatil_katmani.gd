extends "res://betikler/karakter_katmani.gd"

# Vice City Tatili karakter ve efekt katmani (tek ekran, sabit kamera). Ortak karakter_katmani.gd'yi genisletir:
# figur cizimi ve takim halkasi ortak. Burada: sovalye (Olum Dansi'in silahsiz figuru) ve ruh pozlari (TatilFigur),
# altinlar, elde tasinan hediye, tezgah mallari (cicek saksilari, kolyeler), neon tabela yazilari, maskotlar
# (cizilmis sekil, acilista dokuya pisirilir; tatil_maskot.gd), konusma balonlari, kalpler ve kivilcimlar,
# sovalyenin kesesi ve kisa yazilar. ASCII ogeler hucreye oturur (figurler 3,6 x 6 ince hucre; altin, hediye,
# mallar ve parcaciklar 6 x 10 zemin hucresi), once dolgu sonra harf, bulaniklik yok.
# Not: ust sinifin uye adlariyla cakismamak icin adlar "v_" onekli.

const ALTIN_R := [Color("#5a3a08"), Color("#FFB458"), Color("#fff0c8")]
# Palet: TatilMalzeme (takim karari). PEMBE = macenta (cicekci, kalpler), TURKUAZ adi korunur ama kolyecinin
# rengi artik sicak sari; mor kolye tasi icin.
const PEMBE := TatilMalzeme.MACENTA
const TURKUAZ := TatilMalzeme.MERCAN
const KIRMIZI_K := Color("#ff4a5a")
const CICEK_RENK := [Color("#F36A78"), Color("#FFB458"), Color("#C9349B"), Color("#FF9B55"), Color("#F87572")]
const B_HUCRE := Vector2(6.0, 10.0)
const BALON := {
	0: {"selam": "Selam!", "satis": "Iyi gunlerde!", "red": "Altin nerede?!", "sevinc": "YASASIN!"},
	1: {"selam": "Miyav.", "satis": "Cok yakisir.", "red": "...hmph.", "sevinc": "Pek sevimli!"},
}

var v_pozlar: Array = [{}, {}, {}, {}]      # figur -> cozulmus poz (0 mavi sov, 1 mavi ruh, 2 kirmizi sov, 3 kirmizi ruh)
var v_pq: Array = []                         # parcaciklar {u, v, z, h, t, omur, g, r, agir}
var v_ucan: Array = []                       # ruhtan sovalyeye akan altin {takim, t, gecikme}
var v_yazilar: Array = [null, null]          # takim basina sovalye ustu yazi {metin, t, omur, renk}
var v_rng := RandomNumberGenerator.new()
var v_kalp_birikim := [0.0, 0.0]
var maskot_dokulari: Array = []              # [maskot][hal] Texture2D (baslikisiz calismada bos)
var v_yazi_kalin: SystemFont
var v_para_kareleri: Array = []          # altin para donme kareleri (baslikisiz calismada bos)

func _ready() -> void:
	super()
	v_rng.seed = 23
	v_yazi_kalin = Dokular.yazi_tipi(800)
	_maskot_pisir()
	_para_pisir()

# --- maskot dokulari: buyuk cizilip kucultulur (kenarlar yumusak), sonra her karede 1:1 basilir ---

func _maskot_pisir() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var k := 2.0
	var en := TatilMaskot.EN
	var boy := TatilMaskot.BOY
	var haller: Array = TatilMaskot.HALLER
	var vp := SubViewport.new()
	vp.size = Vector2i(int(en * k) * haller.size(), int(boy * k) * 2)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cizer := Node2D.new()
	var f := v_yazi_kalin
	cizer.draw.connect(func() -> void:
		for m in 2:
			for i in haller.size():
				TatilMaskot.ciz(cizer, m, haller[i], Vector2(i * en * k, m * boy * k), k, f))
	vp.add_child(cizer)
	add_child(vp)
	await RenderingServer.frame_post_draw
	var tex := vp.get_texture()
	var img: Image = tex.get_image() if tex != null else null
	vp.queue_free()
	if img == null or img.is_empty():
		return
	var liste := []
	for m in 2:
		var satir := []
		for i in haller.size():
			var p := img.get_region(Rect2i(int(i * en * k), int(m * boy * k), int(en * k), int(boy * k)))
			p.resize(roundi(en * TatilMaskot.OLCEK), roundi(boy * TatilMaskot.OLCEK), Image.INTERPOLATE_LANCZOS)
			satir.append(ImageTexture.create_from_image(p))
		liste.append(satir)
	maskot_dokulari = liste

func temizle() -> void:
	v_pozlar = [{}, {}, {}, {}]
	v_pq.clear()
	v_ucan.clear()
	v_yazilar = [null, null]
	v_kalp_birikim = [0.0, 0.0]
	_parcalar.clear()

func _process(dt: float) -> void:
	if oyun == null or oyun.sovalyeler.is_empty():
		return
	if not oyun.ekran_dondur:
		var odt := minf(dt, 1.0 / 20.0) if oyun.simule_edildi else 0.0
		_poz_guncelle(odt)
		_parca_guncelle(odt)
	queue_redraw()

# --- pozlar ---

func _sovalye_kipi(s: TatilSovalye) -> String:
	if s.bitti() or oyun.faz == "tamam" or oyun.faz == "sonuc":
		return "zafer" if s.bitti() else "bekle"
	if s.ver_kalan > 0.0:
		return "ver"
	if s.hediye != "":
		return "tasi"
	if s.hiz.length() > 0.2:
		return "yuru"
	return "bekle"

func hedef_poz(i: int) -> Dictionary:
	var t := i / 2
	var z: float = oyun.zaman
	if i % 2 == 0:
		var s: TatilSovalye = oyun.sovalyeler[t]
		var oran := clampf(s.hiz.length() / oyun.denge.sovalye_hizi, 0.0, 1.0)
		return DansFigur.sovalye_coz(TatilFigur.sovalye_ham(_sovalye_kipi(s), s.adim_faz, oran, z + t))
	var r: TatilRuh = oyun.ruhlar[t]
	var kip := "sevinc" if r.sevinc_kalan > 0.0 else "ucus"
	var oran2 := clampf(r.hiz.length() / oyun.denge.ruh_hizi, 0.0, 1.0)
	return DansFigur.ruh_coz(TatilFigur.ruh_ham(kip, oran2, z + t * 0.7))

func _poz_guncelle(dt: float) -> void:
	for i in 4:
		var h := hedef_poz(i)
		if v_pozlar[i].is_empty():
			v_pozlar[i] = h
		elif dt > 0.0:
			v_pozlar[i] = DansFigur.karistir(v_pozlar[i], h, 1.0 - exp(-dt * 22.0))

# Figurun dunyadaki koku (u, v, z) ve bakis yonu
func figur_koku(i: int) -> Vector3:
	var t := i / 2
	if i % 2 == 0:
		var s: TatilSovalye = oyun.sovalyeler[t]
		var w := ViceCityTatili.uv(s.a, s.b)
		return Vector3(w.x, w.y, 0.0)
	var r: TatilRuh = oyun.ruhlar[t]
	var w2 := ViceCityTatili.uv(r.a, r.b)
	return Vector3(w2.x, w2.y, oyun.denge.ruh_yuksekligi + 0.06 * sin(oyun.zaman * 2.3 + t))

func figur_yonu(i: int) -> float:
	var t := i / 2
	if i % 2 == 0:
		return oyun.sovalyeler[t].yon
	return oyun.ruhlar[t].yon

# Figurun yerel noktasinin ekran yeri (_figur ile ayni donusum)
func yerel_ekran(i: int, p: Vector3) -> Vector2:
	var k := figur_koku(i)
	var yon := figur_yonu(i)
	var f := Vector2(cos(yon), sin(yon))
	var pp := Vector2(-f.y, f.x)
	var kok := ekran(k.x, k.y, k.z)
	var fo: float = oyun.denge.figur_olcegi
	return kok + (ekran(k.x + p.y * f.x + p.x * pp.x, k.y + p.y * f.y + p.x * pp.y, k.z + p.z) - kok) * fo

# --- isik (gun batimi: arkadan, gunesten) ---

func _isik(_u: float, _v: float) -> float:
	return oyun.denge.figur_isigi

func _isik_yonu(_wu: float, _wv: float, _wz: float, _kok: Vector2, _tutustu: bool) -> Vector2:
	return Vector2(0.25, -1.0).normalized()

# --- parcaciklar ---

func _pe(u: float, v: float, z: float, hiz: Vector3, omur: float, harfler: Array, renkler: Array, agir := false) -> void:
	if v_pq.size() > 320:
		return
	v_pq.append({"u": u, "v": v, "z": z, "h": hiz, "t": 0.0, "omur": omur, "g": harfler, "r": renkler, "agir": agir})

func _patlama(a: float, b: float, z: float, n: int, hiz: float, omur: float, harfler: Array, renkler: Array,
		yukari := 1.5, agir := false) -> void:
	var w := ViceCityTatili.uv(a, b)
	for i in n:
		var ac := TAU * (float(i) + v_rng.randf() * 0.5) / float(n)
		var hz := hiz * (0.6 + v_rng.randf() * 0.6)
		_pe(w.x, w.y, z, Vector3(cos(ac) * hz, sin(ac) * hz, yukari * (0.5 + v_rng.randf())),
				omur * (0.7 + v_rng.randf() * 0.5), harfler, renkler, agir)

static func _renk3(c: Color) -> Array:
	return [c.darkened(0.6), c, c.lerp(Color.WHITE, 0.6)]

func _kalpler(a: float, b: float, z: float, n: int, takim: int) -> void:
	var tr: Color = Figur.TAKIM_RENGI[takim]
	for i in n:
		var w := ViceCityTatili.uv(a + v_rng.randfn(0.0, 0.35), b + v_rng.randfn(0.0, 0.35))
		var c: Color = PEMBE if i % 3 != 0 else tr.lerp(PEMBE, 0.4)
		_pe(w.x, w.y, z + v_rng.randf() * 0.4, Vector3(v_rng.randfn(0.0, 0.5), v_rng.randfn(0.0, 0.5), 1.1 + v_rng.randf() * 0.8),
				1.2 + v_rng.randf() * 0.6, ["\u2665"], _renk3(c))

func _v_yazi(t: int, metin: String, omur: float, renk: Color) -> void:
	v_yazilar[t] = {"metin": metin, "t": 0.0, "omur": omur, "renk": renk}

func _parca_guncelle(dt: float) -> void:
	var kalan := []
	for q in v_pq:
		q["t"] += dt
		if q["t"] >= q["omur"]:
			continue
		var h: Vector3 = q["h"]
		q["u"] += h.x * dt
		q["v"] += h.y * dt
		q["z"] = maxf(0.0, q["z"] + h.z * dt)
		if q["agir"]:
			h.z -= 9.0 * dt
			q["h"] = h
		kalan.append(q)
	v_pq = kalan
	var u2 := []
	for f in v_ucan:
		f["t"] += dt
		if f["t"] < oyun.denge.aktarma_suresi + f["gecikme"]:
			u2.append(f)
	v_ucan = u2
	for t in 2:
		var yz = v_yazilar[t]
		if yz != null:
			yz["t"] += dt
			if yz["t"] >= yz["omur"]:
				v_yazilar[t] = null
	if dt <= 0.0:
		return
	_olaylar()
	# iki gorevi bitiren ciftin ruhundan arada kalp yukselir
	for t in 2:
		if oyun.sovalyeler[t].bitti():
			v_kalp_birikim[t] += dt * 2.5
			while v_kalp_birikim[t] >= 1.0:
				v_kalp_birikim[t] -= 1.0
				var r: TatilRuh = oyun.ruhlar[t]
				_kalpler(r.a, r.b, oyun.denge.ruh_yuksekligi + 0.9, 1, t)

func _olaylar() -> void:
	var d: TatilDenge = oyun.denge
	for e in oyun.efekt_olaylari:
		match e["tur"]:
			"altin_alindi":
				_patlama(e["a"], e["b"], 0.4, 8, 1.6, 0.45, ["*", "+", "."], ALTIN_R, 1.8)
			"altin_cikti":
				_patlama(e["a"], e["b"], 0.2, 6, 0.9, 0.4, [".", "*"], ALTIN_R, 0.8)
			"aktarma":
				var t: int = e["takim"]
				for k in mini(e["adet"], 6):
					v_ucan.append({"takim": t, "t": 0.0, "gecikme": k * 0.09})
				_v_yazi(t, "+%d ALTIN" % e["adet"], 0.9, Color("#ffe27a"))
			"satis":
				var p: Vector2 = oyun.dukkan_yeri(e["dukkan"])
				var c: Color = PEMBE if e["dukkan"] == 0 else TURKUAZ
				_patlama(p.x, p.y + 0.9, 1.4, 22, 2.4, 0.9, ["*", "+", "o", "~"], _renk3(c), 2.6)
				_patlama(p.x, p.y + 0.9, 1.4, 10, 1.8, 0.8, ["*", "+"], ALTIN_R, 2.2)
			"yetmedi":
				var p2: Vector2 = oyun.dukkan_yeri(e["dukkan"])
				_patlama(p2.x, p2.y + 0.9, 1.2, 8, 0.8, 0.6, ["x", ".", "~"], [Color("#3a3640"), Color("#8a8494"), Color("#d0ccd8")], 0.6)
			"hediye":
				var t2: int = e["takim"]
				var r: TatilRuh = oyun.ruhlar[t2]
				_kalpler(r.a, r.b, d.ruh_yuksekligi + 0.6, 16, t2)
				_patlama(r.a, r.b, d.ruh_yuksekligi + 0.6, 14, 2.2, 0.8, ["*", "+"], _renk3(PEMBE.lerp(Color.WHITE, 0.3)), 2.0)
			"bolum_tamam":
				for t3 in 2:
					var s: TatilSovalye = oyun.sovalyeler[t3]
					var r3: TatilRuh = oyun.ruhlar[t3]
					_kalpler((s.a + r3.a) * 0.5, (s.b + r3.b) * 0.5, 1.8, 14, t3)
				for i in 2:
					var p3: Vector2 = oyun.dukkan_yeri(i)
					_patlama(p3.x, p3.y + 0.6, 2.4, 20, 2.6, 1.2, ["*", "+", "o"], _renk3(CICEK_RENK[i * 2]), 3.0, true)
			"yazi":
				var renk := Color("#e8e0f0")
				match e["kip"]:
					"red":
						renk = Color("#ff7a6a")
					"satis":
						renk = Color("#8affd8")
				_v_yazi(e["takim"], e["metin"], oyun.denge.yazi_suresi, renk)

# --- cizim ---

func _ciz() -> void:
	if oyun == null or oyun.sovalyeler.is_empty():
		return
	_ol = oyun.olcek
	_kp = oyun.kam_px
	var d: TatilDenge = oyun.denge
	# tabela yazilari (tentenin ustunde; karakterlerin arkasinda)
	for i in 2:
		_tabela(i)
	# derinlige gore sirali: ekranda asagida duran (b buyuk) one gelir
	var liste := []
	for i in 4:
		if v_pozlar[i].is_empty():
			continue
		var b: float = oyun.sovalyeler[i / 2].b if i % 2 == 0 else oyun.ruhlar[i / 2].b + 0.05
		liste.append({"tur": "figur", "n": i, "d": b})
	for k in oyun.altinlar:
		if k["aktif"]:
			liste.append({"tur": "altin", "n": k, "d": k["b"] - 0.2})
	for i in 2:
		var p: Vector2 = oyun.dukkan_yeri(i)
		liste.append({"tur": "maskot", "n": i, "d": p.y - 0.3})
		liste.append({"tur": "mal", "n": i, "d": p.y + 0.8})
	liste.sort_custom(func(x, y): return x["d"] < y["d"])
	for f in liste:
		match f["tur"]:
			"figur":
				_figur_ciz(f["n"])
			"altin":
				_altin_ciz(f["n"])
			"maskot":
				_maskot_ciz(f["n"])
			"mal":
				_mal_ciz(f["n"])
	_ucan_altin_ciz()
	_parcalari_ciz()
	for i in 2:
		_balon(i)
	if oyun.faz == "oyun" or oyun.faz == "tamam":
		for t in 2:
			_kese(t)
	_yazilari_ciz_v()
	_ipuclari_v()

func _figur_ciz(i: int) -> void:
	var t := i / 2
	var k := figur_koku(i)
	var yon := figur_yonu(i)
	var uz: Array
	var sahip: Object
	if i % 2 == 0:
		uz = DansFigur.sovalye_uzuvlar(v_pozlar[i], oyun.zaman * 2.0)
		sahip = oyun.sovalyeler[t]
	else:
		uz = DansFigur.ruh_uzuvlar(v_pozlar[i], oyun.zaman * 1.4 + i, oyun.denge.ruh_olcegi)
		sahip = oyun.ruhlar[t]
	# Figur hucresi (Olum Dansi ile ayni yol): figur s kat kucuk hesaplanip s kat buyutulur; kamera sabit
	# oldugu icin izgara yine dunyaya sabit.
	var s: float = oyun.denge.figur_hucre_olcegi
	var ol0 := _ol
	var kp0 := _kp
	if s != 1.0:
		_ol = ol0 / s
		_kp = kp0 / s
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	figur_dolgu = oyun.denge.figur_dolgu
	# ruh: takim renginde acik ton (gri degil); sovalye kendi renginde
	if i % 2 == 1:
		var tr: Color = Figur.TAKIM_RENGI[t].lerp(Color.WHITE, 0.35)
		figur_ton = Color(tr.r, tr.g, tr.b, oyun.denge.ruh_ton)
		figur_ton_dolgu = oyun.denge.ruh_dolgu
	_figur(uz, k.x, k.y, k.z, yon, t, sahip, i % 2 == 0)
	figur_ton = Color(0, 0, 0, 0)
	figur_ton_dolgu = 0.45
	if s != 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_ol = ol0
		_kp = kp0
	if i % 2 == 0:
		_hediye_ciz(i)
	else:
		_tasinan_ciz(i)

# Zemin hucresinde (6 x 10) tek harf: once koyu dolgu, ustune harf
func _b_harf(e: Vector2, harf: String, c: Color, dolgu_k := 0.32, dolgu_a := 1.0) -> void:
	var h := Vector2(floori(e.x / B_HUCRE.x), floori(e.y / B_HUCRE.y)) * B_HUCRE
	if dolgu_a > 0.0:
		draw_rect(Rect2(h, B_HUCRE + Vector2(0.4, 0.4)), Color(c.r * dolgu_k, c.g * dolgu_k, c.b * dolgu_k, c.a * dolgu_a))
	if harf != " ":
		draw_char(yazi, h + Vector2(0.0, _taban_b), harf, 10, c)

# Satirlardan kucuk ASCII sablon (6 x 10 hucre), alt orta noktasi e. renk_f(harf, sutun, satir) -> Color
func _b_sablon(satirlar: Array, e: Vector2, renk_f: Callable, dolgu_k := 0.3) -> void:
	var en := 0
	for s in satirlar:
		en = maxi(en, (s as String).length())
	var bas := Vector2(floori(e.x / B_HUCRE.x) - floori(en / 2.0), floori(e.y / B_HUCRE.y) - satirlar.size()) * B_HUCRE
	for y in satirlar.size():
		var satir: String = satirlar[y]
		for x in satir.length():
			var ch := satir[x]
			if ch == " ":
				continue
			var c: Color = renk_f.call(ch, x, y)
			var yer := bas + Vector2(x, y) * B_HUCRE
			draw_rect(Rect2(yer, B_HUCRE + Vector2(0.4, 0.4)), Color(c.r * dolgu_k, c.g * dolgu_k, c.b * dolgu_k, 1.0))
			draw_char(yazi, yer + Vector2(0.0, _taban_b), ch, 10, c)

# --- altin para: yuvarlak cizilmis para (dokuya pisirilir; kareler yatay olcekle donmeyi verir) ---
const PARA_KARE := 12

func _para_pisir() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cap: float = oyun.denge.altin_capi if oyun != null else 30.0
	var b := int(ceil(cap + 6.0)) * 2      # 2 kat buyuk cizilip kucultulur
	var vp := SubViewport.new()
	vp.size = Vector2i(b * PARA_KARE, b)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cizer := Node2D.new()
	cizer.draw.connect(func() -> void:
		for i in PARA_KARE:
			var sx := cos(PI * i / float(PARA_KARE))
			TatilMaskot.para_ciz(cizer, Vector2(i * b + b * 0.5, b * 0.5), cap, absf(sx)))
	vp.add_child(cizer)
	add_child(vp)
	await RenderingServer.frame_post_draw
	var tex := vp.get_texture()
	var img: Image = tex.get_image() if tex != null else null
	vp.queue_free()
	if img == null or img.is_empty():
		return
	var liste := []
	for i in PARA_KARE:
		var p := img.get_region(Rect2i(i * b, 0, b, b))
		p.resize(b / 2, b / 2, Image.INTERPOLATE_LANCZOS)
		liste.append(ImageTexture.create_from_image(p))
	v_para_kareleri = liste

# Haritadaki altin: yavasca suzulur ve doner, yerde eliptik golge
func _altin_ciz(k: Dictionary) -> void:
	var w := ViceCityTatili.uv(k["a"], k["b"])
	var z := 0.42 + 0.08 * sin(oyun.zaman * 3.0 + k["faz"])
	var r: float = oyun.denge.altin_capi * 0.5
	var g := ekran(w.x, w.y, 0.0)
	draw_colored_polygon(TatilMaskot.elips_noktalari(g.round(), r * 0.8, r * 0.3, 20), Color(0.05, 0.02, 0.08, 0.35))
	var e := ekran(w.x, w.y, z).round()
	var faz: float = fmod(oyun.zaman * 0.35 + k["faz"] * 0.3, 1.0)
	if v_para_kareleri.is_empty():
		TatilMaskot.para_ciz(self, e, r, cos(PI * faz))
		return
	var tex: Texture2D = v_para_kareleri[int(faz * PARA_KARE) % PARA_KARE]
	draw_texture(tex, (e - tex.get_size() * 0.5).round())

# Ruhun tasidigi altinlar: cevresinde donen kucuk paralar
func _tasinan_ciz(i: int) -> void:
	var r: TatilRuh = oyun.ruhlar[i / 2]
	if r.tasinan <= 0:
		return
	var k := figur_koku(i)
	for j in r.tasinan:
		var ac: float = oyun.zaman * 3.2 + TAU * j / float(r.tasinan)
		var e := ekran(k.x + cos(ac) * 0.55, k.y + sin(ac) * 0.55, k.z + 0.35)
		TatilMaskot.para_ciz(self, e.round(), oyun.denge.altin_capi * 0.27)

# Elde tasinan hediye (iki elin arasinda)
func _hediye_ciz(i: int) -> void:
	var s: TatilSovalye = oyun.sovalyeler[i / 2]
	if s.hediye == "" or v_pozlar[i].is_empty():
		return
	var p: Dictionary = v_pozlar[i]
	var el := (yerel_ekran(i, p["sol_el"]) + yerel_ekran(i, p["sag_el"])) * 0.5 + Vector2(0.0, 12.0)
	if s.hediye == "cicek":
		_b_sablon(["@*@", "\\|/", " V "], el, func(ch: String, x: int, _y: int) -> Color:
			match ch:
				"@":
					return CICEK_RENK[0] if x == 0 else CICEK_RENK[2]
				"*":
					return CICEK_RENK[1]
				"V":
					return Color("#ff9ad0")
			return Color("#5ad07a"))
	else:
		_b_sablon(["o o", " o ", " @ "], el, func(ch: String, _x: int, _y: int) -> Color:
			if ch == "@":
				return TatilMalzeme.MERCAN_PEMBE.lerp(Color.WHITE, 0.2 * (0.5 + 0.5 * sin(oyun.zaman * 6.0)))
			return Color("#ffd23a"))

# Tezgah mallari: Kanzi'de cicek saksilari, Indy'de kolyeler (tezgahin ustunde, on kenarda)
func _mal_ciz(i: int) -> void:
	var p: Vector2 = oyun.dukkan_yeri(i)
	var z: float = oyun.denge.tezgah_boyu
	for j in 3:
		var a := p.x - 0.85 + j * 0.85
		var w := ViceCityTatili.uv(a, p.y + 0.62)
		var e := ekran(w.x, w.y, z) + Vector2(0.0, B_HUCRE.y * 0.5)
		if i == 0:
			var c1: Color = CICEK_RENK[j % CICEK_RENK.size()]
			var c2: Color = CICEK_RENK[(j + 2) % CICEK_RENK.size()]
			_b_sablon(["@%@", "\\|/", "[_]"], e, func(ch: String, x: int, _y: int) -> Color:
				match ch:
					"@":
						return c1 if x == 0 else c2
					"%":
						return CICEK_RENK[1]
					"[", "]", "_":
						return Color("#c86a3a")
				return Color("#5ad07a"))
		else:
			var tas: Color = [TatilMalzeme.MERCAN_PEMBE, TatilMalzeme.MACENTA, Color("#c070e0")][j]
			_b_sablon(["o~o", "o o", " @ "], e, func(ch: String, _x: int, _y: int) -> Color:
				if ch == "@":
					return tas
				return Color("#ffd23a") if ch == "o" else Color("#e0b040"))

# Neon tabela: kameraya bakan koyu levhanin ustunde iki satir (golgelendirici levhayi ve cerceveyi cizer)
func _tabela(i: int) -> void:
	var p: Vector2 = oyun.dukkan_yeri(i)
	var w := ViceCityTatili.uv(p.x, p.y - 0.2)
	var e := ekran(w.x, w.y, oyun.denge.tente_boyu + 0.5)
	var c: Color = PEMBE if i == 0 else TURKUAZ
	var ust := "CICEKCI" if i == 0 else "KOLYECI"
	var alt := "KANZI" if i == 0 else "INDY"
	var yan := 0.85 + 0.15 * sin(oyun.zaman * 3.0 + i)
	_neon(ust, e + Vector2(0.0, 2.0), 20, c, yan)
	_neon(alt, e + Vector2(0.0, 17.0), 12, c.lerp(Color.WHITE, 0.4), yan)

func _neon(metin: String, m: Vector2, boy: int, c: Color, yan: float) -> void:
	var en := v_yazi_kalin.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var yer := Vector2(roundf(m.x - en * 0.5), roundf(m.y))
	var golge := Color(c.r, c.g, c.b, 0.35 * yan)
	draw_string_outline(v_yazi_kalin, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 6, golge)
	draw_string_outline(v_yazi_kalin, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 2, Color(c.r, c.g, c.b, yan))
	draw_string(v_yazi_kalin, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c.lerp(Color.WHITE, 0.7 * yan))

# Maskot: tezgahin arkasinda, alt kenari tezgahin ust cizgisinde
func maskot_yeri(i: int) -> Vector2:
	var p: Vector2 = oyun.dukkan_yeri(i)
	var w := ViceCityTatili.uv(p.x, p.y - 0.15)
	var e := ekran(w.x, w.y, oyun.denge.tezgah_boyu)
	return Vector2(roundf(e.x), roundf(e.y + 8.0))

func _maskot_ciz(i: int) -> void:
	if maskot_dokulari.is_empty():
		return
	var hal: String = oyun.maskot_durumu(i)
	var z: float = oyun.zaman
	var oy := 0.0
	var k := 0
	match hal:
		"bekle":
			oy = roundf(sin(z * 2.2 + i) * 2.0)
		"selam":
			k = 1 if fmod(z, 0.44) < 0.22 else 2
			oy = roundf(sin(z * 4.0) * 1.5)
		"satis":
			k = 3
			oy = -roundf(absf(sin(z * 9.0)) * 4.0)
		"red":
			k = 4
			oy = roundf(sin(z * 30.0) * 1.0) if i == 0 else 0.0
		"sevinc":
			k = 5
			oy = -roundf(absf(sin(z * 7.0)) * 8.0)
	var tex: Texture2D = maskot_dokulari[i][k]
	var m := maskot_yeri(i)
	draw_texture(tex, Vector2(m.x - roundf(tex.get_width() * 0.5), m.y - tex.get_height() + oy))

# Konusma balonu: maskotun basinin ustunde kisa metin (selam, satis, red, sevinc)
func _balon(i: int) -> void:
	var hal: String = oyun.maskot_durumu(i)
	if hal == "bekle" or (oyun.faz != "oyun" and oyun.faz != "tamam"):
		return
	var metin: String = BALON[i].get(hal, "")
	if metin == "":
		return
	# balon maskotun dis yaninda, bas hizasinda (tabelayi ortmez)
	var m := maskot_yeri(i) + Vector2((i * 2 - 1) * 120.0, -TatilMaskot.BOY * TatilMaskot.OLCEK * 0.62)
	var boy := 15
	var en := v_yazi_kalin.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var kutu := Rect2(roundf(m.x - en * 0.5 - 8.0), roundf(m.y - 22.0), en + 16.0, 26.0)
	var c := Color("#fff4fa")
	draw_rect(kutu, Color(0.06, 0.03, 0.09, 0.88))
	draw_rect(kutu, (PEMBE if i == 0 else TURKUAZ), false, 2.0)
	var uc := Vector2((kutu.end.x - 14.0) if i == 0 else (kutu.position.x + 14.0), kutu.end.y)
	draw_colored_polygon(PackedVector2Array([uc + Vector2(-6, 0), uc + Vector2(6, 0), uc + Vector2((10.0 if i == 0 else -10.0), 10)]),
			(PEMBE if i == 0 else TURKUAZ))
	draw_string(v_yazi_kalin, Vector2(kutu.position.x + 8.0, kutu.end.y - 8.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

# Sovalyenin kesesi: basinin ustunde "$N" (siradaki urunun fiyatina yetince yesil)
func _kese(t: int) -> void:
	var s: TatilSovalye = oyun.sovalyeler[t]
	if s.bitti():
		return
	var fo: float = oyun.denge.figur_olcegi
	var e: Vector2 = oyun.ekran_ab(s.a, s.b, 1.8 * fo + 0.32)
	var metin := "$%d" % s.altin
	var yeter: bool = s.urun() != "" and s.altin >= oyun.denge.fiyat(s.urun())
	var c := Color("#8affb0") if yeter else Color("#ffe066")
	var boy := 15
	var en := v_yazi_kalin.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var yer := Vector2(roundf(e.x - en * 0.5), roundf(e.y))
	draw_rect(Rect2(yer + Vector2(-5.0, -boy + 1.0), Vector2(en + 10.0, boy + 5.0)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(yer + Vector2(-5.0, -boy + 1.0), Vector2(3.0, boy + 5.0)), Figur.TAKIM_RENGI[t])
	draw_string(v_yazi_kalin, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

# Ruhtan sovalyeye akan altinlar (kavisli ucus)
func _ucan_altin_ciz() -> void:
	var d: TatilDenge = oyun.denge
	for f in v_ucan:
		var k: float = (f["t"] - f["gecikme"]) / d.aktarma_suresi
		if k < 0.0 or k > 1.0:
			continue
		var t: int = f["takim"]
		var r: TatilRuh = oyun.ruhlar[t]
		var s: TatilSovalye = oyun.sovalyeler[t]
		var a := lerpf(r.a, s.a, k)
		var b := lerpf(r.b, s.b, k)
		var z := lerpf(d.ruh_yuksekligi + 0.3, 1.9, k) + sin(k * PI) * 0.8
		TatilMaskot.para_ciz(self, oyun.ekran_ab(a, b, z).round(), d.altin_capi * 0.3)

func _parcalari_ciz() -> void:
	for q in v_pq:
		var yas: float = clampf(q["t"] / q["omur"], 0.0, 1.0)
		var g: Array = q["g"]
		var r: Array = q["r"]
		var c: Color = (r[2] as Color).lerp(r[1], yas).lerp(r[0], yas * yas)
		c.a = 1.0 - yas * yas
		var harf: String = g[clampi(int(yas * g.size()), 0, g.size() - 1)]
		_b_harf(ekran(q["u"], q["v"], q["z"]), harf, c, 0.45, 0.35)

func _yazilari_ciz_v() -> void:
	for t in 2:
		var yz = v_yazilar[t]
		if yz == null:
			continue
		var s: TatilSovalye = oyun.sovalyeler[t]
		var yas: float = yz["t"] / yz["omur"]
		var c: Color = yz["renk"]
		c.a = 1.0 if yas < 0.75 else (1.0 - yas) / 0.25
		var fo: float = oyun.denge.figur_olcegi
		var p: Vector2 = oyun.ekran_ab(s.a, s.b, 1.8 * fo + 0.75 + yas * 0.35)
		var boy := 16
		var en := v_yazi_kalin.get_string_size(yz["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
		var yer := Vector2(roundf(p.x - en * 0.5), roundf(p.y))
		draw_rect(Rect2(yer + Vector2(-5.0, -boy), Vector2(en + 10.0, boy + 6.0)), Color(0, 0, 0, 0.72 * c.a))
		draw_string_outline(v_yazi_kalin, yer, yz["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 4, Color(0, 0, 0, c.a))
		draw_string(v_yazi_kalin, yer, yz["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

# Ilk 5 sn tus ipuclari: her karakterin ustunde
# 13 Aralik (Emre): yazili ipuclari kapali (yalniz cizim; denge alanlari ve ipucu suresi ayni). true = eski hal.
const YAZILI_IPUCU := false
func _ipuclari_v() -> void:
	if not YAZILI_IPUCU:
		return
	var a: float = oyun.ipucu_orani()
	if a <= 0.0:
		return
	var fo: float = oyun.denge.figur_olcegi
	for t in 2:
		var tc: Color = Figur.TAKIM_RENGI[t].lerp(Color.WHITE, 0.45)
		var s: TatilSovalye = oyun.sovalyeler[t]
		var r: TatilRuh = oyun.ruhlar[t]
		_ipucu_yaz("KOL %d SOVALYE: yuru, %s = satin al / hediye ver" % [t * 2 + 1, KolAyari.tus_yazisi(t * 2, "carpi")],
				oyun.ekran_ab(s.a, s.b, 1.8 * fo + 0.95), tc, a)
		_ipucu_yaz("KOL %d RUH: altinlara dokun, sovalyene getir" % (t * 2 + 2),
				oyun.ekran_ab(r.a, r.b, oyun.denge.ruh_yuksekligi + 1.6), tc, a)
