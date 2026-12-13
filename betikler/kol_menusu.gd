extends Control

# Kol menusu (YER TUTUCU; 13 Aralik, Emre istegi). Dort ekran: ANA, TARAF SECIMI, OYUN SECIMI, KONTROLLER.
# Takim sonra degistirecek (lobi / menu Emirhan'in alani); bu yuzden tek dosya, tek Control, _draw ile.
# Taraf secimi sonucu KolAyari.ata([c0, c1, c2, c3]) ile yazilir (yuva -> cihaz, -1 = kol yok);
# butun oyunlar kolu Girdi -> KolAyari uzerinden okur.
#
# Calistirma: Godot --path . res://sahneler/kol_menusu.tscn
# Ekran goruntusu: ... -- --ekran yol.png --ekran_adi ana|taraf|oyun|kontroller_ps|kontroller_xbox
#                        [--sahte] [--oyun_no N]
#   --sahte: gercek kol yerine 4 sahte kol (2 PS, 2 Xbox); ekran goruntusu olmadan da calisir,
#            o zaman klavye (oklar, Enter, Y, Esc) 1. sahte kolu surer (kural denemesi icin).

const Stil = preload("res://betikler/arayuz_stil.gd")

const EN := 1920.0
const BOY := 1080.0
const MAVI := Color("#4f8dff")
const KIRMIZI := Color("#ff4f5e")
const YESIL := Color("#5ee08a")
const ARKA := Color("#0b0810")
const PS_RENK := {"carpi": Color("#5aa9ff"), "kare": Color("#ff7ac8"), "daire": Color("#ff5a5a"),
	"ucgen": Color("#5ee08a")}
const BASLAMA_SURESI := 1.0
const ESIK := 0.6            # cubuk: yon sayilma esigi
const BIRAK := 0.35          # cubuk: yeniden yon icin birakma esigi

# 13 Aralik (Emirhan, akis): OYNA = jam versiyonu (Akis: Hayat Kosusu -> Olum Dansi -> Duello -> gizli bolum:
# Vice City Tatili -> final), TAM VERSIYON = Alev Diyari / Golge Mahzeni tek tek (bitince lobiye doner).
const ANA_SECENEK := ["OYNA", "TAM VERSIYON", "KONTROLLER"]

# Oyun secimi (yalniz TAM VERSIYON). "grup" basliklari listede secilemez. "anahtar" = Akis / yukleme ekrani anahtari.
# Jam versiyonunun oyunlari (Hayat Kosusu, Olum Dansi, Duello, Vice City) buradan secilmez, Akis siraya dizer.
# Son Savas bilerek listede degil (takim karari bekliyor); eklemek icin bir satir: {"ad": "Son Savas", "anahtar": "son_savas"}.
const OYUNLAR := [
	{"grup": "TAM VERSIYON"},
	{"ad": "Alev Diyari", "anahtar": "alev_diyari", "yol": "res://sahneler/alev_diyari.tscn"},
	{"ad": "Golge Mahzeni", "anahtar": "golge_mahzeni", "yol": "res://sahneler/golge_mahzeni.tscn"},
]

# Kontrol tablolari: CLAUDE.md 2.8, G8, V6, H9, D7, S11, DU5. Yalniz gosterim; tus atamasi degismez.
# Satir: [tuslar, sovalye, ruh]. Tus adi KolAyari ikon adi; "+" ve "yazi:..." duz yazi olarak cizilir.
const KONTROLLER := [
	{"ad": "Hayat Kosusu", "s": "SOVALYE (HAYALET, TUZAKCI)", "r": "RUH (KADIN, KOSUCU)", "satirlar": [
		[["sol_cubuk"], "Ucus (ic kenardan obur yariya gecer)", "Kosu"],
		[["carpi"], "En yakin dugmeye bas (rakip kopru, 3 m)", "Ziplama"],
		[["kare"], "Rakip koprude: ruh hamlesi. Esinin koprusunde: yardim (yakala / kilitle)",
			"Atilma (yerde kenarda durur)"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Olum Dansi", "s": "SOVALYE", "r": "RUH", "satirlar": [
		[["carpi", "kare", "daire"], "Notaya bas (1. asamadan)", "Notaya bas"],
		[["ucgen"], "Notaya bas (2. asamadan)", "Notaya bas"],
		[["yazi:Iki komsu tus"], "Kombo (3. asama)", "Kombo"],
		[["yazi:Basili tutma"], "Tutma notasi", "Tutma notasi"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Duello", "s": "SOVALYE", "r": "RUH", "satirlar": [
		[["sol_cubuk"], "Kosu", "Ucus"],
		[["kare"], "Kombo (3 vurus); basili tut: agir vurus; havada dalis; dash sonrasi dash vurusu",
			"Alev topu"],
		[["carpi"], "Ziplama", "Isinlanma"],
		[["daire"], "Dash", "Heal (kendine)"],
		[["ucgen"], "Tekme; 2 vurustan sonra havaya kaldiran tekme", "Heal (esine, 8 m)"],
		[["l2"], "Bond Ulti (bar dolunca)", "Bond Ulti (bar dolunca)"],
		[["r1"], "Blok / parry", "-"],
		[["l1"], "Kilic dalgasi", "-"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Vice City Tatili", "s": "SOVALYE", "r": "RUH", "satirlar": [
		[["sol_cubuk"], "Yuru", "Uc (altina dokununca alir)"],
		[["carpi"], "Tezgah onunde: satin al. Hediye eldeyken esinin yaninda: ver", "-"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Alev Diyari", "s": "SOVALYE", "r": "RUH", "satirlar": [
		[["sol_cubuk"], "Kosu", "Ucus"],
		[["carpi"], "Sicrama", "Sondurme / odunu kurtarma"],
		[["kare"], "Atilma", "Ruh ruzgari"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Golge Mahzeni", "s": "SOVALYE", "r": "RUH", "satirlar": [
		[["sol_cubuk"], "Kosu", "Ucus"],
		[["carpi"], "Kilic (isiktaki kendi muhru)", "Sahte kivilcim (rakip odada)"],
		[["kare"], "Kalkan darbesi", "-"],
		[["r2"], "-", "Isigi buyut (basili)"],
		[["options"], "Duraklat", "Duraklat"],
	]},
	{"ad": "Son Savas", "s": "SOVALYE", "r": "RUH", "satirlar": [
		[["sol_cubuk"], "Iksir: - (sunak basinda). Duello: kosu", "Ucus"],
		[["carpi"], "Iksir: muhurle (ritim). Duello: kilic (kisa: hafif; basili tut: yuklu agir vurus)",
			"Iksir: ot al / kendi sunagina birak. Duello: arena nesnesini tetikle"],
		[["kare"], "Duello: parry", "Duello: secili iksiri kullan"],
		[["r2"], "Duello: atilma", "Duello: iksir sec"],
		[["kare", "+", "carpi"], "Duello: bag hamlesi (gosterge dolu, ruh 3 m icinde)", "-"],
		[["options"], "Duraklat", "Duraklat"],
	]},
]

var ekran := "ana"
var ana_sec := 0
var mod := "jam"                 # "jam" (OYNA) ya da "tam" (TAM VERSIYON); taraf secimi sonrasi ne olacagini belirler
var oyun_sec := 1                # OYUNLAR dizini (grup olmayan)
var kont_sekme := 0              # 0 PlayStation, 1 Xbox
var kont_oyun := 0
var uyari := ""                  # oyun seciminde kisa hata yazisi

# Taraf secimi
var kollar: Array = []           # bagli cihaz numaralari
var konum := {}                  # cihaz -> yuva (0..3) ya da -1 (ortada)
var hazir := {}                  # cihaz -> bool
var sayac := 0.0                 # herkes hazir olali gecen sure

var _sahte := false
var _sahte_tip := {}             # sahte cihaz -> "ps" / "xbox"
var _ekran_kipi := false
var _cubuk := {}                 # cihaz -> son cubuk yonu (Vector2i)
var _t := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(true)
	Input.joy_connection_changed.connect(_kol_degisti)
	var argv := OS.get_cmdline_user_args()
	_sahte = argv.has("--sahte")
	if _sahte:
		_sahte_tip = {0: "ps", 1: "xbox", 2: "ps", 3: "xbox"}
	_kollari_yenile()
	var yol := _arg(argv, "--ekran")
	if yol != "":
		_ekran_kipi = true
		_ekran_hazirla(_arg(argv, "--ekran_adi"), _arg(argv, "--oyun_no"))
		_ekran_al(yol)

func _arg(argv: PackedStringArray, ad: String) -> String:
	var i := argv.find(ad)
	if i >= 0 and i + 1 < argv.size():
		return argv[i + 1]
	return ""

func _ekran_hazirla(ad: String, oyun_no: String) -> void:
	match ad:
		"taraf":
			ekran = "taraf"
			if _sahte:
				konum = {0: 0, 1: 3, 2: -1, 3: 1}
				hazir = {0: true, 1: false, 2: false, 3: true}
		"oyun":
			ekran = "oyun"
			if _sahte:
				KolAyari.ata([0, 3, -1, 1])
		"kontroller_ps":
			ekran = "kontroller"
			kont_sekme = 0
		"kontroller_xbox":
			ekran = "kontroller"
			kont_sekme = 1
		_:
			ekran = "ana"
	if oyun_no != "":
		kont_oyun = clampi(int(oyun_no), 0, KONTROLLER.size() - 1)

func _ekran_al(yol: String) -> void:
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var doku := get_viewport().get_texture()
	var img: Image = doku.get_image() if doku != null else null
	if img != null:
		img.save_png(yol)
	get_tree().quit()

# ---------------------------------------------------------------- kollar

func _kol_degisti(_cihaz: int, _bagli: bool) -> void:
	_kollari_yenile()
	queue_redraw()

func _kollari_yenile() -> void:
	if _sahte:
		kollar = [0, 1, 2, 3]
	else:
		kollar = Array(Input.get_connected_joypads())
		kollar.sort()
	for c in konum.keys():
		if not kollar.has(c):
			konum.erase(c)
			hazir.erase(c)
			_cubuk.erase(c)
	for c in kollar:
		if not konum.has(c):
			konum[c] = -1
			hazir[c] = false
	sayac = 0.0

func _tip(c: int) -> String:
	if _sahte_tip.has(c):
		return _sahte_tip[c]
	return KolAyari.cihaz_tipi(c)

func _tip_degistir(c: int) -> void:
	if _sahte_tip.has(c):
		_sahte_tip[c] = "xbox" if _sahte_tip[c] == "ps" else "ps"
	else:
		KolAyari.tip_degistir(c)

func _yuva_sahibi(y: int) -> int:
	for c in kollar:
		if int(konum.get(c, -1)) == y:
			return c
	return -1

# ---------------------------------------------------------------- girdi

func _process(dt: float) -> void:
	_t += dt
	if not _ekran_kipi and not _sahte:
		for c in Input.get_connected_joypads():
			var v := Vector2(Input.get_joy_axis(c, JOY_AXIS_LEFT_X), Input.get_joy_axis(c, JOY_AXIS_LEFT_Y))
			var eski: Vector2i = _cubuk.get(c, Vector2i.ZERO)
			var yeni := eski
			if absf(v.x) < BIRAK:
				yeni.x = 0
			if absf(v.y) < BIRAK:
				yeni.y = 0
			if absf(v.x) > ESIK and absf(v.x) >= absf(v.y):
				yeni.x = int(signf(v.x))
			if absf(v.y) > ESIK and absf(v.y) > absf(v.x):
				yeni.y = int(signf(v.y))
			if yeni.x != 0 and yeni.x != eski.x:
				_komut(c, "sag" if yeni.x > 0 else "sol")
			if yeni.y != 0 and yeni.y != eski.y:
				_komut(c, "asagi" if yeni.y > 0 else "yukari")
			_cubuk[c] = yeni
	if ekran == "taraf" and not _ekran_kipi:
		var yuvada := 0
		var hepsi := true
		for c in kollar:
			if int(konum.get(c, -1)) >= 0:
				yuvada += 1
				if not bool(hazir.get(c, false)):
					hepsi = false
		if yuvada > 0 and hepsi:
			sayac += dt
			if sayac >= BASLAMA_SURESI:
				_taraf_bitir()
		else:
			sayac = 0.0
	queue_redraw()

func _input(olay: InputEvent) -> void:
	if _ekran_kipi:
		return
	if olay is InputEventJoypadButton and olay.pressed:
		if _sahte:
			return
		var k := ""
		match olay.button_index:
			JOY_BUTTON_A: k = "onay"
			JOY_BUTTON_B: k = "geri"
			JOY_BUTTON_Y: k = "ust"
			JOY_BUTTON_DPAD_LEFT: k = "sol"
			JOY_BUTTON_DPAD_RIGHT: k = "sag"
			JOY_BUTTON_DPAD_UP: k = "yukari"
			JOY_BUTTON_DPAD_DOWN: k = "asagi"
			JOY_BUTTON_LEFT_SHOULDER: k = "l1"
			JOY_BUTTON_RIGHT_SHOULDER: k = "r1"
		if k != "":
			_komut(olay.device, k)
	elif olay is InputEventKey and olay.pressed and not olay.echo:
		var k := ""
		match olay.keycode:
			KEY_LEFT: k = "sol"
			KEY_RIGHT: k = "sag"
			KEY_UP: k = "yukari"
			KEY_DOWN: k = "asagi"
			KEY_ENTER, KEY_KP_ENTER: k = "onay"
			KEY_ESCAPE: k = "geri"
			KEY_Q: k = "l1"
			KEY_E: k = "r1"
			KEY_Y: k = "ust"
		if k != "":
			_komut(-1, k)

# c: cihaz numarasi; -1 = klavye
func _komut(c: int, k: String) -> void:
	uyari = ""
	match ekran:
		"ana":
			match k:
				"yukari": ana_sec = posmod(ana_sec - 1, ANA_SECENEK.size())
				"asagi": ana_sec = posmod(ana_sec + 1, ANA_SECENEK.size())
				"onay":
					if ana_sec == 0:
						mod = "jam"
						_taraf_ac()
					elif ana_sec == 1:
						mod = "tam"
						_taraf_ac()
					else:
						ekran = "kontroller"
		"taraf":
			_taraf_komut(c, k)
		"oyun":
			match k:
				"yukari": _oyun_kaydir(-1)
				"asagi": _oyun_kaydir(1)
				"geri": _taraf_ac()
				"onay": _oyun_baslat()
		"kontroller":
			match k:
				"sol", "l1": kont_sekme = 0
				"sag", "r1": kont_sekme = 1
				"yukari": kont_oyun = posmod(kont_oyun - 1, KONTROLLER.size())
				"asagi": kont_oyun = posmod(kont_oyun + 1, KONTROLLER.size())
				"geri": ekran = "ana"
	queue_redraw()

func _taraf_ac() -> void:
	ekran = "taraf"
	_kollari_yenile()
	for c in kollar:
		hazir[c] = false
	sayac = 0.0

func _taraf_komut(c: int, k: String) -> void:
	if c == -1:
		# Klavye: geri her zaman; kol yokken Enter = secim yapmadan devam; --sahte'de 1. sahte kolu surer.
		if k == "geri":
			ekran = "ana"
			return
		if _sahte:
			c = 0
		elif kollar.is_empty():
			if k == "onay":
				KolAyari.sifirla()
				_taraf_sonrasi()
			return
		else:
			return
	if not kollar.has(c):
		return
	var y := int(konum.get(c, -1))
	match k:
		"geri":
			ekran = "ana"
		"ust":
			_tip_degistir(c)
		"onay":
			if y >= 0:
				hazir[c] = not bool(hazir.get(c, false))
				sayac = 0.0
		"sol":
			if y == -1:
				_takima_gir(c, 0)
			elif y >= 2:
				_tasi(c, -1)
		"sag":
			if y == -1:
				_takima_gir(c, 2)
			elif y <= 1:
				_tasi(c, -1)
		"yukari":
			if y >= 0 and y % 2 == 1 and _yuva_sahibi(y - 1) == -1:
				_tasi(c, y - 1)
		"asagi":
			if y >= 0 and y % 2 == 0 and _yuva_sahibi(y + 1) == -1:
				_tasi(c, y + 1)

# Takimin ilk bos yuvasina (once sovalye, sonra ruh); ikisi de doluysa gecemez.
func _takima_gir(c: int, ilk: int) -> void:
	for y in [ilk, ilk + 1]:
		if _yuva_sahibi(y) == -1:
			_tasi(c, y)
			return

func _tasi(c: int, y: int) -> void:
	konum[c] = y
	hazir[c] = false
	sayac = 0.0

func _taraf_bitir() -> void:
	var a := [-1, -1, -1, -1]
	for c in kollar:
		var y := int(konum.get(c, -1))
		if y >= 0:
			a[y] = c
	if not _sahte:
		KolAyari.ata(a)
	sayac = 0.0
	for c in kollar:
		hazir[c] = false
	_taraf_sonrasi()

# Taraf secimi bitti: jam modunda dogrudan Akis'e (oyun sirasi), tam versiyonda oyun listesine.
func _taraf_sonrasi() -> void:
	if mod == "jam":
		var akis := get_node_or_null("/root/Akis")
		if akis != null:
			akis.jam_baslat()
			return
		uyari = "Akis bulunamadi (autoload kapali)"
	ekran = "oyun"

func _oyun_kaydir(yon: int) -> void:
	var i := oyun_sec
	for n in OYUNLAR.size():
		i = posmod(i + yon, OYUNLAR.size())
		if OYUNLAR[i].has("yol"):
			oyun_sec = i
			return

func _oyun_baslat() -> void:
	var yol: String = OYUNLAR[oyun_sec]["yol"]
	if not ResourceLoader.exists(yol):
		uyari = "Sahne bulunamadi: " + yol
		return
	var akis := get_node_or_null("/root/Akis")
	if akis != null:
		akis.tek_oyun(OYUNLAR[oyun_sec]["anahtar"])      # yukleme ekrani + cadi girisi, bitince lobi
	else:
		get_tree().change_scene_to_file(yol)

# ---------------------------------------------------------------- cizim yardimcilari

func _en(metin: String, boy: int) -> float:
	return Stil.mono().get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _yaz(metin: String, yer: Vector2, boy: int, renk: Color) -> float:
	draw_string(Stil.mono(), yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
	return _en(metin, boy)

func _yaz_orta(metin: String, x: float, y: float, boy: int, renk: Color) -> void:
	_yaz(metin, Vector2(roundf(x - _en(metin, boy) * 0.5), y), boy, renk)

func _tus_renk(tip: String, ad: String) -> Color:
	if tip == "xbox":
		return KolAyari.XBOX_RENK.get(ad, Color.WHITE)
	return PS_RENK.get(ad, Color.WHITE)

func _ikon(tip: String, ad: String, merkez: Vector2, boy: float) -> void:
	var doku := KolAyari.ikon_tip(tip, ad)
	var renk := _tus_renk(tip, ad)
	if doku != null:
		draw_texture_rect(doku, Rect2(merkez - Vector2(boy, boy) * 0.5, Vector2(boy, boy)), false, renk)
	else:
		_yaz_orta(KolAyari.tus_yazisi_tip(tip, ad), merkez.x, merkez.y + 6.0, 16, renk)

func _zemin() -> void:
	draw_rect(Rect2(0, 0, EN, BOY), ARKA)
	draw_rect(Rect2(0, 0, EN, 150), Color(0.10, 0.06, 0.12, 0.55))
	draw_rect(Rect2(0, BOY - 96, EN, 96), Color(0.10, 0.06, 0.12, 0.55))

func _baslik(metin: String) -> void:
	Stil.gotik_orta(self, metin, EN * 0.5, 100.0, Stil.ALTIN, 72)
	Stil.susleme(self, EN * 0.5, 136.0, Color(Stil.ALTIN, 0.6), 8, 16)

func _alt_ipucu(metin: String) -> void:
	_yaz_orta(metin, EN * 0.5, BOY - 40.0, 22, Stil.SOLUK.lerp(Stil.KEMIK, 0.5))

func _draw() -> void:
	_zemin()
	match ekran:
		"ana": _ciz_ana()
		"taraf": _ciz_taraf()
		"oyun": _ciz_oyun()
		"kontroller": _ciz_kontroller()

# ---------------------------------------------------------------- ANA

func _ciz_ana() -> void:
	_baslik("Ana Menu")
	for i in ANA_SECENEK.size():
		var r := Rect2(EN * 0.5 - 300.0, 400.0 + i * 150.0, 600.0, 110.0)
		var secili := i == ana_sec
		var renk := Stil.ALTIN if secili else Stil.SOLUK
		Stil.panel(self, r, renk, 18)
		_yaz_orta(ANA_SECENEK[i], r.get_center().x, r.get_center().y + 14.0, 40,
				Stil.KEMIK if secili else Stil.SOLUK)
		if secili:
			_yaz("►", Vector2(r.position.x + 40.0, r.get_center().y + 12.0), 32, Stil.ALTIN)
	_yaz_orta("yer tutucu menu", EN * 0.5, 900.0, 18, Color(Stil.SOLUK, 0.7))
	_alt_ipucu("Sol cubuk / D-pad: gezin     Alt dugme (X / A): sec     Klavye: oklar + Enter")

# ---------------------------------------------------------------- TARAF

const SUTUN_Y := 230.0
const YUVA_BOY := 250.0
const YUVA_ARA := 30.0
const SUTUN_EN := 540.0
const KART := Vector2(470.0, 96.0)

func _sutun_x(i: int) -> float:      # 0 mavi, 1 orta, 2 kirmizi
	return 110.0 + i * (SUTUN_EN + 40.0)

func _yuva_kutu(y: int) -> Rect2:
	var sx := _sutun_x(0 if y < 2 else 2)
	return Rect2(sx, SUTUN_Y + (y % 2) * (YUVA_BOY + YUVA_ARA), SUTUN_EN, YUVA_BOY)

func _ciz_taraf() -> void:
	_baslik("Taraf Secimi")
	Stil.gotik_orta(self, "MAVI TAKIM", _sutun_x(0) + SUTUN_EN * 0.5, SUTUN_Y - 22.0, MAVI, 40, 6)
	Stil.gotik_orta(self, "KIRMIZI TAKIM", _sutun_x(2) + SUTUN_EN * 0.5, SUTUN_Y - 22.0, KIRMIZI, 40, 6)
	_yaz_orta("BAGLI KOLLAR", _sutun_x(1) + SUTUN_EN * 0.5, SUTUN_Y - 26.0, 26, Stil.KEMIK)
	for y in 4:
		var r := _yuva_kutu(y)
		var renk := MAVI if y < 2 else KIRMIZI
		var c := _yuva_sahibi(y)
		Stil.panel(self, r, renk if c != -1 else Color(renk, 0.5), 18)
		_yaz("SOVALYE" if y % 2 == 0 else "RUH", r.position + Vector2(28.0, 48.0), 28, renk)
		if c == -1:
			_yaz_orta("- bos -", r.get_center().x, r.get_center().y + 30.0, 24, Color(Stil.SOLUK, 0.8))
		else:
			_ciz_kart(c, Vector2(r.get_center().x - KART.x * 0.5, r.position.y + 96.0), y)
	# Orta sutun
	var orta := Rect2(_sutun_x(1), SUTUN_Y, SUTUN_EN, YUVA_BOY * 2.0 + YUVA_ARA)
	Stil.panel(self, orta, Stil.SOLUK, 18, Stil.ZEMIN, false)
	var bekleyen: Array = []
	for c in kollar:
		if int(konum.get(c, -1)) == -1:
			bekleyen.append(c)
	if kollar.is_empty():
		_yaz_orta("Kol bagli degil", orta.get_center().x, orta.get_center().y - 10.0, 28, Stil.KEMIK)
		_yaz_orta("Klavye ENTER: secim yapmadan devam", orta.get_center().x, orta.get_center().y + 34.0,
				20, Stil.SOLUK.lerp(Stil.KEMIK, 0.5))
	elif bekleyen.is_empty():
		_yaz_orta("butun kollar bir takimda", orta.get_center().x, orta.get_center().y, 22, Stil.SOLUK)
	else:
		var adim := minf(KART.y + 22.0, (orta.size.y - 40.0) / bekleyen.size())
		for i in bekleyen.size():
			_ciz_kart(bekleyen[i], Vector2(orta.get_center().x - KART.x * 0.5,
					orta.position.y + 28.0 + i * adim), -1, minf(KART.y, adim - 6.0))
	# Durum ve ipuclari
	var yuvada := 0
	var hazir_sayi := 0
	for c in kollar:
		if int(konum.get(c, -1)) >= 0:
			yuvada += 1
			if bool(hazir.get(c, false)):
				hazir_sayi += 1
	var dy := 820.0
	if yuvada > 0 and hazir_sayi == yuvada:
		_yaz_orta("BASLIYOR...", EN * 0.5, dy, 34, YESIL)
		var o := clampf(sayac / BASLAMA_SURESI, 0.0, 1.0)
		Stil.cubuk(self, Vector2(EN * 0.5 - Stil.hucre(18).x * 15.0, dy + 12.0), 30, o, YESIL, 18)
	elif yuvada > 0:
		_yaz_orta("Hazir: %d / %d   (takima giren butun kollar hazir olunca baslar)" % [hazir_sayi, yuvada],
				EN * 0.5, dy, 26, Stil.KEMIK)
	elif not kollar.is_empty():
		_yaz_orta("Sol / sag ile bir takima gec", EN * 0.5, dy, 26, Stil.KEMIK)
	var ir := Stil.SOLUK.lerp(Stil.KEMIK, 0.55)
	_yaz_orta("Sol / sag: takima gec, geri don      Yukari / asagi: rol degistir (SOVALYE / RUH)",
			EN * 0.5, 900.0, 22, ir)
	_yaz_orta("Alt dugme (X / A): HAZIR      PS / Xbox yanlissa: ust dugme (Ucgen / Y)      Sag dugme (Daire / B): ana menu",
			EN * 0.5, 936.0, 22, ir)
	_alt_ipucu("Dort kol sart degil: takima giren kollar hazir olunca oyun secimine gecilir")

# Kol karti: tip ikonu (alt dugme), "KOL N", tip etiketi, durum. y = yuva (-1 ortada).
func _ciz_kart(c: int, yer: Vector2, y: int, boy := 96.0) -> void:
	var tip := _tip(c)
	var h := bool(hazir.get(c, false))
	var kenar := Stil.KEMIK
	if y >= 0:
		kenar = YESIL if h else (MAVI if y < 2 else KIRMIZI)
	var r := Rect2(yer, Vector2(KART.x, boy))
	Stil.ince_kutu(self, r, kenar, Color(0.07, 0.055, 0.09, 0.95))
	var my := r.get_center().y
	var ib := minf(56.0, boy - 16.0)
	_ikon(tip, "carpi", Vector2(r.position.x + 48.0, my), ib)
	_yaz("KOL %d" % (c + 1), Vector2(r.position.x + 92.0, my + 11.0), 30, Stil.KEMIK)
	var etiket := "PS" if tip == "ps" else "XBOX"
	var er := Color("#5aa9ff") if tip == "ps" else Color("#6cc24a")
	_yaz(etiket, Vector2(r.position.x + 212.0, my + 9.0), 24, er)
	var sag := r.end.x - 18.0
	if y == -1:
		var m := "<  takim sec  >"
		_yaz(m, Vector2(sag - _en(m, 18), my + 6.0), 18, Stil.SOLUK.lerp(Stil.KEMIK, 0.4))
	elif h:
		_yaz("HAZIR", Vector2(sag - _en("HAZIR", 28), my + 10.0), 28, YESIL)
	else:
		var m := "hazir degil"
		_yaz(m, Vector2(sag - _en(m, 20), my + 7.0), 20, Stil.SOLUK.lerp(Stil.KEMIK, 0.4))

# ---------------------------------------------------------------- OYUN SECIMI

func _ciz_oyun() -> void:
	_baslik("Oyun Secimi")
	var kutu := Rect2(EN * 0.5 - 400.0, 190.0, 800.0, 600.0)
	Stil.panel(self, kutu, Stil.SOLUK, 18)
	var y := kutu.position.y + 62.0
	for i in OYUNLAR.size():
		var o: Dictionary = OYUNLAR[i]
		if o.has("grup"):
			if i > 0:
				y += 14.0
			_yaz(o["grup"], Vector2(kutu.position.x + 50.0, y), 24, Stil.ALTIN)
			draw_line(Vector2(kutu.position.x + 50.0 + _en(o["grup"], 24) + 16.0, y - 8.0),
					Vector2(kutu.end.x - 50.0, y - 8.0), Color(Stil.ALTIN, 0.4), 2.0)
			y += 58.0
			continue
		var secili := i == oyun_sec
		if secili:
			draw_rect(Rect2(kutu.position.x + 40.0, y - 38.0, kutu.size.x - 80.0, 54.0), Color(Stil.ALTIN, 0.14))
			_yaz("►", Vector2(kutu.position.x + 60.0, y), 30, Stil.ALTIN)
		_yaz(o["ad"], Vector2(kutu.position.x + 110.0, y), 34, Stil.KEMIK if secili else Stil.SOLUK.lerp(Stil.KEMIK, 0.35))
		y += 62.0
	# Kol atamasi ozeti
	var oy := 850.0
	if KolAyari.secim_yapildi or _sahte:
		for yv in 4:
			var c := int(KolAyari.atama[yv])
			var renk := MAVI if yv < 2 else KIRMIZI
			var x := 130.0 + yv * 420.0
			var r := Rect2(x, oy - 34.0, 400.0, 84.0)
			Stil.ince_kutu(self, r, Color(renk, 0.8))
			_yaz(KolAyari.YUVA_ADI[yv], Vector2(x + 16.0, oy - 4.0), 20, renk)
			if c < 0:
				_yaz("kol yok", Vector2(x + 16.0, oy + 32.0), 22, Stil.SOLUK)
			else:
				_yaz("KOL %d  %s" % [c + 1, "PS" if _tip(c) == "ps" else "XBOX"], Vector2(x + 16.0, oy + 32.0), 22, Stil.KEMIK)
	else:
		_yaz_orta("Taraf secimi yapilmadi: yuva N = kol N (varsayilan)", EN * 0.5, oy + 10.0, 22, Stil.SOLUK.lerp(Stil.KEMIK, 0.5))
	if uyari != "":
		_yaz_orta(uyari, EN * 0.5, 815.0, 22, KIRMIZI)
	_alt_ipucu("Yukari / asagi: sec     Alt dugme (X / A): basla     Sag dugme (Daire / B): taraf secimine don")

# ---------------------------------------------------------------- KONTROLLER

func _ciz_kontroller() -> void:
	_baslik("Kontroller")
	var tip := "ps" if kont_sekme == 0 else "xbox"
	# Sekmeler
	var adlar := ["PLAYSTATION", "XBOX"]
	for i in 2:
		var r := Rect2(EN * 0.5 - 330.0 + i * 340.0, 168.0, 320.0, 56.0)
		var secili := i == kont_sekme
		Stil.ince_kutu(self, r, Stil.ALTIN if secili else Color(Stil.SOLUK, 0.7),
				Color(Stil.ALTIN, 0.16) if secili else Stil.ZEMIN)
		_yaz_orta(adlar[i], r.get_center().x, r.get_center().y + 10.0, 28, Stil.KEMIK if secili else Stil.SOLUK)
	_ikon(tip, "l1", Vector2(EN * 0.5 - 380.0, 196.0), 52.0)
	_ikon(tip, "r1", Vector2(EN * 0.5 + 380.0, 196.0), 52.0)
	# Oyun listesi
	var liste := Rect2(70.0, 260.0, 400.0, 700.0)
	Stil.panel(self, liste, Stil.SOLUK, 18, Stil.ZEMIN, false)
	for i in KONTROLLER.size():
		var y := liste.position.y + 70.0 + i * 78.0
		var secili := i == kont_oyun
		if secili:
			draw_rect(Rect2(liste.position.x + 16.0, y - 36.0, liste.size.x - 32.0, 52.0), Color(Stil.ALTIN, 0.14))
			_yaz("►", Vector2(liste.position.x + 26.0, y), 26, Stil.ALTIN)
		_yaz(KONTROLLER[i]["ad"], Vector2(liste.position.x + 66.0, y), 28,
				Stil.KEMIK if secili else Stil.SOLUK.lerp(Stil.KEMIK, 0.35))
	# Tablo
	var k: Dictionary = KONTROLLER[kont_oyun]
	var tablo := Rect2(510.0, 260.0, 1340.0, 700.0)
	Stil.panel(self, tablo, Stil.ALTIN, 18)
	var tus_en := 230.0
	var hucre_en := (tablo.size.x - tus_en - 60.0) * 0.5
	var x0 := tablo.position.x + 30.0
	var xs := x0 + tus_en
	var xr := xs + hucre_en
	var by := tablo.position.y + 52.0
	_yaz("TUS", Vector2(x0 + 10.0, by), 22, Stil.ALTIN)
	_yaz(k["s"], Vector2(xs, by), 22, Stil.ALTIN)
	_yaz(k["r"], Vector2(xr, by), 22, Stil.ALTIN)
	draw_line(Vector2(x0, by + 16.0), Vector2(tablo.end.x - 30.0, by + 16.0), Color(Stil.ALTIN, 0.5), 2.0)
	var satirlar: Array = k["satirlar"]
	var ust := by + 22.0
	var sb := minf(104.0, (tablo.end.y - 18.0 - ust) / satirlar.size())
	var f := Stil.mono()
	for i in satirlar.size():
		var s: Array = satirlar[i]
		var sy := ust + i * sb
		if i % 2 == 1:
			draw_rect(Rect2(x0, sy, tablo.size.x - 60.0, sb), Color(1, 1, 1, 0.035))
		var my := sy + sb * 0.5
		# tus sutunu
		var x := x0 + 34.0
		for ad in s[0]:
			var a: String = ad
			if a.begins_with("yazi:"):
				_yaz(a.substr(5), Vector2(x0 + 10.0, my + 7.0), 19, Stil.KEMIK)
			elif a == "+":
				_yaz("+", Vector2(x - 12.0, my + 8.0), 24, Stil.KEMIK)
				x += 22.0
			else:
				_ikon(tip, a, Vector2(x, my), 52.0)
				x += 60.0
		if s[0].size() == 1 and not String(s[0][0]).begins_with("yazi:"):
			_yaz(KolAyari.tus_yazisi_tip(tip, s[0][0]), Vector2(x0 + 74.0, my + 7.0), 19, Stil.SOLUK.lerp(Stil.KEMIK, 0.6))
		# metin sutunlari
		for j in 2:
			var metin: String = s[1 + j]
			var cx := xs if j == 0 else xr
			var en := hucre_en - 24.0
			var boyut := f.get_multiline_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, en, 19)
			var renk := Stil.KEMIK if metin != "-" else Color(Stil.SOLUK, 0.7)
			draw_multiline_string(f, Vector2(cx, my - boyut.y * 0.5 + f.get_ascent(19)), metin,
					HORIZONTAL_ALIGNMENT_LEFT, en, 19, 3, renk)
	_alt_ipucu("L1 / R1 ya da sol / sag: PlayStation / Xbox     Yukari / asagi: oyun     Sag dugme (Daire / B): geri     (yalniz gosterim)")
