extends Node2D

# Duello piksel efekt katmani: efektler/piksel/ altindaki CC0 Leira PixelFX sprite kagitlari ASCII'nin
# USTUNE cizilir (bilincli istisna; gorsel yon). Suzme NEAREST, olcek tam sayi, konum tam piksel.
# Iki alt katman: yer (z 5, karakterlerin altinda) ve ust (z 20). Sabit havuz (en cok 72 efekt).
# Mavi takimin alevi: turuncu kagitlarin R / B kanallari yuklemede bir kez degistirilir.
# Sim'e dokunmaz: oyun.kare_olaylari / mermiler / healler / ultiler okunur.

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
	# Leira PixelFX "moves" (ruchy) kilic efektleri: uygulamanin kod efektlerinden uretilen sheet'ler
	# ((c) Leira Studio, CC0 degil; bkz. liste.tsv). Yan gorunus, saga bakar; MERKEZ = ayak noktasi.
	"l_dalga": ["leira_moves_sword_energy_wave", 277, 131, 27, 27, 30],
	"l_parry": ["leira_moves_sword_parry_riposte", 296, 148, 18, 18, 18],
	"l_kaldir": ["leira_moves_sword_uppercut_launch", 130, 123, 6, 6, 18],
	"l_hucum": ["leira_moves_sword_dash_cross_cut", 173, 119, 16, 16, 20],
	"l_bitirici": ["leira_moves_sword_overhead_cleave", 156, 119, 7, 7, 18],
	"l_dalis": ["leira_moves_sword_leap_slam", 141, 118, 20, 20, 20],
	# Leira PixelFX heal / aura efektleri (ayni sekilde uretildi; aktorsuz, saydam)
	"l_regen": ["leira_status_regeneration", 39, 58, 22, 22, 12],
	"l_heal": ["leira_original_dmg_heal_plus", 57, 64, 30, 30, 15],      # text "" ile: sabit rakamsiz (isik + artilar)
	# Hasar / heal sayilari: Leira "Pop damage number" ve "Crit star number" efektlerinden options.text ile
	# uretilen RAKAM atlaslari (satir = glif, sutun = kare) + rakamsiz fx seridi; gercek sayi rakam rakam dizilir.
	# Leira ates efektleri (kod efektleri; mavi = ayni efektin palette secenegiyle uretilmis kopyasi, "_m")
	"a_top": ["leira_fire_fireball", 117, 50, 18, 18, 15],
	"a_top_m": ["leira_fire_fireball_mavi", 117, 50, 18, 18, 15],
	"a_pat": ["leira_expl_small", 191, 150, 13, 13, 20],
	"a_pat_m": ["leira_expl_small_mavi", 191, 150, 13, 13, 20],
	"a_buyuk": ["leira_expl_big", 274, 186, 16, 16, 20],
	"s_pop": ["leira_dmg_pop_rakam", 20, 34, 18, 198, 20],
	"s_pop_fx": ["leira_dmg_pop_fx", 38, 52, 18, 18, 20],
	"s_crit": ["leira_dmg_crit_rakam", 38, 43, 22, 220, 20],
	"s_crit_fx": ["leira_dmg_crit_fx", 112, 112, 22, 22, 20],
	"s_heal": ["leira_dmg_heal_rakam", 20, 34, 18, 198, 20],
	"s_heal_fx": ["leira_dmg_heal_fx", 38, 52, 18, 18, 20],
	"l_aura": ["leira_original_fighting_spirit_aura", 71, 84, 14, 14, 12],
}
# sprite icindeki donme / yerlesme noktasi (px); yoksa kare ortasi
const MERKEZ := {"l_dalga": Vector2(37, 104), "l_parry": Vector2(90, 111), "l_kaldir": Vector2(56, 109),
	"l_hucum": Vector2(21, 96), "l_bitirici": Vector2(17, 87), "l_dalis": Vector2(20, 76),
	"l_regen": Vector2(21, 54), "l_heal": Vector2(28, 54),
	"a_top": Vector2(95, 25), "a_pat": Vector2(105, 106), "a_buyuk": Vector2(141, 158), "l_aura": Vector2(35, 76)}
# Sayi turleri: [rakam atlasi, fx seridi, glifler, kare sayisi, rakam pivot, fx pivot, adim (px), fx olcegi]
const SAYI := [
	["s_pop", "s_pop_fx", "0123456789-", 18, Vector2(10, 43), Vector2(22, 44), 12.0],
	["s_crit", "s_crit_fx", "0123456789", 22, Vector2(16, 23), Vector2(51, 61), 23.0],
	["s_heal", "s_heal_fx", "0123456789+", 18, Vector2(10, 43), Vector2(22, 44), 12.0],
]
const SAYI_FPS := 20.0
# mavi takim icin R / B degisimli kopyasi uretilenler
const MAVI_KOPYA := ["top", "kucuk_top", "alev_patla", "alev_cak", "patlama1", "halka_k", "l_aura"]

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
var _sayilar: Array = []           # ucan hasar / heal sayilari (sozluk): m, tur, u, v, z, t, dx
var _sayi_sira := 0
var _heal_gosterilen := {}         # hedef sira -> o heal'de simdiye kadar sayi olarak gosterilen can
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
	for ad in KAGIT:                     # "_m" = Leira'nin palet secenegiyle uretilmis mavi kopya
		if _doku.has(ad + "_m"):
			_doku_mavi[ad] = _doku[ad + "_m"]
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
			"bas": 0, "son": int(KAGIT[ad][4]), "ezik": 1.0, "px": Vector2.ZERO, "en": 1.0,
			"merkez": MERKEZ.get(ad, Vector2(-1, -1))}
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
		var sk := []
		for s in _sayilar:
			s["t"] += dt
			if int(s["t"] * SAYI_FPS) < int(SAYI[s["tur"]][3]):
				sk.append(s)
		_sayilar = sk
	# heal tikleri: verilen can biriktikce "+N" (toplam gercek miktara esit olur)
	if oyun.faz == "raunt" and not oyun.duraklatildi:
		for h in oyun.healler:
			var hs: int = h["hedef"]
			var gos: float = _heal_gosterilen.get(hs, 0.0)
			if h["verilen"] < gos:
				gos = 0.0
			if h["verilen"] - gos >= oyun.denge.heal_sayi_adimi:
				var ho = oyun.oyuncular[hs]
				var adet: float = floorf(h["verilen"] - gos)
				sayi_ek("+%d" % int(adet), 2, ho)
				gos += adet
			_heal_gosterilen[hs] = gos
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
		var sola := cos(aci) < 0.0          # yan gorunuslu Leira efektleri: sola bakiyorsa yatay ayna
		var yan_ek := {"aci": PI if sola else 0.0, "cevir": sola}
		match e["tur"]:
			"blok":
				ek("sok_halka", u, v, 0.05, 2, {"ust": false, "ezik": 0.5, "fps": 60.0, "renk": _takim_renk(t)})
				ek("parilti", u + yon.x * 0.5, v + yon.y * 0.5, 1.2, 4, {"renk": _takim_renk(t).lerp(Color.WHITE, 0.5)})
			"parry":
				var muk: bool = e.get("mukemmel", false)
				var pu := u + yon.x * 0.55
				var pv := v + yon.y * 0.55
				if muk:
					ek("l_parry", u, v, 0.0, 2, yan_ek.merged({"bas": 4, "son": 11, "fps": 22.0}))
					ek("yildiz_patla", pu, pv, 1.1, 3, {"fps": 80.0, "bas": 3, "son": 30, "renk": Color(1.0, 0.95, 0.7)})
					ek("sok_halka", u, v, 0.05, 5, {"ust": false, "ezik": 0.5, "renk": Color(1.0, 0.9, 0.55, 0.95)})
					ek("elektrik", pu, pv, 1.1, 2, {"bas": 4, "son": 36})
				else:
					ek("kivilcim_h", pu, pv, 1.1, 4, {"fps": 26.0, "renk": _takim_renk(t).lerp(Color.WHITE, 0.6)})
					ek("plazma", pu, pv, 1.1, 2, {"renk": _takim_renk(t).lerp(Color.WHITE, 0.5), "fps": 30.0})
					ek("toz", u - yon.x * 0.5, v - yon.y * 0.5, 0.1, 4, {"cevir": cos(aci) > 0.0})
			"hucum":
				ek("l_hucum", u, v, 0.0, 2, {"aci": aci, "cevir": sola, "bas": 0, "son": 7, "fps": 30.0,
						"en": Vector2((yon.x + yon.y) * IX, (yon.x - yon.y) * IY).length()})
				ek("duman", u, v, 0.25, 3, {"ust": false})
				ek("toz", u - yon.x * 0.3, v - yon.y * 0.3, 0.12, 5, {"cevir": cos(aci) > 0.0})
			"hucum_isabet":
				ek("l_hucum", u, v, 1.0, 2, {"bas": 9, "son": 16, "fps": 22.0, "merkez": Vector2(98, 62),
						"aci": PI if sola else 0.0, "cevir": sola})
				ek("kivilcim", u, v, 1.05, 3, {"aci": _rng.randf() * TAU, "bas": 2, "son": 30})
			"kombo_dal":
				ek("parilti", u, v, 2.3, 4, {"renk": Color(1.0, 0.9, 0.55)})
			"kaldir_savur":
				ek("l_kaldir", u + yon.x * 0.3, v + yon.y * 0.3, 0.0, 2, yan_ek.merged({"fps": 20.0}))
				ek("toz", u, v, 0.12, 4, {"cevir": cos(aci) < 0.0})
			"kaldir_isabet":
				ek("yukselis", u, v, 1.0, 2, {"fps": 80.0, "renk": Color(1.0, 0.9, 0.6)})
				ek("kivilcim_h", u, v, 1.0, 4, {"fps": 24.0})
				ek("duman", u, v, 0.2, 3, {"ust": false, "ezik": 0.55})
			"dalga_hazir":
				ek("yukselis", u, v, 1.2, 2, {"fps": 110.0, "renk": Color(0.82, 0.6, 1.0)})
				ek("sok_halka", u, v, 0.05, 3, {"ust": false, "ezik": 0.5, "fps": 50.0, "renk": Color(0.75, 0.5, 1.0, 0.9)})
			"dalga_savur":
				# dalga sprite'in icinde ilerler: 6 karede 112 px; oyun: menzil / hiz sn'de menzil kadar
				var iz := Vector2((yon.x + yon.y) * IX, (yon.x - yon.y) * IY).length()
				var d2 = oyun.denge
				var boy: float = float(e.get("yaricap", 4.6)) * _ol * iz           # ekranda kat edilecek yol (px)
				ek("l_dalga", u, v, 0.0, 1, {"aci": aci, "cevir": sola, "bas": 12, "son": 27,
						"fps": 6.0 * d2.dalga_hizi / maxf(d2.dalga_menzili, 0.1), "o": 3, "en": boy / (112.0 * 3.0)})
				ek("toz", u - yon.x * 0.4, v - yon.y * 0.4, 0.12, 5, {"cevir": cos(aci) > 0.0})
			"dalga_isabet":
				ek("kivilcim", u, v, 1.05, 3, {"aci": _rng.randf() * TAU, "bas": 2, "son": 34, "renk": Color(0.9, 0.75, 1.0)})
				ek("kivilcim_h", u, v, 1.0, 4, {"fps": 22.0})
			"top_kesildi":
				ek("kilic", u, v, z, 2, {"aci": aci + 0.8, "fps": 40.0, "ezik": 0.62, "renk": Color(0.9, 0.75, 1.0)})
				ek("duman_k", u, v, z, 4, {"hiz": Vector3(0, 0, 0.7)})
				ek("alev_cak", u, v, z, 3, {"takim": 1 - t})
			"kombo_savur":
				# kilic savurma hilali: sovalyenin onunde, vurus yonunde; 2. adim ters, 3. buyuk
				var adim: int = e.get("adim", 1)
				if e.get("hucum", false):
					continue
				if adim >= 3 and _doku.has("l_bitirici"):
					ek("l_bitirici", u + yon.x * 0.5, v + yon.y * 0.5, 0.0, 2, yan_ek.merged({"fps": 20.0}))
					continue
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
			"agir_yuk":
				ek("isik_topu", u, v, 2.9, 2, {"fps": 14.0, "renk": Color(1, 0.9, 0.7, 0.9), "hiz": Vector3(0, 0, 0.6)})
				ek("sok_halka", u, v, 0.05, 2, {"ust": false, "ezik": 0.5, "fps": 40.0, "renk": Color(1, 0.85, 0.6, 0.7)})
			"agir_savur":
				ek("l_bitirici", u + yon.x * 0.5, v + yon.y * 0.5, 0.0, 3, yan_ek.merged({"fps": 18.0}))
				ek("toz", u + yon.x * 1.6, v + yon.y * 1.6, 0.1, 4, {"gecikme": 0.08, "cevir": sola})
			"agir_isabet":
				ek("kivilcim", u, v, 1.05, 4, {"aci": _rng.randf() * TAU, "bas": 2, "son": 30})
				ek("kivilcim_h", u, v, 1.0, 5, {"fps": 22.0})
				ek("duman_k", u + yon.x * 0.5, v + yon.y * 0.5, 0.3, 4, {"hiz": Vector3(yon.x, yon.y, 0.6)})
			"blok_kirildi":
				ek("kivilcim_h", u, v, 1.3, 5, {"fps": 26.0, "renk": Color(0.7, 0.85, 1.0)})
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
				# Leira "Sword leap slam": inis noktasinda, bakis yonune gore aynali (eski patlama / duman kalkti)
				ek("l_dalis", u - yon.x * 0.6, v - yon.y * 0.6, 0.0, 3, yan_ek.merged({"bas": 4, "son": 18, "fps": 22.0}))
			"top_atildi":
				ek("alev_cak", u, v, z, 3, {"takim": t, "aci": aci})
			"top_isabet":
				ek("a_pat", u, v, maxf(z - 0.9, 0.0), 1, {"takim": t})
				ek("alev_cak", u, v, z, 4, {"takim": t, "aci": aci, "fps": 26.0})
				ek("duman", u, v, z + 0.4, 3, {"gecikme": 0.16, "hiz": Vector3(0, 0, 1.0)})
			"top_kolon":
				ek("a_pat", u, v, maxf(z - 0.9, 0.0), 1, {"takim": t, "fps": 24.0})
				ek("duman_k", u, v, z + 0.2, 4, {"gecikme": 0.1, "hiz": Vector3(-yon.x, -yon.y, 0.8)})
			"top_sondu":
				ek("duman_k", u, v, z, 4, {"hiz": Vector3(0, 0, 0.7)})
			"top_sektirildi":
				ek("kivilcim_h", u, v, z, 4, {"fps": 24.0})
				ek("kilic", u, v, z, 2, {"aci": aci, "fps": 40.0, "ezik": 0.62})
				ek("elektrik", u, v, z, 2, {"bas": 4, "son": 40})
			"toplar_carpisti":
				_buyuk_patlama(u, v)
			"hasar":
				var hm: int = int(round(e["miktar"]))
				if hm >= 1:
					sayi_ek(str(hm), 1 if e["miktar"] >= oyun.denge.sayi_kritik_esik else 0, oyun.oyuncular[e["takim"] * 2 + e["rol"]])
			"heal_basladi":
				_heal_gosterilen[e["hedef_takim"] * 2 + e["hedef_rol"]] = 0.0
				ek("l_heal", u, v, 0.0, 2, {"ust": false})
				ek("sok_halka", u, v, 0.05, 2, {"ust": false, "ezik": 0.5, "renk": Color(0.5, 1.0, 0.6)})
			"heal_kesildi":
				_heal_kalan(e)
				ek("duman_k", u, v, 1.3, 4, {"hiz": Vector3(0, 0, 0.8), "renk": Color(0.6, 1.0, 0.7)})
			"heal_bitti":
				_heal_kalan(e)
				ek("parilti", u, v, 1.6, 4, {"renk": Color(0.6, 1.0, 0.7)})
				ek("parilti", u + 0.3, v, 1.0, 4, {"gecikme": 0.08, "renk": Color(0.6, 1.0, 0.7)})
			"ulti_doldu":
				for q in [oyun.sovalyeler[t], oyun.ruhlar[t]]:
					if q.ayakta:
						ek("yukselis", q.u, q.v, 1.2, 3, {"fps": 60.0, "renk": _takim_renk(t).lerp(Color.WHITE, 0.5)})
			"ulti_basladi":
				ek("cekim", u, v, 1.2, 3, {"renk": _takim_renk(t).lerp(Color.WHITE, 0.4)})
				ek("sok_halka", u, v, 0.05, 5, {"ust": false, "ezik": 0.5, "renk": _takim_renk(t)})
			"ulti_top_verildi":
				ek("yildiz_patla", u, v, 1.2, 3, {"fps": 80.0, "bas": 4, "son": 30})
				ek("alev_cak", u, v, 1.2, 5, {"takim": t})
			"ulti_dalga":
				ek("alev_patla", u + yon.x * 1.8, v + yon.y * 1.8, 0.4, 3, {"takim": t, "fps": 26.0})
				ek("halka_patla", u, v, 0.1, 3, {"ust": false, "ezik": 0.5, "fps": 60.0})
				ek("sok_halka", u, v, 0.05, 6, {"ust": false, "ezik": 0.5, "renk": _takim_renk(t)})
			"ulti_isabet":
				if e.get("son", false):
					_buyuk_patlama(u, v)
				ek("a_pat", u, v, maxf(z - 0.9, 0.0), 1, {"takim": t})
				ek("alev_cak", u, v, z, 5, {"takim": t})
				ek("kivilcim_h", u, v, z, 4, {"fps": 24.0})
			"ulti_top_sondu":
				ek("a_pat", u, v, maxf(z - 0.9, 0.0), 1, {"takim": t, "fps": 24.0})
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
	ek("a_buyuk", u, v, 0.0, 2, {"gecikme": 0.04, "fps": 22.0})                     # Leira buyuk patlama (ilk ~0,7 sn)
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
		mavi := false, ezik := 1.0, merkez := Vector2(-1, -1), en := 1.0) -> void:
	var d: Texture2D = _doku_mavi[ad] if mavi and _doku_mavi.has(ad) else _doku[ad]
	var g: Array = KAGIT[ad]
	var fw := float(g[1])
	var fh := float(g[2])
	ci.draw_set_transform(yer.round(), aci, Vector2(olcek * en, olcek * ezik * (-1.0 if cevir else 1.0)))
	var mk := Vector2(fw * 0.5, fh * 0.5) if merkez.x < 0.0 else merkez
	ci.draw_texture_rect_region(d, Rect2(-mk.x, -mk.y, fw, fh), _kare(ad, k), renk)

func katman_ciz(ci: CanvasItem, ust: bool) -> void:
	if oyun == null or oyun.arena == null:
		return
	if ust:
		_mesaleler(ci)
		_toplar(ci)
		_suren(ci)
	for e in _liste:
		if e["ust"] != ust or e["gecikme"] > 0.0:
			continue
		var k: int = mini(e["bas"] + int(e["t"] * e["fps"]), int(e["son"]) - 1)
		_bas(ci, e["ad"], k, ekran(e["u"], e["v"], e["z"]) + e["px"], float(e["o"]), e["aci"], e["cevir"], e["renk"],
				e["takim"] == 0, e["ezik"], e["merkez"], e["en"])
	if ust:
		_sayilari_ciz(ci)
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
		var olcek := 1.0 if not m.sekti else 2.0
		if _doku.has("a_top"):
			_bas(ci, "a_top", int(_t * 15.0 + m.kimlik * 5) % 18, yer, olcek, aci, false, Color.WHITE, m.takim == 0, 1.0, MERKEZ["a_top"])
		else:
			_bas(ci, "top", k, yer, 4.0, aci, false, Color.WHITE, m.takim == 0)
		if (m.sekti or m.carpismaz > 0.0) and _doku.has("isik_topu"):
			_bas(ci, "isik_topu", k, yer, 2.0, 0.0, false, Color(1, 1, 1, 0.9))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Suren seyler (heal dongusu, bond ulti topu / aurasi / gudumlu toplar)
func _suren(ci: CanvasItem) -> void:
	# --- 2. tur: heal dongusu, bond ulti (suren seyler olaydan degil, oyun durumundan cizilir) ---
	for h in oyun.healler:
		var ho = oyun.oyuncular[h["hedef"]]
		_bas(ci, "l_regen", int(_t * 12.0) % 22, ekran(ho.u, ho.v, ho.z), 3.0, 0.0, false, Color.WHITE, false, 1.0, MERKEZ["l_regen"])
	for ul in oyun.ultiler:
		var ut: int = ul["takim"]
		var us = oyun.sovalyeler[ut]
		if us.ayakta and (us.durum == "ulti_aura" or us.durum == "ulti_savur"):
			var dd = oyun.denge
			var savur: bool = us.durum == "ulti_savur"
			var gir: float = 1.0 if savur else clampf(ul["asama_t"] / dd.ulti_aura_giris, 0.0, 1.0)
			var cik: float = clampf((ul["asama_t"] - dd.ulti_toparlanma * 0.55) / (dd.ulti_toparlanma * 0.45), 0.0, 1.0) if savur else 0.0
			# aura asagidan yukari buyuyerek girer (pivot ayakta), savurma boyunca surer, sonda soner
			_bas(ci, "l_aura", int(_t * 14.0) % 14, ekran(us.u, us.v, 0.0), 4.0, 0.0, false,
					Color(Color.WHITE, 1.0 - cik), ut == 0, 0.15 + 0.85 * gir * gir * (3.0 - 2.0 * gir), MERKEZ["l_aura"])
			# top govdeye / kilica EMILIR: kuculur + parlar
			if not savur and gir < 1.0:
				var ey := ekran(us.u, us.v, 1.2 + 0.9 * gir)
				_bas(ci, "a_top" if _doku.has("a_top") else "top", int(_t * 18.0) % 6, ey, 3.0 * (1.0 - gir) + 0.3, -PI * 0.5, false,
						Color.WHITE, ut == 0, 1.0, MERKEZ.get("a_top", Vector2(-1, -1)))
				_bas(ci, "isik_topu", int(_t * 12.0) % 6, ey, 2.0 + 5.0 * sin(gir * PI), 0.0, false, Color(1, 1, 1, 0.95 * (1.0 - gir * 0.6)))
			# kilic alevi kilicin ucunu izler (poz yaklasimi: aurada yukari kalkar, savurmada one iner)
			var sk: float = clampf(ul["asama_t"] / (dd.ulti_toparlanma * 0.25), 0.0, 1.0) if savur else 0.0
			var uc_z: float = lerpf(lerpf(2.6, 3.9, gir), 1.15, sk)
			var uc_i: float = lerpf(0.25, 1.35, sk)
			var uy2 := ekran(us.u + us.yon.x * uc_i, us.v + us.yon.y * uc_i, uc_z)
			var ua2: float = lerpf(-PI * 0.5, ekran_acisi(us.yon) + PI, sk)
			_bas(ci, "a_top" if _doku.has("a_top") else "top", int(_t * 18.0) % 6, uy2, 1.0 if _doku.has("a_top") else 4.0, ua2 + PI, false,
					Color(1, 1, 1, gir * (1.0 - cik)), ut == 0, 1.0, MERKEZ.get("a_top", Vector2(-1, -1)))
		# bag cizgisi (bond): verme aninda ruhtan sovalyeye parlak cizgi, aurada soner
		var ur = oyun.ruhlar[ut]
		var bag := 0.0
		if ul["asama"] == "verme":
			bag = 1.0
		elif ul["asama"] == "aura":
			bag = 1.0 - clampf(ul["asama_t"] / maxf(oyun.denge.ulti_aura_suresi, 0.01), 0.0, 1.0)
		elif ul["asama"] == "birikim" and ul["mod"] == "tam":
			bag = 0.35 * clampf(ul["asama_t"] / maxf(oyun.denge.ulti_birikim, 0.01), 0.0, 1.0)
		if bag > 0.0 and us.ayakta and ur.ayakta:
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var ba := ekran(ur.u, ur.v, 1.5).round()
			var bb := ekran(us.u, us.v, 1.2).round()
			var onceki := ba
			for bi in range(1, 9):
				var bk := float(bi) / 8.0
				var bp := ba.lerp(bb, bk) + Vector2(0.0, sin(_t * 40.0 + bi * 1.7) * 5.0 * sin(bk * PI)).round()
				ci.draw_line(onceki, bp, Color(_takim_renk(ut).lerp(Color.WHITE, 0.3), 0.85 * bag), 9.0)
				ci.draw_line(onceki, bp, Color(1, 1, 1, bag), 3.0)
				onceki = bp
		if ul["asama"] == "birikim" or ul["asama"] == "verme":
			var tp: Vector3 = ul["top"]
			var by: float = 3.0 + 6.0 * clampf(ul["asama_t"] / maxf(oyun.denge.ulti_birikim, 0.01), 0.0, 1.0) \
					if ul["asama"] == "birikim" else 9.0
			var yr := ekran(tp.x, tp.y, tp.z)
			_bas(ci, "cekim", int(_t * 18.0) % 9, yr, by * 0.22, 0.0, false, Color(_takim_renk(ut).lerp(Color.WHITE, 0.5), 0.7))
			_bas(ci, "top", int(_t * 16.0) % 6, yr, by, -PI * 0.5, false, Color.WHITE, ut == 0)
			_bas(ci, "isik_topu", int(_t * 12.0) % 6, yr, by * 0.45, 0.0, false, Color(1, 1, 1, 0.9))
	for um in oyun.ulti_toplar:
		var uh: Vector2 = um["hiz"]
		var uy := ekran(um["u"], um["v"], um["z"])
		var uo := 9.0 if um["buyuk"] else 5.5
		if _doku.has("a_top"):               # Leira fireball: kendi alev kuyruguyla, gidis yonune donuk
			_bas(ci, "a_top", int(_t * 15.0 + um["kimlik"] * 5) % 18, uy, 3.0 if um["buyuk"] else 2.0, ekran_acisi(uh), false,
					Color.WHITE, um["takim"] == 0, 1.0, MERKEZ["a_top"])
			continue
		_bas(ci, "top", int(_t * 16.0 + um["kimlik"] * 2) % 6, uy, uo, ekran_acisi(uh), false, Color.WHITE, um["takim"] == 0)
		_bas(ci, "isik_topu", int(_t * 12.0) % 6, uy, uo * 0.4, 0.0, false, Color(1, 1, 1, 0.9))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# --- hasar / heal sayilari ---
# tur: 0 = hasar (beyaz / sari), 1 = kritik (turuncu, yildizli), 2 = heal (yesil). Sayi GERCEK degerdir.
func sayi_ek(metin: String, tur: int, o) -> void:
	if not _doku.has(SAYI[tur][0]):
		return
	if _sayilar.size() >= int(oyun.denge.sayi_azami):
		_sayilar.pop_front()
	_sayi_sira += 1
	var tepe: float = (2.3 + o.z) if o.rol == 0 else 2.9
	var dx: float = [-30.0, 6.0, 34.0, -14.0, 22.0][_sayi_sira % 5] + _rng.randf_range(-5.0, 5.0)
	_sayilar.append({"m": metin, "tur": tur, "u": o.u, "v": o.v, "z": tepe, "t": 0.0, "dx": dx,
			"dy": -10.0 - 9.0 * float(_sayi_sira % 3)})

# heal bitti / kesildi: tiklerle henuz gosterilmemis kalan miktar
func _heal_kalan(e: Dictionary) -> void:
	var hs: int = e["hedef_takim"] * 2 + e["hedef_rol"]
	var kalan: float = float(e.get("miktar", 0.0)) - float(_heal_gosterilen.get(hs, 0.0))
	if kalan >= 0.5:
		sayi_ek("+%d" % int(round(kalan)), 2, oyun.oyuncular[hs])
	_heal_gosterilen[hs] = 0.0

func _sayilari_ciz(ci: CanvasItem) -> void:
	for s in _sayilar:
		var g: Array = SAYI[s["tur"]]
		var n: int = g[3]
		var k: int = mini(int(s["t"] * SAYI_FPS), n - 1)
		var olcek: float = oyun.denge.sayi_olcek
		var kolcek: float = oyun.denge.sayi_kritik_olcek
		var yer: Vector2 = ekran(s["u"], s["v"], s["z"]) + Vector2(s["dx"], s["dy"])
		if _doku.has(g[1]):
			_bas(ci, g[1], k, yer, olcek if s["tur"] != 1 else kolcek, 0.0, false, Color.WHITE, false, 1.0, g[5])
		var m: String = s["m"]
		var gl_olcek: float = kolcek if s["tur"] == 1 else olcek
		var adim: float = float(g[6]) * gl_olcek
		var x0: float = -adim * float(m.length() - 1) * 0.5
		for i in m.length():
			var gi: int = (g[2] as String).find(m[i])
			if gi < 0:
				continue
			_bas(ci, g[0], gi * n + k, yer + Vector2(x0 + adim * i, 0.0), gl_olcek, 0.0, false, Color.WHITE, false, 1.0, g[4])
