extends Node
## AKIS YONETICISI (autoload `Akis`). Oyunun bastan sona sirasi: Emirhan'in alani (13 Aralik).
##
## JAM VERSIYONU (menude OYNA): Hayat Kosusu -> Olum Dansi -> Duello -> [GIZLI BOLUM karti] -> Vice City Tatili
## (easter egg, puansiz mola) -> final ekrani -> lobi. Her oyunun onunde Ali'nin yukleme / ogretici ekrani ve
## cadi girisi gelir (`yukleme_ekrani.tscn`, kendi sonraki sahnesini kendisi acar).
## TAM VERSIYON (menude TAM VERSIYON): Alev Diyari / Golge Mahzeni tek tek secilir, bitince lobiye donulur.
##
## Oyun dosyalarina dokunmaz: oyunun `tur_bitti` sinyalini dinler. Sonuc ekraninda oyunlar Carpi ile kendini
## yeniden baslatir; Akis bunu "devam"a cevirir (jam: 0,6 sn sonra herhangi bir kolun Carpi'si; oyunun kendi
## esigi 0,8 sn ve Akis agacta oyundan once calistigi icin Akis kazanir, oyun hemen donar). Kimse basmazsa 45 sn
## sonra kendiliginden devam eder (varsayim). Tam versiyonda Carpi yine yeniden baslatir, Daire lobiye doner.
## Kullanim (lobi ya da menu): `Akis.jam_baslat()`, `Akis.tek_oyun("alev_diyari")`, `Akis.lobiye_don()`.
## Sinyaller: `oyun_basladi(anahtar, sahne)` (ses / efekt baglamak icin), `oyun_bitti(anahtar, sonuc)`,
## `gizli_bolum`, `akis_bitti`. Test bayraklari: `-- --akis_hiz 8` (Engine.time_scale), `--akis_otomatik`
## (sonuc / kart ekranlarinda kendiliginden devam).

signal oyun_basladi(anahtar: String, sahne: Node)
signal oyun_bitti(anahtar: String, sonuc: Dictionary)
signal gizli_bolum
signal akis_bitti

const LOBI := "res://sahneler/kol_menusu.tscn"
const YUKLEME := "res://sahneler/yukleme_ekrani.tscn"
const EKRAN := preload("res://betikler/akis_ekrani.gd")
const Stil := preload("res://betikler/arayuz_stil.gd")
const IkonIpucu := preload("res://betikler/ikon_ipucu.gd")

## Jam versiyonunun sirasi (Emirhan, 13 Aralik). Anahtarlar `yukleme_ekrani.gd` OYUNLAR anahtarlaridir.
const JAM_SIRASI: Array[String] = ["hayat_kosusu", "olum_dansi", "duello", "vice_city_tatili"]
const GIZLI := "vice_city_tatili"       # bu oyundan once "gizli bolum" karti gelir
const KARARTMA := 0.45
const SONUC_ILK := 0.6                  # sonuc ekraninda bu kadar beklemeden Carpi sayilmaz (oyununki 0,8)
const SONUC_OTOMATIK := 45.0

var mod := ""                           # "" (akis disi), "jam", "tek"
var adim := 0
var sonuclar: Array = []                # jam: [{"oyun": anahtar, "sonuc": Dictionary}]

var _anahtar := ""
var _izlenen: Node = null
var _sonuc_t := 0.0
var _kilit := false                     # gecis surerken yeni gecis baslatma
var _girdiler: Array = []
var _perde: ColorRect
var _ipucu: Label
var _ipucu_ikon: TextureRect
var _otomatik := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var katman := CanvasLayer.new()
	katman.layer = 200
	add_child(katman)
	_perde = ColorRect.new()
	_perde.color = Color(0, 0, 0, 0)
	_perde.size = Vector2(1920, 1080)
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	katman.add_child(_perde)
	_ipucu = Label.new()
	_ipucu.add_theme_font_override("font", Stil.gotik_yazi())
	_ipucu.add_theme_font_size_override("font_size", 24)
	_ipucu.add_theme_color_override("font_color", Stil.KEMIK)
	_ipucu.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_ipucu.add_theme_constant_override("outline_size", 8)
	_ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ipucu.position = Vector2(0, 1010)
	_ipucu.size = Vector2(1920, 40)
	_ipucu.visible = false
	_ipucu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	katman.add_child(_ipucu)
	# Dugme ikonu (Label icine ikon konamaz): Label'in cocugu, Label gizlenince o da gizlenir
	_ipucu_ikon = TextureRect.new()
	_ipucu_ikon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ipucu_ikon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ipucu_ikon.size = Vector2(30, 30)
	_ipucu_ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ipucu.add_child(_ipucu_ikon)
	# Lobi ve yukleme ekrani sesleri (Emirhan): kalici, sahne degisince kendisi gecer
	var menu_ses := MenuSesYonetici.new()
	menu_ses.name = "MenuSes"
	add_child(menu_ses)
	for i in 4:
		_girdiler.append(Girdi.new(i, i))
	var argv := OS.get_cmdline_user_args()
	_otomatik = argv.has("--akis_otomatik")
	var h := argv.find("--akis_hiz")
	if h >= 0 and h + 1 < argv.size():
		Engine.time_scale = maxf(0.1, float(argv[h + 1]))


# ---------------------------------------------------------------- disariya acik

func jam_baslat() -> void:
	if _kilit:
		return
	mod = "jam"
	adim = 0
	sonuclar.clear()
	AkisDurum.zincir = true
	_git(hedef(0), false)

func tek_oyun(anahtar: String) -> void:
	if _kilit:
		return
	mod = "tek"
	adim = 0
	sonuclar.clear()
	AkisDurum.zincir = false
	_git({"tur": "oyun", "anahtar": anahtar}, false)

func lobiye_don() -> void:
	if _kilit:
		return
	_dondur()
	mod = ""
	AkisDurum.zincir = false
	_ipucu.visible = false
	await _karart()
	_sahne_koy((load(LOBI) as PackedScene).instantiate())
	_izlenen = null
	await _ac()
	akis_bitti.emit()

## Sonuc ekranindan sonraki adima gec. (Carpi / zaman asimi; testlerde elle de cagrilabilir.)
func devam_et() -> void:
	if _kilit or mod == "":
		return
	_dondur()
	if mod == "tek":
		lobiye_don()
		return
	adim += 1
	_git(hedef(adim), true)

## Jam sirasinda i. adimda ne olacagi (saf mantik; sahne degistirmez).
func hedef(i: int) -> Dictionary:
	if i >= JAM_SIRASI.size():
		return {"tur": "final"}
	if JAM_SIRASI[i] == GIZLI:
		return {"tur": "gizli", "anahtar": GIZLI}
	return {"tur": "oyun", "anahtar": JAM_SIRASI[i]}


# ---------------------------------------------------------------- gecisler

func _git(h: Dictionary, karart: bool) -> void:
	_kilit = true
	if karart:
		await _karart()
	_ipucu.visible = false
	match h["tur"]:
		"oyun":
			_yukleme_ac(h["anahtar"])
		"gizli":
			_kart_ac("gizli")
			gizli_bolum.emit()
			_ses(&"bitise_varis")
		"final":
			_kart_ac("final")
			_ses(&"zafer_ezgisi")
	await _ac()

func _yukleme_ac(anahtar: String) -> void:
	_anahtar = anahtar
	var y: Node = (load(YUKLEME) as PackedScene).instantiate()
	y.set("oyun", anahtar)
	_sahne_koy(y)

func _kart_ac(tur: String) -> void:
	var e := EKRAN.new()
	e.tur = tur
	e.sonuclar = sonuclar.duplicate(true)
	e.otomatik = _otomatik
	e.bitti.connect(_kart_bitti.bind(tur))
	_sahne_koy(e)

func _kart_bitti(tur: String) -> void:
	if tur == "gizli":
		_git({"tur": "oyun", "anahtar": GIZLI}, true)
	else:
		lobiye_don()

func _sahne_koy(n: Node) -> void:
	var agac := get_tree()
	agac.paused = false
	var eski := agac.current_scene
	if eski != null and is_instance_valid(eski):
		eski.queue_free()
	agac.root.add_child(n)
	agac.current_scene = n

func _karart() -> void:
	_kilit = true
	var tw := create_tween()
	tw.tween_property(_perde, "color:a", 1.0, KARARTMA)
	await tw.finished

func _ac() -> void:
	var tw := create_tween()
	tw.tween_property(_perde, "color:a", 0.0, KARARTMA)
	await tw.finished
	_kilit = false

# Oyunu hemen durdur: sonuc ekraninda kendini yeniden baslatamasin.
func _dondur() -> void:
	if _izlenen != null and is_instance_valid(_izlenen):
		_izlenen.process_mode = Node.PROCESS_MODE_DISABLED

func _ipucu_ikon_guncelle() -> void:
	var tip := IkonIpucu.menu_tipi()
	_ipucu_ikon.texture = KolAyari.ikon_tip(tip, "daire")
	_ipucu_ikon.modulate = IkonIpucu.ikon_rengi(tip, "daire")
	var w := Stil.gotik_yazi().get_string_size(_ipucu.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_ipucu_ikon.position = Vector2(roundf(_ipucu.size.x * 0.5 - w * 0.5 - 40.0), roundf((_ipucu.size.y - 30.0) * 0.5))

func _ses(ad: StringName) -> void:
	if SesBankasi.SESLER.has(ad):
		SesBankasi.cal(self, ad, SesCalar.Serit.ORTA, -6.0)


# ---------------------------------------------------------------- oyunu izle

func _process(dt: float) -> void:
	if mod == "":
		return
	var s := get_tree().current_scene
	if s != _izlenen:
		_izlenen = s
		_sonuc_t = 0.0
		if s != null and s.has_signal("tur_bitti"):
			s.tur_bitti.connect(_oyun_bitti)
			oyun_basladi.emit(_anahtar, s)
	if _kilit or _izlenen == null or not is_instance_valid(_izlenen):
		return
	for g in _girdiler:
		g.guncelle()
	if not _sonuc_ekraninda(_izlenen):
		_sonuc_t = 0.0
		_ipucu.visible = false
		return
	_sonuc_t += dt
	if mod == "tek":
		_ipucu.text = "Lobiye Dön"
		_ipucu_ikon_guncelle()
		_ipucu.visible = _sonuc_t > 1.0
		if _sonuc_t >= SONUC_ILK:
			for g in _girdiler:
				if g.yeni_basildi("daire"):
					lobiye_don()
					return
		return
	if _sonuc_t >= SONUC_ILK:
		for g in _girdiler:
			if g.yeni_basildi("a"):
				devam_et()
				return
	if _sonuc_t >= SONUC_OTOMATIK or (_otomatik and _sonuc_t >= 1.5):
		devam_et()

func _sonuc_ekraninda(s: Node) -> bool:
	var f = s.get("faz")
	if f == null:
		f = s.get("durum")
	return f == "sonuc"

func _oyun_bitti(sonuc) -> void:
	var d: Dictionary = sonuc if sonuc is Dictionary else {"puanlar": sonuc}
	if mod == "jam":
		for k in sonuclar:
			if k["oyun"] == _anahtar:
				k["sonuc"] = d
				oyun_bitti.emit(_anahtar, d)
				return
		sonuclar.append({"oyun": _anahtar, "sonuc": d})
	oyun_bitti.emit(_anahtar, d)
