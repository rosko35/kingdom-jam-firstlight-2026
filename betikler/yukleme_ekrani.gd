extends Control

# Sahte yukleme ekrani = minigame ogreticisi (ORNEK / YER TUTUCU; Ali istedi, 13 Aralik).
# Her minigame'den once oyuncular kor girmesin diye: uc egik panelde uc adim (kim, ne yapar, hangi tus),
# her panelde oyunun kendisinden dongulu kisa bir klip (botlarla kaydedilmis, arayuz/yukleme/*.ogv). Altta sahte yukleme cubugu; dolunca dort oyuncu
# Carpi ile "hazir" der, hepsi hazirsa siradaki sahneye gecilir. Options / Esc beklemeden gecer.
# Gorunum Claude'un taslagi: son hali Emirhan (ekran / akis) ve Kaan'in (cizim).
# Simdilik yalniz Alev Diyari icerigi var; baska oyun icin OYUNLAR'a bir kayit + uc klip eklenir.
# Klip kaydi: fragman/kayit.gd + fragman/bot_<oyun>.gd (Movie Maker), ffmpeg ile kirpilip .ogv yapilir.
#
# Calistirma: Godot --path . res://sahneler/yukleme_ekrani.tscn
# Ekran goruntusu: ... -- --ekran yol.png --t 6.5   (t: ekranin acilisindan beri saniye)

const Stil = preload("res://betikler/arayuz_stil.gd")

const EN := 1920.0
const BOY := 1080.0
const EGIM := 90.0                     # panel kenarlarinin egimi (px)
const PANEL_UST := 205.0
const PANEL_ALT := 845.0
const KENAR := 70.0
const ARA := 26.0

const MAVI := Color("#4f8dff")
const KIRMIZI := Color("#ff4f5e")
const CARPI_RENK := Color("#5aa9ff")   # Olum Dansi'ndaki tus renkleri
const KARE_RENK := Color("#ff7ac8")
const DAIRE_RENK := Color("#ff5a5a")
const UCGEN_RENK := Color("#5ee08a")

const K := "res://arayuz/yukleme/"

# Metinler oyunlarin plan bolumlerinden (CLAUDE.md) ve kodundan alindi; tuslar {S} sol analog, {X} Carpi,
# {K} Kare, {O} Daire, {U} Ucgen, {R1} {R2} {L1} {L2} omuz tuslari.
const OYUNLAR := {
	"alev_diyari": {
		"sira": "1. SINAV", "ad": "Alev Diyarı", "sonraki": "res://sahneler/alev_diyari.tscn",
		"cadi": "Odununuz kutsal... sakın yakmayın. Lav arkanızda.",
		"vurgu": Color("#ff8a4a"),
		"paneller": [
			{"rol": "ŞÖVALYE", "baslik": "Odunu Taşı", "klip": K + "alev_1.ogv",
				"satirlar": ["{S} Koş    {X} Zıpla    {K} Atıl",
					"Alev odunu ısıtır; ısı dolarsa odun tutuşur."]},
			{"rol": "RUH", "baslik": "Söndür ve Kurtar", "klip": K + "alev_2.ogv",
				"satirlar": ["{X} Alevi söndür (enerji harcar)",
					"Odun tutuşursa 3 sn içinde yanına uç ve {X} bas!"]},
			{"rol": "İKİNİZ", "baslik": "Lavdan Kaç", "klip": K + "alev_3.ogv",
				"satirlar": ["Lav arkadan gelir, değerse yanarsın.",
					"Sunak ısıyı sıfırlar. Bitişe ilk varan: 5 puan"]},
		],
		"mesajlar": ["Kutsal odunlar kutsanıyor", "Lav kızdırılıyor", "Alevler yerlerine diziliyor",
			"Cadı kahkahasını prova ediyor", "Sunaklar yakılıyor", "Ruhlar bağlanıyor"],
	},
	"golge_mahzeni": {
		"sira": "2. SINAV", "ad": "Gölge Mahzeni", "sonraki": "res://sahneler/golge_mahzeni.tscn",
		"cadi": "Karanlıkta golem uyur... ışığınızı ona göstermeyin.",
		"vurgu": Color("#b98cff"),
		"paneller": [
			{"rol": "ŞÖVALYE + RUH", "baslik": "Işıkta Mührü Kır", "klip": K + "mahzen_1.ogv",
				"satirlar": ["Ruh: {R2} basılı tut, ışık büyür.",
					"Şövalye: ışıkta beliren mührüne {X} ile 3 kez vur."]},
			{"rol": "İKİNİZ", "baslik": "Golemden Kaç", "klip": K + "mahzen_2.ogv",
				"satirlar": ["Büyük ışık golemi uyandırır, şövalyene koşar.",
					"{K} Kalkan golemi yavaşlatır. Yakalanırsan son mühür kapanır."]},
			{"rol": "RUH", "baslik": "Rakibi Şaşırt", "klip": K + "mahzen_3.ogv",
				"satirlar": ["Ruh duvardan rakip odaya geçebilir.",
					"{X} Orada sahte kıvılcım at. 3 mührünü ilk kıran kazanır."]},
		],
		"mesajlar": ["Meşaleler söndürülüyor", "Golemler devriyeye çıkıyor", "Mühürler saklanıyor",
			"Karanlık koyulaştırılıyor", "Taşlar soğutuluyor"],
	},
	"vice_city_tatili": {
		"sira": "MOLA", "ad": "Vice City Tatili", "sonraki": "res://sahneler/vice_city_tatili.tscn",
		"cadi": "Bugün sınav yok... eşlerinizi mutlu edin.",
		"vurgu": Color("#f36a78"),
		"paneller": [
			{"rol": "RUH", "baslik": "Altın Topla", "klip": K + "tatil_1.ogv",
				"satirlar": ["{S} Uç, altınlara dokun (en çok 3).",
					"Şövalyene yaklaşınca altınlar ona akar."]},
			{"rol": "ŞÖVALYE", "baslik": "Hediyeyi Al", "klip": K + "tatil_2.ogv",
				"satirlar": ["Önce Kanzi'den çiçek, sonra Indy'den kolye: 3'er altın.",
					"{X} Tezgahın önünde satın al."]},
			{"rol": "İKİNİZ", "baslik": "Eşine Ver", "klip": K + "tatil_3.ogv",
				"satirlar": ["{X} Hediye elindeyken eşinin yanında ver.",
					"Puan yok, yarış yok: tatilin tadını çıkarın!"]},
		],
		"mesajlar": ["Güneş batırılıyor", "Neon tabelalar yakılıyor", "Kanzi çiçekleri suluyor",
			"Indy kolyeleri parlatıyor", "Kumlar ısıtılıyor"],
	},
	"hayat_kosusu": {
		"sira": "3. SINAV", "ad": "Hayat Koşusu", "sonraki": "res://sahneler/hayat_kosusu.tscn",
		"cadi": "Ölüler diyarında roller değişti... hayata ilk dönen kazanır.",
		"vurgu": Color("#7fe0c8"),
		"oyuncular": ["Mavi Hayalet", "Mavi Kadın", "Kırmızı Hayalet", "Kırmızı Kadın"],
		"paneller": [
			{"rol": "KADIN (KOŞAR)", "baslik": "Köprüyü Geç", "klip": K + "kosu_1.ogv",
				"satirlar": ["{S} Koş    {X} Zıpla    {K} Atıl",
					"Geniş boşlukta zıpla, havada atıl. Düşersen son noktadan doğarsın."]},
			{"rol": "HAYALET ŞÖVALYE", "baslik": "Tuzak Kur", "klip": K + "kosu_2.ogv",
				"satirlar": ["Rakip kadının köprüsünde uç; {X} yakın düğmeye bas, tuzak çalışır.",
					"{K} Ruh hamlesi. Eşinin köprüsünde {K}: düşeni yakala, tuzağı kilitle."]},
			{"rol": "KADIN", "baslik": "Tuzağı Atlat", "klip": K + "kosu_3.ogv",
				"satirlar": ["Düğme parlayınca kayadan çık ya da zıpla.",
					"Boşa giden tuzak sana hız verir. Bitişe ilk varan kazanır."]},
		],
		"mesajlar": ["Ölüler diyarı açılıyor", "Köprü taşları havalandırılıyor", "Ruh nehri akıtılıyor",
			"Zincirler geriliyor", "Hayata dönüş kapısı parlatılıyor"],
	},
	"olum_dansi": {
		"sira": "4. SINAV", "ad": "Ölüm Dansı", "sonraki": "res://sahneler/olum_dansi.tscn",
		"cadi": "Müzik benim, adımlar sizin... ritmi kaçırmayın.",
		"vurgu": Color("#e8c46e"),
		"paneller": [
			{"rol": "HERKES", "baslik": "Notaya Bas", "klip": K + "dans_1.ogv",
				"satirlar": ["Nota başının üstündeki halkaya gelince aynı tuşa bas.",
					"{X} {K} {O} {U} Karakterin poza girer."]},
			{"rol": "HERKES", "baslik": "Seriyi Koru", "klip": K + "dans_2.ogv",
				"satirlar": ["İsabetler çarpanı büyütür; hata x1'e düşürür.",
					"Kuyruklu notayı basılı tut, iki şekil gelirse ikisine bas."]},
			{"rol": "EŞLER", "baslik": "Bağ Bonusu", "klip": K + "dans_3.ogv",
				"satirlar": ["Aynı vuruştaki notaları ikiniz de vurun: bağ açılır, çarpan ikiye katlanır.",
					"60 sn sonunda çok puanlı çift kazanır."]},
		],
		"mesajlar": ["Taverna süpürülüyor", "Fenerler yakılıyor", "Seyirci toplanıyor",
			"Davullar akort ediliyor", "Cadı dans pistine iniyor"],
	},
	"son_savas": {
		"sira": "5. SINAV", "ad": "Son Savaş", "sonraki": "res://sahneler/son_savas.tscn",
		"cadi": "",  # Son Savas: cadi girisi yok (Ali karari, 13 Aralik)
		"vurgu": Color("#9fd4ff"),
		"paneller": [
			{"rol": "İKSİR (40 SN)", "baslik": "İksir Hazırla", "klip": K + "savas_1.ogv",
				"satirlar": ["Ruh: {X} ile ot topla, kendi sunağına bırak.",
					"Şövalye: halka sunağa inince {X} ile mühürle."]},
			{"rol": "ŞÖVALYE", "baslik": "Düello", "klip": K + "savas_2.ogv",
				"satirlar": ["{X} Kılıç, basılı tut: ağır vuruş",
					"{K} Parry   {R2} Atılma",
					"Kenar uçurum: itilirsen düşersin."]},
			{"rol": "RUH + DAĞ", "baslik": "Dağ Olayları", "klip": K + "savas_3.ogv",
				"satirlar": ["Ruh: {K} iksiri kullan, {R2} değiştir, {X} arena nesnesini tetikle.",
					"Yıldırım, kaya, rüzgar, buz gelir. Canı biten kaybeder."]},
		],
		"mesajlar": ["Zirveye tırmanılıyor", "Kılıçlar bileniyor", "Otlar yetiştiriliyor",
			"Kar yağdırılıyor", "Cadı son sözünü hazırlıyor"],
	},
	"duello": {
		"sira": "KLASİK MOD", "ad": "Düello", "sonraki": "res://sahneler/duello.tscn",
		"cadi": "Kılıçlar ve ruhlar... son ayakta kalan kazanır.",
		"vurgu": Color("#ff6b5a"),
		"paneller": [
			{"rol": "ŞÖVALYE", "baslik": "Kılıç Ustası", "klip": K + "duello_1.ogv",
				"satirlar": ["{K} Kombo, basılı tut: ağır vuruş",
					"{O} Dash   {X} Zıpla   {U} Tekme",
					"{R1} Blok / parry   {L1} Kılıç dalgası"]},
			{"rol": "RUH", "baslik": "Ateş ve Şifa", "klip": K + "duello_2.ogv",
				"satirlar": ["{K} Alev topu    {X} Işınlan",
					"{O} Kendine, {U} eşine şifa. İki top çarpışırsa patlar!"]},
			{"rol": "İKİNİZ", "baslik": "Bond Ulti", "klip": K + "duello_3.ogv",
				"satirlar": ["Hasar verdikçe ortak bar dolar.",
					"{L2} Bar dolunca birlikte ulti! 2 raundu alan kazanır."]},
		],
		"mesajlar": ["Arena süpürülüyor", "Kolonlar dikiliyor", "Alev topları ısıtılıyor",
			"Kılıçlar parlatılıyor", "Seyirciler bilet alıyor"],
	},
}

const OYUNCU_ADI := ["Mavi Şövalye", "Mavi Ruh", "Kırmızı Şövalye", "Kırmızı Ruh"]

# sahte yukleme egrisi (sn, oran): takilmalar bilincli
const EGRI := [[0.0, 0.0], [1.1, 0.17], [2.0, 0.21], [3.4, 0.46], [4.3, 0.5], [6.0, 0.77], [7.4, 0.86], [9.0, 1.0]]

@export var oyun := "alev_diyari"
# Oyun baslamadan cadi girisi (TASLAK). Ses dosyasi varsa calinir: sesler/cadi/<oyun>.wav
@export var cadi_girisi := true
const CADI_SES := "res://sesler/cadi/%s.wav"

var zaman := 0.0
var _kum_saati: Texture2D = null
var hazir := [false, false, false, false]
var _girdiler: Array = []
var _gecildi := false
var _otomatik := false
var _ekran_kipi := false
var _oynaticilar: Array = []

const KLIP := Vector2(480.0, 270.0)     # panel icindeki klibin ekrandaki boyu (16:9)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var argv := OS.get_cmdline_user_args()
	if _arg(argv, "--oyun") != "":
		oyun = _arg(argv, "--oyun")
	for i in 4:
		_girdiler.append(Girdi.new(i, i))
	_otomatik = argv.has("--otomatik")
	if argv.has("--cadisiz"):
		cadi_girisi = false
	_klipleri_kur()
	var yol := _arg(argv, "--ekran")
	if yol != "":
		_ekran_kipi = true
		zaman = float(_arg(argv, "--t"))
		var h := _arg(argv, "--hazir")
		for i in mini(h.length(), 4):
			hazir[i] = h[i] == "1"
		set_process(false)
		queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(yol)
		print("kaydedildi: ", yol)
		get_tree().quit()

# Her panelin oyun ici klibi: sessiz, dongulu, panel acilirken sirayla baslar.
func _klipleri_kur() -> void:
	for p in veri()["paneller"]:
		var o := VideoStreamPlayer.new()
		o.size = KLIP
		o.expand = true
		o.loop = true
		o.volume_db = -80.0
		o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		o.modulate.a = 0.0
		var yol: String = p.get("klip", "")
		if ResourceLoader.exists(yol):
			o.stream = load(yol)
			o.autoplay = true
		add_child(o)
		_oynaticilar.append(o)

func _arg(argv: PackedStringArray, ad: String) -> String:
	var i := argv.find(ad)
	return argv[i + 1] if i >= 0 and i + 1 < argv.size() else ""

func veri() -> Dictionary:
	return OYUNLAR.get(oyun, OYUNLAR["alev_diyari"])

func yukleme() -> float:
	for i in range(1, EGRI.size()):
		if zaman <= EGRI[i][0]:
			var a: Array = EGRI[i - 1]
			var b: Array = EGRI[i]
			var k: float = (zaman - a[0]) / (b[0] - a[0])
			return lerpf(a[1], b[1], smoothstep(0.0, 1.0, k))
	return 1.0

func yuklendi() -> bool:
	return yukleme() >= 1.0

func _process(dt: float) -> void:
	zaman += dt
	for i in 4:
		var g: Girdi = _girdiler[i]
		g.guncelle()
		if yuklendi() and g.yeni_basildi("a") and not hazir[i]:
			hazir[i] = true
			g.titret(0.3, 0.0, 0.08)
		elif yuklendi() and g.yeni_basildi("daire") and hazir[i]:
			hazir[i] = false      # 13 Aralik (Emre): geri tusu (Daire / B) haziri geri alir
		if g.yeni_basildi("options"):
			_gec()
	if _otomatik and yuklendi():
		hazir = [true, true, true, true]
	if yuklendi() and not hazir.has(false):
		_gec()
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		_gec()

func _gec() -> void:
	if _gecildi or _ekran_kipi:
		return
	_gecildi = true
	var s: String = veri()["sonraki"]
	if not ResourceLoader.exists(s):
		return
	if not cadi_girisi or veri().get("cadi", "") == "":
		get_tree().change_scene_to_file(s)
		return
	# Oyun sahnesini kur ve dondur; cadi ustunde konusup gidince agac devam eder (betikler/cadi_girisi.gd).
	var agac := get_tree()
	var oyun_sahnesi: Node = (load(s) as PackedScene).instantiate()
	agac.paused = true
	agac.root.add_child(oyun_sahnesi)
	agac.current_scene = oyun_sahnesi
	var giris := CadiGirisi.new()
	giris.metin = veri()["cadi"]
	giris.ses_yolu = CADI_SES % oyun
	agac.root.add_child(giris)
	queue_free()

# ------------------------------------------------------------------ cizim

func _draw() -> void:
	var v := veri()
	var vurgu: Color = v["vurgu"]
	draw_rect(Rect2(0, 0, EN, BOY), Color("#0a0607"))
	_korler(vurgu)
	_baslik(v, vurgu)
	var paneller: Array = v["paneller"]
	var odak := _odak(paneller.size())
	for i in paneller.size():
		_panel(i, paneller[i], vurgu, odak)
	_alt(v, vurgu)

# Hangi panel parlak: yukleme surerken sirayla (her biri ~3 sn), sonra hepsi.
func _odak(n: int) -> int:
	if yuklendi():
		return -1
	return int(zaman / 3.0) % n

# Arka planda dunyaya civili 6x10 izgarada yukselen korler (kareden kareye gurultu yok: zamanla surekli).
func _korler(vurgu: Color) -> void:
	var f := Stil.mono()
	for i in 90:
		var tohum := float(i) * 12.9898
		var x := fposmod(sin(tohum) * 43758.5453, 1.0) * EN
		var hiz := 18.0 + fposmod(sin(tohum * 1.7) * 9631.1, 1.0) * 40.0
		var y := BOY - fposmod(zaman * hiz + fposmod(sin(tohum * 3.1) * 1234.5, 1.0) * BOY, BOY)
		x += sin(zaman * 0.7 + tohum) * 14.0
		var h := Vector2(floorf(x / 6.0) * 6.0, floorf(y / 10.0) * 10.0)
		var a := 0.12 + 0.25 * (y / BOY)
		var harf := "'" if i % 3 == 0 else ("." if i % 3 == 1 else "*")
		draw_rect(Rect2(h, Vector2(6, 10)), Color(vurgu.r * 0.25, vurgu.g * 0.12, 0.02, a * 0.6))
		draw_string(f, h + Vector2(0, 9), harf, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(vurgu, a))

# 13 Aralik (Emre: tek yazi tipi): buyuk harfli Turkce etiket -> Kelime Basi Buyuk (gotik buyuk harfle okunmaz).
static func _kelime_basi(m: String) -> String:
	var sonuc := PackedStringArray()
	for k in m.split(" "):
		var kucuk := k.replace("I", "ı").replace("İ", "i").to_lower()
		var i := 0
		while i < kucuk.length() and not kucuk[i].to_upper() != kucuk[i]:
			i += 1
		if i < kucuk.length():
			var h := kucuk[i]
			var b := "I" if h == "ı" else ("İ" if h == "i" else h.to_upper())
			kucuk = kucuk.left(i) + b + kucuk.substr(i + 1)
		sonuc.append(kucuk)
	return " ".join(sonuc)

func _baslik(v: Dictionary, vurgu: Color) -> void:
	var f := Stil.gotik_yazi()
	var sira: String = _kelime_basi(v["sira"])
	var en := f.get_string_size(sira, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	draw_string(f, Vector2(roundf(EN * 0.5 - en * 0.5), 64), sira, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Stil.SOLUK)
	Stil.gotik_orta(self, v["ad"], EN * 0.5, 138.0, vurgu.lerp(Color.WHITE, 0.15), 78, 10)
	Stil.susleme(self, EN * 0.5, 178.0, Color(vurgu, 0.55), 10, 16)

func _panel_kose(i: int, n: int) -> PackedVector2Array:
	var gen := (EN - KENAR * 2.0 - ARA * float(n - 1) - EGIM) / float(n)
	var x0 := KENAR + float(i) * (gen + ARA)
	var x1 := x0 + gen
	return PackedVector2Array([Vector2(x0 + EGIM, PANEL_UST), Vector2(x1 + EGIM, PANEL_UST),
		Vector2(x1, PANEL_ALT), Vector2(x0, PANEL_ALT)])

func _panel(i: int, p: Dictionary, vurgu: Color, odak: int) -> void:
	var n: int = veri()["paneller"].size()
	var k := _panel_kose(i, n)
	# acilista sirayla belirme
	var gir := clampf((zaman - 0.15 * float(i)) / 0.45, 0.0, 1.0)
	if gir <= 0.0:
		return
	var parlak := odak < 0 or odak == i
	var a := gir * (1.0 if parlak else 0.55)
	var kay := Vector2(0, (1.0 - gir) * 30.0)
	for j in k.size():
		k[j] += kay
	draw_colored_polygon(k, Color(0.06, 0.035, 0.04, 0.92 * gir))
	var cerceve := Color(vurgu, (0.95 if parlak else 0.35) * gir)
	var kapali := k.duplicate()
	kapali.append(k[0])
	draw_polyline(kapali, cerceve, 2.0 if parlak else 1.0)
	# ic koseli ince ikinci cizgi (gotik panellerle ayni okuma)
	var ic := PackedVector2Array()
	var orta := (k[0] + k[2]) * 0.5
	for q in kapali:
		ic.append(q + (orta - q).normalized() * 7.0)
	draw_polyline(ic, Color(vurgu, 0.25 * a), 1.0)

	var ust := PANEL_UST + kay.y
	var f := Stil.gotik_yazi()
	# numara rozeti + rol + baslik
	var no := str(i + 1)
	Stil.gotik_yaz(self, no, Vector2(k[0].x + 22.0, ust + 84.0), Color(vurgu, a), 72, 6)
	draw_string(f, Vector2(k[0].x + 92.0, ust + 40.0), _kelime_basi(p["rol"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24,
			Color(Stil.SOLUK.lerp(vurgu, 0.4), a))
	Stil.gotik_yaz(self, p["baslik"], Vector2(k[0].x + 90.0, ust + 84.0), Color(Stil.KEMIK, a), 44, 6)

	# oyun ici klip: panelin ortasinda, 16:9 (VideoStreamPlayer cocuk dugum; burada yalniz yeri ve cercevesi)
	var kutu := Rect2(Vector2(roundf((k[0].x + k[2].x) * 0.5 - KLIP.x * 0.5), ust + 112.0), KLIP)
	draw_rect(kutu.grow(4.0), Color(0.02, 0.012, 0.015, 0.9 * gir))
	draw_rect(kutu.grow(4.0), Color(vurgu, (0.7 if parlak else 0.25) * gir), false, 2.0 if parlak else 1.0)
	if i < _oynaticilar.size():
		var o: VideoStreamPlayer = _oynaticilar[i]
		o.position = kutu.position
		var c := 1.0 if parlak else 0.45
		o.modulate = Color(c, c, c, gir)

	# talimat satirlari: panelin egik sol kenarini izler, panel enine gore sarilir
	var y := kutu.end.y + 44.0
	var gen := k[1].x - k[0].x - 68.0
	var satirlar: Array = p["satirlar"]
	for s in satirlar:
		for parca in _sar(s, gen, 23):
			var x := k[3].x + (PANEL_ALT - y) / (PANEL_ALT - PANEL_UST) * EGIM + 34.0
			_satir(parca, Vector2(x, y), Color(Stil.KEMIK, a), 23)
			y += 36.0
		y += 18.0

# Kelime kelime sarma; {X} gibi simgeler 36 px sayilir.
func _sar(s: String, gen: float, boy: int) -> Array:
	var f := Stil.gotik_yazi()
	var bosluk := f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var sonuc: Array = []
	var satir := ""
	var en := 0.0
	for k in s.split(" "):
		var ke := 0.0
		for pr in k.split("{"):
			var son := pr.find("}")
			if son > 0:
				ke += _tus_en(pr.left(son))
				pr = pr.substr(son + 1)
			ke += f.get_string_size(pr, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
		if satir != "" and en + bosluk + ke > gen:
			sonuc.append(satir)
			satir = k
			en = ke
		else:
			satir = k if satir == "" else satir + " " + k
			en = ke if en == 0.0 else en + bosluk + ke
	if satir != "":
		sonuc.append(satir)
	return sonuc

# {X} Carpi, {K} Kare, {S} sol analog simgesiyle tek satir yazi.
func _satir(s: String, yer: Vector2, renk: Color, boy: int) -> void:
	var f := Stil.gotik_yazi()
	var x := yer.x
	var parcalar := s.split("{")
	for j in parcalar.size():
		var pr: String = parcalar[j]
		var son := pr.find("}")
		if j > 0 and son > 0:
			var ad := pr.left(son)
			var en := _tus_en(ad)
			_tus(ad, Vector2(x + (en - 6.0) * 0.5, yer.y - boy * 0.36), 15.0, renk.a)
			x += en
			pr = pr.substr(son + 1)
		draw_string(f, Vector2(x, yer.y), pr, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
		x += f.get_string_size(pr, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

# Simgenin satirda kapladigi en (yanindaki bosluk dahil).
func _tus_en(ad: String) -> float:
	return 50.0 if ad.length() > 1 else 36.0

# Tus simgesi (Olum Dansi'ndaki gibi cizilmis sekil, ASCII degil). Renkler Olum Dansi ile ayni:
# Carpi mavi, Kare pembe, Daire kirmizi, Ucgen yesil; omuz tuslari yazili hap.
func _tus(tur: String, m: Vector2, r: float, a := 1.0) -> void:
	if tur == "OPT":   # Options / Menu: kol_ikon logosu (ilk bagli kolun tipi)
		var kollar := Input.get_connected_joypads()
		var tip := "ps" if kollar.is_empty() else KolAyari.cihaz_tipi(kollar[0])
		var doku := KolAyari.ikon_tip(tip, "options")
		if doku != null:
			var b := r * 2.0
			draw_texture_rect(doku, Rect2(m - Vector2(b, b) * 0.5, Vector2(b, b)), false, Color(0.92, 0.92, 0.96, a))
			return
	if tur.length() > 1:
		var kutu := Rect2(m - Vector2(21.0, r), Vector2(42.0, r * 2.0))
		draw_rect(kutu, Color(0.08, 0.07, 0.1, a))
		draw_rect(kutu, Color(1, 1, 1, 0.45 * a), false, 1.5)
		var f := Stil.gotik_yazi()
		var en := f.get_string_size(tur, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(f, Vector2(m.x - en * 0.5, m.y + 6.0), tur, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.92, 0.92, 0.96, a))
		return
	draw_circle(m, r, Color(0.08, 0.07, 0.1, a))
	draw_arc(m, r, 0.0, TAU, 28, Color(1, 1, 1, 0.35 * a), 1.5, true)
	var d := r * 0.45
	match tur:
		"X":
			var c := Color(CARPI_RENK, a)
			draw_line(m + Vector2(-d, -d), m + Vector2(d, d), c, 3.0, true)
			draw_line(m + Vector2(-d, d), m + Vector2(d, -d), c, 3.0, true)
		"K":
			draw_rect(Rect2(m - Vector2(d, d), Vector2(d, d) * 2.0), Color(KARE_RENK, a), false, 2.5)
		"O":
			draw_arc(m, d * 1.1, 0.0, TAU, 24, Color(DAIRE_RENK, a), 2.5, true)
		"U":
			var c2 := Color(UCGEN_RENK, a)
			var u := PackedVector2Array([m + Vector2(0, -d * 1.2), m + Vector2(d * 1.15, d * 0.85), m + Vector2(-d * 1.15, d * 0.85), m + Vector2(0, -d * 1.2)])
			draw_polyline(u, c2, 2.5, true)
		"S":
			draw_circle(m, r * 0.5, Color(0.6, 0.6, 0.65, a))
			draw_circle(m + Vector2(-1.5, -1.5), r * 0.22, Color(0.85, 0.85, 0.9, a))

# Alt bant: sahte yukleme cubugu, mesaj, ipucu; dolunca hazir yuvalari.
func _alt(v: Dictionary, vurgu: Color) -> void:
	var f := Stil.gotik_yazi()
	var o := yukleme()
	var y0 := 905.0
	if not yuklendi():
		var hucre := Stil.hucre(22)
		var n := 60
		var gen := hucre.x * n
		var x0 := roundf(EN * 0.5 - gen * 0.5)
		# 13 Aralik (Emre): yukleme cubugu yerine Leira PixelFX "Hourglass rewind" kum saati (56x56 kare, 37 kare, 12 fps, dongu)
		if _kum_saati == null and ResourceLoader.exists("res://efektler/piksel/leira_original_hourglass_rewind.png"):
			_kum_saati = load("res://efektler/piksel/leira_original_hourglass_rewind.png")
		if _kum_saati != null:
			var kare := int(zaman * 12.0) % 30
			draw_texture_rect_region(_kum_saati, Rect2(roundf(EN * 0.5 - 56.0), y0 - 54.0, 112.0, 112.0), Rect2(kare * 56, 0, 56, 56))
		else:
			Stil.cubuk(self, Vector2(x0, y0), n, o, vurgu, 22, Color(1, 1, 1, 0.14))
		var yuzde := "%d%%" % int(o * 100.0)
		draw_string(f, Vector2(roundf(EN * 0.5 + 70.0), y0 + 12.0), yuzde, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Stil.KEMIK)
		var mesajlar: Array = v["mesajlar"]
		var msj: String = mesajlar[int(zaman / 1.6) % mesajlar.size()] + ".".repeat(1 + int(zaman * 3.0) % 3)
		var en := f.get_string_size(msj, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		draw_string(f, Vector2(roundf(EN * 0.5 - en * 0.5), y0 + 74.0), msj, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Stil.SOLUK)
		return
	# yuklendi: dort hazir yuvasi
	var yuva_en := 330.0
	var ara := 24.0
	var top := yuva_en * 4.0 + ara * 3.0
	var x := roundf(EN * 0.5 - top * 0.5)
	for i in 4:
		var r := Rect2(Vector2(x, y0 - 6.0), Vector2(yuva_en, 58.0))
		var takim := MAVI if i < 2 else KIRMIZI
		var h: bool = hazir[i]
		Stil.ince_kutu(self, r, Color(takim, 0.9 if h else 0.4), Color(takim.r * 0.15, takim.g * 0.15, takim.b * 0.15, 0.9) if h else Stil.ZEMIN)
		draw_string(f, r.position + Vector2(18.0, 37.0), _kelime_basi(v.get("oyuncular", OYUNCU_ADI)[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26,
				Stil.KEMIK if h else Stil.SOLUK)
		if h:
			draw_string(f, r.position + Vector2(yuva_en - 18.0 - f.get_string_size("Hazır", HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, 38.0), "Hazır", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, takim.lerp(Color.WHITE, 0.3))
		else:
			_tus("X", r.position + Vector2(yuva_en - 32.0, 29.0), 15.0, 0.6 + 0.4 * absf(sin(zaman * 3.0)))
		x += yuva_en + ara
	var alt := "Herkes {X} ile hazır olunca başlar   ·   {O} Hazırı geri al   ·   {OPT}Hemen başla"
	var en2 := f.get_string_size(alt.replace("{X}", "").replace("{OPT}", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_satir(alt, Vector2(roundf(EN * 0.5 - (en2 + _tus_en("X") + _tus_en("OPT")) * 0.5), y0 + 100.0), Color(Stil.SOLUK, 1.0), 24)
