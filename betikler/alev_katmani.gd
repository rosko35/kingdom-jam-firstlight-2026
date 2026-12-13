extends "res://betikler/karakter_katmani.gd"

# Alev Diyari karakter katmani. Ortak karakter_katmani.gd'yi degistirmeden genisletir; yalnizca
# 13 Aralik his eklemelerinin (Emre karari) YER TUTUCU gorsellerini ekler:
# - buhar sicramasi: sondurulen alevin yerinde kalan buhar, alininca sovalyenin cevresinde buhar
#   halkasi ve bonus suresince arkasinda beyaz buhar izi
# - tam zamaninda: ruhun ustunde kisa "TAM ZAMANINDA!" yazisi ve kucuk takim renkli halka
# - kil payi: sovalyenin ustunde "KIL PAYI!" yazisi, kisa sari kivilcim ve bonus suresince sari iz
# Bloom / bulaniklik yok; hepsi ASCII parcacik ve kisa yazi.

const KIL_PAYI_RENGI := Color("#ffe27a")
const BUHAR_IZ_RENGI := Color("#e8f2fa")

# Takim basina his yazilari: [sovalye ustu, ruh ustu] -> {metin, t, omur, renk}
var _his_yazi := [[null, null], [null, null]]

func _olaylari_isle2() -> void:
	super()
	for o in oyun.kare_olaylari:
		var t: int = o["takim"]
		var u: float = o["u"]
		var v: float = o["v"]
		var z: float = o["z"]
		var tc: Color = Figur.TAKIM_RENGI[t]
		match o["ad"]:
			"buhar_sicramasi":
				_buhar_patlat(u, v, z, 16, 0.5)
				_halka_ek(u, v, 0.1, 14, 3.0, 0.45, BUHAR_IZ_RENGI, "~")
			"tam_zamaninda":
				_halka_ek(u, v, z, 12, 2.2, 0.45, tc.lerp(Color.WHITE, 0.5), "+")
				_his_yazi[t][1] = {"metin": "TAM ZAMANINDA!", "t": 0.0, "omur": 0.9,
						"renk": tc.lerp(Color.WHITE, 0.55)}
			"kil_payi":
				_kivilcim_patlat(u, v, 0.4, 12, 1.2, 2.6, 0.45, KIL_PAYI_RENGI)
				_his_yazi[t][0] = {"metin": "KIL PAYI!", "t": 0.0, "omur": 0.8, "renk": KIL_PAYI_RENGI}

func _parcacik_uret(dt: float) -> void:
	super(dt)
	if oyun == null or oyun.parkur == null:
		return
	for t in 2:
		for k in 2:
			var yz = _his_yazi[t][k]
			if yz != null:
				yz["t"] += dt
				if yz["t"] >= yz["omur"]:
					_his_yazi[t][k] = null
	if not oyun.simule_edildi:
		return
	# Sondurulen alevin yerinde kalan buhar: alan icinde yukselen buhar harfleri
	for b in oyun.parkur.buharlar:
		var alan: Rect2 = b["alan"]
		var oran := dt * clampf(alan.get_area() * 6.0, 10.0, 80.0)
		var n := int(oran) + int(_rng.randf() < oran - floorf(oran))
		for i in n:
			_parcacik_ek(P.BUHAR, alan.position.x + _rng.randf() * alan.size.x,
					alan.position.y + _rng.randf() * alan.size.y, 0.1 + _rng.randf() * 0.4,
					Vector3(_rng.randfn(0.0, 0.25), _rng.randfn(0.0, 0.25), 1.4 + _rng.randf() * 0.8), 0.5)
	# Bonus suren sovalyenin arkasinda iz: buhar beyaz, kil payi sari (ruzgar iz cizmez, eskisi gibi)
	for t in 2:
		var s: Sovalye = oyun.sovalyeler[t]
		if s.yandi or s.bitirdi:
			continue
		var renk := Color(0, 0, 0, 0)
		if s.buhar_kalan > 0.0:
			renk = BUHAR_IZ_RENGI
		elif s.kil_payi_kalan > 0.0:
			renk = KIL_PAYI_RENGI
		if renk.a <= 0.0:
			continue
		var fy := Vector2(cos(s.yon), sin(s.yon))
		var oran2 := dt * 60.0
		var n2 := int(oran2) + int(_rng.randf() < oran2 - floorf(oran2))
		for i in n2:
			var yan := _rng.randfn(0.0, 0.25)
			_parcacik_ek(P.TOZ, s.u - fy.x * 0.4 - fy.y * yan, s.v - fy.y * 0.4 + fy.x * yan,
					0.3 + _rng.randf() * 0.9, Vector3(-fy.x * 2.2, -fy.y * 2.2, 0.1), 0.25, renk, "-")

func temizle() -> void:
	super()
	_his_yazi = [[null, null], [null, null]]

func _yazilari_ciz() -> void:
	super()
	for t in 2:
		for k in 2:
			var yz = _his_yazi[t][k]
			if yz == null:
				continue
			var yas: float = yz["t"] / yz["omur"]
			var c: Color = yz["renk"]
			c.a = 1.0 - yas * yas
			var p: Vector2
			if k == 0:
				var s: Sovalye = oyun.sovalyeler[t]
				# ortak yazi yuvasi (KURTARDI! / SERSEMLEDI) doluysa onun ustune cikar
				var zz := 2.4 + yas * 0.6 + (0.9 if _yazilar[t] != null else 0.0)
				p = ekran(s.u, s.v, s.z + zz)
			else:
				var r: Ruh = oyun.ruhlar[t]
				p = ekran(r.u, r.v, r.z + 1.2 + yas * 0.5)
			var boy := 15
			var en := yazi.get_string_size(yz["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
			var yer := Vector2(p.x - en * 0.5, p.y)
			draw_rect(Rect2(yer + Vector2(-4.0, -boy), Vector2(en + 8.0, boy + 5.0)), Color(0, 0, 0, 0.65 * c.a))
			draw_string_outline(yazi, yer, yz["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 4, Color(0, 0, 0, c.a))
			draw_string(yazi, yer, yz["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

# --- Ilk 5 sn tus ipuclari: oyuncunun KOL TIPINE gore ikonlu (PS / Xbox; KolAyari) ---
# Ortak karakter_katmani._ipuclari'nin yerine gecer (ortak dosya degismedi); yerlesim kurali ayni:
# sovalye isi cubugunun ustunde, ruh kendi ustunde ve sovalyenin etiketine binerse yukari kayar.
# Yuva: 0 mavi sovalye, 1 mavi ruh, 2 kirmizi sovalye, 3 kirmizi ruh. Tipler ilk cizimde bir kez okunur.
const PS_TUS_RENGI := {"carpi": Color("#7ab8ff"), "kare": Color("#ff8ad0")}
# 13 Aralik (Emre): yazili tus ipuclari kalkti (atilma karosu arayuz.gd'de). Geri acmak icin bu bayrak.
const IPUCU_GOSTER := false
const IPUCU_IKON := 20
var _kol_tip: Array = []
var _tus_doku := {}

# arayuz.gd (atilma karosu) icin: yuvanin tus ikonu ve rengi (IPUCU_IKON px)
func tus_ikonu(yuva: int, ad: String) -> Texture2D:
	if _kol_tip.is_empty():
		kol_tiplerini_oku()
	return _tus_dokusu(_kol_tip[yuva], ad)

func tus_rengi(yuva: int, ad: String) -> Color:
	if _kol_tip.is_empty():
		kol_tiplerini_oku()
	return KolAyari.XBOX_RENK.get(ad, Color.WHITE) if _kol_tip[yuva] == "xbox" else PS_TUS_RENGI.get(ad, Color.WHITE)

func kol_tiplerini_oku() -> void:
	# ekran araci: -- --kol-tipi ps,xbox,xbox,ps (yuva sirasiyla; yalniz hata ayiklama)
	var argv := OS.get_cmdline_user_args()
	var i := argv.find("--kol-tipi")
	if i >= 0 and i + 1 < argv.size():
		var kp := argv[i + 1].split(",")
		for y in mini(4, kp.size()):
			KolAyari._elle[KolAyari.cihaz(y)] = "xbox" if kp[y].strip_edges() == "xbox" else "ps"
	_kol_tip = [KolAyari.tip(0), KolAyari.tip(1), KolAyari.tip(2), KolAyari.tip(3)]

func _tus_dokusu(tip: String, ad: String) -> Texture2D:
	var anahtar := tip + "/" + ad
	if _tus_doku.has(anahtar):
		return _tus_doku[anahtar]
	var sonuc: Texture2D = null
	var kaynak := KolAyari.ikon_tip(tip, ad)
	if kaynak != null:
		var im := kaynak.get_image()
		if im != null:
			if im.is_compressed():
				im.decompress()
			im.resize(IPUCU_IKON, IPUCU_IKON, Image.INTERPOLATE_LANCZOS)
			sonuc = ImageTexture.create_from_image(im)
	_tus_doku[anahtar] = sonuc
	return sonuc

func _ipuclari() -> void:
	if not IPUCU_GOSTER:
		return
	if oyun.durum != "oyun" or oyun.zaman >= 5.5:
		return
	if _kol_tip.is_empty():
		kol_tiplerini_oku()
	var a := clampf((5.5 - oyun.zaman) / 0.5, 0.0, 1.0)
	var fo: float = oyun.denge.figur_olcegi
	var sov := [["carpi", "sicra"], ["kare", "atil"]]
	var ruh := [["carpi", "sondur"], ["kare", "ruzgar"]]
	for t in 2:
		var s: Sovalye = oyun.sovalyeler[t]
		var r: Ruh = oyun.ruhlar[t]
		if s.yandi:
			continue
		if _yazilar[t] != null:
			continue
		var tc: Color = Figur.TAKIM_RENGI[t].lerp(Color.WHITE, 0.45)
		var ps := ekran(s.u, s.v, s.z + 1.8 * fo + 0.45) + Vector2(0.0, -34.0)
		var rs := _kol_ipucu(t * 2, sov, ps, tc, a, true)
		var pr := ekran(r.u, r.v, r.z + 0.9) + Vector2(0.0, -6.0)
		var kutu := _kol_ipucu(t * 2 + 1, ruh, pr, tc, a, false)
		while kutu.intersects(rs) and kutu.position.y > -200.0:
			pr.y -= 4.0
			kutu = _kol_ipucu(t * 2 + 1, ruh, pr, tc, a, false)
		_kol_ipucu(t * 2 + 1, ruh, pr, tc, a, true)

# parcalar: [[tus adi, eylem], ...]. ciz false = yalniz kutuyu hesapla.
func _kol_ipucu(yuva: int, parcalar: Array, p: Vector2, c: Color, a: float, ciz: bool) -> Rect2:
	var boy := 14
	var en := 0.0
	for pc in parcalar:
		en += IPUCU_IKON + 4.0 + yazi.get_string_size(pc[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	en += 14.0 * (parcalar.size() - 1)
	var yer := Vector2(p.x - en * 0.5, p.y).round()
	var kutu := Rect2(yer + Vector2(-5.0, -boy - 3.0), Vector2(en + 10.0, boy + 11.0))
	if not ciz:
		return kutu
	draw_rect(kutu, Color(0, 0, 0, 0.62 * a))
	c.a = a
	var tip: String = _kol_tip[yuva]
	var x := yer.x
	for pc in parcalar:
		var ad: String = pc[0]
		var tr: Color = KolAyari.XBOX_RENK.get(ad, Color.WHITE) if tip == "xbox" else PS_TUS_RENGI.get(ad, Color.WHITE)
		tr.a = a
		var d := _tus_dokusu(tip, ad)
		if d != null:
			draw_texture(d, Vector2(x, yer.y - boy * 0.36 - IPUCU_IKON * 0.5).round(), tr)
		else:
			draw_string(yazi, Vector2(x, yer.y), KolAyari.tus_yazisi_tip(tip, ad).left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, boy, tr)
		x += IPUCU_IKON + 4.0
		draw_string(yazi, Vector2(x, yer.y), pc[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
		x += yazi.get_string_size(pc[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 14.0
	return kutu
