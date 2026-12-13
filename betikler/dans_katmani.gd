extends "res://betikler/karakter_katmani.gd"

# Olum Dansi karakter ve efekt katmani (tek ekran). Ortak karakter_katmani.gd'yi genisletir: figur
# cizimi ve takim halkasi ortak. Burada: dans pozlari (DansFigur) ve pozlar arasi yumusak gecis,
# seyirci (ASCII sablon; tezahurat / sessiz / yuh), cadi (kosede izler), ciftlerin ustunde iki fener
# (vurusta nabiz, bag bonusunda takim rengi), bag bonusu isigi (esler arasi parlayan bag + yerde halka),
# esli figur ve final parcaciklari, seyirci cicekleri ve dunyaya bagli kisa yazilar.
# Hepsi ince karakter hucresine (HUCRE) oturur; once dolgu sonra harf, bulaniklik yok.
# Not: ust sinifin uye adlariyla (_yazilar, _parcalar, _rng, ...) cakismamak icin adlar "d_" onekli.

const KIVILCIM_R := [Color("#ff4a12"), Color("#ffb13c"), Color("#fff0b4")]
const ALTIN_R := [Color("#a06a10"), Color("#ffd23a"), Color("#fff8d0")]
const GRI_R := [Color("#3a3640"), Color("#8a8494"), Color("#d0ccd8")]
const CICEK_RENK := [Color("#ff6aa8"), Color("#ffd23a"), Color("#ff8a4a"), Color("#e8e0ff"), Color("#b0ff8a")]
const TEN := Color("#e0b088")
const GIYSI := [Color("#7a5a3a"), Color("#5a6a3a"), Color("#6a3a3a"), Color("#4a4a6a"), Color("#7a6a4a"),
		Color("#5a4a5a"), Color("#3a5a5a"), Color("#8a6a5a")]

# Seyirci sablonlari (5 x 7; '#' giysi, 'O' bas, 'u' kupa, '*' cicek, digerleri kol/bacak)
const SEYIRCI := {
	"normal": ["     ", "  O  ", " /#\\ ", "/ # u", "  #  ", " / \\ ", " | | "],
	"cosku": ["u   *", "\\ O /", " \\#/ ", "  #  ", "  #  ", " / \\ ", " | | "],
	"sessiz": ["     ", "     ", "  o  ", " |#| ", " |#| ", " / \\ ", " | | "],
	"yuh": ["     ", "  O  ", "\\/#\\/", "  #  ", "  #  ", " / \\ ", " | | "],
}
const CADI := ["    ^    ", "   /*\\   ", "  /   \\  ", "=========", " (o . o) ", "  \\ ~ /  ",
	"  /%%%\\  ", " /%%%%%\\ ", "/ %%%%% \\", "  %%%%%  ", " /%%%%%\\ ", "/%%%%%%%\\"]
const FENER := ["  |  ", "  |  ", "  |  ", " /=\\ ", "[|*|]", "[|*|]", " \\=/ "]

var d_pozlar: Array = [{}, {}, {}, {}]      # oyuncu -> cozulmus poz (yumusak gecis)
var d_yaklas := [0.0, 0.0, 0.0, 0.0]         # ruhun esine yaklasma orani (figur, final)
var d_pq: Array = []                          # renkli parcaciklar
var d_yazilar: Array = []                     # {metin, u, v, z, t, omur, renk, boy}
var d_seyirci: Array = []                     # {u, v, taraf, renk, faz}
var d_sablon_onbellek := {}
var d_rng := RandomNumberGenerator.new()
var d_cicek_birikim := [0.0, 0.0]
var d_flas := [0.0, 0.0, 0.0, 0.0]           # dogru basis parlamasi (1 -> 0)
var d_gri := [0.0, 0.0, 0.0, 0.0]            # hata grilesmesi ve titreme (1 -> 0)

func _ready() -> void:
	super()
	d_rng.seed = 41

func _seyirci_kur() -> void:
	d_seyirci.clear()
	var d: DansDenge = oyun.denge
	if not d.seyirci_goster:
		return      # 13 Aralik (Emre): seyirci cizilmez; cicek / parilti de cikmaz
	var i := 0
	for p in d_seyirci_yerleri():
		var w := OlumDansi.uv(p.x, p.y)
		d_seyirci.append({"u": w.x, "v": w.y, "taraf": 0 if p.x < 0.0 else 1,
			"renk": GIYSI[i % GIYSI.size()], "faz": float(i) * 0.37})
		i += 1

# Seyirci yerleri (a, b): pistin arkasinda yay, yan masalarda, onde uc siluet. Cizim, oyun kurali degil.
# 12 Aralik: arka yaydaki iki seyirci (a = +-2,3) ruhlarin nota hattinin tam arkasina dusuyordu; ayni sayida
# seyirci kalir, yalniz +-2,75'e kaydi (hatlarin ve halkalarin arkasi temiz).
func d_seyirci_yerleri() -> Array:
	return [Vector2(-3.3, -3.9), Vector2(-2.75, -4.7), Vector2(-1.15, -5.2), Vector2(1.15, -5.2),
		Vector2(2.75, -4.7), Vector2(3.3, -3.9), Vector2(-5.9, -1.0), Vector2(-4.8, -2.5),
		Vector2(5.9, -1.0), Vector2(4.8, -2.5), Vector2(-1.0, 5.4), Vector2(0.35, 5.7), Vector2(1.3, 5.3)]

func temizle() -> void:
	d_pozlar = [{}, {}, {}, {}]
	d_yaklas = [0.0, 0.0, 0.0, 0.0]
	d_pq.clear()
	d_yazilar.clear()
	_parcalar.clear()
	d_cicek_birikim = [0.0, 0.0]
	d_flas = [0.0, 0.0, 0.0, 0.0]
	d_gri = [0.0, 0.0, 0.0, 0.0]

func _process(dt: float) -> void:
	if oyun == null or oyun.dizi == null:
		return
	if yalniz_buyucu:
		# FPS: buyuk figur her karede degil, animasyonun kendi hizinda (12 kare/sn) yeniden cizilir
		var kare := int(oyun.zaman * 12.0)
		if kare != _buyucu_son_kare or _buyucu_kp != oyun.kam_px:
			_buyucu_son_kare = kare
			_buyucu_kp = oyun.kam_px
			queue_redraw()
		return
	if _buyucu_dugum == null and oyun.denge.buyucu_figur:
		_buyucu_dugum = Node2D.new()
		_buyucu_dugum.set_script(get_script())
		_buyucu_dugum.yalniz_buyucu = true
		_buyucu_dugum.oyun = oyun
		_buyucu_dugum.name = "Buyucu"
		add_child(_buyucu_dugum)
		_buyucu_dugum.z_index = 0
	if d_seyirci.is_empty():
		_seyirci_kur()
	DansMalzeme.hat_uygula(oyun)   # hat arkasi karartma uniformlari (olum_dansi.gd'ye dokunmadan)
	if not oyun.ekran_dondur:
		var odt := minf(dt, 1.0 / 20.0)
		if not oyun.simule_edildi:
			odt = 0.0
		_poz_guncelle(minf(dt, 1.0 / 20.0) if not oyun.duraklatildi else 0.0)
		_parca_guncelle(odt)
	queue_redraw()

# --- pozlar ---

func es_yonu(o: DansOyuncu) -> float:
	# esin ekrandaki tarafi: mavi sovalye ve kirmizi ruhun esi sagda
	var sag := (o.takim == 0 and o.rol == 0) or (o.takim == 1 and o.rol == 1)
	return 1.0 if sag else -1.0

func _poz_suresi(o: DansOyuncu) -> float:
	match o.poz:
		"tutma":
			return o.tutma_t
		"dondurme", "kaldirma", "egilme":
			return o.figur_t
		"tekle":
			return oyun.denge.tekleme_suresi - o.tekle_kalan
	return oyun.zaman

func hedef_poz(o: DansOyuncu) -> Dictionary:
	var vk: float = oyun.vurus_konumu()
	var e := es_yonu(o)
	if o.rol == 0:
		return DansFigur.sovalye_coz(DansFigur.sovalye_ham(o.poz, _poz_suresi(o), vk, e))
	return DansFigur.ruh_coz(DansFigur.ruh_ham(o.poz, _poz_suresi(o), vk, e))

func _poz_guncelle(dt: float) -> void:
	for i in 4:
		var o: DansOyuncu = oyun.oyuncular[i]
		var h := hedef_poz(o)
		if d_pozlar[i].is_empty() or dt <= 0.0 and oyun.ekran_dondur:
			d_pozlar[i] = h
		else:
			# dogru basista adim "oturur": hizli gecis; donus ve figurler kendi icinde akar
			var hiz := 30.0 if o.poz != "bekle" and o.poz != "bag" else 14.0
			d_pozlar[i] = DansFigur.karistir(d_pozlar[i], h, 1.0 - exp(-dt * hiz))
		var yak := 1.0 if o.poz in ["dondurme", "kaldirma", "egilme", "final"] else 0.0
		d_yaklas[i] = lerpf(d_yaklas[i], yak, 1.0 - exp(-dt * 9.0))

# Figurun dunyadaki koku (u, v, z) ve bakis yonu
func figur_koku(i: int) -> Vector3:
	var o: DansOyuncu = oyun.oyuncular[i]
	var d: DansDenge = oyun.denge
	var y: Vector2 = oyun.figur_yeri(o)
	if d_gri[i] > 0.0:
		# hata: karakter kisa sure titrer (yalniz figur; hedef halkasi durus yerinde sabit kalir)
		y.x += sin(oyun.zaman * 75.0) * 0.06 * d_gri[i]
	var w := OlumDansi.uv(y.x, y.y)
	if o.rol == 0:
		return Vector3(w.x, w.y, d.pist_yuksekligi)
	# ruh figurde ve finalde esine yaklasir
	var es_y: Vector2 = oyun.figur_yeri(oyun.es(o))
	var ew := OlumDansi.uv(es_y.x, es_y.y)
	w = w.lerp(ew, 0.45 * d_yaklas[i])
	return Vector3(w.x, w.y, d.pist_yuksekligi + d.ruh_yuksekligi)

func figur_yonu(i: int) -> float:
	var o: DansOyuncu = oyun.oyuncular[i]
	var e := es_yonu(o)
	var dir := OlumDansi.uv(e * 0.8, 1.0)
	var don: float = d_pozlar[i].get("don", 0.0) if not d_pozlar[i].is_empty() else 0.0
	# donus esin tarafina gore aynalanir: iki figur de kameraya dogru doner (yan yatip cubuga donmez)
	return atan2(dir.y, dir.x) - e * don

# Figurun yerel noktasinin ekran yeri (_figur ile ayni donusum)
func yerel_ekran(i: int, p: Vector3) -> Vector2:
	var k := figur_koku(i)
	var yon := figur_yonu(i)
	var f := Vector2(cos(yon), sin(yon))
	var pp := Vector2(-f.y, f.x)
	var kok := ekran(k.x, k.y, k.z)
	var fo: float = oyun.denge.figur_olcegi
	return kok + (ekran(k.x + p.y * f.x + p.x * pp.x, k.y + p.y * f.y + p.x * pp.y, k.z + p.z) - kok) * fo

# --- isik (taverna: sicak, sol ustteki somineden ve mesalelerden) ---

func _isik(_u: float, _v: float) -> float:
	return 1.38 + 0.25 * oyun.nabiz   # 12 Aralik: figurler daha aydinlik (eski 1,2)

func _isik_yonu(_wu: float, _wv: float, _wz: float, _kok: Vector2, _tutustu: bool) -> Vector2:
	return Vector2(-0.55, -1.0).normalized()

# --- parcaciklar ---

func _pe(u: float, v: float, z: float, hiz: Vector3, omur: float, harfler: Array, renkler: Array,
		agir := false) -> void:
	if d_pq.size() > 360:
		return
	d_pq.append({"u": u, "v": v, "z": z, "h": hiz, "t": 0.0, "omur": omur, "g": harfler, "r": renkler, "agir": agir})

func _patlama(u: float, v: float, z: float, n: int, hiz: float, omur: float, harfler: Array,
		renkler: Array, yukari := 1.5, agir := true) -> void:
	for i in n:
		var ac := TAU * (float(i) + d_rng.randf() * 0.5) / float(n)
		var hz := hiz * (0.6 + d_rng.randf() * 0.6)
		_pe(u, v, z, Vector3(cos(ac) * hz, sin(ac) * hz, yukari * (0.5 + d_rng.randf())),
				omur * (0.7 + d_rng.randf() * 0.5), harfler, renkler, agir)

static func _renk3(c: Color) -> Array:
	return [c.darkened(0.6), c, c.lerp(Color.WHITE, 0.6)]

func _yazi(metin: String, u: float, v: float, z: float, renk: Color, omur := 0.8, boy := 18) -> void:
	# ayni yerdeki eski yazi yenisine yer acar
	d_yazilar = d_yazilar.filter(func(y): return absf(y["u"] - u) > 0.3 or absf(y["v"] - v) > 0.3)
	d_yazilar.append({"metin": metin, "u": u, "v": v, "z": z, "t": 0.0, "omur": omur, "renk": renk, "boy": boy})

func _parca_guncelle(dt: float) -> void:
	var kalan := []
	for q in d_pq:
		q["t"] += dt
		if q["t"] >= q["omur"]:
			continue
		var h: Vector3 = q["h"]
		q["u"] += h.x * dt
		q["v"] += h.y * dt
		q["z"] = maxf(oyun.denge.pist_yuksekligi, q["z"] + h.z * dt)
		if q["agir"]:
			h.z -= 9.0 * dt
			if q["z"] <= oyun.denge.pist_yuksekligi + 0.001:
				h = Vector3(h.x * 0.3, h.y * 0.3, 0.0)    # yere dusen cicek kalir
			q["h"] = h
		kalan.append(q)
	d_pq = kalan
	for y in d_yazilar:
		y["t"] += dt
	d_yazilar = d_yazilar.filter(func(y): return y["t"] < y["omur"])
	if dt <= 0.0:
		return
	var d: DansDenge = oyun.denge
	for i in 4:
		d_flas[i] = maxf(0.0, d_flas[i] - dt / maxf(d.parlama_suresi, 0.01))
		d_gri[i] = maxf(0.0, d_gri[i] - dt / maxf(d.tekleme_suresi, 0.01))
	_olaylar()
	_surekli(dt)

func _olaylar() -> void:
	var d: DansDenge = oyun.denge
	for e in oyun.efekt_olaylari:
		match e["tur"]:
			# Takim karari (12 Aralik): geri bildirim karakterin kendisinde. Dogru basista karakter takim
			# renginde kisa parlar (kontur + hucre rengi, bloom yok); kacirinca / yanlis basinca grilesir ve
			# titrer (tekleme pozu). Yazi ve halka patlamasi arayuzde, hedef halkasinda.
			"isabet":
				var i: int = e["oyuncu"]
				d_flas[i] = 1.0 if e["kalite"] == 2 else 0.7
				d_gri[i] = 0.0
			"kacti", "yanlis":
				d_gri[e["oyuncu"]] = 1.0
				d_flas[e["oyuncu"]] = 0.0
			"tutma_bitti":
				if not e["basarili"]:
					d_gri[e["oyuncu"]] = 1.0
			"carpan":
				# carpan kademesi: karakterin yanindaki rozet nabiz atar (arayuz); burada kucuk altin kivilcim
				var i3: int = e["oyuncu"]
				var k3 := figur_koku(i3)
				_patlama(k3.x, k3.y, k3.z + 1.0, 8, 2.0, 0.4, ["+", "*"], ALTIN_R, 1.6, false)
			"bag":
				var t: int = e["takim"]
				var m := _cift_merkezi(t)
				var tr: Color = Figur.TAKIM_RENGI[t]
				for j in 36:
					var ac := TAU * float(j) / 36.0
					_pe(m.x, m.y, d.pist_yuksekligi + 0.2, Vector3(cos(ac) * 4.5, sin(ac) * 4.5, 0.6), 0.55,
							["@", "O", "o"], _renk3(tr))
				_patlama(m.x, m.y, 1.6, 24, 3.0, 0.8, ["*", "+", "@"], _renk3(tr.lerp(Color.WHITE, 0.3)), 2.5)
				_yazi("Bağ Bonusu!", m.x, m.y, 3.4, tr.lerp(Color.WHITE, 0.35), 1.1, 30)   # buyuk ama kisa (12 Aralik)
			"bag_bitti":
				var t2: int = e["takim"]
				var m2 := _cift_merkezi(t2)
				_yazi("Bağ koptu", m2.x, m2.y, 3.2, Color("#9a94a4"), 0.9, 18)
			"figur":
				var t3: int = e["takim"]
				var m3 := _cift_merkezi(t3)
				if e["basarili"]:
					_patlama(m3.x, m3.y, 1.4, 34, 3.2, 1.0, ["*", "@", "o", "+"], _renk3(Color("#ff8ac8")), 3.0)
					_patlama(m3.x, m3.y, 2.0, 20, 2.0, 1.2, ["*", "+"], ALTIN_R, 2.0)
					_yazi(preload("res://betikler/arayuz_stil.gd").gotik(OlumDansi.FIGUR_ADLARI[e["figur"]]) + "!", m3.x, m3.y, 3.5, Color("#ffb0e0"), 1.2, 28)
				else:
					_patlama(m3.x, m3.y, 1.0, 10, 1.2, 0.6, ["x", "~", "."], GRI_R, 0.6, false)
					_yazi("Figür bozuldu", m3.x, m3.y, 3.2, Color("#9a94a4"), 1.0, 18)
			"final":
				var t4: int = e["takim"]
				var m4 := _cift_merkezi(t4)
				if e["basarili"]:
					for j in 3:
						_patlama(m4.x, m4.y, 2.0 + j * 0.4, 30, 3.6, 1.6, ["*", "@", "+", "o", "#"],
								_renk3(CICEK_RENK[j]), 4.0)
					_yazi("Kapanış Pozu!", m4.x, m4.y, 3.7, Color("#ffd23a"), 2.4, 30)
				else:
					_yazi("Kapanış bozuldu", m4.x, m4.y, 3.3, Color("#9a94a4"), 2.0, 18)

# Surekli efektler: tutma donusu izi, bag bonusu kivilcimlari, seyirci cicekleri
func _surekli(dt: float) -> void:
	var d: DansDenge = oyun.denge
	for i in 4:
		var o: DansOyuncu = oyun.oyuncular[i]
		if o.tutulan >= 0 and d_rng.randf() < dt * 22.0:
			var k := figur_koku(i)
			var ac: float = oyun.zaman * 9.0 + d_rng.randf()
			var r := 0.75 if i % 2 == 0 else 0.6
			_pe(k.x + cos(ac) * r, k.y + sin(ac) * r, k.z + 0.4 + d_rng.randf() * 1.2,
					Vector3(-sin(ac) * 2.0, cos(ac) * 2.0, 0.3), 0.45, ["~", "-", "."],
					_renk3(Figur.TAKIM_RENGI[o.takim].lerp(Color.WHITE, 0.4)))
	for t in 2:
		if oyun.bag_aktif[t] and d_rng.randf() < dt * 14.0:
			var m := _cift_merkezi(t)
			var ac2 := d_rng.randf() * TAU
			_pe(m.x + cos(ac2) * 1.6, m.y + sin(ac2) * 1.6, d.pist_yuksekligi + 0.1,
					Vector3(0.0, 0.0, 1.2 + d_rng.randf()), 0.7, ["*", "+", "."], _renk3(Figur.TAKIM_RENGI[t]))
		# tezahurat: o tarafin seyircisi cicek atar (pistin cifte dogru)
		if oyun.seyirci_durum[t] == "tezahurat" and oyun.oyunda():
			d_cicek_birikim[t] += dt * 5.0
			while d_cicek_birikim[t] >= 1.0:
				d_cicek_birikim[t] -= 1.0
				_cicek_at(t)

func _cicek_at(t: int) -> void:
	var adaylar := d_seyirci.filter(func(s): return s["taraf"] == t)
	if adaylar.is_empty():
		return
	var s: Dictionary = adaylar[d_rng.randi() % adaylar.size()]
	var m := _cift_merkezi(t)
	var hedef := m + Vector2(d_rng.randfn(0.0, 0.9), d_rng.randfn(0.0, 0.9))
	var sure := 0.9 + d_rng.randf() * 0.3
	var h := Vector3((hedef.x - s["u"]) / sure, (hedef.y - s["v"]) / sure, 4.4)
	var c: Color = CICEK_RENK[d_rng.randi() % CICEK_RENK.size()]
	_pe(s["u"], s["v"], 1.6, h, sure + 1.4, ["@", "*", "@"], [c.darkened(0.5), c, c.lerp(Color.WHITE, 0.4)], true)

func _cift_merkezi(t: int) -> Vector2:
	var a := OlumDansi.uv(oyun.denge.sovalye_yeri.x * (1.0 if t == 0 else -1.0), oyun.denge.sovalye_yeri.y)
	var b := OlumDansi.uv(oyun.denge.ruh_yeri.x * (1.0 if t == 0 else -1.0), oyun.denge.ruh_yeri.y)
	return (a + b) * 0.5

# --- cizim ---

func _ciz() -> void:
	if yalniz_buyucu:
		if oyun != null:
			_ol = oyun.olcek
			_kp = oyun.kam_px
			_buyucu_ciz(OlumDansi.uv(0.0, -5.95))
		return
	if oyun == null or oyun.dizi == null:
		return
	_ol = oyun.olcek
	_kp = oyun.kam_px
	for t in 2:
		if oyun.bag_aktif[t]:
			var m := _cift_merkezi(t)
			var tr: Color = Figur.TAKIM_RENGI[t]
			var a: float = 0.55 + 0.45 * oyun.nabiz
			_halka_ciz(m.x, m.y, oyun.denge.pist_yuksekligi, 2.0, Color(tr.r, tr.g, tr.b, a), "=")
	_parcalari_ciz(false)
	# derinlige gore sirali: ekranda asagida duran (u - v buyuk) one gelir
	var liste := []
	for i in 4:
		if d_pozlar[i].is_empty():
			continue
		var k := figur_koku(i)
		liste.append({"tur": "figur", "n": i, "d": k.x - k.y})
	for s in d_seyirci:
		liste.append({"tur": "seyirci", "n": s, "d": s["u"] - s["v"]})
	var cw := OlumDansi.uv(0.0, -5.95)
	if _buyucu_dugum == null:
		liste.append({"tur": "cadi", "n": cw, "d": cw.x - cw.y})
	liste.sort_custom(func(x, y): return x["d"] < y["d"])
	for f in liste:
		match f["tur"]:
			"figur":
				_figur_ciz(f["n"])
			"seyirci":
				_seyirci_ciz(f["n"])
			"cadi":
				_cadi_ciz(f["n"])
	for t in 2:
		if oyun.bag_aktif[t]:
			_bag_isigi(t)
		_fener_ciz(t)
	_parcalari_ciz(true)
	_yazilari_ciz_d()

func _figur_ciz(i: int) -> void:
	var o: DansOyuncu = oyun.oyuncular[i]
	var k := figur_koku(i)
	var yon := figur_yonu(i)
	var uz: Array
	if o.rol == 0:
		uz = DansFigur.sovalye_uzuvlar(d_pozlar[i], oyun.zaman * 2.0)
	else:
		uz = DansFigur.ruh_uzuvlar(d_pozlar[i], oyun.zaman * 1.4 + i, oyun.denge.ruh_olcegi)
	var tr: Color = Figur.TAKIM_RENGI[o.takim]
	var fl: float = d_flas[i]
	figur_ton = Color(tr.r, tr.g, tr.b, 0.0)
	figur_kontur = Color(0, 0, 0, 0)
	figur_gri = 0.0
	if fl > 0.0:
		var parlak := tr.lerp(Color.WHITE, 0.35)
		figur_ton = Color(parlak.r, parlak.g, parlak.b, 0.55 * fl)
		figur_kontur = Color(tr.r, tr.g, tr.b, fl)
	elif d_gri[i] > 0.0:
		figur_gri = minf(1.0, d_gri[i] * 1.6) * 0.85
	# Figur hucresi (12 Aralik, karakterler buyudu): figur s kat kucuk hesaplanip cizim s kat buyutulur;
	# ekranda boyu ayni, hucresi 3,2x5,4 yerine (3,2x5,4)*s (denge.figur_hucre_olcegi; 1,2 -> 3,84x6,48).
	# Hucre sayisi s^2 kat azalir (FPS). Kamera sabit oldugu icin izgara yine dunyaya sabit.
	var s: float = oyun.denge.figur_hucre_olcegi
	var ol0 := _ol
	var kp0 := _kp
	if s != 1.0:
		_ol = ol0 / s
		_kp = kp0 / s
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	_figur(uz, k.x, k.y, k.z, yon, o.takim, o, o.rol == 0)
	if s != 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_ol = ol0
		_kp = kp0
	figur_ton = Color(0, 0, 0, 0)
	figur_kontur = Color(0, 0, 0, 0)
	figur_gri = 0.0

# Bag bonusu: esler arasinda takim renginde parlayan bag (el ele), dalgalanir
func _bag_isigi(t: int) -> void:
	var s: Dictionary = d_pozlar[t * 2]
	var r: Dictionary = d_pozlar[t * 2 + 1]
	if s.is_empty() or r.is_empty():
		return
	var es_s := "sag_el" if es_yonu(oyun.oyuncular[t * 2]) > 0.0 else "sol_el"
	var es_r := "sag_el" if es_yonu(oyun.oyuncular[t * 2 + 1]) > 0.0 else "sol_el"
	var a := yerel_ekran(t * 2, s[es_s])
	var b := yerel_ekran(t * 2 + 1, (r[es_r] as Vector3) * oyun.denge.ruh_olcegi)
	var tr: Color = Figur.TAKIM_RENGI[t]
	var n := int(a.distance_to(b) / HUCRE.x)
	if n < 2:
		return
	var son := Vector2i(-99999, -99999)
	for j in range(n + 1):
		var f := float(j) / float(n)
		var p := a.lerp(b, f)
		p.y += sin(f * 9.0 - oyun.zaman * 10.0) * 7.0 * sin(f * PI)
		var h := Vector2i(floori(p.x / HUCRE.x), floori(p.y / HUCRE.y))
		if h == son:
			continue
		son = h
		var parlak := 0.5 + 0.5 * sin(f * 12.0 - oyun.zaman * 14.0)
		var c := tr.lerp(Color.WHITE, 0.25 + 0.5 * parlak)
		var yer := Vector2(h) * HUCRE
		for dy in [-1, 0, 1]:
			var yy := yer + Vector2(0.0, dy * HUCRE.y)
			draw_rect(Rect2(yy, HUCRE + Vector2(0.4, 0.4)), Color(tr.r * 0.3, tr.g * 0.3, tr.b * 0.3, 0.9))
			draw_char(yazi, yy + Vector2(0.2, _taban), "*" if dy == 0 and parlak > 0.6 else "~", BOY,
					c if dy == 0 else tr)

func _halka_ciz(wu: float, wv: float, z: float, r: float, renk: Color, harf: String) -> void:
	var n := maxi(24, int(r * _ol * 1.75))
	var onceki := Vector2i(-99999, -99999)
	var dolgu := Color(renk.r * 0.3, renk.g * 0.3, renk.b * 0.3, renk.a)
	for i in n:
		var a: float = TAU * float(i) / float(n) + oyun.zaman * 0.6
		var e := ekran(wu + cos(a) * r, wv + sin(a) * r, z)
		var h := Vector2i(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y))
		if h == onceki:
			continue
		onceki = h
		var yer := Vector2(h) * HUCRE
		draw_rect(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), dolgu)
		draw_char(yazi, yer + Vector2(0.2, _taban), harf if i % 3 != 0 else "*", BOY, renk)

func _parcalari_ciz(ust: bool) -> void:
	for q in d_pq:
		var yas: float = clampf(q["t"] / q["omur"], 0.0, 1.0)
		if (q["z"] > oyun.denge.pist_yuksekligi + 0.25) != ust:
			continue
		var g: Array = q["g"]
		var r: Array = q["r"]
		var c: Color = (r[2] as Color).lerp(r[1], yas).lerp(r[0], yas * yas)
		c.a = 1.0 - yas * yas
		var harf: String = g[clampi(int(yas * g.size()), 0, g.size() - 1)]
		var dolgu := Color(c.r * 0.35, c.g * 0.35, c.b * 0.35, c.a * 0.85)
		var h := _hucre(ekran(q["u"], q["v"], q["z"]))
		var obek := 2 if yas < 0.2 else 1
		for oy in obek:
			for ox in obek:
				_harf(h + Vector2(ox, oy) * HUCRE, harf, c, dolgu)

func _hucre(e: Vector2) -> Vector2:
	return Vector2(floori(e.x / HUCRE.x), floori(e.y / HUCRE.y)) * HUCRE

func _harf(yer: Vector2, harf: String, c: Color, dolgu: Color) -> void:
	draw_rect(Rect2(yer, HUCRE + Vector2(0.4, 0.4)), dolgu)
	if harf != " ":
		draw_char(yazi, yer + Vector2(0.2, _taban), harf, BOY, c)

# Sablon (satir dizisi) bir ekran noktasina ortalanmis, alt kenari orada. buyut: her harf buyut x buyut hucre.
func _sablon_ciz(satirlar: Array, alt_orta: Vector2, renk_f: Callable, buyut: int, anahtar: String) -> void:
	var hucreler: Array
	if anahtar != "" and d_sablon_onbellek.has(anahtar):
		hucreler = d_sablon_onbellek[anahtar]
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
			d_sablon_onbellek[anahtar] = hucreler
	var boyut: Vector2i = hucreler[0]
	var bas := _hucre(alt_orta) - Vector2(floori(boyut.x * buyut / 2.0), boyut.y * buyut) * HUCRE
	var blok := HUCRE * buyut + Vector2(0.4, 0.4)
	for i in range(1, hucreler.size()):
		var h: Array = hucreler[i]
		var yer: Vector2 = bas + (h[0] as Vector2) * buyut * HUCRE
		draw_rect(Rect2(yer, blok), h[3])
		for by in buyut:
			for bx in buyut:
				draw_char(yazi, yer + Vector2(bx, by) * HUCRE + Vector2(0.2, _taban), h[1], BOY, h[2])

func _seyirci_ciz(s: Dictionary) -> void:
	var durum: String = oyun.seyirci_durum[s["taraf"]]
	var kip := "normal"
	match durum:
		"tezahurat":
			kip = "cosku"
		"sessiz":
			kip = "sessiz"
		"yuh":
			kip = "yuh"
	var alt := ekran(s["u"], s["v"], 0.0)
	# tezahuratta vurusla ziplar; yuhta yumruk sallar (bir hucre)
	if kip == "cosku":
		alt.y -= roundf(oyun.nabiz * 2.0) * HUCRE.y
	elif kip == "normal" and fmod(float(oyun.vurus_sayisi) + s["faz"] * 3.0, 4.0) < 1.0:
		alt.y -= HUCRE.y * oyun.nabiz
	var giysi: Color = s["renk"]
	var rf := func(ch: String) -> Color:
		match ch:
			"O", "o":
				return TEN
			"#":
				return giysi.lerp(Color.WHITE, 0.15)
			"u":
				return Color("#e0a040")
			"*":
				return Color("#ff6aa8")
		return giysi.darkened(0.25)
	_sablon_ciz(SEYIRCI[kip], alt, rf, 2, "sey_%s_%s" % [kip, giysi.to_html()])
	if kip == "yuh" and fmod(oyun.zaman + s["faz"], 1.2) < 0.7:
		var p := ekran(s["u"], s["v"], 1.75)
		_kisa_yazi("BUU!", p + Vector2(0.0, -6.0), Color("#c0a0a0"), 14)

# 13 Aralik (Emre): ASCII cadi yerine Kaan'in ruh yiyen buyucusu (Figur.buyucu iskeleti, oyunun kendi ASCII cizicisi).
var _buyucu_durum := "bekleme"
var _buyucu_t0 := 0.0
var _buyucu_bagli := false
var yalniz_buyucu := false          # true: bu dugum yalniz buyucuyu cizer (ana katmanin cocugu)
var _buyucu_dugum: Node2D = null
var _buyucu_son_kare := -1
var _buyucu_kp := Vector2.ZERO

func _buyucu_oynat(durum: String) -> void:
	_buyucu_durum = durum
	_buyucu_t0 = oyun.zaman

func _buyucu_ciz(w: Vector2) -> void:
	if not _buyucu_bagli:
		_buyucu_bagli = true
		oyun.bag_bonusu_basladi.connect(func(_t): _buyucu_oynat("kahkaha"))
		oyun.esli_figur.connect(func(_t, basarili, _tur): if basarili: _buyucu_oynat("kahkaha"))
		oyun.final_pozu.connect(func(_t, basarili): if basarili: _buyucu_oynat("kahkaha"))
		oyun.asama_degisti.connect(func(asama): if int(asama) > 1: _buyucu_oynat("buyu"))
	var t: float = oyun.zaman - _buyucu_t0
	if _buyucu_durum != "bekleme" and (t < 0.0 or t >= 1.6):
		_buyucu_durum = "bekleme"
	if _buyucu_durum == "bekleme":
		t = oyun.zaman
	var onceki_halka := figur_halka
	figur_halka = false      # buyucu takimsiz: ayak altinda takim halkasi yok
	_figur(Figur.buyucu(_buyucu_durum, t), w.x, w.y, 0.45, -PI / 4.0, 0, null, false)
	figur_halka = onceki_halka

func _cadi_ciz(w: Vector2) -> void:
	if oyun.denge.buyucu_figur:
		_buyucu_ciz(w)
		return
	var alt := ekran(w.x, w.y, 0.0)
	var goz_ac := fmod(oyun.zaman, 3.7) > 0.15
	var rf := func(ch: String) -> Color:
		match ch:
			"o":
				return Color("#e8ff6a") if goz_ac else Color("#2a3a1a")
			".", "~":
				return Color("#6ab04a")
			"(", ")", "\\", "/":
				return Color("#3a1a4a")
			"=", "^":
				return Color("#5a2a7a")
			"*":
				return Color("#ffd23a")
			"%":
				return Color("#4a2060")
		return Color("#6a3a8a")
	_sablon_ciz(CADI, alt, rf, 2, "cadi_%s" % str(goz_ac))
	var p := ekran(w.x, w.y, 0.0) + Vector2(0.0, 16.0)
	_kisa_yazi("Büyücü", p, Color("#c080ff"), 13)

func _fener_ciz(t: int) -> void:
	var m := _cift_merkezi(t)
	var alt := ekran(m.x, m.y, 2.95)
	var tr: Color = Figur.TAKIM_RENGI[t]
	var isik := Color("#ffd27a").lerp(tr.lerp(Color.WHITE, 0.2), 1.0 if oyun.bag_aktif[t] else 0.0)
	var parlak: float = 0.6 + 0.4 * oyun.nabiz
	var ic := Color(isik.r * parlak, isik.g * parlak, isik.b * parlak)
	var rf := func(ch: String) -> Color:
		if ch == "*":
			return ic.lerp(Color.WHITE, 0.4 * oyun.nabiz)
		if ch == "|" or ch == "[" or ch == "]":
			return Color("#5a5a64")
		return Color("#8a7a5a")
	_sablon_ciz(FENER, alt, rf, 2, "")

func _kisa_yazi(metin: String, p: Vector2, c: Color, boy: int) -> void:
	var yazi: Font = preload("res://betikler/arayuz_stil.gd").gotik_yazi()     # 13 Aralik: tek yazi tipi (Grenze Gotisch)
	metin = preload("res://betikler/arayuz_stil.gd").gotik(metin)
	boy += 4
	var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var yer := Vector2(p.x - en * 0.5, p.y)
	draw_rect(Rect2(yer + Vector2(-3.0, -boy), Vector2(en + 6.0, boy + 4.0)), Color(0, 0, 0, 0.6 * c.a))
	draw_string(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

func _yazilari_ciz_d() -> void:
	var yazi: Font = preload("res://betikler/arayuz_stil.gd").gotik_yazi()     # 13 Aralik: tek yazi tipi (Grenze Gotisch)
	for y in d_yazilar:
		var yas: float = y["t"] / y["omur"]
		var c: Color = y["renk"]
		c.a = 1.0 if yas < 0.75 else (1.0 - yas) / 0.25
		var p := ekran(y["u"], y["v"], y["z"] + yas * 0.5)
		var boy: int = y["boy"] + 6
		var en := yazi.get_string_size(y["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
		var yer := Vector2(p.x - en * 0.5, p.y)
		draw_rect(Rect2(yer + Vector2(-5.0, -boy), Vector2(en + 10.0, boy + 6.0)), Color(0, 0, 0, 0.7 * c.a))
		draw_string_outline(yazi, yer, y["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 4, Color(0, 0, 0, c.a))
		draw_string(yazi, yer, y["metin"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
