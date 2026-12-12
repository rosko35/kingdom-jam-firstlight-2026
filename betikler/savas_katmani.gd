extends "res://betikler/karakter_katmani.gd"

# Son Savas karakter ve efekt katmani (tek ekran). Alev Diyari'nin karakter_katmani.gd'sini
# genisletir: figur cizimi ve takim halkasi ortak. Burada: otlar, can sarkaci, ritim halkalari,
# kilic izi, buz / hiz efektleri, dunyaya bagli kucuk gostergeler ve renkli ASCII parcaciklar.
# Dag zirvesi (12 Aralik takim karari): ruzgarda dalgalanan bayraklar, savrulan kar, sunak ustunde
# siseler ve hazir iksirde takim renginde isik sutunu, ucurumdan dusus ve ruhun geri getirisi,
# dag olaylari (ruzgar cizgileri, yildirim, yuvarlanan kaya, buz piriltisi).
# Hepsi ince karakter hucresine (HUCRE) oturur; once dolgu sonra harf, bulaniklik yok.

const BUZ := Color("#9af0ff")
const KIVILCIM_R := [Color("#ff4a12"), Color("#ffb13c"), Color("#fff0b4")]
const ALTIN_R := [Color("#a06a10"), Color("#ffd23a"), Color("#fff8d0")]
const BEYAZ_R := [Color("#5a7aa8"), Color("#cfe0ff"), Color("#ffffff")]
const DUMAN_R := [Color("#2a2730"), Color("#6b6572"), Color("#a8a2b2")]
const TOZ_R := [Color("#4a3a30"), Color("#9a8470"), Color("#e8d8c0")]

# Ot sablonlari (yer tutucu; Kaan yeniden cizer). Harf -> renk: ana renk, '|/\\,_' sap, '@O#' parlak.
const OT_SABLON := [
	["  \\*|*/  ", " -*(@)*- ", "  /*|*\\  ", "    |    ", "   \\|/   "],    # kan cicegi
	["  ,&%&,  ", " &%@@%&  ", "  %&&%   ", "  /|\\\\   ", " / | \\   "], # altin kok
	[" \\ ) ( / ", "  \\)|(/  ", "  )\\|/(  ", "   \\|/   ", "   _|_   "], # ruzgar otu
	["    _/Z  ", "   /ZZ/  ", "  <Z@Z>  ", "  /ZZ/   ", "  |/     "],   # simsek yapragi
	["  ^ A ^  ", " /A^A^\\  ", " A^#@#^A ", "/^#####^\\"],              # buz dikeni
	["  .--.   ", " (@ @@)  ", "(@@ @ @) ", "  |  |   ", "  |__|   "],   # ay mantari
]
const SAP_RENGI := [Color("#3a8a3a"), Color("#7a4a20"), Color("#3a8a3a"), Color("#5a7a2a"),
		Color("#5a8ab0"), Color("#9a9aa8")]
# tapinak cani (can sarkacinin agirligi): tunc govde, alt agiz, ortada dil
const CAN_SABLON := ["   _o_   ", "  /===\\  ", " /=====\\ ", " |=====| ", "/=======\\", "'--(@)--'"]
# ruzgar borusu: tunc savas boynuzu, agzi solda (sag taraftaki borular icin aynalanir). '@' agzin ici.
const BORU_SABLON := [
	"  .-==-.         ",
	" /'    '\\__      ",
	"|(  ()  )|=\\___  ",
	" \\.    ./=====\\  ",
	"  '-==-'~~~~~ |) ",
	"             _||_"]
# yuvarlanan kaya
const KAYA_SABLON := [" .##%. ", "#%###%#", "##%#%##", "'#%##%'"]
const SISE_SABLON := [" _|_ ", "(###)", " \\_/ "]
const SIMSEK_R := [Color("#8a7a30"), Color("#fff07a"), Color("#ffffff")]
const KAR_R := [Color("#6a7a90"), Color("#d8e4f2"), Color("#ffffff")]
const TAS_R := [Color("#2a2e36"), Color("#6c7480"), Color("#b0b8c4")]
const BUZ_R := [Color("#2a6088"), Color("#9ad8f6"), Color("#f0fcff")]
const KAYA_UYARI := Color("#ffa048")
const BORU_KAIDE := 0.4          # son_savas.gd BORU_KAIDE ile ayni

var _pq: Array = []              # renkli parcaciklar
# Hizli tempo taslagi (12 Aralik): kilic izi (namlunun gercek yolu), atilma art-goruntusu,
# pozlar arasi kisa gecis, sok dalgalari ve kayan yazilar.
var _iz_nokta := [[], []]        # takim -> [{kok, uc, z (oyun zamani), tur, seri}]
var _iz_seri := [0, 0]
var _iz_son_saldiri := ["", ""]
var _hayaletler := [[], []]      # takim -> [{segs, u, v, yon, z}]
var _son_hayalet := [-9.0, -9.0]
var _son_ornek := [-9.0, -9.0]   # bu oyun zamaninda ornek alindi mi
var _son_segs := [[], []]        # son cizilen poz (gecis icin)
var _gecis_kaynak := [[], []]
var _gecis_bas := [-9.0, -9.0]
var _son_poz := ["", ""]
var _dalgalar: Array = []        # {u, v, z0 (oyun zamani), omur, r0, r1, renk, harf}
var _sv_yazilar: Array = []         # {metin, u, v, z, z0, omur, renk}

func _process(dt: float) -> void:
	if oyun == null or oyun.arena == null:
		return
	if not oyun.ekran_dondur:
		var odt := minf(dt, 1.0 / 20.0)
		if oyun.simule_edildi:
			odt *= oyun.zaman_olcegi
		else:
			odt = 0.0 if oyun.duraklatildi else odt
		_parca_guncelle(odt)
	queue_redraw()

func temizle() -> void:
	_pq.clear()
	_parcalar.clear()
	_iz_nokta = [[], []]
	_hayaletler = [[], []]
	_son_segs = [[], []]
	_gecis_kaynak = [[], []]
	_son_poz = ["", ""]
	_dalgalar.clear()
	_sv_yazilar.clear()

# --- parcaciklar ---

func _pe(u: float, v: float, z: float, hiz: Vector3, omur: float, harfler: Array, renkler: Array,
		agir := false) -> void:
	if _pq.size() > 700:
		return
	_pq.append({"u": u, "v": v, "z": z, "h": hiz, "t": 0.0, "omur": omur, "g": harfler, "r": renkler, "agir": agir})

func _patlama(u: float, v: float, z: float, n: int, hiz: float, omur: float, harfler: Array,
		renkler: Array, yukari := 1.5, agir := true) -> void:
	for i in n:
		var ac := TAU * (float(i) + _rng.randf() * 0.5) / float(n)
		var hz := hiz * (0.6 + _rng.randf() * 0.6)
		_pe(u, v, z, Vector3(cos(ac) * hz, sin(ac) * hz, yukari * (0.5 + _rng.randf())), omur * (0.7 + _rng.randf() * 0.5),
				harfler, renkler, agir)

static func _renk3(c: Color) -> Array:
	return [c.darkened(0.6), c, c.lerp(Color.WHITE, 0.6)]

func _parca_guncelle(dt: float) -> void:
	var kalan := []
	for q in _pq:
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
	_pq = kalan
	if dt <= 0.0:
		return
	_olaylar()
	_surekli(dt)

func _olaylar() -> void:
	var KV := [".", "'", "+", "*", "#"]
	for o in oyun.efekt_olaylari:
		var u: float = o["u"]
		var v: float = o["v"]
		match o["tur"]:
			"karistirma":
				# muhurleme: kilic sunaktaki runa iner; isabette takim renginde run kivilcimi, iskada tas kirintisi
				var k: Kazan = oyun.arena.kazanlar[o["takim"]]
				if o["isabet"]:
					var trk: Color = Figur.TAKIM_RENGI[o["takim"]]
					_patlama(u, v, oyun.denge.kazan_boyu + 0.1, 16, 2.6, 0.5, ["*", "+", "."],
							_renk3(trk.lerp(Color.WHITE, 0.35)), 1.2, false)
					_dalga(u, v, 0.3, 1.1, 0.25, trk.lerp(Color.WHITE, 0.4), "*")
				else:
					_patlama(u, v, oyun.denge.kazan_boyu + 0.1, 6, 1.0, 0.45, ["x", "."], TAS_R, 0.6, false)
				k.kaynama_gorsel = maxf(k.kaynama_gorsel, 0.0)
			"ot_alindi":
				_patlama(u, v, 0.3, 14, 1.6, 0.6, ["+", "*", "."], _renk3(Ot.RENKLER[o["cesit"]]), 2.0, false)
			"ot_atildi":
				_patlama(u, v, oyun.denge.kazan_boyu + 0.05, 18, 2.2, 0.55, ["o", "*", "."],
						_renk3(Ot.RENKLER[o["cesit"]]), 2.6)
			"kaynama":
				# runler iksiri isler: sunaktan yukselen run harfleri
				_patlama(u, v, oyun.denge.kazan_boyu, 12, 1.0, 0.8, ["+", "x", "*", "."],
						_renk3(Kazan.IKSIR_RENKLERI[o["iksir"]]), 1.6, false)
			"iksir_hazir":
				for i in 26:
					_pe(u + _rng.randfn(0.0, 0.25), v + _rng.randfn(0.0, 0.25), oyun.denge.kazan_boyu,
							Vector3(_rng.randfn(0.0, 0.3), _rng.randfn(0.0, 0.3), 2.5 + _rng.randf() * 2.0), 0.9,
							["*", "+", "o", "."], _renk3(Kazan.IKSIR_RENKLERI[o["iksir"]]))
			"puf":
				_patlama(u, v, o.get("z", 1.0), 7, 0.7, 0.55, [".", "~", "-"], DUMAN_R, 0.4, false)
			"isabet":
				var rk: Array = ALTIN_R if o.get("guclu", false) else KIVILCIM_R
				var agir: bool = o.get("agir", false)
				var bag: bool = o.get("bag", false)
				if bag:
					rk = _renk3(Figur.TAKIM_RENGI[o.get("takim", 0)])
				_patlama(u, v, 1.2, 30 if agir else 18, 4.2 if agir else 3.2, 0.45, KV, rk, 2.4)
				_patlama(u, v, 0.1, 14 if agir else 8, 2.2 if agir else 1.6, 0.4, ["%", "*", ":"], TOZ_R, 0.4, false)
				# yonlu kivilcim: darbenin gittigi yone dar bir koni
				var dy: Vector2 = o.get("yon", Vector2.ZERO)
				if dy.length() > 0.001:
					dy = dy.normalized()
					var n_y := 26 if agir else 14
					for i in n_y:
						var sap := _rng.randfn(0.0, 0.35)
						var yy := dy.rotated(sap)
						var hz := (5.0 if agir else 3.6) * (0.6 + _rng.randf() * 0.8)
						_pe(u - dy.x * 0.3, v - dy.y * 0.3, 1.0 + _rng.randf() * 0.5, Vector3(yy.x * hz, yy.y * hz, 1.0 + _rng.randf() * 1.5),
								0.3 + _rng.randf() * 0.15, ["-", "=", "*", "'"], rk, true)
				if agir:
					_dalga(u, v, 0.4, 1.6 if not bag else 2.4, 0.28, rk[1], "")
			"parry":
				_patlama(u, v, 1.3, 14, 2.8, 0.35, ["+", "*", "'"], BEYAZ_R, 1.8)
			"mukemmel_parry":
				_dalga(u, v, 0.3, 2.2, 0.3, Color("#ffd23a"), "@")
				_yazi_ekle("MUKEMMEL!", u, v, Color("#ffd23a"), 0.6)
				_patlama(u, v, 1.3, 32, 4.5, 0.55, ["*", "#", "@", "+"], ALTIN_R, 2.6)
				for i in 28:
					var ac := TAU * float(i) / 28.0
					_pe(u, v, 1.3, Vector3(cos(ac) * 6.0, sin(ac) * 6.0, 0.0), 0.5, ["@", "O", "o"], BEYAZ_R)
			"parry_durus":
				pass
			"savurus":
				var s3: SavasSovalye = oyun.sovalyeler[o["takim"]]
				match s3.saldiri_tur:
					"agir":
						# inis: kilicin ucunun yere degdigi yerde toz ve kucuk sok dalgasi
						var f3 := s3.ileri()
						var yer := Vector2(u, v) + f3 * 1.5
						_patlama(yer.x, yer.y, 0.05, 16, 2.6, 0.4, ["%", "*", ":", "."], TOZ_R, 0.6, false)
						_dalga(yer.x, yer.y, 0.2, 1.3, 0.25, Color("#ffb13c"), "")
					"bag":
						var tr3: Color = Figur.TAKIM_RENGI[o["takim"]]
						_dalga(u, v, 0.5, oyun.denge.bag_yaricap, 0.25, tr3.lerp(Color.WHITE, 0.3), "@")
						_dalga(u, v, 0.3, oyun.denge.bag_yaricap * 0.75, 0.32, tr3, "")
						for i in 36:
							var ac4 := TAU * float(i) / 36.0
							_pe(u + cos(ac4) * 0.6, v + sin(ac4) * 0.6, 0.8, Vector3(cos(ac4) * 9.0, sin(ac4) * 9.0, 0.4), 0.3,
									["@", "*", "+", "."], _renk3(tr3))
			"atilma":
				var dy2: Vector2 = o.get("yon", Vector2.ZERO)
				_patlama(u, v, 0.05, 10, 1.8, 0.4, ["%", "*", ":", "."], TOZ_R, 0.5, false)
				for i in 8:
					_pe(u + _rng.randfn(0.0, 0.2), v + _rng.randfn(0.0, 0.2), 0.3 + _rng.randf() * 1.6,
							Vector3(-dy2.x * 6.0, -dy2.y * 6.0, 0.0), 0.18, ["-", "="], BEYAZ_R)
			"yuk_hazir":
				var s4: SavasSovalye = oyun.sovalyeler[o["takim"]]
				var e4 := -s4.ileri() * 0.3
				_patlama(u + e4.x, v + e4.y, 2.2 * oyun.denge.figur_olcegi * 0.9, 14, 2.4, 0.3, ["*", "#", "+"],
						[Color("#7a2206"), Color("#ffb13c"), Color("#fff4c0")], 0.5, false)
				_dalga(u, v, 0.2, 0.9, 0.2, Color("#ffb13c"), "*")
			"parry_kirildi":
				_patlama(u, v, 1.3, 26, 4.0, 0.45, ["#", "0", "O", "*"], _renk3(Figur.TAKIM_RENGI[o["takim"]]), 2.4)
				_patlama(u, v, 1.3, 18, 3.4, 0.4, KV, KIVILCIM_R, 2.0)
				_dalga(u, v, 0.3, 1.8, 0.28, Color("#ffb13c"), "")
				_yazi_ekle("PARRY KIRILDI!", u, v, Color("#ffb13c"), 0.8)
			"yuk_bozuldu":
				_yazi_ekle("YUK BOZULDU", u, v, Color("#c8bcb4"), 0.6)
			"bag_basladi":
				var tr5: Color = Figur.TAKIM_RENGI[o["takim"]]
				var ru: float = o["ru"]
				var rv: float = o["rv"]
				for i in 18:
					var k5 := float(i) / 18.0
					_pe(lerpf(ru, u, k5), lerpf(rv, v, k5), lerpf(o["rz"], 1.4, k5), Vector3(0.0, 0.0, 0.6), 0.3 + k5 * 0.25,
							["@", "*", "+"], _renk3(tr5))
				_dalga(u, v, 1.4, 0.4, 0.3, tr5.lerp(Color.WHITE, 0.4), "*")
				_yazi_ekle("BAG!", u, v, tr5.lerp(Color.WHITE, 0.4), 0.6)
			"bag_uzak":
				_yazi_ekle("RUH UZAKTA", u, v, Color("#b0a8b8"), 0.6)
			"bag_doldu":
				var tr6: Color = Figur.TAKIM_RENGI[o["takim"]]
				_dalga(u, v, 0.3, 1.4, 0.35, tr6.lerp(Color.WHITE, 0.4), "*")
			"iksir":
				var c: Color = Kazan.IKSIR_RENKLERI[o["iksir"]]
				for i in 30:
					var ac2 := TAU * float(i) / 30.0
					_pe(u + cos(ac2) * 0.55, v + sin(ac2) * 0.55, 0.1 + _rng.randf() * 0.6,
							Vector3(cos(ac2) * 0.3, sin(ac2) * 0.3, 2.0 + _rng.randf() * 1.5), 0.9,
							["+", "*", "o", "."], _renk3(c))
				# ruhtan hedefe akan iz
				var ru: float = o["ru"]
				var rv: float = o["rv"]
				for i in 12:
					var k2 := float(i) / 12.0
					_pe(lerpf(ru, u, k2), lerpf(rv, v, k2), lerpf(o["rz"], 1.2, k2), Vector3(0.0, 0.0, 0.4),
							0.35 + k2 * 0.3, ["*", "+"], _renk3(c))
			"nesne_etkin":
				var n: ArenaNesnesi = o["nesne"]
				match n.tur:
					ArenaNesnesi.Tur.KOVAN:
						# ruzgar borusu: agizdan seride savrulan kar ve ruzgar cizgileri
						for i in 22:
							var yy: Vector2 = n.yon.rotated(_rng.randfn(0.0, 0.18))
							var hz := 7.0 + _rng.randf() * 5.0
							_pe(n.u + n.yon.x * 0.5, n.v + n.yon.y * 0.5, 0.4 + _rng.randf() * 0.8,
									Vector3(yy.x * hz, yy.y * hz, 0.2), 0.45, ["-", "=", "~", "."], KAR_R)
					ArenaNesnesi.Tur.DIKEN:
						_patlama(n.u, n.v, 0.2, 16, 2.0, 0.35, ["^", "A", "'"], BUZ_R, 2.4)
					ArenaNesnesi.Tur.SARKAC:
						var a: Vector2 = n.agirlik()
						_dalga(a.x, a.y, 0.4, 1.6, 0.35, Color("#e8c878"), "")
						_patlama(a.x, a.y, 0.9, 10, 1.6, 0.4, ["*", "'", "."], ALTIN_R, 1.0)
			"nesne_isabet":
				_patlama(u, v, 1.0, 20, 3.0, 0.5, KV, BEYAZ_R, 2.0)
				_patlama(u, v, 0.1, 10, 2.0, 0.45, ["*", "'", ":"], KAR_R, 0.5, false)
			"dusme":
				# ucurumdan dusus: kenarda kar ve tas kirintisi, takim renginde uyari halkasi
				var trd: Color = Figur.TAKIM_RENGI[o["takim"]]
				_patlama(u, v, 0.1, 18, 2.4, 0.6, ["*", "'", "."], KAR_R, 1.5)
				_patlama(u, v, 0.05, 10, 1.6, 0.6, ["#", "%", "."], TAS_R, 0.8)
				_yazi_ekle("UCURUM! -%d" % int(oyun.denge.dusme_hasari), u, v, trd.lerp(Color.WHITE, 0.5), 0.9)
			"inis":
				# ruh sovalyeyi geri getirdi: takim renginde inis halkasi ve kar pufu
				var tri: Color = Figur.TAKIM_RENGI[o["takim"]]
				_dalga(u, v, 0.2, 1.6, 0.35, tri.lerp(Color.WHITE, 0.4), "@")
				_patlama(u, v, 0.05, 14, 1.8, 0.45, ["*", "'", "."], KAR_R, 0.6, false)
				for i in 16:
					_pe(u + _rng.randfn(0.0, 0.25), v + _rng.randfn(0.0, 0.25), 0.1 + _rng.randf() * 1.6,
							Vector3(0.0, 0.0, 2.0 + _rng.randf()), 0.5, ["@", "*", "+"], _renk3(tri))
			"olay_uyari":
				var ou: DagOlaylari.Olay = o["olay"]
				match ou.tur:
					"ruzgar":
						_yazi_ekle("RUZGAR GELIYOR", 0.0, 0.0, Color("#d8e8f8"), 1.0)
					"yildirim":
						_yazi_ekle("YILDIRIM!", ou.p.x, ou.p.y, Color("#fff07a"), 1.0)
					"kaya":
						var kp: Vector2 = oyun.arena.sinira_kis(ou.bas.lerp(ou.son, 0.32), 0.8)
						_yazi_ekle("KAYA!", kp.x, kp.y, KAYA_UYARI, 1.0)
					"buz":
						_yazi_ekle("BUZ", ou.p.x, ou.p.y, Color("#9ad8f6"), 1.0)
			"olay_etkin":
				var oe: DagOlaylari.Olay = o["olay"]
				match oe.tur:
					"yildirim":
						_dalga(oe.p.x, oe.p.y, 0.3, oyun.denge.yildirim_yaricapi + 0.6, 0.3, Color("#fff07a"), "*")
						_patlama(oe.p.x, oe.p.y, 0.2, 26, 4.0, 0.45, ["*", "#", "+", "'"], SIMSEK_R, 3.0)
						_patlama(oe.p.x, oe.p.y, 0.05, 12, 2.0, 0.6, ["#", "%", "."], TAS_R, 0.6, false)
					"buz":
						_patlama(oe.p.x, oe.p.y, 0.1, 20, 2.6, 0.5, ["*", "'", "+"], BUZ_R, 1.2, false)
			"olay_isabet":
				var oi: DagOlaylari.Olay = o["olay"]
				match oi.tur:
					"yildirim":
						_patlama(u, v, 1.0, 20, 3.4, 0.4, ["*", "#", "'"], SIMSEK_R, 2.0)
						_yazi_ekle("CARPILDI!", u, v, Color("#fff07a"), 0.8)
					"kaya":
						_patlama(u, v, 0.8, 20, 3.4, 0.45, ["#", "%", "*", "."], TAS_R, 2.2)
						_yazi_ekle("KAYA!", u, v, KAYA_UYARI, 0.7)
			"son_vurus":
				_patlama(u, v, 1.1, 40, 4.0, 0.9, ["*", "#", "@", "+", "."], ALTIN_R, 3.0)
				for i in 24:
					var ac3 := TAU * float(i) / 24.0
					_pe(u, v, 0.05, Vector3(cos(ac3) * 3.5, sin(ac3) * 3.5, 0.2), 0.6, ["%", "*", ":"], TOZ_R)

func _surekli(dt: float) -> void:
	var d: SavasDenge = oyun.denge
	var esinti := ruzgar_vektoru()
	# savrulan kar: kameranin gordugu alanin cevresinde, ruzgarla akar
	var kar_hiz := 10.0 + 22.0 * clampf(esinti.length() / maxf(d.ruzgar_hizi, 0.001), 0.0, 1.0)
	for i in int(kar_hiz * dt) + (1 if _rng.randf() < fposmod(kar_hiz * dt, 1.0) else 0):
		var ac := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 13.0
		var akis := esinti * 1.6
		_pe(cos(ac) * r, sin(ac) * r, 2.5 + _rng.randf() * 2.0,
				Vector3(akis.x + _rng.randfn(0.0, 0.3), akis.y + _rng.randfn(0.0, 0.3), -1.1 - _rng.randf() * 0.6), 2.2,
				["'", ".", ".", "."], KAR_R)
	# sunaklar: iksir islenirken runlerden yukselen harfler; hazir iksirde takim renginde isik sutunu
	for k in oyun.arena.kazanlar:
		var tr: Color = Figur.TAKIM_RENGI[k.takim]
		if k.kaynama_gorsel > 0.05 and _rng.randf() < dt * 24.0 * k.kaynama_gorsel:
			var c := tr
			for i in 3:
				if k.kaynayan[i] > 0.0:
					c = Kazan.IKSIR_RENKLERI[i]
			_pe(k.u + _rng.randfn(0.0, 0.3), k.v + _rng.randfn(0.0, 0.3), d.kazan_boyu,
					Vector3(0.0, 0.0, 1.0 + _rng.randf()), 0.6, ["+", "x", "*", "."], _renk3(c))
		if k.hazir_sayisi() > 0 and _rng.randf() < dt * (10.0 + 8.0 * k.hazir_sayisi()):
			_pe(k.u + _rng.randfn(0.0, 0.18), k.v + _rng.randfn(0.0, 0.18), d.kazan_boyu + 0.2,
					Vector3(0.0, 0.0, 2.2 + _rng.randf()), 0.9, ["|", "!", "'", "."], _renk3(tr.lerp(Color.WHITE, 0.3)))
	# esen ruzgar borusu: seritte akan kar
	for n in oyun.arena.nesneler:
		if n.tur == ArenaNesnesi.Tur.KOVAN and n.durum == "etkin" and _rng.randf() < dt * 40.0:
			var yan := Vector2(-n.yon.y, n.yon.x) * _rng.randfn(0.0, d.kovan_serit_eni * 0.3)
			_pe(n.u + n.yon.x * 0.6 + yan.x, n.v + n.yon.y * 0.6 + yan.y, 0.3 + _rng.randf() * 1.0,
					Vector3(n.yon.x * 10.0, n.yon.y * 10.0, 0.0), 0.5, ["-", "=", "~"], KAR_R)
	# dag olaylari
	if oyun.olaylar != null and (oyun.faz == "duello" or oyun.faz == "son_vurus"):
		for o: DagOlaylari.Olay in oyun.olaylar.olaylar:
			match o.tur:
				"ruzgar":
					# uyarida seyrek, eserken yogun ruzgar cizgileri (yonu okunur)
					var yog := 30.0 if o.durum == "etkin" else 8.0
					if _rng.randf() < dt * yog:
						var ac2 := _rng.randf() * TAU
						var r2 := sqrt(_rng.randf()) * 11.0
						var hz2 := 9.0 if o.durum == "etkin" else 5.0
						_pe(cos(ac2) * r2 - o.yon.x * 3.0, sin(ac2) * r2 - o.yon.y * 3.0, 0.4 + _rng.randf() * 2.2,
								Vector3(o.yon.x * hz2, o.yon.y * hz2, 0.0), 0.7, ["-", "=", "~", "-"],
								[Color("#506070"), Color("#d8e8f8"), Color("#ffffff")])
				"kaya":
					if o.durum == "etkin" and _rng.randf() < dt * 50.0:
						var kp: Vector2 = o.kaya_yeri(d)
						_pe(kp.x + _rng.randfn(0.0, 0.3), kp.y + _rng.randfn(0.0, 0.3), 0.1,
								Vector3(-o.yon.x * 1.5 + _rng.randfn(0.0, 0.6), -o.yon.y * 1.5 + _rng.randfn(0.0, 0.6), 1.2),
								0.45, ["*", "'", "%", "."], KAR_R)
				"buz":
					if o.durum == "etkin" and _rng.randf() < dt * 6.0:
						var ac3 := _rng.randf() * TAU
						var r3 := sqrt(_rng.randf()) * d.buz_yaricapi
						_pe(o.p.x + cos(ac3) * r3, o.p.y + sin(ac3) * r3, 0.3, Vector3(0.0, 0.0, 0.3), 0.4,
								["+", "*", "."], BUZ_R)
	for t in 2:
		var s: SavasSovalye = oyun.sovalyeler[t]
		# kosu tozu
		if (s.durum == "kosu" or s.durum == "hizli_kosu") and _rng.randf() < dt * 18.0:
			_pe(s.u + _rng.randfn(0.0, 0.15), s.v + _rng.randfn(0.0, 0.15), 0.05,
					Vector3(-cos(s.yon) * 0.8, -sin(s.yon) * 0.8, 0.4), 0.35, ["%", "*", ":", "."], TOZ_R)
		# dondurma: buz kirintilari
		if s.donma_kalan > 0.0 and _rng.randf() < dt * 20.0:
			_pe(s.u + _rng.randfn(0.0, 0.3), s.v + _rng.randfn(0.0, 0.3), 0.3 + _rng.randf() * 1.8,
					Vector3(0.0, 0.0, -0.6), 0.6, ["*", "+", "."], _renk3(BUZ))
		# buzda kayan sovalye: ayak altinda buz kirintisi
		if s.buzda and s.kayma_v.length() > 1.0 and _rng.randf() < dt * 20.0:
			_pe(s.u + _rng.randfn(0.0, 0.15), s.v + _rng.randfn(0.0, 0.15), 0.05,
					Vector3(-s.kayma_v.x * 0.3, -s.kayma_v.y * 0.3, 0.5), 0.35, ["*", "'", "."], BUZ_R)
		# geri getirilirken: ruhla birlikte takim renginde iz
		if s.dusuyor() and s.dusus_t >= d.dusme_suresi and _rng.randf() < dt * 50.0:
			_pe(s.u + _rng.randfn(0.0, 0.2), s.v + _rng.randfn(0.0, 0.2), maxf(0.3, s.z + 1.0),
					Vector3(0.0, 0.0, 0.5), 0.4, ["@", "*", "+", "."], _renk3(Figur.TAKIM_RENGI[t]))
		# atilma: arkasinda toz izi
		if s.atiliyor() and _rng.randf() < dt * 60.0:
			_pe(s.u + _rng.randfn(0.0, 0.12), s.v + _rng.randfn(0.0, 0.12), 0.05,
					Vector3(-s.atilma_yon.x * 1.2 + _rng.randfn(0.0, 0.4), -s.atilma_yon.y * 1.2 + _rng.randfn(0.0, 0.4), 0.5),
					0.45, ["%", "*", ":", "."], TOZ_R)
		# agir yukleme: cevreden kilica toplanan parcaciklar (dolunca daha cok ve beyaz-sicak)
		if s.durum == "agir_yuk":
			var hazir := s.yuk_orani >= 1.0
			if _rng.randf() < dt * (34.0 if hazir else 22.0):
				var ac := _rng.randf() * TAU
				var rr := 1.1 + _rng.randf() * 0.5
				var bas := Vector3(s.u + cos(ac) * rr, s.v + sin(ac) * rr, 0.3 + _rng.randf() * 1.5)
				var geri := -s.ileri() * 0.3
				var hedef := Vector3(s.u + geri.x, s.v + geri.y, 2.2 * d.figur_olcegi * 0.9)
				_pe(bas.x, bas.y, bas.z, (hedef - bas) / 0.28, 0.28, [".", "+", "*", "#"],
						[Color("#7a2206"), Color("#ff9a2a"), Color("#fff4c0")] if hazir else KIVILCIM_R)
		# bag hamlesi hazirligi: takim renginde ruhtan sovalyeye akan sarmal
		if s.saldiri_tur == "bag" and s.saldiri == "hazirlik" and _rng.randf() < dt * 60.0:
			var ac2: float = oyun.zaman * 14.0 + _rng.randf() * 0.6
			var rr2 := 0.5 + _rng.randf() * 0.7
			_pe(s.u + cos(ac2) * rr2, s.v + sin(ac2) * rr2, 0.2 + _rng.randf() * 2.0,
					Vector3(-cos(ac2) * rr2 * 3.0, -sin(ac2) * rr2 * 3.0, 0.8), 0.3, ["@", "*", "+"],
					_renk3(Figur.TAKIM_RENGI[t]))

# --- cizim ---

# Soguk gun isigi: her yerde ayni; yildirim parlamasinda kisa sure beyazlasir.
func _isik(_u: float, _v: float) -> float:
	var p := 0.0
	if oyun.olaylar != null:
		p = oyun.olaylar.parlama / maxf(oyun.denge.yildirim_parlama, 0.001)
	return 1.05 + 0.8 * p

# Gunes ekranin sol ustunden gelir (golgelendiricideki GUNES ile ayni yon).
func _isik_yonu(_wu: float, _wv: float, _wz: float, _kok: Vector2, _tutustu: bool) -> Vector2:
	return Vector2(-1.0, -0.3).normalized()

# Ruzgar: hafif surekli esinti + esen dag ruzgari (bayraklar, kar)
func ruzgar_vektoru() -> Vector2:
	var w: Vector2 = oyun.denge.hafif_esinti
	if oyun.olaylar != null and (oyun.faz == "duello" or oyun.faz == "son_vurus"):
		w += oyun.olaylar.ruzgar()
	return w

func _ciz() -> void:
	if oyun == null or oyun.arena == null:
		return
	_ol = oyun.olcek
	_kp = oyun.kam_px

	_parcalari_ciz(false)
	_dalgalari_ciz()
	if oyun.faz == "duello":
		for t in 2:
			_bag_cizgisi_savas(t)
	if oyun.faz == "iksir" or oyun.faz == "geri_sayim":
		for t in 2:
			_ritim_halkasi(oyun.arena.kazanlar[t], t)
	# derinlige gore sirali: ekranda asagida duran (u - v buyuk) one gelir
	var liste := []
	for t in 2:
		var s: SavasSovalye = oyun.sovalyeler[t]
		liste.append({"tur": "sovalye", "n": s, "d": s.u - s.v})
		var r: SavasRuh = oyun.ruhlar[t]
		liste.append({"tur": "ruh", "n": r, "d": r.u - r.v - 0.05})
	var ot_gorunur: bool = oyun.faz == "geri_sayim" or oyun.faz == "iksir" or oyun.faz == "gecis"
	for o in (oyun.arena.otlar if ot_gorunur else []):
		if o.aktif:
			liste.append({"tur": "ot", "n": o, "d": o.u - o.v})
	for n in oyun.arena.nesneler:
		if n.tur == ArenaNesnesi.Tur.SARKAC:
			var a: Vector2 = n.agirlik()
			liste.append({"tur": "agirlik", "n": n, "d": a.x - a.y})
		elif n.tur == ArenaNesnesi.Tur.KOVAN:
			liste.append({"tur": "boru", "n": n, "d": n.u - n.v})
	var bd: Array = oyun.denge.bayrak_direkleri
	for i in bd.size():
		var b: Vector3 = bd[i]
		liste.append({"tur": "bayrak", "n": i, "d": b.x - b.y})
	if oyun.olaylar != null and (oyun.faz == "duello" or oyun.faz == "son_vurus"):
		for o: DagOlaylari.Olay in oyun.olaylar.etkin_olaylar("kaya"):
			var kp: Vector2 = o.kaya_yeri(oyun.denge)
			liste.append({"tur": "kaya", "n": o, "d": kp.x - kp.y})
	liste.sort_custom(func(x, y): return x["d"] < y["d"])
	for f in liste:
		match f["tur"]:
			"sovalye":
				var s: SavasSovalye = f["n"]
				_sovalye_ciz(s)
			"ruh":
				var r: SavasRuh = f["n"]
				_figur(Figur.ruh(r), r.u, r.v, r.z, r.yon, r.takim, r, false)
			"ot":
				_ot_ciz(f["n"])
			"agirlik":
				_sarkac_ciz(f["n"])
			"bayrak":
				_bayrak_ciz(f["n"])
			"boru":
				_boru_ciz(f["n"])
			"kaya":
				_kaya_ciz(f["n"])
	_parcalari_ciz(true)
	_ruzgar_cizgileri()
	_yildirim_ciz()
	for t in 2:
		_sersem_yildizlari(oyun.sovalyeler[t])
	# dunyaya bagli kucuk gostergeler (figurlerin ustunde)
	for t in 2:
		_ruh_yuku(oyun.ruhlar[t], t)
		if oyun.faz == "duello" or oyun.faz == "son_vurus":
			_can_cubugu(oyun.sovalyeler[t], t)
			_bag_cubugu(oyun.sovalyeler[t], t)
		if oyun.faz == "iksir" or oyun.faz == "gecis" or oyun.faz == "geri_sayim":
			_kazan_iksirleri(oyun.arena.kazanlar[t])
	if oyun.faz == "duello":
		for n in oyun.arena.nesneler:
			_nesne_etiketi(n)
	_sv_yazilari_ciz()

func _hucre(e: Vector2) -> Vector2:
	return Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE

func _harf(yer: Vector2, harf: String, c: Color, dolgu: Color) -> void:
	draw_rect(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), dolgu)
	if harf != " ":
		draw_char(yazi, yer + Vector2(0.2, _taban), harf, BOY, c)

func _parcalari_ciz(ust: bool) -> void:
	for q in _pq:
		var yas: float = clampf(q["t"] / q["omur"], 0.0, 1.0)
		# ust katman: havadaki parcaciklar; alt: yerdekiler (toz, lav kabarcigi)
		if (q["z"] > 0.25) != ust:
			continue
		var g: Array = q["g"]
		var r: Array = q["r"]
		var c: Color = (r[2] as Color).lerp(r[1], yas).lerp(r[0], yas * yas)
		c.a = 1.0 - yas * yas
		var harf: String = g[clampi(int(yas * g.size()), 0, g.size() - 1)]
		var dolgu := Color(c.r * 0.35, c.g * 0.35, c.b * 0.35, c.a * 0.85)
		var h := _hucre(ekran(q["u"], q["v"], q["z"]))
		var obek := 2 if yas < 0.45 else 1
		for oy in obek:
			for ox in obek:
				_harf(h + Vector2(ox, oy) * HUCRE, harf, c, dolgu)

# Sablon (satir dizisi) bir ekran noktasina ortalanmis, alt kenari orada.
# buyut = 2: her sablon harfi 2x2 ince hucre (hucre kucuk kalir, cizim buyur).
# anahtar verilirse harf renkleri bir kez hesaplanip saklanir (renk_f sabitse; hiz icin).
var _sablon_onbellek := {}
var _halka_onbellek := {}

func _sablon(satirlar: Array, alt_orta: Vector2, renk_f: Callable, kayma := Vector2.ZERO, buyut := 1,
		anahtar := "") -> void:
	var hucreler: Array
	if anahtar != "" and _sablon_onbellek.has(anahtar):
		hucreler = _sablon_onbellek[anahtar]
	else:
		hucreler = []
		var en := 0
		for s in satirlar:
			en = maxi(en, (s as String).length())
		hucreler.append(Vector2i(en, satirlar.size()))
		for y in satirlar.size():
			var satir: String = satirlar[y]
			for x in satir.length():
				var ch := satir[x]
				if ch == " ":
					continue
				var c: Color = renk_f.call(ch)
				hucreler.append([Vector2(x, y), ch, c, Color(c.r * 0.3, c.g * 0.3, c.b * 0.3, 1.0)])
		if anahtar != "":
			_sablon_onbellek[anahtar] = hucreler
	var boyut: Vector2i = hucreler[0]
	var bas := _hucre(alt_orta + kayma) - Vector2(floori(boyut.x * buyut / 2.0), boyut.y * buyut) * HUCRE
	var blok := HUCRE * buyut + Vector2(0.4, 0.4)
	for i in range(1, hucreler.size()):
		var h: Array = hucreler[i]
		var yer: Vector2 = bas + (h[0] as Vector2) * buyut * HUCRE
		# dolgu: blok basina tek dikdortgen; harf her ince hucreye ayri
		draw_rect(Rect2(yer, blok), h[3])
		for by in buyut:
			for bx in buyut:
				draw_char(yazi, yer + Vector2(bx, by) * HUCRE + Vector2(0.2, _taban), h[1], BOY, h[2])

func _ot_ciz(o: Ot) -> void:
	var ana: Color = Ot.RENKLER[o.cesit]
	var sap: Color = SAP_RENGI[o.cesit]
	# yerde otun renginde halka: uzaktan bile secilsin
	var nabiz := 0.75 + 0.25 * sin(o.faz * 3.0)
	_halka(o.u, o.v, 0.0, 0.55, ana.lerp(Color.WHITE, 0.15) * Color(1, 1, 1, nabiz), "", true)
	var alt := ekran(o.u, o.v, 0.0) + Vector2(0.0, HUCRE.y * 0.5)
	var sal := Vector2(roundf(sin(o.faz * 1.7) * 0.6) * HUCRE.x, 0.0) if o.cesit == 2 else Vector2.ZERO
	var rf := func(ch: String) -> Color:
		if ch in ["|", "/", "\\", ",", "_", "(", ")", "<", ">", "-", "'", "."]:
			return sap.lerp(ana, 0.25)
		if ch in ["@", "O", "#"]:
			return ana.lerp(Color.WHITE, 0.45)
		return ana
	_sablon(OT_SABLON[o.cesit], alt, rf, sal * 2.0, 2, "ot%d" % o.cesit)

# Yerde (z yuksekliginde) bir dunya cemberi: hucre hucre, harf egime gore.
func _halka(wu: float, wv: float, z: float, r: float, renk: Color, harf_zorla := "", sakla := false) -> void:
	# sakla: sabit halkalarin hucreleri (kamera ve olcek degismedikce) bir kez hesaplanir
	var anahtar := ""
	if sakla:
		anahtar = "%.3f|%.3f|%.3f|%.3f|%.2f|%.1f|%.1f|%s" % [wu, wv, z, r, _ol, _kp.x, _kp.y, harf_zorla]
		if _halka_onbellek.has(anahtar):
			var dd := Color(renk.r * 0.35, renk.g * 0.35, renk.b * 0.35, renk.a)
			for hc in _halka_onbellek[anahtar]:
				_harf(hc[0], hc[1], renk, dd)
			return
		if _halka_onbellek.size() > 64:
			_halka_onbellek.clear()
	var kayit := []
	# Ekrandaki elips cevresi ~ 4.9 r*olcek px; hucre eni 3.2 px -> r*olcek*1.75 ornek bosluksuz kalir.
	# Ardisik ornekler cogu zaman ayni hucreye duser: sozluk yerine onceki hucreyle karsilastir.
	var n := maxi(24, int(r * _ol * 1.75))
	var dolgu := Color(renk.r * 0.35, renk.g * 0.35, renk.b * 0.35, renk.a)
	var onceki := Vector2i(-99999, -99999)
	var ilk := Vector2i(-99999, -99999)
	for i in n:
		var a := TAU * float(i) / float(n)
		var e := ekran(wu + cos(a) * r, wv + sin(a) * r, z)
		var h := Vector2i(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y))
		if h == onceki or h == ilk:
			continue
		if i == 0:
			ilk = h
		onceki = h
		var harf := harf_zorla
		if harf == "":
			var tu := -sin(a)
			var tv := cos(a)
			var te := Vector2((tu + tv) * IX, (tu - tv) * IY)
			var eg := absf(te.y) / maxf(absf(te.x), 0.001)
			harf = "="
			if eg > 2.2:
				harf = "|"
			elif eg > 0.45:
				harf = "/" if te.x * te.y < 0.0 else "\\"
		if sakla:
			kayit.append([Vector2(h) * HUCRE, harf])
		_harf(Vector2(h) * HUCRE, harf, renk, dolgu)
	if sakla:
		_halka_onbellek[anahtar] = kayit

func _ritim_halkasi(k: Kazan, t: int) -> void:
	var d: SavasDenge = oyun.denge
	var z := d.kazan_boyu
	var hedef := d.kazan_yaricapi + 0.18
	var tr: Color = Figur.TAKIM_RENGI[t]
	_halka(k.u, k.v, z, hedef, tr.lerp(Color.WHITE, 0.3), "", true)
	_halka(k.u, k.v, z, hedef + 0.09, tr.lerp(Color.WHITE, 0.5), "", true)
	if oyun.faz != "iksir":
		return
	var il := Kazan.ritim_ilerleme(oyun.faz_t, d)
	var r := lerpf(d.ritim_halka_buyuk, hedef, il)
	# tek halka (hiz icin); parlak ve kalin harfle okunur
	var c := Color("#fff2a0").lerp(Color.WHITE, il)
	c.a = 0.55 + 0.45 * il
	_halka(k.u, k.v, z, r, c, "O" if il < 0.85 else "@")
	if k.son_karar_t < 0.45:
		var iyi := k.son_karar > 0
		var e := ekran(k.u, k.v, z + 1.5)
		var metin := "IYI!" if iyi else "ISKA"
		var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var cc := Color("#b8ffb0") if iyi else Color("#9a8fa8")
		cc.a = 1.0 - k.son_karar_t / 0.45
		draw_rect(Rect2(e + Vector2(-en * 0.5 - 4.0, -16.0 - k.son_karar_t * 30.0), Vector2(en + 8.0, 22.0)), Color(0, 0, 0, 0.6 * cc.a))
		draw_string(yazi, e + Vector2(-en * 0.5, -k.son_karar_t * 30.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, cc)

# --- sovalye: poz gecisi, art-goruntu, kilic izi ---

# Bag hamlesinin savurmasinda govde bir tur doner (cizim; isabet cevreseldir).
func _donus(s: SavasSovalye) -> float:
	if s.durum != "bag":
		return 0.0
	var k := clampf((s.bag_faz - 0.45) / 0.27, 0.0, 1.0)
	return -TAU * k * k * (3.0 - 2.0 * k)

func _sovalye_ciz(s: SavasSovalye) -> void:
	var t := s.takim
	var d: SavasDenge = oyun.denge
	var segs: Array = Figur.sovalye(s, true)
	# poz degisince onceki pozdan kisa (poz_gecisi) yumusak gecis; oyun zamaniyla (hit-stop'ta durur)
	var anahtar := s.durum + "|" + s.saldiri_tur
	if anahtar != _son_poz[t]:
		if _son_poz[t] != "" and (_son_segs[t] as Array).size() == segs.size():
			_gecis_kaynak[t] = _son_segs[t]
			_gecis_bas[t] = oyun.zaman
		_son_poz[t] = anahtar
	var gk: float = (oyun.zaman - _gecis_bas[t]) / maxf(d.poz_gecisi, 0.001)
	if gk < 1.0 and (_gecis_kaynak[t] as Array).size() == segs.size():
		var k := clampf(gk, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		for i in segs.size():
			var a: Dictionary = _gecis_kaynak[t][i]
			segs[i]["a"] = (a["a"] as Vector3).lerp(segs[i]["a"], k)
			segs[i]["b"] = (a["b"] as Vector3).lerp(segs[i]["b"], k)
	_son_segs[t] = segs
	var yon := s.yon + _donus(s)
	var yeni_kare: bool = oyun.simule_edildi and not oyun.ekran_dondur and oyun.zaman != _son_ornek[t]
	_son_ornek[t] = oyun.zaman
	# atilma art-goruntusu: her 0,03 sn bir kopya, 0,2 sn'de soner
	if yeni_kare and s.atiliyor() and oyun.zaman - _son_hayalet[t] >= 0.03:
		_son_hayalet[t] = oyun.zaman
		_hayaletler[t].append({"segs": segs, "u": s.u, "v": s.v, "yon": yon, "z": oyun.zaman})
	var kalan := []
	for h in _hayaletler[t]:
		if oyun.zaman - h["z"] < 0.2:
			kalan.append(h)
	_hayaletler[t] = kalan
	for h in _hayaletler[t]:
		_hayalet(h["segs"], h["u"], h["v"], h["yon"], t, 1.0 - (oyun.zaman - h["z"]) / 0.2)
	# kilic izi ornegi
	if yeni_kare:
		_iz_ornek(s, segs, yon)
	if s.dusuyor() and s.dusus_t >= d.dusme_suresi:
		# ruh sovalyeyi takim renginde isik olarak geri tasir: arkada solan kopyalar
		var k0 := clampf((s.dusus_t - d.dusme_suresi) / maxf(d.geri_getirme_suresi, 0.001), 0.0, 1.0)
		var bas0: Vector2 = s.dusus_bas + (s.dusus_bas.normalized() * 0.7 if s.dusus_bas.length() > 0.01 else Vector2(0.7, 0.0))
		for i in 4:
			var kk := clampf(k0 - 0.07 * float(i + 1), 0.0, 1.0)
			var e := kk * kk * (3.0 - 2.0 * kk)
			var pp: Vector2 = bas0.lerp(s.dusus_hedef, e)
			var zz := lerpf(-3.2, 0.0, e) + sin(kk * PI) * 2.2
			_hayalet(segs, pp.x, pp.y, yon, t, 0.75 - 0.15 * i, zz)
		_hayalet(segs, s.u, s.v, yon, t, 1.0, s.z)
		_halka(s.u, s.v, s.z + 0.9 * d.figur_olcegi, 0.7, (Figur.TAKIM_RENGI[t] as Color).lerp(Color.WHITE, 0.5), "@")
	else:
		_figur(segs, s.u, s.v, s.z, yon, t, s, true)
	_kilic_izi(t)
	_sovalye_efektleri(s)

# yerel uzuv noktasi -> dunya (u, v, z)
func _dunya(p: Vector3, wu: float, wv: float, yon: float) -> Vector3:
	var fo: float = oyun.denge.figur_olcegi
	var f := Vector2(cos(yon), sin(yon))
	var q := Vector2(-f.y, f.x)
	return Vector3(wu + fo * (p.y * f.x + p.x * q.x), wv + fo * (p.y * f.y + p.x * q.y), fo * p.z)

func _iz_ornek(s: SavasSovalye, segs: Array, yon: float) -> void:
	var t := s.takim
	var tur := ""
	if s.saldiri_tur == "hafif" and (s.saldiri == "etkin" or (s.saldiri == "hazirlik" and s.vurus_faz > 0.22)
			or (s.saldiri == "toparlanma" and s.vurus_faz < 0.74)):
		tur = "hafif"
	elif s.saldiri_tur == "agir" and s.saldiri != "toparlanma":
		tur = "agir"
	elif s.saldiri_tur == "agir" and s.agir_faz < 0.7:
		tur = "agir"
	elif s.saldiri_tur == "bag" and (s.saldiri == "etkin" or (s.saldiri == "toparlanma" and s.bag_faz < 0.78)):
		tur = "bag"
	var saldiri_id := s.saldiri_tur + str(s.saldiri_sureleri)
	if tur == "":
		_iz_son_saldiri[t] = ""
		return
	if saldiri_id != _iz_son_saldiri[t]:
		_iz_seri[t] += 1
		_iz_son_saldiri[t] = saldiri_id
	for uz in segs:
		if uz.get("kilic", false):
			var a: Vector3 = uz["a"]
			var b: Vector3 = uz["b"]
			# hafif: yalnizca namlunun dis yarisi (ince, keskin yay); agir ve bag: daha genis
			var kok := a.lerp(b, 0.55 if tur == "hafif" else 0.3)
			_iz_nokta[t].append({"kok": _dunya(kok, s.u, s.v, yon), "uc": _dunya(b, s.u, s.v, yon),
					"z": oyun.zaman, "tur": tur, "seri": _iz_seri[t]})
			break
	while _iz_nokta[t].size() > 24:
		_iz_nokta[t].pop_front()

const _IZ_OMUR := {"hafif": 0.11, "agir": 0.18, "bag": 0.26}

# Namlunun gectigi alan (iki ardisik ornek arasi) hucre hucre doldurulur: yay seklinde harf izi.
func _kilic_izi(t: int) -> void:
	var liste: Array = _iz_nokta[t]
	var kalan := []
	for n in liste:
		if oyun.zaman - n["z"] < _IZ_OMUR[n["tur"]]:
			kalan.append(n)
	_iz_nokta[t] = kalan
	if kalan.size() < 2:
		return
	var tr: Color = Figur.TAKIM_RENGI[t]
	var guclu: bool = oyun.sovalyeler[t].guclu
	var cizildi := {}
	for i in range(kalan.size() - 1):
		var n0: Dictionary = kalan[i]
		var n1: Dictionary = kalan[i + 1]
		if n0["seri"] != n1["seri"]:
			continue
		var tur: String = n1["tur"]
		var omur: float = _IZ_OMUR[tur]
		var yas := clampf((oyun.zaman - n1["z"]) / omur, 0.0, 1.0)
		var ana: Color
		var dis: Color
		var harfler: Array
		match tur:
			"hafif":
				ana = (Color("#ffd23a") if guclu else Color("#dfe8ff"))
				dis = tr.lerp(Color.WHITE, 0.5)
				harfler = ["-", "=", "="]
			"agir":
				ana = Color("#ffb13c")
				dis = Color("#fff0b4")
				harfler = ["=", "#", "#"]
			_:
				ana = tr.lerp(Color.WHITE, 0.25)
				dis = tr.lerp(Color.WHITE, 0.7)
				harfler = ["*", "@", "@"]
		var a0 := ekran(n0["kok"].x, n0["kok"].y, n0["kok"].z)
		var u0 := ekran(n0["uc"].x, n0["uc"].y, n0["uc"].z)
		var a1 := ekran(n1["kok"].x, n1["kok"].y, n1["kok"].z)
		var u1 := ekran(n1["uc"].x, n1["uc"].y, n1["uc"].z)
		var adim_b := 4 if tur == "hafif" else 7
		for bi in adim_b + 1:
			var kb := float(bi) / float(adim_b)
			var p0 := a0.lerp(u0, kb)
			var p1 := a1.lerp(u1, kb)
			var adet := maxi(1, int(p0.distance_to(p1) / (HUCRE.x * 0.9)))
			for j in adet + 1:
				var p := p0.lerp(p1, float(j) / float(adet))
				var h := Vector2i(floori(p.x / HUCRE.x), floori(p.y / HUCRE.y))
				if cizildi.has(h):
					continue
				cizildi[h] = true
				var c: Color = ana.lerp(dis, kb)
				c.a = (1.0 - yas * yas) * (0.5 + 0.5 * kb)
				var harf: String = harfler[mini(2, int(kb * 3.0))]
				_harf(Vector2(h) * HUCRE, harf, c, Color(c.r * 0.3, c.g * 0.3, c.b * 0.3, c.a * 0.7))

# Atilma art-goruntusu: pozun soluk, takim renginde harf kopyasi (dolgu yok, bulaniklik yok).
func _hayalet(segs: Array, wu: float, wv: float, yon: float, t: int, a: float, wz := 0.0) -> void:
	if a <= 0.0:
		return
	var fo: float = oyun.denge.figur_olcegi
	var tr: Color = Figur.TAKIM_RENGI[t]
	var c := tr.lerp(Color.WHITE, 0.55)
	c.a = 0.8 * a
	var dc := Color(tr.r * 0.3, tr.g * 0.3, tr.b * 0.3, 0.6 * a)
	var cizildi := {}
	var zk := Vector3(0.0, 0.0, wz)
	for uz in segs:
		var p0 := ekran_dunya(_dunya(uz["a"], wu, wv, yon) + zk)
		var p1 := ekran_dunya(_dunya(uz["b"], wu, wv, yon) + zk)
		var rpx: float = uz["r"] * _ol * 0.95 * fo
		var kalin := 1 if rpx > HUCRE.x * 1.6 else 0
		var adet := maxi(1, int(p0.distance_to(p1) / HUCRE.x))
		for j in adet + 1:
			var p := p0.lerp(p1, float(j) / float(adet))
			var h := Vector2i(floori(p.x / HUCRE.x), floori(p.y / HUCRE.y))
			for ox in range(-kalin, kalin + 1):
				var hh := h + Vector2i(ox, 0)
				if cizildi.has(hh):
					continue
				cizildi[hh] = true
				_harf(Vector2(hh) * HUCRE, ":" if ox != 0 else "%", c, dc)

func ekran_dunya(w: Vector3) -> Vector2:
	return ekran(w.x, w.y, w.z)

# Yerde genisleyen sok dalgasi halkalari (agir inis, bag hamlesi, mukemmel parry)
func _dalgalari_ciz() -> void:
	var kalan := []
	for w in _dalgalar:
		var k: float = (oyun.zaman - w["z0"]) / w["omur"]
		if k >= 1.0:
			continue
		kalan.append(w)
		var e := 1.0 - (1.0 - k) * (1.0 - k)
		var r: float = lerpf(w["r0"], w["r1"], e)
		var c: Color = w["renk"]
		c.a = 1.0 - k * k
		_halka(w["u"], w["v"], 0.03, r, c, w["harf"])
	_dalgalar = kalan

func _dalga(u: float, v: float, r0: float, r1: float, omur: float, renk: Color, harf := "") -> void:
	_dalgalar.append({"u": u, "v": v, "z0": oyun.zaman, "omur": omur, "r0": r0, "r1": r1, "renk": renk, "harf": harf})

func _yazi_ekle(metin: String, u: float, v: float, renk: Color, omur := 0.7) -> void:
	_sv_yazilar.append({"metin": metin, "u": u, "v": v, "z0": oyun.zaman, "omur": omur, "renk": renk})

func _sv_yazilari_ciz() -> void:
	var fo: float = oyun.denge.figur_olcegi
	var kalan := []
	for y in _sv_yazilar:
		var k: float = (oyun.zaman - y["z0"]) / y["omur"]
		if k >= 1.0:
			continue
		kalan.append(y)
		var e := ekran(y["u"], y["v"], 2.5 * fo) + Vector2(0.0, -k * 26.0)
		var c: Color = y["renk"]
		c.a = 1.0 - k * k
		var en := yazi.get_string_size(y["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_rect(Rect2(e + Vector2(-en * 0.5 - 4.0, -16.0), Vector2(en + 8.0, 21.0)), Color(0, 0, 0, 0.65 * c.a))
		draw_string(yazi, e + Vector2(-en * 0.5, 0.0), y["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, c)
	_sv_yazilar = kalan

# Bag dolu: sovalye ile ruhu baglayan parlak harf cizgisi (ruh yakinsa parlak ve kesintisiz, uzaksa soluk ve kesik)
func _bag_cizgisi_savas(t: int) -> void:
	var s: SavasSovalye = oyun.sovalyeler[t]
	var r: SavasRuh = oyun.ruhlar[t]
	var d: SavasDenge = oyun.denge
	if s.olu or not s.bag_dolu(d) or s.saldiri_tur == "bag":
		return
	var yakin: bool = oyun.ruh_yakin(t)
	var a := ekran(s.u, s.v, 1.2 * d.figur_olcegi)
	var b := ekran(r.u, r.v, r.z + 0.3)
	var tr: Color = Figur.TAKIM_RENGI[t]
	var n := maxi(2, int(a.distance_to(b) / HUCRE.x))
	var cizildi := {}
	var nabiz := 0.5 + 0.5 * sin(oyun.zaman * 9.0)
	for i in n + 1:
		var k := float(i) / float(n)
		if not yakin and i % 3 != 0:
			continue
		# yakinken iki kat dalgalanan kalin cizgi
		var dalga := sin(k * 9.0 - oyun.zaman * 14.0) * (6.0 if yakin else 2.0)
		var nrm := (b - a).orthogonal().normalized()
		var p := a.lerp(b, k) + nrm * dalga
		var h := Vector2i(floori(p.x / HUCRE.x), floori(p.y / HUCRE.y))
		if cizildi.has(h):
			continue
		cizildi[h] = true
		var c := tr.lerp(Color.WHITE, 0.3 + 0.4 * nabiz) if yakin else tr.darkened(0.3)
		c.a = 1.0 if yakin else 0.6
		_harf(Vector2(h) * HUCRE, "=" if yakin else ".", c, Color(tr.r * 0.3, tr.g * 0.3, tr.b * 0.3, c.a * 0.8))
	if yakin:
		_halka(s.u, s.v, 0.03, 0.75 + 0.08 * nabiz, tr.lerp(Color.WHITE, 0.5 * nabiz), "@")

func _bag_cubugu(s: SavasSovalye, t: int) -> void:
	if s.olu:
		return
	var d: SavasDenge = oyun.denge
	var e := ekran(s.u, s.v, 2.3 * d.figur_olcegi)
	var genislik := 18
	var bas := _hucre(e) - Vector2(genislik / 2.0, -1.0) * HUCRE
	var oran := clampf(s.bag / d.bag_en_cok, 0.0, 1.0)
	var dolu := int(floor(oran * genislik))
	var tr: Color = Figur.TAKIM_RENGI[t]
	var hazir := s.bag_dolu(d)
	var yan := fposmod(oyun.zaman * 4.0, 1.0) >= 0.5
	for i in genislik:
		var c := Color("#26222c")
		var harf := "."
		if i < dolu:
			c = tr.lerp(Color.WHITE, 0.55) if hazir and yan else tr.lerp(Color("#e8d8ff"), 0.35)
			harf = "@" if hazir else "="
		_harf(bas + Vector2(i, 0) * HUCRE, harf, c, Color(0, 0, 0, 0.85))
	if hazir:
		var metin := "BAG HAZIR" if oyun.ruh_yakin(t) else "RUH UZAKTA"
		var cc := tr.lerp(Color.WHITE, 0.5) if oyun.ruh_yakin(t) else Color("#b0a8b8")
		var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var y0 := e + Vector2(-en * 0.5, -10.0)
		draw_rect(Rect2(y0 + Vector2(-3.0, -12.0), Vector2(en + 6.0, 16.0)), Color(0, 0, 0, 0.7))
		draw_string(yazi, y0, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, cc)

func _sovalye_efektleri(s: SavasSovalye) -> void:
	var fo: float = oyun.denge.figur_olcegi
	# inis sonrasi dokunulmazlik: takim renginde yanip sonen halka
	if s.inis_kalan > 0.0 and fposmod(oyun.zaman * 10.0, 1.0) < 0.6:
		var tri: Color = Figur.TAKIM_RENGI[s.takim]
		_halka(s.u, s.v, 0.03, 0.8, tri.lerp(Color.WHITE, 0.5), "o")
		_halka(s.u, s.v, 1.0 * fo, 0.55, tri.lerp(Color.WHITE, 0.3), ".")
	# dondurma: govdeye yapisan buz hucreleri (yerleri sabit desen, titremez)
	if s.donma_kalan > 0.0:
		var kok := ekran(s.u, s.v, 0.0)
		var ust := ekran(s.u, s.v, 1.8 * fo)
		var boy := absf(ust.y - kok.y)
		for i in 26:
			var hx := (fposmod(float(i) * 7.31, 1.0) - 0.5) * 0.55 * _ol * fo
			var hy := fposmod(float(i) * 3.77, 1.0) * boy
			var h := _hucre(kok + Vector2(hx, -hy))
			_harf(h, "*" if i % 3 == 0 else "#", BUZ.lerp(Color.WHITE, 0.3), Color(0.12, 0.3, 0.4, 0.9))
		_halka(s.u, s.v, 0.02, 0.62, BUZ, "*")
	# hiz: arkaya akan cizgiler
	if s.hiz_kalan > 0.0:
		var geri := -s.ileri()
		for i in 5:
			var z := (0.3 + 0.3 * i) * fo
			var bas := 0.35 + fposmod(oyun.zaman * 3.0 + i * 0.37, 1.0) * 0.4
			for j in 6:
				var e := ekran(s.u + geri.x * (bas + j * 0.12), s.v + geri.y * (bas + j * 0.12), z)
				var c := Color("#e8ff8a")
				c.a = 1.0 - j / 6.0
				_harf(_hucre(e), "-", c, Color(0.2, 0.25, 0.05, c.a * 0.8))
	# mukemmel parry bonusu: kilic elinde parlayan isaret
	if s.bonus_kalan > 0.0:
		var e2 := ekran(s.u, s.v, 2.1 * fo)
		var metin := "+%50"
		var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_rect(Rect2(e2 + Vector2(-en * 0.5 - 3.0, -14.0), Vector2(en + 6.0, 19.0)), Color(0, 0, 0, 0.7))
		draw_string(yazi, e2 + Vector2(-en * 0.5, 0.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffd23a"))

func _sersem_yildizlari(s: SavasSovalye) -> void:
	if s.sersem_kalan <= 0.0 or s.olu:
		return
	var fo: float = oyun.denge.figur_olcegi
	for i in 4:
		var a: float = oyun.zaman * 5.0 + TAU * i / 4.0
		var e := ekran(s.u + cos(a) * 0.5, s.v + sin(a) * 0.5, 1.5 * fo)
		var h := _hucre(e)
		for dd in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var orta: bool = dd == Vector2i.ZERO
			_harf(h + Vector2(dd) * HUCRE, "*" if orta else "+", Color("#fff2a0") if orta else Color("#ffd23a"),
					Color(0.45, 0.38, 0.05, 1.0) if orta else Color(0.18, 0.15, 0.02, 0.95))

func _sarkac_ciz(n: ArenaNesnesi) -> void:
	var d: SavasDenge = oyun.denge
	var h := d.sarkac_direk_boyu
	var a: Vector2 = n.uclar[0]
	var b: Vector2 = n.uclar[1]
	var ea := ekran(a.x, a.y, h)
	var eb := ekran(b.x, b.y, h)
	var renk := Color("#8e6c46")
	var uyari: bool = n.durum == "uyari"
	if n.durum != "hazir" and n.takim >= 0:
		renk = (Figur.TAKIM_RENGI[n.takim] as Color).lerp(Color.WHITE, 0.2)
	# ust kiris (ahsap)
	var adim := int(ea.distance_to(eb) / HUCRE.x)
	var cizildi := {}
	for i in adim + 1:
		var p := ea.lerp(eb, float(i) / maxf(adim, 1.0))
		var hc := Vector2i(floori(p.x / HUCRE.x), floori(p.y / HUCRE.y))
		if cizildi.has(hc):
			continue
		cizildi[hc] = true
		if i % 4 == 0:
			draw_char(yazi, Vector2(hc) * HUCRE + Vector2(0.2, _taban), "-", BOY, renk.darkened(0.25))
	# zincir ve tapinak cani
	var w := n.agirlik()
	var titre := Vector2.ZERO
	if uyari:
		titre = Vector2(roundf(sin(oyun.zaman * 40.0)) * HUCRE.x, 0.0)
	var tepe := ekran(w.x, w.y, h)
	var alt := ekran(w.x, w.y, 1.75)
	var zn := int(absf(alt.y - tepe.y) / HUCRE.y)
	for i in zn:
		var p2 := tepe.lerp(alt, float(i) / maxf(zn, 1.0)) + titre
		_harf(_hucre(p2), "8" if i % 2 == 0 else "|", Color("#a0a0b0"), Color(0.1, 0.1, 0.12, 1.0))
	var govde := Color("#c8a050")
	var rf := func(ch: String) -> Color:
		if ch == "@":
			return renk.lerp(Color.WHITE, 0.4) if n.durum != "hazir" else Color("#5a4020")
		if ch == "=":
			return govde
		if ch in ["/", "\\", "|"]:
			return govde.darkened(0.3)
		return govde.lightened(0.25)
	_sablon(CAN_SABLON, ekran(w.x, w.y, 0.35), rf, titre, 3)
	# can calarken (uyari / gecis): yanlarda ses dalgasi harfleri
	if n.durum != "hazir":
		var ec := ekran(w.x, w.y, 1.1) + titre
		var dal := 1 + int(fposmod(oyun.zaman * 8.0, 3.0))
		for j in dal:
			for sx in [-1.0, 1.0]:
				_harf(_hucre(ec + Vector2(sx * (22.0 + 9.0 * j), 0.0)), ")" if sx > 0.0 else "(",
						renk.lerp(Color.WHITE, 0.5), Color(0.1, 0.08, 0.04, 0.8))
	# gecis sirasinda arkada hiz cizgileri
	if n.durum == "etkin":
		var geri := -n.gecis_yonu()
		for j in 8:
			var e := ekran(w.x + geri.x * (0.5 + j * 0.22), w.y + geri.y * (0.5 + j * 0.22), 0.9)
			var c := renk
			c.a = 1.0 - j / 8.0
			_harf(_hucre(e), "=", c, Color(0.1, 0.1, 0.12, c.a))

func _ruh_yuku(r: SavasRuh, t: int) -> void:
	var fo: float = oyun.denge.figur_olcegi
	var e := ekran(r.u, r.v, r.z + 0.85 * fo)
	if oyun.faz == "iksir" or oyun.faz == "geri_sayim":
		# tasinan otlar: ruhun basinin ustunde, otun renginde kucuk kutular
		var n := r.tasinan.size()
		for i in n:
			var c: Color = Ot.RENKLER[r.tasinan[i]]
			var bas := _hucre(e + Vector2((i - (n - 1) * 0.5) * HUCRE.x * 5.0, 0.0)) - Vector2(1, 1) * HUCRE
			for yy in 3:
				for xx in 3:
					var orta := xx == 1 and yy == 1
					_harf(bas + Vector2(xx, yy) * HUCRE, Ot.SIMGE[r.tasinan[i]] if orta else ".",
							c.lerp(Color.WHITE, 0.3) if orta else c.darkened(0.3), Color(c.r * 0.3, c.g * 0.3, c.b * 0.3, 1.0))
	elif oyun.faz == "duello":
		# secili iksir: kucuk sise; digerleri yaninda nokta
		var sec := r.secili_iksir()
		if sec < 0:
			return
		var c2: Color = Kazan.IKSIR_RENKLERI[sec]
		_sablon(SISE_SABLON, e, func(ch: String) -> Color:
			return c2.lerp(Color.WHITE, 0.35) if ch == "#" else Color("#d8d8e8"))
		var k := 0
		for i in r.iksirler.size():
			if i == r.secili:
				continue
			var c3: Color = Kazan.IKSIR_RENKLERI[r.iksirler[i]]
			_harf(_hucre(e + Vector2(HUCRE.x * (4 + k * 2), -HUCRE.y)), "o", c3, Color(c3.r * 0.3, c3.g * 0.3, c3.b * 0.3, 1.0))
			k += 1

func _can_cubugu(s: SavasSovalye, t: int) -> void:
	if s.olu:
		return
	var d: SavasDenge = oyun.denge
	var e := ekran(s.u, s.v, 2.3 * d.figur_olcegi)
	var genislik := 18
	var oran := clampf(s.can / d.can, 0.0, 1.0)
	var fazla := clampf((s.can - d.can) / (d.can_ust_siniri - d.can), 0.0, 1.0)
	var dolu := int(ceil(oran * genislik))
	var bas := _hucre(e) - Vector2(genislik / 2.0, 0.0) * HUCRE
	var tr: Color = Figur.TAKIM_RENGI[t]
	var dusuk := s.can < d.can * d.dusuk_can_esigi
	for i in genislik:
		var c := Color("#2a2630")
		var harf := "-"
		if i < dolu:
			c = tr if not dusuk else Color("#ff3a2a").lerp(Color.WHITE, 0.3 * (1.0 if fposmod(oyun.zaman * 3.0, 1.0) >= 0.5 else 0.0))
			harf = "#"
		if fazla > 0.0 and i < int(ceil(fazla * genislik)):
			c = Color("#ffd23a")
			harf = "@"
		_harf(bas + Vector2(i, 0) * HUCRE, harf, c, Color(0, 0, 0, 0.85))

# Sunak (kurban tasi) ustu: hazir iksirler tablada sise olarak durur; islenen iksir sonuk sise.
# Hazir iksir varken takim renginde dikey isik sutunu (uzaktan "iksir hazir" okunur).
func _kazan_iksirleri(k: Kazan) -> void:
	var d: SavasDenge = oyun.denge
	var tr: Color = Figur.TAKIM_RENGI[k.takim]
	var hazir_n := k.hazir_sayisi()
	if hazir_n > 0:
		var tab := ekran(k.u, k.v, d.kazan_boyu)
		var tepe := ekran(k.u, k.v, d.kazan_boyu + 2.6 + 0.6 * hazir_n)
		var n := int(absf(tab.y - tepe.y) / HUCRE.y)
		for i in n:
			var p := tab.lerp(tepe, float(i) / maxf(n, 1.0))
			var akis := fposmod(float(i) * 0.13 - oyun.zaman * 1.4, 1.0)
			var sol := 1.0 - float(i) / float(n)
			for ox in [-2, -1, 0, 1, 2]:
				var ax := absi(ox)
				var c := tr.lerp(Color.WHITE, 0.55 - 0.15 * ax + 0.3 * akis)
				c.a = sol * (0.95 - 0.22 * ax)
				_harf(_hucre(p) + Vector2(ox, 0) * HUCRE, ["#", "|", ":"][ax], c,
						Color(tr.r * 0.55, tr.g * 0.55, tr.b * 0.55, c.a * 0.75))
	var e := ekran(k.u, k.v, d.kazan_boyu) + Vector2(0.0, -HUCRE.y * 0.5)
	var i2 := 0
	for i in 3:
		if not (k.hazir[i] or k.kaynayan[i] > 0.0):
			continue
		var c: Color = Kazan.IKSIR_RENKLERI[i]
		var hz: bool = k.hazir[i]
		var yer := e + Vector2((i2 - 1) * HUCRE.x * 11.0, 0.0)
		_sablon(SISE_SABLON, yer, func(ch: String) -> Color:
			if ch == "#":
				return c.lerp(Color.WHITE, 0.3) if hz else c.darkened(0.5)
			return Color("#d8d8e8") if hz else Color("#6a6a74"), Vector2.ZERO, 2)
		i2 += 1

# Tapinak bayragi: sutunun tepesindeki direkte, ruzgar yonune dalgalanir (yer tutucu, Kaan).
func _bayrak_ciz(i: int) -> void:
	var b: Vector3 = oyun.denge.bayrak_direkleri[i]
	var ust := b.z + 1.35
	var a := ekran(b.x, b.y, b.z)
	var c := ekran(b.x, b.y, ust)
	var n := int(absf(a.y - c.y) / HUCRE.y)
	for j in n + 1:
		_harf(_hucre(a.lerp(c, float(j) / maxf(n, 1.0))), "|", Color("#8e6c46"), Color(0.12, 0.08, 0.05, 1.0))
	var w := ruzgar_vektoru()
	var guc := clampf(w.length() / 2.4, 0.15, 1.0)
	var yon := w.normalized() if w.length() > 0.01 else Vector2(1.0, 0.0)
	var hiz := 5.0 + 9.0 * guc
	var cizildi := {}
	var boy := 9
	for j in boy:
		var kj := float(j) / float(boy - 1)
		var uzak := 0.13 * float(j)
		var sark := (1.0 - guc) * uzak * 0.55
		var dal := sin(float(j) * 0.9 - oyun.zaman * hiz + float(i)) * 0.07 * (0.3 + kj)
		for r in 6:
			var z := ust - 0.04 - 0.09 * float(r) - sark + dal
			var e := ekran(b.x + yon.x * uzak, b.y + yon.y * uzak, z)
			var h := Vector2i(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y))
			if cizildi.has(h):
				continue
			cizildi[h] = true
			var serit := r == 2 or r == 3
			var golge := 0.75 + 0.25 * sin(float(j) * 0.9 - oyun.zaman * hiz + float(i) + 1.2)
			var renk := (Color("#e8d8b0") if serit else Color("#a83a2a")) * Color(golge, golge, golge, 1.0)
			_harf(Vector2(h) * HUCRE, "#" if serit else "%", renk, Color(renk.r * 0.35, renk.g * 0.35, renk.b * 0.35, 1.0))

const _AYNA := {"/": "\\", "\\": "/", "(": ")", ")": "(", "<": ">", ">": "<"}

static func _ayna(satirlar: Array) -> Array:
	var en := 0
	for s in satirlar:
		en = maxi(en, (s as String).length())
	var sonuc := []
	for s in satirlar:
		var x: String = (s as String).rpad(en)
		var y := ""
		for i in range(en - 1, -1, -1):
			y += _AYNA.get(x[i], x[i])
		sonuc.append(y)
	return sonuc

var _boru_ayna: Array = []

# Ruzgar borusu: tas kaidenin ustunde tunc boynuz; agzi merkeze (esinti seridine) bakar.
# Uyarida agiz takim renginde yanip soner, esintide beyaz.
func _boru_ciz(n: ArenaNesnesi) -> void:
	if _boru_ayna.is_empty():
		_boru_ayna = _ayna(BORU_SABLON)
	var ekran_yon := ekran(n.u + n.yon.x, n.v + n.yon.y, 0.0) - ekran(n.u, n.v, 0.0)
	var sag := ekran_yon.x > 0.0
	var tun := Color("#b08a4a")
	var agiz := Color("#f0d890")
	if n.durum == "uyari" and n.takim >= 0:
		var yan := fposmod(oyun.zaman * 8.0, 1.0) < 0.5
		agiz = (Figur.TAKIM_RENGI[n.takim] as Color).lerp(Color.WHITE, 0.35 if yan else 0.0)
	elif n.durum == "etkin":
		agiz = Color("#e8f4ff")
	var rf := func(ch: String) -> Color:
		if ch == "(" or ch == ")":
			return agiz
		if ch == "~" or ch == "=":
			return tun.lightened(0.2)
		return tun
	var buyut := 3 if _ol >= 66.0 else 2
	var alt := ekran(n.u, n.v, BORU_KAIDE) + Vector2(0.0, HUCRE.y)
	# boynuz kaidenin uzerinde; agiz tarafi kaideden disari tasar
	var kay := Vector2((1.0 if sag else -1.0) * 4.0 * buyut * HUCRE.x, 0.0)
	_sablon(_boru_ayna if sag else BORU_SABLON, alt, rf, kay, buyut)

# Yuvarlanan kaya: yerde golge, ustunde donen kaya sablonu.
func _kaya_ciz(o: DagOlaylari.Olay) -> void:
	var d: SavasDenge = oyun.denge
	var kp: Vector2 = o.kaya_yeri(d)
	_halka(kp.x, kp.y, 0.02, d.kaya_yaricapi * 0.85, Color(0.05, 0.06, 0.08, 0.9), "#")
	# arkasinda savrulan kar ve hiz cizgileri
	var yan_v := Vector2(-o.yon.y, o.yon.x)
	for j in 10:
		for yan in [-0.45, 0.0, 0.45]:
			var q: Vector2 = kp - o.yon * (0.7 + 0.28 * j) + yan_v * yan
			var c := Color("#e8eef8")
			c.a = (1.0 - j / 10.0) * (0.9 if yan == 0.0 else 0.55)
			_harf(_hucre(ekran(q.x, q.y, 0.45 + 0.25 * absf(yan))), "=" if j < 4 else "-", c, Color(0.2, 0.24, 0.3, c.a * 0.6))
	var faz := int(o.t * d.kaya_hizi / 0.4) % 2
	var rf := func(ch: String) -> Color:
		var koyu := (ch == "%") == (faz == 0)
		if ch == "." or ch == "'":
			return Color("#f4f8ff")    # ustunde kar
		return Color("#4a525e") if koyu else Color("#a4acb8")
	_sablon(KAYA_SABLON, ekran(kp.x, kp.y, 0.0) + Vector2(0.0, HUCRE.y * 2.0), rf, Vector2.ZERO, 4 if _ol >= 66.0 else 3)

# Dag ruzgari: teras uzerinde ruzgar yonunde akan beyaz cizgiler (uyarida seyrek ve soluk, eserken
# yogun). Yerleri sabit tohumdan, zamanla akar (kare basina rastgele degil).
func _ruzgar_cizgileri() -> void:
	if oyun.olaylar == null or not (oyun.faz == "duello" or oyun.faz == "son_vurus"):
		return
	for o: DagOlaylari.Olay in oyun.olaylar.olaylar:
		if o.tur != "ruzgar":
			continue
		var etkin := o.durum == "etkin"
		var guc := 1.0 if etkin else clampf(o.t / maxf(oyun.denge.olay_uyari, 0.001), 0.0, 1.0) * 0.45
		if etkin:
			guc *= clampf((oyun.denge.ruzgar_suresi - o.t) / 0.4, 0.0, 1.0)
		var yan := Vector2(-o.yon.y, o.yon.x)
		var adet := 30 if etkin else 14
		for i in adet:
			var h1 := fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
			var h2 := fposmod(sin(float(i) * 78.233) * 12543.137, 1.0)
			var h3 := fposmod(sin(float(i) * 39.425) * 24634.633, 1.0)
			var ileri := fposmod(oyun.zaman * (11.0 if etkin else 6.0) + h1 * 26.0, 26.0) - 13.0
			var bas: Vector2 = o.yon * ileri + yan * (h2 * 22.0 - 11.0)
			var z := 0.3 + h3 * 2.6
			var boy := 10 + int(h3 * 8.0)
			for j in boy:
				var q: Vector2 = bas - o.yon * (0.16 * j)
				var c := Color("#f2f8ff")
				c.a = guc * (1.0 - float(j) / float(boy)) * 0.9
				if c.a < 0.05:
					continue
				var hc := _hucre(ekran(q.x, q.y, z))
				for dx in (2 if j < 4 else 1):
					_harf(hc + Vector2(dx, 0) * HUCRE, "~" if j < 2 else ("-" if j < boy - 2 else "'"),
							Color(0.25, 0.32, 0.42, c.a), Color(0.92, 0.96, 1.0, c.a * (0.85 - 0.3 * dx)))

# Yildirim: dustugu anda gokten inen zikzak hucre cizgisi (bulaniklik yok), 0,25 sn.
func _yildirim_ciz() -> void:
	if oyun.olaylar == null or not (oyun.faz == "duello" or oyun.faz == "son_vurus"):
		return
	for o: DagOlaylari.Olay in oyun.olaylar.etkin_olaylar("yildirim"):
		if o.t > 0.25:
			continue
		var a := 1.0 - o.t / 0.25
		var cizildi := {}
		var onceki := ekran(o.p.x, o.p.y, 14.0)
		var adim := 14
		for k in range(1, adim + 1):
			var kz := 14.0 * (1.0 - float(k) / float(adim))
			var sap := 0.0 if k == adim else (fposmod(sin(float(k * 7 + o.sira * 13)) * 43758.5, 1.0) - 0.5) * 2.2
			var p := ekran(o.p.x + sap * 0.7, o.p.y + sap * 0.7, kz)
			var n := maxi(1, int(onceki.distance_to(p) / (HUCRE.y * 0.7)))
			for j in n + 1:
				var q := onceki.lerp(p, float(j) / float(n))
				for ox in [-1, 0, 1]:
					var h := Vector2i(floori(q.x / HUCRE.x) + ox, floori(q.y / HUCRE.y))
					if cizildi.has(h):
						continue
					cizildi[h] = true
					var c := Color("#ffffff") if ox == 0 else Color("#fff07a")
					c.a = a
					_harf(Vector2(h) * HUCRE, "#" if ox == 0 else "|", c, Color(0.6, 0.55, 0.2, a * 0.8))
			onceki = p

func _nesne_etiketi(n: ArenaNesnesi) -> void:
	var d: SavasDenge = oyun.denge
	var z := 1.6
	match n.tur:
		ArenaNesnesi.Tur.KOVAN:
			z = d.kovan_boyu + 0.6
		ArenaNesnesi.Tur.SARKAC:
			z = d.sarkac_direk_boyu + 0.5
		ArenaNesnesi.Tur.DIKEN:
			z = 0.3
	for q in n.tetik_noktalari():
		var e := ekran(q.x, q.y, z)
		var metin := ""
		var c := Color("#e8ded4")
		if n.durum == "uyari":
			metin = "!"
			c = Color("#ffd23a")
		elif n.bekleme > 0.0:
			metin = "%d" % int(ceil(n.bekleme))
			c = Color("#8a8090")
		else:
			metin = "*"
			c = Color("#b8ffb0")
		var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_rect(Rect2(e + Vector2(-en * 0.5 - 4.0, -14.0), Vector2(en + 8.0, 19.0)), Color(0, 0, 0, 0.7))
		draw_string(yazi, e + Vector2(-en * 0.5, 0.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c)
