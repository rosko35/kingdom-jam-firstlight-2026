extends Control

# Golge Mahzeni gostergeleri (YER TUTUCU; son hali Emirhan'in): yari ayirici, her yarinin
# ustunde takim adi + muhur sayaci + bekleme sureleri, ustte ortada kalan sure, ortada geri
# sayim / sonuc / duraklatma, ilk 5 sn her yarida tus ipuclari.

const Stil = preload("res://betikler/arayuz_stil.gd")
const IkonIpucu = preload("res://betikler/ikon_ipucu.gd")

var oyun: Node = null
var yazi: SystemFont

const YARI_EN := 960.0

# Konum ve boyut sabitleri tek yerde (px). Degerler eskisiyle ayni; denge dosyasina tasinip
# tasinmayacagi Ali'ye soru (yerlesim sanat/arayuz, oynanis degeri degil).
const YERLESIM := {
	"ayirici_siyah": Rect2(956.0, 0.0, 8.0, 1080.0),
	"ayirici_cizgi": Rect2(959.0, 0.0, 2.0, 1080.0),
	"panel": Rect2(8.0, 8.0, 944.0, 92.0),          # yariya gore
	"panel_sol": 24.0,
	"ad_y": 40.0, "ad_boy": 26,
	"muhur_bosluk": 24.0,                           # ad genisliginden sonra
	"muhur_y": 40.0, "muhur_boy": 24,
	"alt_y": 76.0, "alt_boy": 17,
	"kivilcim_x": 190.0, "isik_x": 400.0, "uyari_x": 560.0,
	"puan_x": 600.0, "puan_y": 40.0, "puan_boy": 20,
	"sure": Rect2(900.0, 104.0, 120.0, 40.0), "sure_y": 134.0, "sure_boy": 26,
	"geri_sayim": Rect2(760.0, 380.0, 400.0, 130.0), "geri_sayim_y": 480.0, "geri_sayim_boy": 92,
	"duraklat": Rect2(660.0, 450.0, 600.0, 130.0),
	"ipucu_y": [1026.0, 1054.0], "ipucu_boy": 16,
	"sonuc": Rect2(360.0, 330.0, 1200.0, 400.0),
}

# muhur_kapandi: o yuvanin "[!]" uyarisi (yuva sirasi -> baslangic zamani, oyun.zaman)
const KAPANDI_SURESI := 1.2
const KAPANDI_HZ := 8.0
const KAPANDI_RENGI := Color("#ff5a4a")

var _kapandi := [{}, {}]
var _bagli := false

func _ready() -> void:
	yazi = Dokular.yazi_tipi(700)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if oyun == null or oyun.mahzen == null:
		return
	if not _bagli and oyun.has_signal("muhur_kapandi"):
		oyun.muhur_kapandi.connect(_muhur_kapandi)
		_bagli = true
	queue_redraw()

func _muhur_kapandi(takim: int, sira: int) -> void:
	_kapandi[takim][sira] = oyun.zaman

# 8 Hz yanip sonen [!] gorunur mu (yuva sirasi)? Tur sifirlaninca zaman geri sarilir: eski kayit gecersiz.
func _kapandi_acik(t: int, sira: int) -> bool:
	if not _kapandi[t].has(sira):
		return false
	var gecen: float = oyun.zaman - _kapandi[t][sira]
	if gecen < 0.0 or gecen >= KAPANDI_SURESI:
		return false
	return int(floor(gecen * KAPANDI_HZ * 2.0)) % 2 == 0

func _yaz(metin: String, yer: Vector2, c: Color, boy := 16) -> void:
	draw_string_outline(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 4, Color(0.02, 0.02, 0.04, 0.85 * c.a))   # seffaf HUD: ince koyu kontur
	draw_string(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

# Dugme adi oyuncunun kol tipine gore (13 Aralik, Emre): ixler = oyuncu siralari (0 mavi sovalye, 1 mavi ruh,
# 2 kirmizi sovalye, 3 kirmizi ruh); kollar farkliysa "Carpi/A".
func _tus(ad: String, ixler: Array) -> String:
	var adlar: Array = []
	var gl = oyun.get("girdiler") if oyun != null else null
	for ix in ixler:
		var y: int = ix
		if gl is Array and ix < gl.size() and gl[ix] != null:
			y = gl[ix].yuva
		var s := KolAyari.tus_yazisi(y, ad)
		if not adlar.has(s):
			adlar.append(s)
	return "/".join(adlar)

# --- beceri karolari (13 Aralik, Emre): MMORPG tarzi ikon karosu, altinda oyuncunun kol tipine gore dugme adi ---
var ipuclari_goster := false                   # yazili tus ipuclari kapali (true = eski alt satirlar)
func _beceri_karosu(x: float, y: float, ikon_ad: String, tus: String, ix: int, kalan: float, toplam: float, tr: Color, etkin := true) -> void:
	var oran := clampf(kalan / maxf(toplam, 0.001), 0.0, 1.0)
	SkillKaro.ciz(self, Vector2(x, y), 48.0, ikon_ad, oran, maxf(kalan, 0.0), tr.lerp(Color.WHITE, 0.35), yazi, etkin)
	_kol_ikon(tus, ix, Vector2(x + 24.0, y + 62.0), 24.0, etkin)

# Karonun altindaki dugme LOGOSU (oyuncunun kol tipine gore); ikon yoksa eski dugme adi yazisi.
func _kol_ikon(ad: String, ix: int, m: Vector2, boy: float, etkin: bool) -> void:
	var yv: int = ix
	var gl = oyun.get("girdiler") if oyun != null else null
	if gl is Array and ix < gl.size() and gl[ix] != null:
		yv = gl[ix].yuva
	var doku := KolAyari.ikon(yv, ad)
	if doku == null:
		_orta_x(_tus(ad, [ix]), m.x, m.y + 4.0, Color("#e8ded4") if etkin else Color("#8a8090"), 14)
		return
	var renk := IkonIpucu.ikon_rengi(KolAyari.tip(yv), ad)
	if not etkin:
		renk = renk.lerp(Color("#8a8090"), 0.6)
	draw_texture_rect(doku, Rect2(m - Vector2(boy, boy) * 0.5, Vector2(boy, boy)), false, renk)

func _orta_x(metin: String, x: float, y: float, c: Color, boy := 16) -> void:
	var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	_yaz(metin, Vector2(x - en * 0.5, y), c, boy)

func _draw() -> void:
	if oyun == null or oyun.mahzen == null:
		return
	# yari ayirici
	draw_rect(YERLESIM["ayirici_siyah"], Color(0, 0, 0, 1))
	draw_rect(YERLESIM["ayirici_cizgi"], Color("#5a4a72"))
	for t in 2:
		_panel(t)
	_sure()
	if oyun.durum == "geri_sayim":
		var n := int(ceil(oyun.geri_sayim))
		Stil.gotik_orta(self, str(n) if n > 0 else "BASLA", 960.0, YERLESIM["geri_sayim_y"] + 8.0, Color("#d8c4ff"), 120, 12)
		Stil.susleme(self, 960.0, YERLESIM["geri_sayim_y"] + 48.0, Color("#b49ad0", 0.85), 6, 18)
	elif ipuclari_goster and oyun.durum == "oyun" and oyun.oyun_zamani < 5.0:
		_ipuclari()
	elif oyun.durum == "sonuc":
		_sonuc()
	if oyun.duraklatildi and not oyun.has_node("DuraklatmaMenusu"):     # secenekli menu varsa o cizer
		Stil.panel(self, YERLESIM["duraklat"], Color("#9a84c8"), 18, Color(0, 0, 0, 0.85))
		Stil.gotik_orta(self, "DURAKLATILDI", 960.0, 518.0, Color("#d8c4ff"), 56, 0)
		IkonIpucu.ciz(self, 960.0, 560.0, [["options", "Devam"]], IkonIpucu.menu_tipi(), true, 18, Color("#9a8fa8"), 34.0)

func _panel(t: int) -> void:
	var x0 := YARI_EN * t
	var c: Color = Figur.TAKIM_RENGI[t]
	var s = oyun.sovalyeler[t]
	var r = oyun.ruhlar[t]
	var d: MahzenDenge = oyun.denge
	var sol: float = x0 + YERLESIM["panel_sol"]
	var pr: Rect2 = YERLESIM["panel"]
	var pr2 := Rect2(x0 + pr.position.x, pr.position.y, pr.size.x, pr.size.y)
	# seffaf HUD (13 Aralik, Emre): panel zemini ve cercevesi yok
	#Stil.ust_susleme(self, pr2, c, 18, "†")
	Stil.gotik_yaz(self, "%s TAKIM" % oyun._ad(t), Vector2(sol, YERLESIM["ad_y"] + 4.0), c.lerp(Color.WHITE, 0.1), 32, 3)
	# muhur sayaci: [x] kirik, [ ] saglam; kapanan yuva 1,2 sn kirmizi [!]. Iki yarida da ayni x:
	# en genis takim adinin sonu + bosluk (sabit +220 KIRMIZI adina cok dar kaliyordu).
	var mx := sol + _en_genis_ad() + YERLESIM["muhur_bosluk"]
	var mc := Color("#c49aff")
	var yy: float = YERLESIM["muhur_y"]
	var mb: int = YERLESIM["muhur_boy"]
	var on := "muhur "
	_yaz(on, Vector2(mx, yy), mc, mb)
	var xx := mx + yazi.get_string_size(on, HORIZONTAL_ALIGNMENT_LEFT, -1, mb).x
	for m in oyun.mahzen.muhurler[t]:
		var kutu := "[x]" if m.kirik else "[ ]"
		var kc := mc
		if _kapandi_acik(t, m.sira):
			kutu = "[!]"
			kc = KAPANDI_RENGI
		_yaz(kutu, Vector2(xx, yy), kc, mb)
		xx += yazi.get_string_size(kutu, HORIZONTAL_ALIGNMENT_LEFT, -1, mb).x
	var ay: float = YERLESIM["alt_y"]
	var ab: int = YERLESIM["alt_boy"]
	var kalkan: String = "hazir" if s.kalkan_bekleme <= 0.0 else "%.1f sn" % s.kalkan_bekleme
	var kiv: String = "hazir" if r.kivilcim_bekleme <= 0.0 else "%.1f sn" % r.kivilcim_bekleme
	if ipuclari_goster:                        # eski yazili beklemeler
		_yaz("kalkan %s" % kalkan, Vector2(sol, ay),
				Color("#e8ded4") if s.kalkan_bekleme <= 0.0 else Color("#8a8090"), ab)
		_yaz("kivilcim %s" % kiv, Vector2(sol + YERLESIM["kivilcim_x"], ay),
				Color("#ffe08a") if r.kivilcim_bekleme <= 0.0 else Color("#8a8090"), ab)
	elif oyun.durum == "oyun":
		# yarinin sol altinda: sovalye kalkan darbesi (blok ikonu), ruh sahte kivilcim (alev topu ikonu)
		var ktr: Color = Figur.TAKIM_RENGI[t]
		var kx := YARI_EN * t + 36.0
		_beceri_karosu(kx, 984.0, "blok", "kare", t * 2, s.kalkan_bekleme, oyun.denge.kalkan_beklemesi, ktr)
		_beceri_karosu(kx + 56.0, 984.0, "alev_topu", "carpi", t * 2 + 1, r.kivilcim_bekleme, oyun.denge.kivilcim_beklemesi, ktr)
	_yaz("isik %.1f m" % r.yaricap, Vector2(sol + YERLESIM["isik_x"], ay), Color("#a8b4c8"), ab)
	# ruh nerede / rakip ruh burada
	var uyari := ""
	var uc := Color("#ffb4a0")
	if r.oda != t:
		uyari = "RUHUN RAKIP ODADA - odan karanlik"
		uc = Color("#c49aff")
	elif oyun.ruhlar[1 - t].oda == t:
		uyari = "RAKIP RUH ODANDA!"
	if s.sersem_kalan > 0.0:
		uyari = "SERSEM %.1f" % s.sersem_kalan
		uc = Color("#ffe27a")
	if uyari != "":
		var yp := 0.6 + 0.4 * sin(oyun.zaman * 6.0)
		_yaz(uyari, Vector2(sol + YERLESIM["uyari_x"], ay), uc.lerp(Color.WHITE, 0.3 * yp), ab)
	if oyun.durum == "sonuc" or oyun.puan[t] > 0:
		_yaz("puan %d" % oyun.puan[t], Vector2(sol + YERLESIM["puan_x"], YERLESIM["puan_y"]), Color("#ffd27a"), YERLESIM["puan_boy"])

func _en_genis_ad() -> float:
	var en := 0.0
	for t in 2:
		en = maxf(en, Stil.gotik_en("%s TAKIM" % oyun._ad(t), 32))
	return en

func _sure() -> void:
	var k: float = oyun.kalan_sure()
	var metin := "%d:%02d" % [int(k) / 60, int(k) % 60]
	var sr: Rect2 = YERLESIM["sure"]
	# seffaf HUD: sure kutusunun zemini yok
	_orta_x(metin, 960.0, YERLESIM["sure_y"], Color("#ff8a6a") if k < 15.0 else Color("#e8ded4"), YERLESIM["sure_boy"])

func _ipuclari() -> void:
	var a := clampf(5.0 - oyun.oyun_zamani, 0.0, 1.0)
	var c := Color("#e8ded4")
	c.a = a
	for t in 2:
		var x := YARI_EN * t + 480.0
		Stil.panel(self, Rect2(YARI_EN * t + 20.0, 1000.0, 920.0, 70.0), Color(Stil.SOLUK, a), 14, Color(0, 0, 0, 0.65 * a))
		var iy: Array = YERLESIM["ipucu_y"]
		_orta_x("SOVALYE  sol cubuk kos   %s kilic (aydinlik muhur)   %s kalkan" % [_tus("carpi", [t * 2]), _tus("kare", [t * 2])], x, iy[0], c, YERLESIM["ipucu_boy"])
		_orta_x("RUH  sol cubuk uc   %s basili isik   %s sahte kivilcim (rakip odada)" % [_tus("r2", [t * 2 + 1]), _tus("carpi", [t * 2 + 1])], x, iy[1], c, YERLESIM["ipucu_boy"])

func _sonuc() -> void:
	var baslik := "BERABERE"
	var bc := Color("#d8c4ff")
	if oyun.kazanan == 0 or oyun.kazanan == 1:
		baslik = "%s TAKIM KAZANDI" % oyun._ad(oyun.kazanan)
		bc = Figur.TAKIM_RENGI[oyun.kazanan]
	# 13 Aralik (Emre): ortak skor tablosu (ana menuyle ayni gorsel dil); veriler eskisiyle ayni.
	var n: int = oyun.denge.muhur_sayisi
	SonucTablosu.ciz(self, {"baslik": Stil.gotik(baslik), "baslik_renk": bc,
		"ust": Stil.gotik(str(oyun.sonuc_metni)),
		"sutunlar": ["Mavi", "Kırmızı"], "sutun_renk": [Figur.TAKIM_RENGI[0], Figur.TAKIM_RENGI[1]],
		"satirlar": [["Kırılan Mühür", "%d / %d" % [oyun.mahzen.kirik_sayisi(0), n], "%d / %d" % [oyun.mahzen.kirik_sayisi(1), n]],
			["Puan", str(oyun.puan[0]), str(oyun.puan[1])]],
		"vurgu": 1, "alt": "Devam" if AkisDurum.zincir else "Yeniden Oyna"})
