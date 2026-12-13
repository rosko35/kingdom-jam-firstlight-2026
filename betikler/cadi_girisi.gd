class_name CadiGirisi
extends CanvasLayer
# Minigame baslamadan once cadinin kisa girisi (~4-6 sn, sese gore). TASLAK / YER TUTUCU (Ali istedi, 13 Aralik).
# Yukleme ekrani oyun sahnesini kurar, agaci duraklatir ve bunu ustune ekler; cadi gelir, oyunun
# atmosferine uygun kisa cumlesini yazi ve sesle soyler, kahkaha atip gider; sonra agac devam eder ve
# oyunun kendi geri sayimi baslar. Options / Esc girisi atlar.
# Gorsel: buyucu animasyonu (bekleme 5 + buyu 19 + kahkaha 19 + bekleme 5 kare, 12 kare/sn) tek sheet'te.
# Ses: `ses_yolu` (sesler/cadi/<oyun>.wav) varsa yaziyla birlikte calinir; yoksa sure metinden tahmin edilir.
# Ses yoneticisi icin sinyaller: `cadi_geldi`, `cadi_konustu(metin)`, `cadi_gitti`.

signal cadi_geldi
signal cadi_konustu(metin: String)
signal cadi_gitti

const SHEET := "res://arayuz/cadi_girisi/buyucu.png"
const HUCRE := Vector2i(609, 653)
const SUTUN := 8
const KARE := 48
const KENAR := 10
const KARE_HIZI := 12.0
const FONT := "res://arayuz/yazi/GrenzeGotisch-Bold.ttf"

# Zamanlama (sn, girisin basindan). Hepsi varsayim. Konusma suresi sesten (yoksa metin uzunlugundan) gelir;
# cadi konusma bitince kahkaha atar ve gider.
const GELIS := 0.3          # karartma basladiktan sonra cadi belirir
const GELIS_SURE := 0.35
const KONUSMA := 0.8        # ses ve yazi baslar
const KAHKAHA_PAYI := 0.9   # konusma bitince gidise kadar
const GIDIS_SURE := 0.4
const SON_PAY := 0.6
const KARARTMA := 0.5
const OLCEK := 1.05
# Sheet sirasi: bekleme 0-4, buyu 5-23, kahkaha 24-42, bekleme 43-47 (bekleme 0-9 surekli).
const BUYU := 5
const KAHKAHA := 24
const BEKLEME_DONGU := [0, 1, 2, 3, 4, 43, 44, 45, 46, 47]

var metin := "Müzik benim, adımlar sizin... ritmi kaçırmayın."
var ses_yolu := ""
var t := 0.0

var _karartma: ColorRect
var _parlama: ColorRect
var _cadi: TextureRect
var _atlas: AtlasTexture
var _yazi: Label
var _ses: AudioStreamPlayer
var _girdiler: Array[Girdi] = []
var _konusma_sure := 2.0
var _gidis := 3.9
var _bitis := 4.6
var _soylendi := false
var _gitti := false
var _bitti := false

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_karartma = _renk(Color(0, 0, 0, 0))
	_parlama = _renk(Color(0.42, 1.0, 0.78, 0))
	_atlas = AtlasTexture.new()
	_atlas.atlas = load(SHEET)
	_cadi = TextureRect.new()
	_cadi.texture = _atlas
	_cadi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cadi.stretch_mode = TextureRect.STRETCH_SCALE
	_cadi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cadi.size = Vector2(HUCRE - Vector2i(KENAR, KENAR) * 2) * OLCEK
	_cadi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cadi)
	var ls := LabelSettings.new()
	ls.font = load(FONT)
	ls.font_size = 76
	ls.font_color = Color("e8fff6")
	ls.outline_size = 12
	ls.outline_color = Color("0b4a38")
	ls.shadow_size = 2
	ls.shadow_color = Color(0, 0, 0, 0.7)
	ls.shadow_offset = Vector2(3, 5)
	_yazi = Label.new()
	_yazi.label_settings = ls
	_yazi.text = metin
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_yazi.position = Vector2(210, 48)
	_yazi.size = Vector2(1500, 0)
	_yazi.visible_ratio = 0.0
	_yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_yazi)
	_ses = AudioStreamPlayer.new()
	_ses.process_mode = Node.PROCESS_MODE_ALWAYS
	if ses_yolu != "" and ResourceLoader.exists(ses_yolu):
		_ses.stream = load(ses_yolu)
	add_child(_ses)
	if _ses.stream:
		_konusma_sure = _ses.stream.get_length()
	else:
		_konusma_sure = maxf(1.6, metin.length() * 0.065)
	_gidis = KONUSMA + _konusma_sure + KAHKAHA_PAYI
	_bitis = _gidis + SON_PAY
	for i in 4:
		_girdiler.append(Girdi.new(i, i))
	_cadi_karesi(0)
	cadi_geldi.emit()

func _renk(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.size = Vector2(1920, 1080)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r

func _yumusak(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func _cadi_karesi(i: int) -> void:
	i = clampi(i, 0, KARE - 1)
	# GIF karelerinin kenarinda koyu bir sutun kaliyor: her yandan KENAR px iceriden kirp.
	_atlas.region = Rect2(Vector2((i % SUTUN) * HUCRE.x + KENAR, (i / SUTUN) * HUCRE.y + KENAR), Vector2(HUCRE - Vector2i(KENAR, KENAR) * 2))

func _cadi_animasyonu(ct: float) -> int:
	# bekleme -> buyu (konusma baslarken) -> bekleme dongusu -> kahkaha (konusma bitince)
	var kahkaha_bas := KONUSMA + _konusma_sure - GELIS
	if ct >= kahkaha_bas:
		return KAHKAHA + mini(int((ct - kahkaha_bas) * KARE_HIZI), KAHKAHA - BUYU - 1)
	var buyu_bas := 5.0 / KARE_HIZI
	if ct < buyu_bas:
		return int(ct * KARE_HIZI)
	var b := int((ct - buyu_bas) * KARE_HIZI)
	if b < KAHKAHA - BUYU:
		return BUYU + b
	return BEKLEME_DONGU[(b - (KAHKAHA - BUYU)) % BEKLEME_DONGU.size()]

func _process(dt: float) -> void:
	t += dt
	for g in _girdiler:
		g.guncelle()
		if g.yeni_basildi("options"):
			_bitir()
	# karartma
	var k := _yumusak((t - GELIS) / 0.4) * (1.0 - _yumusak((t - _gidis) / 0.5))
	_karartma.color.a = KARARTMA * k
	# gelis parlamasi
	var p := 0.0
	if t >= GELIS - 0.02:
		p = maxf(0.0, 1.0 - (t - GELIS) / 0.4)
	_parlama.color.a = 0.3 * p
	# cadi: animasyon, belirme, inip kalkma
	var ct := t - GELIS
	_cadi.visible = ct >= 0.0
	_cadi_karesi(_cadi_animasyonu(maxf(ct, 0.0)))
	var gor := _yumusak(ct / GELIS_SURE) * (1.0 - _yumusak((t - _gidis + 0.3) / GIDIS_SURE))
	_cadi.modulate.a = gor
	var asagi := 60.0 * (1.0 - _yumusak(ct / GELIS_SURE)) - 90.0 * _yumusak((t - _gidis) / GIDIS_SURE)
	_cadi.position = Vector2((1920.0 - _cadi.size.x) * 0.5, 225.0 + asagi)
	# yazi: konusmayla birlikte harf harf acilir, gidiste solar
	_yazi.visible_ratio = clampf((t - KONUSMA) / maxf(0.5, _konusma_sure * 0.85), 0.0, 1.0)
	_yazi.modulate.a = 1.0 - _yumusak((t - _gidis + 0.1) / 0.3)
	if not _soylendi and t >= KONUSMA:
		_soylendi = true
		if _ses.stream:
			_ses.play()
		cadi_konustu.emit(metin)
	if not _gitti and t >= _gidis:
		_gitti = true
		cadi_gitti.emit()
	if t >= _bitis:
		_bitir()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		_bitir()

func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	if not _gitti:
		cadi_gitti.emit()
	get_tree().paused = false
	queue_free()
