extends Node2D

# Olum Dansi piksel efekt katmani (13 Aralik, Emre karari): efektler/piksel/ altindaki CC0 sprite kagitlari
# ASCII'nin USTUNE basilir (Duello'daki duello_efekt.gd ile ayni yontem; bilincli gorsel yon istisnasi).
# YALNIZ SUNUM: sim'e dokunmaz; oyun.efekt_olaylari, bag_aktif ve seyirci_durum okunur.
# Suzme NEAREST, olcek tam sayi, konum tam piksel. Sabit havuz (UST_SINIR).
# Iki alt katman: yer (z 5: zeminin ustunde, karakterlerin ALTINDA; ates, zemin halkalari, cift arasi isik) ve
# ust (z 12: karakterlerin ustunde ama nota / HUD CanvasLayer'inin ALTINDA; hedef halkasi ve bas ustu efektleri).
# Dusen notalar ayri CanvasLayer'da oldugu icin hicbir efekt notayi kapatamaz.
# Kapatma: denge.piksel_efekt = false (hicbir sey cizilmez).

const KOK := "res://efektler/piksel/"
const UST_SINIR := 64
const ALTIN := Color(1.0, 0.86, 0.36)
const GRI := Color(0.62, 0.6, 0.68)

# ad: [dosya, kare_en, kare_boy, sutun, kare_sayisi, fps]  (kare bilgisi: efektler/piksel/liste.tsv ve liste_dans.tsv)
# l_ ile baslayanlar Leira PixelFX uygulamasinin KOD efektleri (uygulamanin kendi cizim koduyla sheet'e cevrildi;
# (c) Leira Studio, CC0 DEGIL; bkz. liste_dans.tsv). Digerleri uygulamadaki CC0 kagitlar.
const KAGIT := {
	"sok_halka": ["codemanu_pixel_fx_shockwave_ring", 100, 100, 6, 31, 40],
	"yildiz": ["devwizard_pixel_spells_twinkle_star", 16, 16, 6, 6, 10],
	"parilti": ["rc_plasma_electric_plasma_sparkle", 13, 13, 8, 8, 16],
	"duman": ["rc_fire_smoke_smoke_poff", 20, 20, 9, 9, 14],
	"l_miss": ["leira_original_miss_whiff", 69, 74, 16, 16, 15],             # original/miss-whiff "Miss whiff"; yazi secenegi (options.text) "ISKA" ile uretildi
	"l_kombo": ["leira_original_dmg_combo_chain", 95, 71, 28, 28, 12],       # original/dmg-combo-chain "Combo chain" (x2 0-4, x3 5-8, x4 9-13, x5! 14-27)
	"l_kritik": ["leira_impacts_crit_hit", 158, 119, 7, 7, 18],              # impacts/crit-hit "Critical hit"
	"l_konfeti": ["leira_ui_confetti", 190, 93, 32, 32, 12],                 # ui/confetti "Confetti"
	"l_havai": ["leira_explosions_firework_burst", 190, 219, 29, 29, 12],    # explosions/firework-burst "Firework burst"
	"l_yildizlar": ["leira_original_star_rating", 106, 70, 36, 36, 30],      # original/star-rating "Star rating"
	"l_mesale": ["leira_fire_torch", 68, 103, 24, 24, 12],                   # fire/torch "Torch" (yalniz alev kismi cizilir)
	"l_kutsama": ["leira_holy_blessing", 47, 122, 36, 36, 12],               # holy/blessing "Blessing"
	"ates": ["devwizard_pixel_spells_fireball_big", 16, 16, 6, 6, 10],   # yatay alev topu: +90 derece donunce kuyrugu yukari bakan alev
}
const MAVI_KOPYA := []
const KOMBO_ARALIK := {2: [0, 5], 3: [5, 9], 4: [9, 14]}     # Combo chain kagidinda carpan basina kareler; 5 ve ustu 14..28
const ISKA_KAYMA := Vector2(0.0, -52.0)      # rozet merkezinden (px): rozetin ustunde, dis yanda
const KOMBO_KAYMA := Vector2(19.0, -90.0)    # rozet merkezinden (px): yazi rozetin x'inde ortalanir, rozetin ustunde
const MESALE_ALEV_BOY := 58.0      # Torch kagidinda alevin bittigi satir (alti: kagidin kendi mesale sapi, cizilmez)

class Katman extends Node2D:
	var sahip: Node2D
	var ust := false
	func _draw() -> void:
		sahip.katman_ciz(self, ust)

var oyun: Node = null
var cizim_ms := 0.0                # olcum: iki alt katmanin cizimi + guncelleme (ms, yumusatilmis)
var kullanilan := {}               # rapor / test: hangi kagit kac kez oynadi
var _doku := {}
var _doku_mavi := {}
var _liste: Array = []
var _yer: Katman
var _ust: Katman
var _rng := RandomNumberGenerator.new()
var _son_zaman := -1.0
var _seyirci_birikim := [0.0, 0.0]
var _kare_us := 0

func _ready() -> void:
	var o := get_parent()
	if o != null and o.get("efekt_olaylari") != null:
		kur(o)

func kur(o: Node) -> void:
	oyun = o
	_rng.seed = 7
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for ad in KAGIT:
		var yol: String = KOK + KAGIT[ad][0] + ".png"
		if not ResourceLoader.exists(yol):
			continue
		var d: Texture2D = load(yol)
		if d == null:
			continue
		_doku[ad] = d
		if ad in MAVI_KOPYA:
			var img := d.get_image()
			if img != null and not img.is_empty():
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
				var veri := img.get_data()
				for i in range(0, veri.size(), 4):
					var r := veri[i]
					veri[i] = veri[i + 2]
					veri[i + 2] = r
					veri[i + 1] = mini(255, int(veri[i + 1] * 1.08))
				_doku_mavi[ad] = ImageTexture.create_from_image(
						Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, veri))
	if _yer == null:
		_yer = _katman_ekle(false, 5)
		_ust = _katman_ekle(true, 12)

func _katman_ekle(ust: bool, z: int) -> Katman:
	var k := Katman.new()
	k.sahip = self
	k.ust = ust
	k.z_index = z
	k.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(k)
	return k

func temizle() -> void:
	_liste.clear()
	_seyirci_birikim = [0.0, 0.0]

func acik() -> bool:
	return oyun != null and oyun.denge != null and oyun.denge.piksel_efekt

# Dunya noktasi -> kameradan bagimsiz piksel (katman -kam_px kadar kaydirilir; sarsinti zeminle birlikte oynar)
func _dp(u: float, v: float, z: float) -> Vector2:
	return oyun.izdusum(u, v, z) * oyun.olcek

# Ekran pikseli (hedef halkasi, rozet) -> katman pikseli
func _ep(p: Vector2) -> Vector2:
	return p + oyun.kam_px

# Efekt ekle. yer katman pikseli; olcek tam sayi. ek_alan: aci, ust, gecikme, renk, cevir, hiz (px/sn), yercekimi
# (px/sn2), fps, bas, son, ezik, dongu (sn: kareler doner, bu sure sonunda soner).
func ek(ad: String, yer: Vector2, olcek: int, ek_alan := {}) -> void:
	if not _doku.has(ad):
		return
	if _liste.size() >= UST_SINIR:
		_liste.pop_front()
	var e := {"ad": ad, "yer": yer, "o": olcek, "t": 0.0, "aci": 0.0, "ust": true, "mavi": false,
			"gecikme": 0.0, "renk": Color.WHITE, "cevir": false, "hiz": Vector2.ZERO, "yercekimi": 0.0,
			"fps": float(KAGIT[ad][5]), "bas": 0, "son": int(KAGIT[ad][4]), "ezik": 1.0, "dongu": 0.0}
	e.merge(ek_alan, true)
	_liste.append(e)
	kullanilan[ad] = kullanilan.get(ad, 0) + 1

func _process(dt: float) -> void:
	if oyun == null or oyun.dizi == null:
		return
	var t0 := Time.get_ticks_usec()
	var gor := acik()
	_yer.visible = gor
	_ust.visible = gor
	if not gor:
		_liste.clear()
		cizim_ms = 0.0
		return
	var kay: Vector2 = -oyun.kam_px
	_yer.position = kay
	_ust.position = kay
	if oyun.zaman < _son_zaman:
		temizle()                      # tur sifirlandi
	_son_zaman = oyun.zaman
	if oyun.simule_edildi and not oyun.ekran_dondur:
		var odt := minf(dt, 1.0 / 20.0)
		_olaylar()
		_surekli(odt)
		_ilerlet(odt)
	_kare_us = Time.get_ticks_usec() - t0
	_yer.queue_redraw()
	_ust.queue_redraw()

func _ilerlet(dt: float) -> void:
	var kalan := []
	for e in _liste:
		if e["gecikme"] > 0.0:
			e["gecikme"] -= dt
			kalan.append(e)
			continue
		e["t"] += dt
		var h: Vector2 = e["hiz"]
		h.y += e["yercekimi"] * dt
		e["hiz"] = h
		e["yer"] += h * dt
		if e["dongu"] > 0.0:
			if e["t"] < e["dongu"]:
				kalan.append(e)
		elif e["bas"] + int(e["t"] * e["fps"]) < e["son"]:
			kalan.append(e)
	_liste = kalan

func _takim_renk(t: int) -> Color:
	return Color(0.5, 0.8, 1.0) if t == 0 else Color(1.0, 0.55, 0.45)

func _cift_merkezi(t: int) -> Vector2:
	var d = oyun.denge
	var a: Vector2 = OlumDansi.uv(d.sovalye_yeri.x * (1.0 if t == 0 else -1.0), d.sovalye_yeri.y)
	var b: Vector2 = OlumDansi.uv(d.ruh_yeri.x * (1.0 if t == 0 else -1.0), d.ruh_yeri.y)
	return (a + b) * 0.5

func _halka(oi: int) -> Vector2:
	return _ep(oyun.hedef_yeri(oi))

func _olaylar() -> void:
	var d = oyun.denge
	for e in oyun.efekt_olaylari:
		match e["tur"]:
			"isabet":
				var oi: int = e["oyuncu"]
				var p := _halka(oi)
				if e["kalite"] == 2:
					# MUKEMMEL: hedef halkasinda Leira "Critical hit" parlamasi + yukari kacan iki kucuk yildiz
					ek("l_kritik", p + Vector2(14.0, -2.0), 1, {})
					for j in 2:
						var yon := -1.0 if j == 0 else 1.0
						ek("yildiz", p + Vector2(yon * 30.0, -18.0), 2, {"renk": ALTIN.lerp(Color.WHITE, 0.4),
								"hiz": Vector2(yon * 70.0, -120.0), "yercekimi": 260.0, "fps": 16.0, "gecikme": 0.03 * j})
				else:
					# IYI: tek kucuk parilti (takim rengi)
					ek("parilti", p + Vector2(0.0, -30.0), 3, {"renk": _takim_renk(oi / 2).lerp(Color.WHITE, 0.45), "fps": 22.0})
			"kacti", "yanlis":
				_hata_dumani(e["oyuncu"])
			"tutma_bitti":
				if not e["basarili"]:
					_hata_dumani(e["oyuncu"])
			"carpan":
				# carpan kademesi: rozetin ustunde Leira "Combo chain" (yalniz o carpanin kareleri: COMBO xN)
				var ar := oyun.get_node_or_null("Arayuz/Gosterge")
				if ar != null and ar.has_method("rozet_yeri"):
					var rp := _ep(ar.rozet_yeri(e["oyuncu"]))
					var aralik: Array = KOMBO_ARALIK.get(int(e["carpan"]), [14, 28])
					ek("l_kombo", rp + KOMBO_KAYMA, 2, {"bas": aralik[0], "son": aralik[1], "fps": 8.0 if aralik[0] < 14 else 14.0})
			"bag":
				# BAG BONUSU: ciftin arasinda zeminde takim renginde halka + yukselen isik (karakterlerin arkasinda)
				var t: int = e["takim"]
				var m := _cift_merkezi(t)
				var tr := _takim_renk(t)
				ek("sok_halka", _dp(m.x, m.y, d.pist_yuksekligi + 0.03), 5, {"ust": false, "ezik": 0.5, "renk": tr.lerp(Color.WHITE, 0.25), "fps": 36.0})
				# Leira "Blessing": ciftin arasinda yukselen isik sutunu (karakterlerin arkasinda, kisa)
				ek("l_kutsama", _dp(m.x, m.y, d.pist_yuksekligi) + Vector2(0.0, -94.0), 2, {"ust": false, "renk": tr.lerp(Color.WHITE, 0.3), "dongu": 1.4})
			"bag_bitti":
				# bag koptu: ciftin arasinda kucuk gri duman
				var t2: int = e["takim"]
				var m2 := _cift_merkezi(t2)
				ek("duman", _dp(m2.x, m2.y, 1.3), 3, {"ust": false, "renk": Color(GRI, 0.85), "hiz": Vector2(0.0, -30.0)})
			"figur":
				var t3: int = e["takim"]
				var m3 := _cift_merkezi(t3)
				if e["basarili"]:
					# esli figur: zeminde pembe ince halka + ciftin ustunde Leira "Star rating" (uc yildiz dolar)
					ek("sok_halka", _dp(m3.x, m3.y, d.pist_yuksekligi + 0.03), 4, {"ust": false, "ezik": 0.5, "renk": Color(1.0, 0.7, 0.88), "fps": 36.0})
					ek("l_yildizlar", _dp(m3.x, m3.y, 4.25), 2, {})
				else:
					ek("duman", _dp(m3.x, m3.y, 1.3), 3, {"ust": false, "renk": Color(GRI, 0.85), "hiz": Vector2(0.0, -30.0)})
			"final":
				var t4: int = e["takim"]
				var m4 := _cift_merkezi(t4)
				if e["basarili"]:
					_final_patlamasi(m4)
				else:
					ek("duman", _dp(m4.x, m4.y, 1.6), 4, {"ust": false, "renk": Color(GRI, 0.85), "hiz": Vector2(0.0, -30.0)})

func _hata_dumani(oi: int) -> void:
	# kacan / yanlis: hedef dis yaninda Leira "Miss whiff" (bosa savrulma izi + ISKA; halkanin ustunde, yuzu kapatmaz)
	# 13 Aralik Emre: bir kademe kucuk (olcek 2 -> 1)
	# Yer (13 Aralik Emre): hedef halkasi / nota hatti / MUKEMMEL yazisinin DISINDA; karakterin esinin olmayan dis
	# yaninda, carpan rozetinin hemen ustunde (omuz-bel hizasi). Hata carpani 1'e indirir, rozet o an kaybolur.
	var ar := oyun.get_node_or_null("Arayuz/Gosterge")
	if ar == null or not ar.has_method("rozet_yeri"):
		return
	ek("l_miss", _ep(ar.rozet_yeri(oi)) + ISKA_KAYMA, 1, {"fps": 18.0})

# Kapanis pozu: ciftin ustunde Leira "Confetti" + iki "Firework burst", zeminde ince altin halka.
# Bu anda hatlar ve notalar cizilmez (D2), o yuzden buyuk olabilir.
func _final_patlamasi(m: Vector2) -> void:
	var d = oyun.denge
	ek("sok_halka", _dp(m.x, m.y, d.pist_yuksekligi + 0.03), 7, {"ust": false, "ezik": 0.5, "renk": ALTIN})
	var tepe := _dp(m.x, m.y, 4.0)        # "KAPANIS POZU!" yazisinin (z 3,7) ustunde
	ek("l_konfeti", tepe + Vector2(0.0, -105.0), 3, {})
	ek("l_havai", tepe + Vector2(-190.0, -170.0), 2, {"gecikme": 0.1, "fps": 14.0})
	ek("l_havai", tepe + Vector2(200.0, -230.0), 2, {"gecikme": 0.45, "fps": 14.0})

# Seyirci tezahurati: o tarafin seyircilerinin ustunde seyrek kucuk pariltilar (karakter katmaninin altinda kalir)
func _surekli(dt: float) -> void:
	var d = oyun.denge
	if d.piksel_seyirci_parilti <= 0.0 or not oyun.oyunda():
		return
	var kat := oyun.get_node_or_null("Karakterler")
	if kat == null or kat.get("d_seyirci") == null:
		return
	for t in 2:
		if oyun.seyirci_durum[t] != "tezahurat":
			_seyirci_birikim[t] = 0.0
			continue
		_seyirci_birikim[t] += dt * d.piksel_seyirci_parilti
		while _seyirci_birikim[t] >= 1.0:
			_seyirci_birikim[t] -= 1.0
			var adaylar: Array = kat.d_seyirci.filter(func(s): return s["taraf"] == t)
			if adaylar.is_empty():
				break
			var s: Dictionary = adaylar[_rng.randi() % adaylar.size()]
			ek("parilti", _dp(s["u"], s["v"], 1.75) + Vector2(_rng.randf_range(-22.0, 22.0), _rng.randf_range(-14.0, 8.0)), 2,
					{"ust": false, "renk": ALTIN.lerp(_takim_renk(t), 0.35)})

func _kare(ad: String, k: int) -> Rect2:
	var g: Array = KAGIT[ad]
	return Rect2(float((k % int(g[3])) * int(g[1])), float((k / int(g[3])) * int(g[2])), float(g[1]), float(g[2]))

func _bas(ci: CanvasItem, ad: String, k: int, yer: Vector2, olcek: float, aci: float, cevir: bool, renk: Color,
		mavi := false, ezik := 1.0) -> void:
	var dk: Texture2D = _doku_mavi[ad] if mavi and _doku_mavi.has(ad) else _doku[ad]
	var g: Array = KAGIT[ad]
	var fw := float(g[1])
	var fh := float(g[2])
	ci.draw_set_transform(yer.round(), aci, Vector2(olcek, olcek * ezik * (-1.0 if cevir else 1.0)))
	ci.draw_texture_rect_region(dk, Rect2(-fw * 0.5, -fh * 0.5, fw, fh), _kare(ad, k), renk)

func katman_ciz(ci: CanvasItem, ust: bool) -> void:
	if oyun == null or oyun.dizi == null or not acik():
		return
	var t0 := Time.get_ticks_usec()
	var alfa: float = oyun.denge.piksel_efekt_alfa
	if not ust:
		_atesler(ci)
	for e in _liste:
		if e["ust"] != ust or e["gecikme"] > 0.0:
			continue
		var kare: int = int(e["t"] * e["fps"])
		var son: int = e["son"]
		var bas: int = e["bas"]
		var renk: Color = e["renk"]
		renk.a *= alfa
		var k := 0
		if e["dongu"] > 0.0:
			k = bas + kare % maxi(1, son - bas)
			renk.a *= clampf((e["dongu"] - e["t"]) / 0.25, 0.0, 1.0)     # son ceyrek saniyede soner
		else:
			k = mini(bas + kare, son - 1)
		_bas(ci, e["ad"], k, e["yer"], float(e["o"]), e["aci"], e["cevir"], renk, e["mavi"], e["ezik"])
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_kare_us += Time.get_ticks_usec() - t0
	if ust:
		cizim_ms = lerpf(cizim_ms, _kare_us / 1000.0, 0.1)

# Somine ve dort duvar mesalesi: golgelendiricideki ASCII atesin ustunde kucuk dongulu piksel alev (abartisiz).
# Yerler efektler/dans.gdshader sabitleriyle ayni (mesale(): sol duvar v = -0,4 / 4,9; sag duvar u = -4,9 / 0,4;
# z 1,95; ocak agzi sol duvarda v 0,55..2,25). Bag bonusunda o tarafin mesaleleri takim rengine doner (shader gibi).
func _atesler(ci: CanvasItem) -> void:
	var d = oyun.denge
	if not d.piksel_ates:
		return
	var w: float = d.oda_yari
	var z: float = oyun.zaman
	if _doku.has("l_mesale"):
		# Leira "Torch": kagidin kendi sapi kirpilir (ASCII mesale kolu zaten var), yalniz alev + duman
		var yerler := [Vector3(-w, -0.4, 0.0), Vector3(-w, 4.9, 0.0), Vector3(-4.9, w, 1.0), Vector3(0.4, w, 1.0)]
		var dk: Texture2D = _doku["l_mesale"]
		for i in 4:
			var m: Vector3 = yerler[i]
			var k := int(z * 12.0 + i * 5) % 24
			var renk := Color.WHITE        # alev dogal renginde kalir (takim rengine boyaninca yesile kaciyor); bag rengini ASCII mesale verir
			ci.draw_set_transform(_dp(m.x, m.y, d.piksel_mesale_z).round(), 0.0, Vector2(2.0, 2.0))
			ci.draw_texture_rect_region(dk, Rect2(-34.0, -MESALE_ALEV_BOY, 68.0, MESALE_ALEV_BOY), Rect2(k * 68.0, 0.0, 68.0, MESALE_ALEV_BOY), renk)
	if _doku.has("ates"):
		for i in 2:
			var k2 := int(z * 10.0 + i * 2) % 6
			_bas(ci, "ates", k2, _dp(-w + d.piksel_ocak.x, d.piksel_ocak.y + d.piksel_ocak_aralik * i, d.piksel_ocak.z), 3.0, PI * 0.5, false, Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
