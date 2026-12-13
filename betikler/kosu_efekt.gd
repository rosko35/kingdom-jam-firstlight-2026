class_name KosuEfekt
extends Node2D

# Hayat Kosusu piksel efekt katmani (13 Aralik, Emre): efektler/piksel/ altindaki CC0 Leira PixelFX sprite
# kagitlari ASCII'nin USTUNE basilir (Duello'daki istisnanin aynisi; ornek: duello_efekt.gd).
# YALNIZ SUNUM: sim'e dokunmaz; oyun.efekt_olaylari (bu karenin olaylari) ve tuzak / kapi durumu okunur.
# Yari basina bir dugum (Yari0/Efektler, Yari1/Efektler): yalniz kendi koprusunun olaylarini cizer,
# yarinin Control'u kirpar. Suzme NEAREST, olcek tam sayi, konum tam piksel; katman -kam (tam piksel)
# kaydirilir: efekt dunyaya civili. Iki alt katman: yer (figurlerin ALTINDA; yariya ilk cocuk olarak
# eklenir) ve ust (figurlerin ustunde). Sabit havuz (UST_SINIR). Palet soguk: kirmizi / turuncu alev
# kagitlari yuklemede bir kez yesil-camgobegine cevrilir ("soguk"); renklendirilecek kagitlar beyaza
# cekilir ("beyaz"). Tek sicak renk bitis kapisinin altini. denge.piksel_efekt false = katman kapali.

const KOK := "res://efektler/piksel/"
const UST_SINIR := 56
const YARI_BOY := Vector2(960.0, 1080.0)

# ad: [dosya, kare_en, kare_boy, sutun, kare_sayisi, fps, kip]   kip: "" ham, "soguk", "beyaz"
const KAGIT := {
	"toz": ["springspring_fx_dust", 10, 7, 8, 8, 16, "beyaz"],
	"duman_k": ["rc_fire_smoke_smoke_small", 12, 12, 8, 8, 14, "beyaz"],
	"duman": ["rc_fire_smoke_smoke_poff", 20, 20, 9, 9, 14, "beyaz"],
	"duman_b": ["aidanwalker_smoke_puff_smoke_puff", 32, 32, 7, 6, 12, "beyaz"],
	"kivilcim": ["codemanu_pixel_fx_spark_hit", 100, 100, 9, 73, 90, "beyaz"],
	"kivilcim_h": ["ansimuz_magic_pack_9_spark", 32, 32, 8, 7, 18, "beyaz"],
	"yildiz_patla": ["codemanu_pixel_fx_star_burst", 100, 100, 7, 46, 46, ""],
	"yildiz_beyaz": ["codemanu_pixel_fx_star_burst", 100, 100, 7, 46, 46, "beyaz"],
	"yukselis": ["codemanu_pixel_fx_cyan_rise", 100, 100, 7, 41, 48, ""],
	"yukselis_b": ["codemanu_pixel_fx_cyan_rise", 100, 100, 7, 41, 48, "beyaz"],
	"sok_halka": ["codemanu_pixel_fx_shockwave_ring", 100, 100, 6, 31, 40, "beyaz"],
	"yildiz": ["devwizard_pixel_spells_twinkle_star", 16, 16, 6, 6, 10, "beyaz"],
	"parilti": ["rc_plasma_electric_plasma_sparkle", 13, 13, 8, 8, 14, "beyaz"],
	"plazma": ["rc_plasma_electric_plasma_burst", 38, 38, 7, 7, 18, "beyaz"],
	"kapi_mavi": ["rodhakgames_portals_portal_blue", 32, 48, 4, 4, 14, ""],
	"kapi_kirmizi": ["rodhakgames_portals_portal_red", 32, 48, 4, 4, 14, ""],
	"mavi_pat": ["emceeflesher_simple_fx_blue_orb_pop", 16, 16, 4, 4, 14, "beyaz"],
	"hortum": ["emceeflesher_simple_fx_whirlwind", 16, 16, 5, 5, 14, "beyaz"],
	# Leira PixelFX KOD efektleri (uygulamanin disa aktarimiyla uretilen sheet; liste_kosu.tsv). 8. alan: orijin (kare ici px; yere oturan nokta)
	"l_ruh": ["leira_spawn_soul_rise", 74, 124, 37, 37, 30, "", Vector2(37, 112)],
	"l_dogma": ["leira_spawn_respawn_beam", 120, 149, 26, 26, 30, "", Vector2(60, 136)],
	"l_sifa": ["leira_holy_heal", 44, 83, 24, 24, 20, "beyaz", Vector2(22, 72)],
	"l_vurus": ["leira_impacts_hit_spark", 101, 68, 8, 8, 24, "beyaz"],
	"l_goz": ["leira_arcane_blink_out", 108, 85, 20, 20, 16, "beyaz", Vector2(55, 71)],
	"l_sutun": ["leira_holy_holy_pillar", 192, 226, 38, 38, 20, "", Vector2(96, 204)],
	"alev": ["daneisalive_pixel_fire_fire_a", 24, 24, 6, 6, 10, "soguk"],
	"alev_cak": ["rc_fire_smoke_fire_burst", 19, 19, 11, 11, 20, "soguk"],
	"alev_patla": ["rc_fire_smoke_fire_blast", 22, 22, 18, 18, 22, "soguk"],
}

const TOZ := Color(0.74, 0.72, 0.86, 0.9)        # soguk gri-mor toz
const RUH := Color(0.45, 1.0, 0.78)              # ruh yesili
const BUZ := Color(0.88, 0.97, 1.0)              # soguk beyaz
const ALTIN := Color(1.0, 0.84, 0.3)             # tek sicak renk: hayata donus kapisi

class Katman extends Node2D:
	var sahip: Node2D
	var ust := false
	func _draw() -> void:
		sahip.katman_ciz(self, ust)

var oyun: Node = null
var yari := 0
var cizim_ms := 0.0            # iki alt katmanin toplam _draw suresi (kayan ortalama; olcum)
var kullanilan := {}           # rapor / test: hangi kagit kac kez oynadi
var _doku := {}
var _liste: Array = []
var _yer: Katman
var _ust: Katman
var _rng := RandomNumberGenerator.new()
var _parkur_ref = null
var _t := 0.0
var _kare_us := 0

func kur(o: Node, p_yari: int) -> void:
	oyun = o
	yari = p_yari
	_rng.seed = 4242 + p_yari
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var onbellek := {}
	for ad in KAGIT:
		var g: Array = KAGIT[ad]
		var yol: String = KOK + g[0] + ".png"
		if not ResourceLoader.exists(yol):
			continue
		var d: Texture2D = load(yol)
		if d == null:
			continue
		var kip: String = g[6]
		if kip != "":
			var anahtar: String = g[0] + ":" + kip
			if not onbellek.has(anahtar):
				onbellek[anahtar] = _renklendir(d, kip)
			if onbellek[anahtar] != null:
				d = onbellek[anahtar]
		_doku[ad] = d
	_yer = Katman.new()
	_yer.sahip = self
	_yer.name = "EfektYer"
	_yer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ana := get_parent()
	if ana != null:
		ana.add_child(_yer)
		ana.move_child(_yer, 0)       # figur katmaninin ALTINDA
	else:
		add_child(_yer)
	_ust = Katman.new()
	_ust.sahip = self
	_ust.ust = true
	_ust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ust)

# Yuklemede bir kez: "soguk" = kirmizi / turuncu alev -> ruh yesili / camgobegi; "beyaz" = en parlak
# kanal uc kanala yazilir (sonra cizimde renklendirilir). Basarisizsa null (ham doku kullanilir).
func _renklendir(d: Texture2D, kip: String) -> Texture2D:
	var img := d.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var veri := img.get_data()
	for i in range(0, veri.size(), 4):
		var r := veri[i]
		var gg := veri[i + 1]
		var b := veri[i + 2]
		if kip == "soguk":
			veri[i] = b
			veri[i + 1] = mini(255, int(maxi(r, gg) * 1.05))
			veri[i + 2] = mini(255, (r + gg * 2) / 2)
		else:
			var m := maxi(r, maxi(gg, b))
			veri[i] = m
			veri[i + 1] = m
			veri[i + 2] = m
	return ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, veri))

func temizle() -> void:
	_liste.clear()

func _acik() -> bool:
	return oyun != null and oyun.parkur != null and oyun.denge.piksel_efekt

# Efekt ekle (dunya konumu metre; olcek tam sayi). ek_alan: ust, gecikme, renk, cevir, hiz (m/sn),
# fps, bas, son, ezik (dikey ezme: yer halkalari), px (ek piksel kaymasi), izle (gecikme bitince
# konumu bu nesnenin u / v / z'sinden al).
func ek(ad: String, u: float, v: float, z: float, olcek: int, ek_alan := {}) -> void:
	if not _doku.has(ad):
		return
	if _liste.size() >= UST_SINIR:
		_liste.pop_front()
	var e := {"ad": ad, "u": u, "v": v, "z": z, "o": olcek, "t": 0.0, "ust": true, "gecikme": 0.0, "renk": Color.WHITE,
			"cevir": false, "hiz": Vector3.ZERO, "fps": float(KAGIT[ad][5]), "bas": 0, "son": int(KAGIT[ad][4]),
			"ezik": 1.0, "px": Vector2.ZERO, "izle": null}
	e.merge(ek_alan, true)
	_liste.append(e)
	kullanilan[ad] = kullanilan.get(ad, 0) + 1

func _process(dt: float) -> void:
	if _yer == null:
		return
	var acik := _acik()
	_yer.visible = acik
	_ust.visible = acik
	if not acik:
		_liste.clear()
		return
	if _parkur_ref != oyun.parkur:
		_parkur_ref = oyun.parkur
		_liste.clear()
	var kay: Vector2 = -oyun.kam[yari]
	_yer.position = kay
	_ust.position = kay
	if not oyun.ekran_dondur:
		dt = minf(dt, 1.0 / 20.0)
		var odt: float = dt if oyun.simule_edildi else (dt * 0.5 if oyun.duraksama > 0.0 and not oyun.duraklatildi else 0.0)
		_olaylar()
		if odt > 0.0:
			_t += odt
			var kalan := []
			for e in _liste:
				if e["gecikme"] > 0.0:
					e["gecikme"] -= odt
					if e["gecikme"] <= 0.0 and e["izle"] != null:
						var n = e["izle"]
						e["u"] = n.u
						e["v"] = n.v
						e["z"] = n.z
					kalan.append(e)
					continue
				e["t"] += odt
				var h: Vector3 = e["hiz"]
				e["u"] += h.x * odt
				e["v"] += h.y * odt
				e["z"] += h.z * odt
				if e["bas"] + int(e["t"] * e["fps"]) < e["son"]:
					kalan.append(e)
			_liste = kalan
	cizim_ms = lerpf(cizim_ms, _kare_us / 1000.0, 0.1)
	_kare_us = 0
	_yer.queue_redraw()
	_ust.queue_redraw()

func _takim(t: int, beyaz := 0.45) -> Color:
	return (Figur.TAKIM_RENGI[t] as Color).lerp(Color.WHITE, beyaz)

func _olaylar() -> void:
	for e in oyun.efekt_olaylari:
		var t: int = e["takim"]
		if int(e.get("serit", t)) != yari:
			continue
		var u: float = e["u"]
		var v: float = e["v"]
		var z: float = e["z"]
		match e["tur"]:
			"zipla":
				# kalkis tozu: ayak altinda iki yana kisa puf
				ek("toz", u - 0.25, v - 0.25, z + 0.08, 4, {"ust": false, "renk": TOZ, "cevir": true})
				ek("toz", u + 0.25, v + 0.25, z + 0.08, 4, {"ust": false, "renk": TOZ})
			"inis":
				ek("toz", u - 0.4, v - 0.4, z + 0.08, 5, {"renk": TOZ, "cevir": true, "hiz": Vector3(-0.8, -0.8, 0.0)})
				ek("toz", u + 0.4, v + 0.4, z + 0.08, 5, {"renk": TOZ, "hiz": Vector3(0.8, 0.8, 0.0)})
				ek("duman_k", u, v, z + 0.1, 3, {"ust": false, "renk": Color(TOZ, 0.6), "ezik": 0.6})
			"atilma":
				# atilma izi: kalkis pufu + yol boyunca gecikmeli kucuk puflar (takim renginde soluk)
				var k: KosuKosucu = oyun.kosucular[t]
				var yon: Vector2 = k.atilma_yonu
				var mes: float = oyun.denge.atilma_mesafesi
				ek("duman", u, v, z + 0.35, 3, {"ust": false, "renk": Color(_takim(t, 0.6), 0.75)})
				for i in 3:
					var f := 0.3 + 0.3 * float(i)
					ek("duman_k", u + yon.x * mes * f, v + yon.y * mes * f, z + 0.5, 3,
							{"ust": false, "gecikme": 0.05 * float(i + 1), "renk": Color(_takim(t, 0.55), 0.7)})
			"kenar":
				# ucurum dudaginda durdu: kucuk toz + soguk parilti
				ek("toz", u, v, z + 0.08, 5, {"renk": TOZ})
				ek("parilti", u, v, z + 0.35, 3, {"renk": BUZ})
			"olum":
				# ruh dagilmasi: takim renginde yildiz patlamasi + yukselen ruh zerreleri
				ek("l_ruh", u, v, z, 3, {"renk": Color(_takim(t, 0.6), 0.95)})      # Leira: Soul rise
				for i in 3:
					ek("yildiz", u + _rng.randfn(0.0, 0.45), v + _rng.randfn(0.0, 0.45), z + 0.5 + _rng.randf() * 1.0, 3,
							{"gecikme": 0.05 * float(i), "son": 12, "fps": 12.0, "hiz": Vector3(0.0, 0.0, 1.4 + _rng.randf()),
							"renk": RUH if i % 2 == 0 else _takim(t, 0.5)})
				if e.get("neden", "") == "ruh_alevi":
					ek("alev_patla", u, v, z + 0.9, 5, {"fps": 26.0})
			"dogma":
				# checkpoint'te yeniden dogma: yukselen isik sutunu + yer halkasi
				ek("sok_halka", u, v, z + 0.05, 2, {"bas": 12, "ust": false, "ezik": 0.5, "renk": _takim(t, 0.4)})
				ek("l_dogma", u, v, z, 3, {"bas": 3, "renk": Color(_takim(t, 0.6), 0.8)})      # Leira: Respawn beam
			"checkpoint":
				ek("sok_halka", u, v, 0.05, 2, {"bas": 12, "ust": false, "ezik": 0.5, "renk": _takim(t, 0.5)})
				ek("l_sifa", u, v, 0.0, 3, {"bas": 16, "fps": 14.0, "renk": _takim(t, 0.45)})      # Leira: Heal (aktorsuz son kareler)
				for i in 3:
					ek("parilti", u + _rng.randfn(0.0, 0.5), v + _rng.randfn(0.0, 0.5), 2.0 + _rng.randf(), 3,
							{"gecikme": 0.08 * float(i + 1), "renk": _takim(t, 0.5)})
			"bitis":
				# hayata donus: ALTIN patlama (oyundaki tek sicak renk)
				ek("sok_halka", u, v, z + 0.05, 3, {"bas": 12, "ust": false, "ezik": 0.5, "renk": ALTIN})
				ek("l_sutun", oyun.parkur.serit_u(yari), oyun.parkur.bitis_v + 1.5, 0.0, 3, {"renk": Color(1, 1, 1, 0.9)})      # Leira: Holy pillar (kapida)
				ek("yildiz_patla", u, v, z + 1.0, 2, {"fps": 40.0})
				for i in 8:
					ek("yildiz", u + _rng.randfn(0.0, 0.9), v + _rng.randfn(0.0, 0.9), z + 0.6 + _rng.randf() * 2.0, 3,
							{"gecikme": 0.1 * float(i), "son": 18, "hiz": Vector3(0.0, 0.0, 0.9), "renk": ALTIN.lerp(Color.WHITE, 0.3)})
			"bas":
				ek("parilti", u, v, z + 0.25, 3, {"renk": _takim(t, 0.6)})
			"bas_bos", "yardim_bos", "bosa":
				ek("duman_k", u, v, z + 0.3, 3, {"renk": Color(0.66, 0.69, 0.76, 0.7)})
			"hamle":
				# ruh hamlesi: cikista kapanan kapi, varista acilan kapi (varis yeri hamle bitince okunur)
				var tc: KosuTuzakci = oyun.tuzakcilar[t]
				ek("l_goz", u, v, z - 0.6, 3, {"bas": 6, "son": 10, "fps": 20.0, "renk": _takim(t, 0.4)})      # Leira: Blink out (kapanma)
				ek("duman_k", u, v, z, 3, {"gecikme": 0.1, "renk": Color(_takim(t, 0.5), 0.7)})
				var gk: float = oyun.denge.hamle_suresi
				ek("l_goz", u, v, z, 3, {"bas": 14, "son": 20, "fps": 18.0, "gecikme": gk, "izle": tc, "px": Vector2(0.0, 44.0), "renk": _takim(t, 0.4)})      # Leira: Blink out (dagilan zerreler)
				ek("mavi_pat", u, v, z, 5, {"gecikme": gk + 0.02, "izle": tc, "renk": _takim(t, 0.4)})
			"yari_cikis":
				# ic kenarda kapanan kapi (yerel ekran noktasi o anki kamerayla dunyaya civilenir)
				var yx := YARI_BOY.x - 44.0 if yari == 0 else 44.0
				var w: Vector2 = oyun.dunya(yari, Vector2(yx, float(e.get("ekran_y", 540.0))), 0.0)
				ek("kapi_mavi" if t == 0 else "kapi_kirmizi", w.x, w.y, 0.0, 2, {"fps": 14.0, "renk": Color(1, 1, 1, 0.85)})
				ek("yildiz_beyaz", w.x, w.y, 0.0, 1, {"fps": 70.0, "bas": 6, "son": 34, "renk": _takim(t, 0.4)})
			"yari_giris":
				ek("kapi_mavi" if t == 0 else "kapi_kirmizi", u, v, z + 0.2, 2, {"fps": 14.0, "ust": false, "renk": Color(1, 1, 1, 0.85)})
				ek("mavi_pat", u, v, z, 5, {"gecikme": 0.04, "renk": _takim(t, 0.4)})
				ek("parilti", u + 0.3, v, z + 0.6, 3, {"gecikme": 0.1, "renk": _takim(t, 0.5)})
			"kilit":
				# tuzak kilitlendi: kayada takim renginde halka + pariltilar
				ek("sok_halka", u, v, 0.05, 3, {"bas": 12, "ust": false, "ezik": 0.5, "renk": _takim(t, 0.3), "fps": 46.0})
				ek("plazma", u, v, z + 0.3, 3, {"renk": Color(_takim(t, 0.4), 0.8), "fps": 22.0})
				for i in 4:
					var a := TAU * float(i) / 4.0 + 0.6
					ek("parilti", u + cos(a) * 0.9, v + sin(a) * 0.9, 0.5, 3, {"gecikme": 0.06 * float(i), "renk": _takim(t, 0.5)})
			"yakalama":
				ek("plazma", u, v, z + 0.8, 4, {"renk": _takim(t, 0.55), "fps": 20.0})
				ek("yukselis_b", u, v, z + 1.3, 2, {"fps": 60.0, "bas": 6, "renk": _takim(t, 0.5)})
				for i in 3:
					ek("parilti", u + _rng.randfn(0.0, 0.4), v + _rng.randfn(0.0, 0.4), z + 0.6 + _rng.randf(), 3,
							{"gecikme": 0.07 * float(i + 1), "renk": _takim(t, 0.6)})
			"tuzak_etkin":
				_tuzak_etkin(e)
			"isabet":
				ek("l_vurus", u, v, z + 0.95, 3, {"renk": BUZ, "cevir": _rng.randf() < 0.5})      # Leira: Hit spark
				if int(e.get("tuzak", -1)) == KosuTuzak.Tur.DUSEN:
					ek("duman", u, v, z + 0.2, 3, {"renk": TOZ, "hiz": Vector3(0.0, 0.0, -1.5)})
			"kutuk_isabet":
				# kutuk carpti: darbe kivilcimi
				ek("kivilcim", u, v, z, 2, {"bas": 2, "son": 32, "renk": BUZ})
				ek("plazma", u, v, z, 2, {"fps": 26.0, "renk": Color(BUZ, 0.4)})
			"ruzgar_isabet":
				ek("hortum", u, v, z + 0.8, 6, {"fps": 12.0, "renk": Color(BUZ, 0.85), "hiz": Vector3(0.0, 0.0, 2.0)})
				ek("duman_k", u, v, z + 0.2, 4, {"renk": Color(BUZ, 0.6)})
			"kil_payi":
				ek("kivilcim", u, v, z + 0.9, 2, {"bas": 2, "son": 26, "renk": Color(BUZ, 0.9), "aci": _rng.randf() * TAU})
				ek("parilti", u + 0.4, v, z + 1.5, 3, {"gecikme": 0.05, "renk": BUZ})
				ek("parilti", u - 0.4, v, z + 0.6, 3, {"gecikme": 0.1, "renk": BUZ})
			"kandirma":
				ek("kivilcim_h", u, v, z + 1.0, 3, {"fps": 22.0, "renk": _takim(t, 0.5)})
				for i in 3:
					ek("yildiz", u + _rng.randfn(0.0, 0.35), v - 0.3 * float(i + 1), z + 0.5 + _rng.randf() * 0.9, 2,
							{"gecikme": 0.06 * float(i), "son": 10, "fps": 14.0, "renk": _takim(t, 0.5)})

# Tuzak calisti (etki basladi): kayanin ustunde tur basina efekt
func _tuzak_etkin(e: Dictionary) -> void:
	var u: float = e["u"]
	var v: float = e["v"]
	var tz: KosuTuzak = oyun.parkur.tuzaklar[yari][e["sira"]]
	var r: Rect2 = oyun.parkur.kaya_kutu(yari, tz.kaya, oyun.zaman)
	match tz.tur:
		KosuTuzak.Tur.DUSEN:
			# kaya coker: koselerde toz bulutlari, ortada iri duman; hepsi kayayla birlikte asagi akar
			var i := 0
			for kose in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				ek("duman", kose.x, kose.y, 0.2, 3, {"renk": TOZ, "gecikme": 0.04 * float(i), "hiz": Vector3(0.0, 0.0, -1.2)})
				i += 1
			ek("duman_b", u, v, 0.3, 3, {"renk": Color(TOZ, 0.75), "fps": 14.0, "hiz": Vector3(0.0, 0.0, -2.0)})
			ek("toz", r.position.x, v, 0.1, 5, {"renk": TOZ, "cevir": true})
			ek("toz", r.end.x, v, 0.1, 5, {"renk": TOZ})
		KosuTuzak.Tur.ALEV:
			# tutusma ani: soguk alev caklari (surekli sutun katman_ciz'de durumdan cizilir)
			for j in 3:
				ek("alev_cak", r.position.x + r.size.x * (0.2 + 0.3 * float(j)), v + _rng.randfn(0.0, 0.4), 0.7, 4,
						{"gecikme": 0.04 * float(j), "fps": 24.0})
		KosuTuzak.Tur.RUZGAR:
			# ruzgar patlamasi: kayanin ustunden firlatma yonune savrulan hortumlar + yer halkasi
			ek("sok_halka", u, v, 0.05, 3, {"bas": 12, "ust": false, "ezik": 0.5, "renk": Color(BUZ, 0.8), "fps": 50.0})
			for j in 4:
				var pu := r.position.x + _rng.randf() * r.size.x
				var pv := r.position.y + _rng.randf() * r.size.y
				ek("hortum", pu, pv, 0.6 + _rng.randf() * 0.6, 4, {"gecikme": 0.03 * float(j), "fps": 16.0, "renk": Color(BUZ, 0.8),
						"hiz": Vector3(tz.yon.x * 6.0, tz.yon.y * 6.0, 1.5)})
		KosuTuzak.Tur.KUTUK:
			pass

func _kare(ad: String, k: int) -> Rect2:
	var g: Array = KAGIT[ad]
	return Rect2(float((k % int(g[3])) * int(g[1])), float((k / int(g[3])) * int(g[2])), float(g[1]), float(g[2]))

func _bas(ci: CanvasItem, ad: String, k: int, yer: Vector2, olcek: float, renk: Color, cevir := false, ezik := 1.0, aci := 0.0) -> void:
	var g: Array = KAGIT[ad]
	var fw := float(g[1])
	var fh := float(g[2])
	ci.draw_set_transform(yer.round(), aci, Vector2(olcek * (-1.0 if cevir else 1.0), olcek * ezik))
	var kok := Vector2(floorf(fw * 0.5), floorf(fh * 0.5))
	if g.size() > 7:
		kok = g[7]
	ci.draw_texture_rect_region(_doku[ad], Rect2(-kok.x, -kok.y, fw, fh), _kare(ad, k), renk)

func katman_ciz(ci: CanvasItem, ust: bool) -> void:
	if not _acik():
		return
	var t0 := Time.get_ticks_usec()
	var alan := Rect2(oyun.kam[yari], YARI_BOY).grow(220.0)
	if ust:
		_alevler(ci, alan)
		_kapi(ci, alan)
	for e in _liste:
		if e["ust"] != ust or e["gecikme"] > 0.0:
			continue
		var yer: Vector2 = oyun.dunya_px(e["u"], e["v"], e["z"]) + e["px"]
		if not alan.has_point(yer):
			continue
		var k: int = mini(e["bas"] + int(e["t"] * e["fps"]), int(e["son"]) - 1)
		_bas(ci, e["ad"], k, yer, float(e["o"]), e["renk"], e["cevir"], e["ezik"], e.get("aci", 0.0))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_kare_us += Time.get_ticks_usec() - t0

# Ruh alevi: tuzak etkinken kayanin ustunde soguk yesil-camgobegi alev sutunu (durumdan cizilir;
# sim'in alev alani kaya kutusu, boyu denge.alev_boyu). Ust sira soluk: kosucu ve uyarilar okunur kalsin.
func _alevler(ci: CanvasItem, alan: Rect2) -> void:
	if not _doku.has("alev"):
		return
	var p: KosuParkur = oyun.parkur
	for tz: KosuTuzak in p.tuzaklar[yari]:
		if tz.tur != KosuTuzak.Tur.ALEV or tz.durum != "etkin":
			continue
		var r: Rect2 = p.kaya_kutu(yari, tz.kaya, oyun.zaman)
		if not alan.has_point(oyun.dunya_px(r.get_center().x, r.get_center().y, 0.0)):
			continue
		var ust_z: float = p.kaya_ust(yari, tz.kaya)
		var sure: float = oyun.denge.alev_etki
		var guc: float = clampf(minf(tz.t / 0.12, (sure - tz.t) / 0.2), 0.0, 1.0)     # hizla yukselir, sonda soner
		var nu := maxi(2, int(round(r.size.x / 1.3)))
		var nv := maxi(2, int(round(r.size.y / 1.3)))
		# arkadan one (v buyuk = uzak). Alev dikeyde 2 kat uzatilir (3 x 6: ~2 m; sim alev boyu 1,7 m),
		# tabani kaya ustune oturur; yari saydam: altindaki kosucu ve ASCII uyari okunur kalir.
		for jv in range(nv - 1, -1, -1):
			for ju in nu:
				var fu := r.position.x + r.size.x * (float(ju) + 0.5) / float(nu)
				var fv := r.position.y + r.size.y * (float(jv) + 0.5) / float(nv)
				var kf := int(oyun.anim * 12.0) + ju * 2 + jv * 3
				_bas(ci, "alev", kf % 6, oyun.dunya_px(fu, fv, ust_z) - Vector2(0.0, 66.0), 3.0, Color(1, 1, 1, 0.5 * guc), (ju + jv) % 2 == 0, 2.0)

# Hayata donus kapisi: surekli altin pariltilar (oyundaki tek sicak renk)
func _kapi(ci: CanvasItem, alan: Rect2) -> void:
	if not _doku.has("yildiz"):
		return
	var p: KosuParkur = oyun.parkur
	var u0 := p.serit_u(yari)
	var v0: float = p.bitis_v + 1.5
	if not alan.has_point(oyun.dunya_px(u0, v0, 2.0)):
		return
	for j in 7:
		var faz: float = oyun.anim * 0.9 + float(j) * 0.37
		var tur: float = floorf(faz)
		var f: float = faz - tur
		var h := float(j) * 12.9898 + tur * 78.233
		var du := (fposmod(sin(h) * 43758.5453, 1.0) - 0.5) * 4.6
		var z: float = 0.4 + fposmod(sin(h * 1.7) * 24634.6345, 1.0) * 3.4 + f * 0.5
		var k := int(f * 6.0)
		if k < 6:
			_bas(ci, "yildiz", k, oyun.dunya_px(u0 + du, v0, z), 3.0 if j % 2 == 0 else 2.0, Color(ALTIN.lerp(Color.WHITE, 0.25), 0.9))
