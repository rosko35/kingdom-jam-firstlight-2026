extends Node2D

# Duello piksel efekt katmani: efektler/piksel/ altindaki CC0 Leira PixelFX sprite kagitlari ASCII'nin
# USTUNE cizilir (bilincli istisna; gorsel yon). Suzme NEAREST, olcek tam sayi, konum tam piksel.
# Iki alt katman: yer (z 5, karakterlerin altinda) ve ust (z 20). Sabit havuz (en cok 72 efekt).
# Mavi takimin alevi: turuncu kagitlarin R / B kanallari yuklemede bir kez degistirilir.
# Sim'e dokunmaz: oyun.kare_olaylari / mermiler / kalkanlar okunur.

const Malzeme := preload("res://betikler/duello_malzeme.gd")
const KOK := "res://efektler/piksel/"
const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254
const UST_SINIR := 72

# ad: [dosya, kare_en, kare_boy, sutun, kare_sayisi, fps]
const KAGIT := {
	"top": ["devwizard_pixel_spells_fireball_big", 16, 16, 6, 6, 12],
	"kucuk_top": ["devwizard_pixel_spells_fireball", 16, 16, 6, 6, 12],
	"isik_topu": ["devwizard_pixel_spells_light_orb", 16, 16, 6, 6, 10],
	"yildiz": ["devwizard_pixel_spells_twinkle_star", 16, 16, 6, 6, 10],
	"alev_patla": ["rc_fire_smoke_fire_blast", 22, 22, 18, 18, 22],
	"alev_cak": ["rc_fire_smoke_fire_burst", 19, 19, 11, 11, 20],
	"duman": ["rc_fire_smoke_smoke_poff", 20, 20, 9, 9, 14],
	"duman_k": ["rc_fire_smoke_smoke_small", 12, 12, 8, 8, 14],
	"duman_b": ["aidanwalker_smoke_puff_smoke_puff", 32, 32, 7, 6, 12],
	"patlama1": ["ansimuz_explosions_explosion_1", 32, 32, 8, 7, 16],
	"patlama2": ["ansimuz_explosions_explosion_2", 64, 64, 8, 8, 14],
	"patlama3": ["ansimuz_explosions_explosion_3", 128, 80, 10, 10, 14],
	"ates_bombasi": ["ansimuz_magic_pack_9_fire_bomb", 64, 64, 15, 14, 16],
	"kivilcim_h": ["ansimuz_magic_pack_9_spark", 32, 32, 8, 7, 18],
	"halka_patla": ["benhickling_ring_explosion_ring_explosion", 100, 100, 10, 56, 44],
	"kivilcim": ["codemanu_pixel_fx_spark_hit", 100, 100, 9, 73, 90],
	"yildiz_patla": ["codemanu_pixel_fx_star_burst", 100, 100, 7, 46, 46],
	"yukselis": ["codemanu_pixel_fx_cyan_rise", 100, 100, 7, 41, 48],
	"elektrik": ["codemanu_pixel_fx_electric_burst", 100, 100, 9, 75, 90],
	"sok_halka": ["codemanu_pixel_fx_shockwave_ring", 100, 100, 6, 31, 40],
	"kilic": ["tbbk_sword_slash_sword_slash", 64, 47, 3, 9, 34],
	"kapi_mavi": ["rodhakgames_portals_portal_blue", 32, 48, 4, 4, 14],
	"kapi_kirmizi": ["rodhakgames_portals_portal_red", 32, 48, 4, 4, 14],
	"plazma": ["rc_plasma_electric_plasma_burst", 38, 38, 7, 7, 18],
	"cekim": ["rc_plasma_electric_gravity_burst", 92, 92, 9, 9, 16],
	"parilti": ["rc_plasma_electric_plasma_sparkle", 13, 13, 8, 8, 14],
	"toz": ["springspring_fx_dust", 10, 7, 8, 8, 16],
	"mesale": ["springspring_fx_torch", 16, 16, 8, 8, 10],
	"kor_patla": ["springspring_fx_explosion", 73, 75, 8, 8, 14],
	"halka_k": ["emceeflesher_simple_fx_red_ring_burst", 16, 16, 5, 5, 16],
	"hortum": ["emceeflesher_simple_fx_whirlwind", 16, 16, 5, 5, 14],
	"mavi_pat": ["emceeflesher_simple_fx_blue_orb_pop", 16, 16, 4, 4, 14],
}
# mavi takim icin R / B degisimli kopyasi uretilenler
const MAVI_KOPYA := ["top", "kucuk_top", "alev_patla", "alev_cak", "patlama1", "halka_k"]

class Katman extends Node2D:
	var sahip: Node2D
	var ust := false
	func _draw() -> void:
		sahip.katman_ciz(self, ust)

var oyun: Node = null
var _doku := {}
var _doku_mavi := {}
var _liste: Array = []
var _yer: Katman
var _ust: Katman
var _ol := 62.0
var _t := 0.0
var _son_gercek := -1.0
var _rng := RandomNumberGenerator.new()
var _dondu := false
var kullanilan := {}           # rapor: hangi kagit kac kez oynadi

func kur(o: Node) -> void:
	oyun = o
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
					# biraz daha soguk ve parlak: yesil hafif artar
					veri[i + 1] = mini(255, int(veri[i + 1] * 1.08))
				_doku_mavi[ad] = ImageTexture.create_from_image(
						Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, veri))
	_yer = Katman.new()
	_yer.sahip = self
	_yer.z_index = 5
	_yer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_yer)
	_ust = Katman.new()
	_ust.sahip = self
	_ust.ust = true
	_ust.z_index = 20
	_ust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ust)

func ekran(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * IZ) * _ol

# Dunya yonunun ekrandaki acisi
static func ekran_acisi(yon: Vector2) -> float:
	return Vector2((yon.x + yon.y) * IX, (yon.x - yon.y) * IY).angle()

# Efekt ekle. olcek tam sayi; aci radyan (ekranda); takim 0 ise mavi kopya (varsa).
func ek(ad: String, u: float, v: float, z: float, olcek: int, ek_alan := {}) -> void:
	if not _doku.has(ad):
		return
	if _liste.size() >= UST_SINIR:
		_liste.pop_front()
	var e := {"ad": ad, "u": u, "v": v, "z": z, "o": olcek, "t": 0.0, "aci": 0.0, "ust": true, "takim": -1,
			"gecikme": 0.0, "renk": Color.WHITE, "cevir": false, "hiz": Vector3.ZERO, "fps": float(KAGIT[ad][5]),
			"bas": 0, "son": int(KAGIT[ad][4]), "ezik": 1.0, "px": Vector2.ZERO}
	e.merge(ek_alan, true)
	_liste.append(e)
	kullanilan[ad] = kullanilan.get(ad, 0) + 1

func _process(_dt: float) -> void:
	if oyun == null or oyun.arena == null:
		return
	var gr: Array = Malzeme.gorus(oyun)
	_ol = gr[0]
	var kay: Vector2 = -(gr[1] as Vector2)
	_yer.position = kay
	_ust.position = kay
	var dt := 0.0
	if oyun.gercek_t != _son_gercek:
		if oyun.gercek_t < _son_gercek:
			_liste.clear()
		var fark: float = clampf(oyun.gercek_t - _son_gercek, 0.0, 0.05) if _son_gercek >= 0.0 else 0.0
		_son_gercek = oyun.gercek_t
		if not oyun.duraklatildi:
			_olaylar()
			if not oyun.duraksiyor():
				dt = fark * (oyun.denge.son_vurus_olcek if oyun.faz == "son_vurus" else 1.0)
		_dondu = false
	elif oyun.ekran_dondur and not _dondu:
		_dondu = true
		dt = 0.06            # ekran araci: yeni dogan efekt ilk karesinde kalmasin
	if dt > 0.0:
		_t += dt
		var kalan := []
		for e in _liste:
			if e["gecikme"] > 0.0:
				e["gecikme"] -= dt
				kalan.append(e)
				continue
			e["t"] += dt
			var h: Vector3 = e["hiz"]
			e["u"] += h.x * dt
			e["v"] += h.y * dt
			e["z"] += h.z * dt
			if e["bas"] + int(e["t"] * e["fps"]) < e["son"]:
				kalan.append(e)
		_liste = kalan
	_yer.queue_redraw()
	_ust.queue_redraw()

func _takim_renk(t: int) -> Color:
	return Color(0.55, 0.85, 1.0) if t == 0 else Color(1.0, 0.72, 0.5)

func _olaylar() -> void:
	for e in oyun.kare_olaylari:
		var u: float = e["u"]
		var v: float = e["v"]
		var z: float = e["z"]
		var t: int = e["takim"]
		var yon: Vector2 = e["yon"]
		var aci := ekran_acisi(yon) if yon.length_squared() > 0.0001 else 0.0
		match e["tur"]:
			"kombo_savur":
				# kilic savurma hilali: sovalyenin onunde, vurus yonunde; 2. adim ters, 3. buyuk
				var adim: int = e.get("adim", 1)
				var on := 1.0 if adim < 3 else 1.25
				ek("kilic", u + yon.x * on, v + yon.y * on, 1.15, 2 if adim < 3 else 3,
						{"aci": aci, "cevir": adim == 2, "fps": 40.0 if adim < 3 else 30.0,
						"renk": _takim_renk(t).lerp(Color.WHITE, 0.55) if adim < 3 else Color(1.0, 0.9, 0.6), "ezik": 0.62})
			"kombo_isabet":
				var adim2: int = e.get("adim", 1)
				ek("kivilcim", u, v, 1.05, 2 if adim2 < 3 else 3, {"aci": _rng.randf() * TAU, "bas": 2, "son": 30})
				if adim2 >= 3:
					ek("kivilcim_h", u, v, 1.0, 4, {"fps": 22.0})
					ek("duman_k", u + yon.x * 0.5, v + yon.y * 0.5, 0.3, 3, {"hiz": Vector3(yon.x, yon.y, 0.6)})
			"tekme_savur":
				ek("toz", u + yon.x * 0.5, v + yon.y * 0.5, 0.12, 4, {"cevir": cos(aci) < 0.0})
			"tekme_isabet":
				ek("halka_k", u, v, 0.9, 3, {"takim": t, "fps": 26.0})
				ek("duman_k", u, v, 0.4, 3, {"hiz": Vector3(yon.x * 2.0, yon.y * 2.0, 0.5)})
			"duvara_carpti":
				ek("duman_b", u + yon.x * 0.6, v + yon.y * 0.6, 0.8, 4, {})
				ek("kivilcim", u + yon.x * 0.5, v + yon.y * 0.5, 1.0, 3, {"bas": 2, "son": 34})
				ek("duman", u + yon.x * 0.5, v + yon.y * 0.5, 0.25, 3, {"gecikme": 0.08, "hiz": Vector3(-yon.x, -yon.y, 0.4)})
			"dash":
				ek("duman", u, v, 0.25, 3, {"ust": false})
				ek("toz", u - yon.x * 0.3, v - yon.y * 0.3, 0.12, 5, {"cevir": cos(aci) > 0.0})
			"dash_bitti":
				ek("toz", u + yon.x * 0.4, v + yon.y * 0.4, 0.12, 4, {"cevir": cos(aci) < 0.0})
			"zipla":
				ek("duman", u, v, 0.2, 3, {"ust": false, "ezik": 0.55})
			"inis":
				ek("toz", u - 0.35, v - 0.35, 0.1, 4, {"cevir": true})
				ek("toz", u + 0.35, v + 0.35, 0.1, 4, {})
			"dalis_inis":
				ek("sok_halka", u, v, 0.05, 4, {"ust": false, "ezik": 0.5, "renk": Color(1, 1, 1, 0.95)})
				ek("patlama1", u, v, 0.3, 3, {"takim": t, "fps": 24.0, "ust": false})
				ek("duman_b", u - 0.9, v + 0.3, 0.3, 2, {"gecikme": 0.05, "hiz": Vector3(-2.2, 0.6, 0.4), "fps": 16.0})
				ek("duman_b", u + 0.9, v - 0.3, 0.3, 2, {"gecikme": 0.05, "hiz": Vector3(2.2, -0.6, 0.4), "cevir": true, "fps": 16.0})
				ek("duman", u + 0.3, v + 1.0, 0.2, 2, {"gecikme": 0.06, "hiz": Vector3(0.4, 2.0, 0.3), "ust": false})
				ek("duman", u - 0.3, v - 1.0, 0.2, 2, {"gecikme": 0.06, "hiz": Vector3(-0.4, -2.0, 0.3)})
			"top_atildi":
				ek("alev_cak", u, v, z, 3, {"takim": t, "aci": aci})
			"top_isabet":
				ek("alev_cak", u, v, z, 5, {"takim": t, "aci": aci, "fps": 26.0})
				ek("patlama1", u, v, z, 3, {"takim": t, "gecikme": 0.03})
				ek("duman", u, v, z + 0.4, 3, {"gecikme": 0.16, "hiz": Vector3(0, 0, 1.0)})
			"top_kolon":
				ek("patlama1", u, v, z, 3, {"takim": t, "fps": 22.0})
				ek("duman_k", u, v, z + 0.2, 4, {"gecikme": 0.1, "hiz": Vector3(-yon.x, -yon.y, 0.8)})
			"top_sondu":
				ek("duman_k", u, v, z, 4, {"hiz": Vector3(0, 0, 0.7)})
			"top_sektirildi":
				ek("kivilcim_h", u, v, z, 4, {"fps": 24.0})
				ek("kilic", u, v, z, 2, {"aci": aci, "fps": 40.0, "ezik": 0.62})
				ek("elektrik", u, v, z, 2, {"bas": 4, "son": 40})
			"top_deflect":
				ek("plazma", u, v, z, 3, {"renk": _takim_renk(t).lerp(Color.WHITE, 0.3)})
				ek("kivilcim_h", u, v, z, 3, {"fps": 24.0})
			"toplar_carpisti":
				_buyuk_patlama(u, v)
			"patlama_isabet":
				ek("alev_cak", u, v, 1.0, 4, {})
			"isinlan_cik":
				ek("kapi_mavi" if t == 0 else "kapi_kirmizi", u, v, 1.1, 2, {"fps": 18.0, "ust": false, "renk": Color(1, 1, 1, 0.85)})
				ek("yukselis", u, v, 1.3, 3, {"fps": 70.0, "renk": _takim_renk(t).lerp(Color.WHITE, 0.4)})
				ek("mavi_pat" if t == 0 else "halka_k", u, v, 1.0, 5, {"gecikme": 0.05})
			"isinlan_gel":
				ek("kapi_mavi" if t == 0 else "kapi_kirmizi", u, v, 1.1, 2, {"fps": 16.0, "ust": false, "renk": Color(1, 1, 1, 0.85)})
				ek("yildiz_patla", u, v, 1.0, 2, {"fps": 80.0, "bas": 4, "son": 30, "renk": _takim_renk(t).lerp(Color.WHITE, 0.4)})
				ek("parilti", u + 0.3, v, 1.6, 4, {"gecikme": 0.06})
				ek("parilti", u - 0.3, v, 0.7, 4, {"gecikme": 0.1})
			"kalkan_basildi":
				ek("plazma", u, v, 0.9, 3, {"renk": Color(_takim_renk(t).lerp(Color.WHITE, 0.35), 0.55), "fps": 34.0, "ust": false})
				ek("sok_halka", u, v, 0.05, 3, {"ust": false, "ezik": 0.5, "renk": _takim_renk(t)})
			"kalkan_emdi":
				ek("kivilcim_h", u + _rng.randfn(0.0, 0.5), v + _rng.randfn(0.0, 0.5), 1.1, 3,
						{"renk": _takim_renk(t).lerp(Color.WHITE, 0.4), "fps": 24.0})
			"kalkan_kirildi":
				ek("yildiz_patla", u, v, 1.0, 3, {"fps": 70.0, "bas": 3, "son": 30, "renk": _takim_renk(t).lerp(Color.WHITE, 0.4)})
				ek("elektrik", u, v, 1.0, 3, {"bas": 4, "son": 44})
				ek("plazma", u, v, 1.0, 4, {"renk": _takim_renk(t).lerp(Color.WHITE, 0.4)})
			"kalkan_bitti":
				ek("parilti", u, v, 1.2, 4, {"renk": _takim_renk(t)})
			"nakavt":
				ek("kivilcim_h", u, v, 1.1, 3, {"fps": 20.0})
				ek("elektrik", u, v, 1.1, 2, {"bas": 4, "son": 30})
				ek("duman", u, v, 0.2, 3, {"gecikme": 0.3, "hiz": Vector3(0, 0, 0.3), "ust": false})
				for i in 4:
					ek("yildiz", u + _rng.randfn(0.0, 0.8), v + _rng.randfn(0.0, 0.8), 1.0 + _rng.randf() * 1.4, 3,
							{"gecikme": 0.08 + 0.07 * i, "son": 12, "hiz": Vector3(0, 0, 0.8)})
			"mana_yok":
				ek("duman_k", u, v, 1.2, 3, {"renk": Color(0.7, 0.65, 0.95)})
			"stamina_yok":
				ek("duman_k", u, v, 0.3, 3, {})
			"raunt_basladi":
				ek("sok_halka", 0.0, 0.0, 0.05, 8, {"ust": false, "ezik": 0.5, "renk": Color(1.0, 0.85, 0.6, 0.9)})
			"mac_bitti":
				var kz: int = e.get("kazanan", -1)
				if kz >= 0 and kz < 2:
					for i in 8:
						var s = oyun.oyuncular[kz * 2 + (i % 2)] if oyun.oyuncular.size() >= 4 else null
						if s != null:
							ek("yildiz", s.u + _rng.randfn(0.0, 0.9), s.v + _rng.randfn(0.0, 0.9), 1.0 + _rng.randf() * 2.0, 3,
									{"gecikme": 0.12 * i, "son": 18, "hiz": Vector3(0, 0, 0.6), "renk": _takim_renk(kz).lerp(Color.WHITE, 0.5)})

# Iki alev topu carpisti: BUYUK patlama (oyunun en iri efekti).
func _buyuk_patlama(u: float, v: float) -> void:
	ek("cekim", u, v, 1.0, 2, {"fps": 40.0, "son": 5, "renk": Color(1, 1, 1, 0.8)})                             # icine cekme (0,1 sn)
	ek("halka_patla", u, v, 0.9, 5, {"gecikme": 0.04, "fps": 50.0})                # ates halkasi
	ek("patlama3", u, v, 2.15, 3, {"gecikme": 0.05, "fps": 14.0})                   # kubbe + duman
	ek("sok_halka", u, v, 0.05, 9, {"ust": false, "ezik": 0.5, "gecikme": 0.03, "fps": 46.0})
	for i in 6:
		var a := TAU * (float(i) + _rng.randf() * 0.6) / 6.0
		var r := 1.3 + _rng.randf() * 1.3
		ek("patlama2", u + cos(a) * r, v + sin(a) * r, 0.9 + _rng.randf() * 0.6, 2,
				{"gecikme": 0.10 + 0.045 * i, "fps": 18.0, "cevir": i % 2 == 0})
	for i in 5:
		var a2 := TAU * (float(i) + 0.5) / 5.0
		ek("duman_b", u + cos(a2) * 1.6, v + sin(a2) * 1.6, 0.7, 4,
				{"gecikme": 0.32 + 0.05 * i, "fps": 9.0, "hiz": Vector3(cos(a2) * 0.9, sin(a2) * 0.9, 0.7)})
	for i in 6:
		var a3 := TAU * _rng.randf()
		ek("kucuk_top", u + cos(a3) * 0.4, v + sin(a3) * 0.4, 1.0, 3,
				{"gecikme": 0.06, "son": 6, "fps": 14.0, "aci": ekran_acisi(Vector2(cos(a3), sin(a3))),
				"hiz": Vector3(cos(a3) * 7.0, sin(a3) * 7.0, 2.0 - 4.0 * _rng.randf())})

func _kare(ad: String, k: int) -> Rect2:
	var g: Array = KAGIT[ad]
	return Rect2(float((k % int(g[3])) * int(g[1])), float((k / int(g[3])) * int(g[2])), float(g[1]), float(g[2]))

func _bas(ci: CanvasItem, ad: String, k: int, yer: Vector2, olcek: float, aci: float, cevir: bool, renk: Color,
		mavi := false, ezik := 1.0) -> void:
	var d: Texture2D = _doku_mavi[ad] if mavi and _doku_mavi.has(ad) else _doku[ad]
	var g: Array = KAGIT[ad]
	var fw := float(g[1])
	var fh := float(g[2])
	ci.draw_set_transform(yer.round(), aci, Vector2(olcek, olcek * ezik * (-1.0 if cevir else 1.0)))
	ci.draw_texture_rect_region(d, Rect2(-fw * 0.5, -fh * 0.5, fw, fh), _kare(ad, k), renk)

func katman_ciz(ci: CanvasItem, ust: bool) -> void:
	if oyun == null or oyun.arena == null:
		return
	if ust:
		_mesaleler(ci)
		_toplar(ci)
	for e in _liste:
		if e["ust"] != ust or e["gecikme"] > 0.0:
			continue
		var k: int = mini(e["bas"] + int(e["t"] * e["fps"]), int(e["son"]) - 1)
		_bas(ci, e["ad"], k, ekran(e["u"], e["v"], e["z"]) + e["px"], float(e["o"]), e["aci"], e["cevir"], e["renk"],
				e["takim"] == 0, e["ezik"])
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Duvar mesalelerinin alevi (golgelendiricideki mesale caginin ustunde)
func _mesaleler(ci: CanvasItem) -> void:
	if not _doku.has("mesale"):
		return
	var i := 0
	for m in Malzeme.mesaleler(oyun.arena.yari):
		var k := int(oyun.gercek_t * 10.0 + i * 3) % 8
		if m.z < 1.5:
			# on ates canagi: tas ayak + canak (hucre adimli bloklar), ustunde iri alev
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var ust_p := (ekran(m.x, m.y, m.z) / Vector2(6.0, 10.0)).floor() * Vector2(6.0, 10.0)
			var alt_p := (ekran(m.x, m.y, -0.45) / Vector2(6.0, 10.0)).floor() * Vector2(6.0, 10.0)
			ci.draw_rect(Rect2(alt_p.x - 18.0, alt_p.y - 10.0, 42.0, 20.0), Color("#1b1d25"))
			ci.draw_rect(Rect2(alt_p.x - 12.0, alt_p.y - 10.0, 30.0, 10.0), Color("#343944"))
			ci.draw_rect(Rect2(ust_p.x - 6.0, ust_p.y, 18.0, alt_p.y - 10.0 - ust_p.y), Color("#2a2e38"))
			ci.draw_rect(Rect2(ust_p.x - 6.0, ust_p.y, 6.0, alt_p.y - 10.0 - ust_p.y), Color("#454b57"))
			ci.draw_rect(Rect2(ust_p.x - 24.0, ust_p.y - 10.0, 54.0, 10.0), Color("#5a4630"))
			ci.draw_rect(Rect2(ust_p.x - 18.0, ust_p.y, 42.0, 10.0), Color("#3a2c20"))
			ci.draw_rect(Rect2(ust_p.x - 24.0, ust_p.y - 10.0, 54.0, 2.0), Color("#b08a4a"))
			_bas(ci, "mesale", k, ust_p + Vector2(3.0, -36.0), 4.0, 0.0, false, Color.WHITE)
		else:
			_bas(ci, "mesale", k, ekran(m.x, m.y, m.z + 0.42), 3.0, 0.0, false, Color.WHITE)
		i += 1

# Alev toplari: basi gidis yonune donuk sprite + cekirdek; sektirilmis top daha iri ve beyaz cekirdekli
func _toplar(ci: CanvasItem) -> void:
	if not _doku.has("top"):
		return
	for m in oyun.mermiler:
		var hz: Vector2 = m.hiz
		var aci := ekran_acisi(hz)
		var k := int(oyun.gercek_t * 14.0 + m.kimlik * 2) % 6
		var yer := ekran(m.u, m.v, m.z)
		var olcek := 4.0 if not m.sekti else 5.0
		_bas(ci, "top", k, yer, olcek, aci, false, Color.WHITE, m.takim == 0)
		if (m.sekti or m.carpismaz > 0.0) and _doku.has("isik_topu"):
			_bas(ci, "isik_topu", k, yer, 2.0, 0.0, false, Color(1, 1, 1, 0.9))
	# kalkanin tepesinde donen parilti (kubbe ASCII; sprite yalniz vurgu)
	for kk in oyun.kalkanlar:
		if not _doku.has("parilti"):
			break
		for j in 3:
			var a := _t * 3.2 + float(j) * TAU / 3.0
			var kf := int(_t * 12.0 + j * 3) % 8
			_bas(ci, "parilti", kf, ekran(kk.u + cos(a) * kk.yaricap * 0.75, kk.v + sin(a) * kk.yaricap * 0.75, 1.15),
					3.0, 0.0, false, _takim_renk(kk.takim).lerp(Color.WHITE, 0.3))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
