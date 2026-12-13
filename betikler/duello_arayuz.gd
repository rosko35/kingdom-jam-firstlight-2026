extends Control

# Duello gostergeleri (YER TUTUCU; son hali Emirhan'in). Tek ekran, ortak gotik stil (arayuz_stil.gd):
# - Sol ust mavi, sag ust kirmizi takim paneli: sovalye ve ruh icin AYRI can cubugu (geciken beyaz hasar
#   izi), stamina / mana, bekleme gostergeleri (dash, tekme / isinlanma, heal), bond ulti bari, raunt puan taslari.
# - Ust ortada raunt no ve kalan sure (son 10 sn kirmizi), ANI OLUM rozeti.
# - Ortada geri sayim 3-2-1, "DOVUS!", raunt sonu, ANI OLUM, sonuc (puan 5 / 2), duraklatma.
# - Ilk 5 sn altta tus ipuclari (cizilmis tus sekilleri).
# - Ekran hissi: can %25'in altindaysa o takimin kenari harf hucreleriyle kizarir; son vurusta kenarlar
#   kazananin renginde kisa vurgu alir.

const Stil = preload("res://betikler/arayuz_stil.gd")

const PANEL_EN := 520.0      # 13 Aralik (Emre): can barlari bir tik kuculdu (600 -> 520)
const PANEL_BOY := 190.0
const TAKIM := [Color("#4aa8ff"), Color("#ff5a4a")]
const STAMINA := Color("#f2d060")
const MANA := Color("#b48cff")

var oyun: Node = null
var yazi: Font                                  # 13 Aralik, Emre: butun HUD yazisi Grenze Gotisch
var _iz: Array = [0.0, 0.0, 0.0, 0.0]         # geciken can izi
var _sahip: Array = [null, null, null, null]
var _vuruldu: Array = [0.0, 0.0, 0.0, 0.0]    # cubuk sarsilmasi
var _sinema := 0.0                            # bond ulti sinematigi (0..1): bantlar, kararma, baslik
var _sinema_takim := 0
var _son_gercek := -1.0
var _dovus_t := 99.0                           # "DOVUS!" yazisi icin (gercek zaman)
var _raunt_sonu := {}                          # {kazanan, no, neden, t}
var _ani_t := 99.0
var _son_takim := -1                           # son nakavti yapan takim (kenar vurgusu)

func kur(o: Node) -> void:
	oyun = o

# --- kol tipine gore dugme ikonlari (13 Aralik, Emre): her oyuncu kendi kolunun (PS / Xbox) ikonunu gorur ---
const IKON_ADI := {"a": "carpi", "b": "kare", "daire": "daire", "ucgen": "ucgen", "r1": "r1", "l1": "l1", "l2": "l2", "options": "options"}
const PS_RENK := {"carpi": Color("#6aa8ff"), "kare": Color("#ff8ad8"), "daire": Color("#ff5a4a"), "ucgen": Color("#5ae08a")}
var ipuclari_goster := false                   # 13 Aralik, Emre: yazili tus ipuclari kapali (true = eski alt satirlar)
var _tipler := ["ps", "ps", "ps", "ps"]         # oyuncu sirasi -> "ps" / "xbox" (saniyede bir yenilenir)
var _tip_t := -99.0
var _ikonlar: Array = []                       # bu karede basilacak ikonlar: [doku, Rect2, renk]
var _ikon_katmani: Control

class IkonKatmani extends Control:
	var liste: Array = []
	func _draw() -> void:
		for i in liste:
			draw_texture_rect(i[0], i[1], false, i[2])

func _tipleri_oku() -> void:
	for i in 4:
		var y := i
		if i < oyun.girdiler.size() and oyun.girdiler[i] != null:
			y = oyun.girdiler[i].yuva
		_tipler[i] = KolAyari.tip(y)

# Dugme ikonu (ix = oyuncu sirasi: takim * 2 + rol). Ikon dogrusal suzgecli alt katmanda basilir.
func _kol_ikon(m: Vector2, ix: int, ad: String, r: float, a := 1.0) -> void:
	var tip: String = _tipler[clampi(ix, 0, 3)]
	var ikon_ad: String = IKON_ADI.get(ad, ad)
	var doku := KolAyari.ikon_tip(tip, ikon_ad)
	if doku == null:
		_tus_sekli(m, ad, r)
		return
	var renk: Color = (KolAyari.XBOX_RENK if tip == "xbox" else PS_RENK).get(ikon_ad, Color("#f0e8d8"))
	draw_circle(m, r + 3.0, Color(0.03, 0.03, 0.05, 0.9 * a))
	var b := (r + 2.0) * 2.0
	_ikonlar.append([doku, Rect2(m - Vector2(b, b) * 0.5, Vector2(b, b)), Color(renk, a)])

# Bir rolun (0 sovalye, 1 ruh; -1 herkes) oyuncularinin farkli kol tipleri icin ikon(lar); genisligi doner.
func _rol_ikon(m: Vector2, rol: int, ad: String, r: float, a := 1.0) -> float:
	var kimler: Array = []
	for ix in 4:
		if rol >= 0 and ix % 2 != rol:
			continue
		var var_mi := false
		for k in kimler:
			var_mi = var_mi or _tipler[k] == _tipler[ix]
		if not var_mi:
			kimler.append(ix)
	for n in kimler.size():
		_kol_ikon(m + Vector2(n * (r * 2.0 + 8.0), 0.0), kimler[n], ad, r, a)
	return kimler.size() * (r * 2.0 + 8.0)

# Dugmenin yazi adi; rolun oyunculari farkli kol kullaniyorsa "KARE / X"
func _rol_tus_adi(rol: int, ad: String) -> String:
	var adlar: Array = []
	for ix in 4:
		if rol >= 0 and ix % 2 != rol:
			continue
		var s := KolAyari.tus_yazisi_tip(_tipler[ix], ad).to_upper()
		if not adlar.has(s):
			adlar.append(s)
	return " / ".join(adlar)

func _ready() -> void:
	yazi = Stil.gotik_yazi()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ikon_katmani = IkonKatmani.new()
	_ikon_katmani.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ikon_katmani.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_ikon_katmani)

func _process(_dt: float) -> void:
	if oyun == null or oyun.arena == null:
		return
	if absf(oyun.gercek_t - _tip_t) > 1.0:
		_tip_t = oyun.gercek_t
		_tipleri_oku()
	if oyun.gercek_t != _son_gercek:
		var dt: float = clampf(oyun.gercek_t - _son_gercek, 0.0, 0.05) if _son_gercek >= 0.0 else 0.0
		_son_gercek = oyun.gercek_t
		_dovus_t += dt
		_ani_t += dt
		var sin_var: bool = oyun.faz == "raunt" and oyun.sinematik()
		if sin_var:
			_sinema_takim = oyun.sinema_takim()
		_sinema = move_toward(_sinema, 1.0 if sin_var else 0.0, dt * (5.0 if sin_var else 7.0))
		if not _raunt_sonu.is_empty():
			_raunt_sonu["t"] += dt
		for i in oyun.oyuncular.size():
			var o = oyun.oyuncular[i]
			if _sahip[i] != o:
				_sahip[i] = o
				_iz[i] = o.can
			_iz[i] = maxf(o.can, _iz[i] - dt * 45.0) if o.son_hasar_t > 0.4 else maxf(o.can, _iz[i])
			_vuruldu[i] = maxf(0.0, _vuruldu[i] - dt)
		if not oyun.duraklatildi:
			for e in oyun.kare_olaylari:
				match e["tur"]:
					"raunt_basladi":
						_dovus_t = 0.0
						_raunt_sonu = {}
					"raunt_bitti":
						_raunt_sonu = {"kazanan": e.get("kazanan", 2), "no": e.get("no", 1), "neden": e.get("neden", ""), "t": 0.0}
					"ani_olum":
						_ani_t = 0.0
					"hasar":
						var ix: int = e["takim"] * 2 + e["rol"]
						if ix >= 0 and ix < 4:
							_vuruldu[ix] = 0.18
					"nakavt":
						_son_takim = 1 - int(e["takim"])
	queue_redraw()

func _yaz(metin: String, yer: Vector2, c: Color, boy := 16) -> float:
	draw_string_outline(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 4, Color(0.02, 0.02, 0.04, 0.85 * c.a))   # seffaf HUD: ince koyu kontur
	draw_string(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
	return yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _en(metin: String, boy: int) -> float:
	return yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _orta_x(metin: String, x: float, y: float, c: Color, boy := 16) -> void:
	_yaz(metin, Vector2(roundf(x - _en(metin, boy) * 0.5), y), c, boy)

func _draw() -> void:
	if oyun == null or oyun.arena == null or oyun.oyuncular.size() < 4:
		return
	_kenar()
	if _sinema > 0.01:
		_sinema_ciz()
	if _sinema < 0.2:                    # sinematikte HUD panelleri cekilir
		for t in 2:
			_panel(t)
		if oyun.faz != "sonuc":
			for t in 2:
				_beceri_cubugu(t)
		_orta_ust()
	match oyun.faz:
		"geri_sayim":
			var n := int(oyun.geri_sayim_kalan) if typeof(oyun.geri_sayim_kalan) == TYPE_INT else int(ceil(oyun.geri_sayim_kalan))
			if n > 0:
				var k: float = fposmod(oyun.faz_t, 1.0)
				var boy := int(round(lerpf(168.0, 124.0, clampf(k * 5.0, 0.0, 1.0))))
				Stil.gotik_orta(self, str(n), 960.0, 500.0, Color("#ffd9a0"), boy, 12)
				Stil.gotik_orta(self, "Raunt %d" % oyun.raunt_no, 960.0, 360.0, Color(Stil.KEMIK, 0.95), 52, 8)
				Stil.susleme(self, 960.0, 548.0, Color(Stil.ALTIN, 0.85), 6, 18)
		"sonuc":
			_sonuc()
	if oyun.faz == "raunt" and _dovus_t < 0.7:
		var a := clampf((0.7 - _dovus_t) * 5.0, 0.0, 1.0)
		var b := int(round(lerpf(170.0, 128.0, clampf(_dovus_t * 8.0, 0.0, 1.0))))
		Stil.gotik_orta(self, "Dövüş!", 960.0, 500.0, Color(Color("#ff9a4a").lerp(Color.WHITE, 0.35), a), b, 12)
	if (oyun.faz == "raunt_arasi" or oyun.faz == "son_vurus") and not _raunt_sonu.is_empty():
		_raunt_sonu_yazisi()
	if oyun.ani_olum and _ani_t < 1.4 and oyun.faz == "raunt":
		var a2 := clampf((1.4 - _ani_t) * 3.0, 0.0, 1.0)
		var c2 := Color("#ff3a2a").lerp(Color.WHITE, 0.5 + 0.5 * sin(_ani_t * 26.0))
		Stil.gotik_orta(self, "Ani Ölüm", 960.0, 420.0, Color(c2, a2), 120, 12)
		_orta_x("İlk İsabet Kazanır", 960.0, 476.0, Color(Stil.KEMIK, a2), 30)
	if _sinema >= 0.2 or not ipuclari_goster:
		pass
	elif oyun.faz == "raunt" and oyun.raunt_no == 1 and oyun.raunt_t < 5.0 and not oyun.ani_olum:
		_ipuclari(clampf((5.0 - oyun.raunt_t) * 2.0, 0.0, 1.0))
	elif oyun.faz == "geri_sayim" and oyun.raunt_no == 1:
		_ipuclari(1.0)
	if oyun.duraklatildi and not oyun.has_node("DuraklatmaMenusu"):     # secenekli menu varsa o cizer
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.01, 0.01, 0.03, 0.55))
		var r := Rect2(660, 440, 600, 170)
		Stil.panel(self, r, Stil.ALTIN, 18)
		Stil.gotik_orta(self, "Duraklatıldı", 960.0, 535.0, Stil.KEMIK, 64, 8)
		_ikonlar.clear()                        # karartmanin altinda kalan ikonlar basilmaz
		var dm := "Devam"
		var dw := _rol_ikon(Vector2(960.0 - _en(dm, 22) * 0.5 - 30.0, 574.0), -1, "options", 9.0)
		_yaz(dm, Vector2(960.0 - _en(dm, 22) * 0.5 - 44.0 + dw, 582.0), Stil.SOLUK.lerp(Color.WHITE, 0.3), 22)
	_ikon_katmani.liste = _ikonlar.duplicate()
	_ikonlar.clear()
	_ikon_katmani.queue_redraw()

# --- bond ulti sinematigi: sinema bantlari, kenar kararmasi, takim renginde baslik (duz cizim) ---
func _sinema_ciz() -> void:
	var k := _sinema
	var e := 1.0 - pow(1.0 - k, 3.0)
	var tr: Color = TAKIM[_sinema_takim]
	var koyu := Color(0.0, 0.0, 0.01, 0.78 * k)
	var bos := Color(0.0, 0.0, 0.01, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(520, 0), Vector2(520, 1080), Vector2(0, 1080)]),
			PackedColorArray([koyu, bos, bos, koyu]))
	draw_polygon(PackedVector2Array([Vector2(1920, 0), Vector2(1400, 0), Vector2(1400, 1080), Vector2(1920, 1080)]),
			PackedColorArray([koyu, bos, bos, koyu]))
	var bant := roundf(124.0 * e)
	draw_polygon(PackedVector2Array([Vector2(0, bant), Vector2(1920, bant), Vector2(1920, bant + 150.0), Vector2(0, bant + 150.0)]),
			PackedColorArray([Color(koyu, 0.6 * k), Color(koyu, 0.6 * k), bos, bos]))
	draw_polygon(PackedVector2Array([Vector2(0, 1080.0 - bant), Vector2(1920, 1080.0 - bant), Vector2(1920, 930.0 - bant),
			Vector2(0, 930.0 - bant)]), PackedColorArray([Color(koyu, 0.6 * k), Color(koyu, 0.6 * k), bos, bos]))
	draw_rect(Rect2(0.0, 0.0, 1920.0, bant), Color(0, 0, 0, 1))
	draw_rect(Rect2(0.0, 1080.0 - bant, 1920.0, bant), Color(0, 0, 0, 1))
	draw_rect(Rect2(0.0, bant, 1920.0, 3.0), Color(tr, 0.9 * k))
	draw_rect(Rect2(0.0, 1080.0 - bant - 3.0, 1920.0, 3.0), Color(tr, 0.9 * k))
	var nb := 0.5 + 0.5 * sin(oyun.gercek_t * 14.0)
	var boy := int(round(lerpf(150.0, 112.0, clampf(k * 1.6, 0.0, 1.0))))
	Stil.gotik_orta(self, "Bond Ulti!", 960.0, bant + 118.0, Color(tr.lerp(Color.WHITE, 0.3 + 0.3 * nb), k), boy, 12)
	_orta_x("%s  -  K%d Şövalye  +  K%d Ruh" % [["Mavi", "Kırmızı"][_sinema_takim], _sinema_takim * 2 + 1, _sinema_takim * 2 + 2],
			960.0, bant + 160.0, Color(Stil.KEMIK, k), 28)
	Stil.susleme(self, 960.0, bant + 176.0, Color(tr.lerp(Stil.ALTIN, 0.5), 0.9 * k), 6, 18)

# --- takim paneli ---
func _panel(t: int) -> void:
	var x0 := 24.0 if t == 0 else 1920.0 - 24.0 - PANEL_EN
	var r := Rect2(x0, 18.0, PANEL_EN, PANEL_BOY)
	var tr: Color = TAKIM[t]
	# seffaf HUD (13 Aralik, Emre): panel zemini ve cercevesi yok; yalniz barlar ve yazilar
	# baslik ve raunt taslari
	Stil.gotik_yaz(self, Stil.takim_adi(t), Vector2(x0 + 22.0, 58.0), tr.lerp(Color.WHITE, 0.25), 34, 4)
	var hedef: int = oyun.denge.kazanma_raunt
	for i in hedef:
		var m := Vector2(x0 + PANEL_EN - 34.0 - i * 30.0, 46.0)
		var dolu: bool = oyun.raunt_skor[t] > i
		var k := PackedVector2Array([m + Vector2(0, -11), m + Vector2(11, 0), m + Vector2(0, 11), m + Vector2(-11, 0)])
		draw_colored_polygon(k, Color(0.02, 0.02, 0.04, 0.9))
		if dolu:
			var bk := 8.0
			var bc := Stil.ALTIN
			if i == oyun.raunt_skor[t] - 1 and not _raunt_sonu.is_empty() and _raunt_sonu["kazanan"] == t and _raunt_sonu["t"] < 0.7:
				var kk: float = _raunt_sonu["t"] / 0.7          # raunt kazanildi: tas buyuyup yerine oturur
				bk = lerpf(26.0, 8.0, 1.0 - pow(1.0 - kk, 3.0))
				bc = Color.WHITE.lerp(Stil.ALTIN, kk)
			var ic := PackedVector2Array([m + Vector2(0, -bk), m + Vector2(bk, 0), m + Vector2(0, bk), m + Vector2(-bk, 0)])
			draw_colored_polygon(ic, bc)
		draw_polyline(PackedVector2Array([k[0], k[1], k[2], k[3], k[0]]), Stil.ALTIN if dolu else Color(Stil.SOLUK, 0.9), 2.0)
	for rol in 2:
		_oyuncu_satiri(t, rol, x0 + 22.0, 74.0 + rol * 40.0)
	# bond ulti bari (takimin ortak bari; dolunca parlar)
	var ub := Rect2(x0 + 122.0, 158.0, PANEL_EN - 262.0, 16.0)
	var uo: float = clampf(oyun.ulti_bar[t] / maxf(oyun.denge.ulti_bar_ust, 1.0), 0.0, 1.0)
	var hazir: bool = oyun.ulti_hazir(t)
	var nb := 0.5 + 0.5 * sin(oyun.gercek_t * 9.0)
	_yaz("Bond Ulti", Vector2(x0 + 22.0, 174.0), Stil.ALTIN if hazir else Stil.SOLUK.lerp(Color.WHITE, 0.35), 20)
	draw_rect(ub, Color(0, 0, 0, 0.35))
	var uc := Color(tr.lerp(Stil.ALTIN, 0.55), 0.88)
	if hazir:
		uc = Stil.ALTIN.lerp(Color.WHITE, nb * 0.7)
		draw_rect(ub.grow(3.0 + nb * 3.0), Color(Stil.ALTIN, 0.35 + 0.5 * nb), false, 3.0)
		draw_rect(ub.grow(8.0 + nb * 3.0), Color(Stil.ALTIN, 0.12 + 0.15 * nb), false, 3.0)
	draw_rect(Rect2(ub.position, Vector2(ub.size.x * uo, ub.size.y)), uc)
	draw_rect(Rect2(ub.position, Vector2(ub.size.x * uo, 4.0)), Color(1, 1, 1, 0.3))
	if hazir:
		# L2 / LT: sovalye ve ruh farkli kol kullaniyorsa iki ikon
		_kol_ikon(Vector2(ub.end.x + 24.0, 166.0), t * 2, "l2", 10.0)
		var lx := 46.0
		if _tipler[t * 2] != _tipler[t * 2 + 1]:
			_kol_ikon(Vector2(ub.end.x + 52.0, 166.0), t * 2 + 1, "l2", 10.0)
			lx = 72.0
		_yaz("Hazır", Vector2(ub.end.x + lx, 174.0), Color(Stil.ALTIN.lerp(Color.WHITE, nb * 0.6)), 20)
	else:
		_yaz("%%%d" % int(uo * 100.0), Vector2(ub.end.x + 14.0, 174.0), Stil.SOLUK.lerp(Color.WHITE, 0.4), 18)

func _oyuncu_satiri(t: int, rol: int, x: float, y: float) -> void:
	var ix := t * 2 + rol
	var o = oyun.oyuncular[ix]
	var tr: Color = TAKIM[t]
	var d = oyun.denge
	var sars := Vector2.ZERO
	if _vuruldu[ix] > 0.0:
		sars = Vector2(sin(oyun.gercek_t * 90.0) * 3.0, 0.0) * (_vuruldu[ix] / 0.18)
	var yer := Vector2(x, y) + sars
	var ayakta: bool = o.ayakta
	_yaz("Şövalye" if rol == 0 else "Ruh", yer + Vector2(0.0, 16.0), Stil.KEMIK if ayakta else Stil.SOLUK, 20)
	_yaz("Stamina" if rol == 0 else "Mana", yer + Vector2(0.0, 33.0), Color(STAMINA if rol == 0 else MANA, 0.9), 16)
	# can
	var cb := Rect2(yer + Vector2(78.0, 0.0), Vector2(398.0, 18.0))
	draw_rect(cb, Color(0, 0, 0, 0.35))
	var oran: float = clampf(o.can / maxf(o.can_ust, 1.0), 0.0, 1.0)
	var iz: float = clampf(_iz[ix] / maxf(o.can_ust, 1.0), 0.0, 1.0)
	if iz > oran:
		draw_rect(Rect2(cb.position, Vector2(cb.size.x * iz, cb.size.y)), Color(1, 1, 1, 0.95))
	var cc := tr.lerp(Color.WHITE, 0.12)
	if ayakta and oran < 0.25 and fmod(oyun.gercek_t, 0.3) < 0.15:
		cc = Color("#ff3a2a")
	draw_rect(Rect2(cb.position, Vector2(cb.size.x * oran, cb.size.y)), Color(cc, 0.88))
	draw_rect(Rect2(cb.position, Vector2(cb.size.x * oran, 3.0)), Color(1, 1, 1, 0.28))
	for i in range(1, 4):
		draw_rect(Rect2(cb.position + Vector2(cb.size.x * i / 4.0, 0.0), Vector2(1.0, cb.size.y)), Color(0, 0, 0, 0.45))
	if not ayakta:
		_orta_x("Nakavt", cb.position.x + cb.size.x * 0.5, cb.position.y + 15.0, Color("#ff8a6a"), 16)
	else:
		var cm := "%d / %d" % [int(ceil(o.can)), int(o.can_ust)]
		draw_string_outline(yazi, Vector2(roundf(cb.position.x + cb.size.x * 0.5 - _en(cm, 16) * 0.5), cb.position.y + 15.0), cm,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0.02, 0.02, 0.04, 0.95))
		_orta_x(cm, cb.position.x + cb.size.x * 0.5, cb.position.y + 15.0, Color("#fff8e8"), 16)
	# stamina / mana
	var ik: float = (o.stamina / maxf(o.stamina_ust, 1.0)) if rol == 0 else (o.mana / maxf(o.mana_ust, 1.0))
	var ib := Rect2(yer + Vector2(78.0, 22.0), Vector2(398.0, 8.0))
	draw_rect(ib, Color(0, 0, 0, 0.35))
	draw_rect(Rect2(ib.position, Vector2(ib.size.x * clampf(ik, 0.0, 1.0), ib.size.y)), Color(STAMINA if rol == 0 else MANA, 0.88))

# --- beceri cubugu (13 Aralik, Emre): MMORPG tarzi ikon karolari, ekranin alt koselerinde ---
# Mavi sol alt, kirmizi sag alt; solda sovalyenin dort becerisi, saginda ruhun dordu. Her karonun altinda
# o oyuncunun kol tipine gore dugme ikonu. Bekleme: ikon grilesir, asagidan yukari dolar (SkillKaro).
const KARO := 60.0            # 13 Aralik (Emre): beceri karolari bir tik buyudu (48 -> 60)
const KARO_ARA := 9.0
const GRUP_ARA := 28.0
const CUBUK_EN := 4.0 * KARO * 2.0 + 6.0 * KARO_ARA + GRUP_ARA
func _beceri_cubugu(t: int) -> void:
	var d = oyun.denge
	var tr: Color = TAKIM[t]
	var x0 := 36.0 if t == 0 else 1920.0 - 36.0 - CUBUK_EN
	var y0 := 962.0
	for rol in 2:
		var ix := t * 2 + rol
		var o = oyun.oyuncular[ix]
		var gx := x0 + rol * (4.0 * KARO + 3.0 * KARO_ARA + GRUP_ARA)
		_yaz("Şövalye" if rol == 0 else "Ruh", Vector2(gx, y0 - 8.0), Color(Stil.KEMIK if o.ayakta else Stil.SOLUK, 0.9), 18)
		var liste: Array
		if rol == 0:
			liste = [["dash", "daire", o.dash_bekleme, d.dash_bekleme, d.dash_stamina, true],
				["tekme", "ucgen", o.tekme_bekleme, d.tekme_bekleme, d.tekme_stamina, true],
				["blok", "r1", o.blok_bekleme, d.blok_bekleme, d.blok_stamina, true],
				["kilic_dalgasi", "l1", o.dalga_bekleme, d.dalga_bekleme, d.dalga_stamina, true]]
		else:
			liste = [["alev_topu", "b", 0.0, 1.0, d.top_mana, false],
				["isinlanma", "a", o.isinlanma_bekleme, d.isinlanma_bekleme, d.isinlanma_mana, true],
				["heal", "daire", o.heal_bekleme, d.heal_bekleme, d.heal_mana, true],
				["heal_es", "ucgen", o.heal_bekleme, d.heal_bekleme, d.heal_mana, true]]
		var kaynak: float = o.stamina if rol == 0 else o.mana
		for n in liste.size():
			var b: Array = liste[n]
			var kx := gx + n * (KARO + KARO_ARA)
			var kalan: float = maxf(b[2], 0.0)
			var oran := clampf(kalan / maxf(b[3], 0.001), 0.0, 1.0)
			var etkin: bool = o.ayakta and kaynak >= float(b[4])
			SkillKaro.ciz(self, Vector2(kx, y0), KARO, b[0], oran, kalan if b[5] else 0.0, tr.lerp(Color.WHITE, 0.35), yazi, etkin)
			_kol_ikon(Vector2(kx + KARO * 0.5, y0 + KARO + 20.0), ix, b[1], 12.0, 1.0 if o.ayakta else 0.45)

func _bekleme(yer: Vector2, ad: String, kalan: float, toplam: float, renk: Color, en := 84.0) -> void:
	var r := Rect2(yer + Vector2(0.0, 1.0), Vector2(en, 20.0))
	var hazir := kalan <= 0.0
	draw_rect(r, Color(0.02, 0.02, 0.04, 0.9))
	if not hazir:
		var k := clampf(1.0 - kalan / maxf(toplam, 0.001), 0.0, 1.0)
		draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), Color(renk, 0.28))
	draw_rect(r, Color(renk, 0.95) if hazir else Color(Stil.SOLUK, 0.8), false, 1.0)
	var metin := ad if hazir else "%.1f" % kalan
	_orta_x(metin, r.get_center().x, r.position.y + 15.0, renk.lerp(Color.WHITE, 0.3) if hazir else Stil.SOLUK.lerp(Color.WHITE, 0.25), 12)

# --- ust orta: raunt ve sure ---
func _orta_ust() -> void:
	var r := Rect2(960.0 - 110.0, 18.0, 220.0, 92.0)
	var kalan: float = maxf(oyun.raunt_kalan, 0.0)
	if oyun.faz == "geri_sayim":
		kalan = oyun.denge.raunt_suresi
	var c := Stil.KEMIK
	if oyun.ani_olum:
		c = Color("#ff3a2a").lerp(Color.WHITE, 0.4 + 0.4 * sin(oyun.gercek_t * 12.0))
		Stil.gotik_orta(self, "Ani Ölüm", 960.0, 80.0, c, 36, 4)
	else:
		if kalan <= 10.0 and oyun.faz == "raunt":
			c = Color("#ff5a3a") if fmod(oyun.gercek_t, 0.5) < 0.25 else Color("#ffd9a0")
		Stil.gotik_orta(self, "%d" % int(ceil(kalan)), 960.0, 84.0, c, 52, 4)
	_orta_x("Raunt %d" % oyun.raunt_no, 960.0, 40.0, Stil.ALTIN, 20)
	_orta_x("%d - %d" % [oyun.raunt_skor[0], oyun.raunt_skor[1]], 960.0, 108.0, Stil.SOLUK.lerp(Color.WHITE, 0.4), 18)

func _raunt_sonu_yazisi() -> void:
	var t: float = _raunt_sonu["t"]
	var kz: int = _raunt_sonu["kazanan"]
	var a := clampf(t * 5.0, 0.0, 1.0)
	var metin := "Berabere"
	var c := Stil.KEMIK
	if kz == 0 or kz == 1:
		metin = "Raunt  %s" % Stil.takim_adi(kz)
		c = (TAKIM[kz] as Color).lerp(Color.WHITE, 0.3)
	var boy := int(round(lerpf(120.0, 92.0, clampf(t * 6.0, 0.0, 1.0))))
	Stil.gotik_orta(self, metin, 960.0, 300.0, Color(c, a), boy, 12)
	Stil.susleme(self, 960.0, 336.0, Color(Stil.ALTIN, 0.85 * a), 8, 18)
	if kz == 2:
		_orta_x("Raunt Tekrar Oynanır", 960.0, 376.0, Color(Stil.KEMIK, a), 28)
	else:
		_orta_x("%d - %d" % [oyun.raunt_skor[0], oyun.raunt_skor[1]], 960.0, 380.0, Color(Stil.KEMIK, a), 30)

func _sonuc() -> void:
	var s: Dictionary = oyun.sonuc
	if s.is_empty():
		return
	var a := clampf(oyun.faz_t * 3.0, 0.0, 1.0)
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.01, 0.01, 0.03, 0.45 * a))
	# 13 Aralik, Emre: ortak skor tablosu (ana menu ile ayni gorsel dil)
	var kz: int = s.get("kazanan", 0)
	var baslik := "Berabere"
	var bc := SonucTablosu.ALTIN
	if kz == 0 or kz == 1:
		baslik = "%s Takım Kazandı" % Stil.takim_adi(kz)
		bc = (TAKIM[kz] as Color).lerp(Color.WHITE, 0.25)
	var rn: Array = s.get("rauntlar", [0, 0])
	var pn: Array = s.get("puanlar", [0, 0])
	var v := {"baslik": baslik, "baslik_renk": bc, "ust": "Düello",
		"sutunlar": ["Mavi", "Kırmızı"], "sutun_renk": [TAKIM[0], TAKIM[1]],
		"satirlar": [["Raunt", str(rn[0]), str(rn[1])], ["Puan", "+%d" % pn[0], "+%d" % pn[1]]],
		"vurgu": 1, "alfa": a, "merkez": Vector2(960, 507)}      # buton yokken ust kenar sabit kalsin
	if oyun.faz_t > oyun.denge.yeniden_bekleme:
		v["merkez"] = Vector2(960, 540)
		v["alt"] = "Devam" if AkisDurum.zincir else "Yeniden Oyna"
		v["alt_ikon"] = KolAyari.ikon(0, "carpi")
	SonucTablosu.ciz(self, v)

# --- tus sekilleri (cizim; hicbir oyunun simge dosyasi degil) ---
func _tus_sekli(m: Vector2, ad: String, r: float) -> void:
	draw_circle(m, r + 4.0, Color(0.03, 0.03, 0.05, 0.95))
	draw_arc(m, r + 4.0, 0.0, TAU, 20, Color(1, 1, 1, 0.35), 1.0)
	match ad:
		"a":
			var c := Color("#6aa8ff")
			draw_line(m + Vector2(-r, -r) * 0.6, m + Vector2(r, r) * 0.6, c, 2.5)
			draw_line(m + Vector2(-r, r) * 0.6, m + Vector2(r, -r) * 0.6, c, 2.5)
		"b":
			draw_rect(Rect2(m - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), Color("#ff8ad8"), false, 2.5)
		"daire":
			draw_arc(m, r * 0.62, 0.0, TAU, 18, Color("#ff5a4a"), 2.5)
		"r1", "l1", "l2":
			draw_rect(Rect2(m - Vector2(r + 2.0, r * 0.6), Vector2(r * 2.0 + 4.0, r * 1.2)), Color("#d8d0c0"), false, 2.0)
			_orta_x(ad.to_upper(), m.x, m.y + 5.0, Color("#f0e8d8"), 14)
		"ucgen":
			var p := PackedVector2Array([m + Vector2(0, -r * 0.7), m + Vector2(r * 0.68, r * 0.5), m + Vector2(-r * 0.68, r * 0.5),
					m + Vector2(0, -r * 0.7)])
			draw_polyline(p, Color("#5ae08a"), 2.5)

func _ipuclari(a: float) -> void:
	var satirlar := [
		["SOVALYE", [["b", "KOMBO (basili tut: AGIR)"], ["a", "ZIPLA (havada KOMBO: DALIS)"], ["daire", "DASH (sonra KOMBO: HUCUM)"], ["ucgen", "TEKME"]]],
		["", [["r1", "BLOK / PARRY"], ["l1", "KILIC DALGASI"], ["", "2 vurustan sonra:"], ["ucgen", "HAVAYA KALDIR"], ["a", "DALIS"]]],
		["RUH", [["b", "ALEV TOPU"], ["a", "ISINLAN"], ["daire", "HEAL"], ["ucgen", "ESINE HEAL"], ["l2", "BOND ULTI (bar dolunca, iki es de basabilir)"]]],
	]
	var r := Rect2(390.0, 950.0, 1140.0, 110.0)
	draw_rect(r, Color(0.02, 0.02, 0.04, 0.72 * a))
	draw_rect(r, Color(Stil.ALTIN, 0.6 * a), false, 1.0)
	for s in satirlar.size():
		var y := 978.0 + s * 32.0
		var x := 412.0
		if satirlar[s][0] != "":
			_yaz(satirlar[s][0], Vector2(x, y), Color(Stil.ALTIN, a), 16)
		x = 412.0 + _en("SOVALYE", 16) + 22.0
		for cift in satirlar[s][1]:
			if cift[0] == "":
				x += _yaz(cift[1], Vector2(x, y), Color(Stil.ALTIN, a * 0.9), 14) + 14.0
				continue
			var iw := 24.0
			if a > 0.5:
				iw = _rol_ikon(Vector2(x + 12.0, y - 6.0), (1 if s == 2 else 0) if cift[0] != "l2" else -1, cift[0], 9.0, a)
			x += iw + 6.0
			x += _yaz(cift[1], Vector2(x, y), Color(Stil.KEMIK, a), 15) + 20.0
	_orta_x("Iki alev topu carpisirsa BUYUK PATLAMA  -  kilic ve blok alev topunu geri sektirir  -  hasar yiyen heal kesilir", 960.0, 942.0, Color(Stil.KEMIK, a * 0.9), 14)

# --- ekran hissi: dusuk canda takim kenari kizarir; son vurusta kazanan renginde vurgu ---
func _kenar() -> void:
	var hx := 12.0
	var hy := 20.0
	for t in 2:
		var en_az := 1.0
		for rol in 2:
			var o = oyun.oyuncular[t * 2 + rol]
			if o.ayakta:
				en_az = minf(en_az, o.can / maxf(o.can_ust, 1.0))
		var guc := 0.0
		var renk := Color("#ff2a1a")
		if oyun.faz == "raunt" and en_az < 0.25:
			var nabiz: float = 0.5 + 0.5 * sin(oyun.gercek_t * 7.0)
			guc = (0.35 + 0.4 * nabiz) * clampf((0.25 - en_az) / 0.15 + 0.4, 0.0, 1.0)
		if oyun.faz == "son_vurus" and _son_takim >= 0:
			guc = maxf(guc, 0.6 * clampf(1.0 - oyun.faz_t / 0.5, 0.0, 1.0))
			renk = (TAKIM[_son_takim] as Color).lerp(Color.WHITE, 0.4)
		if guc <= 0.01:
			continue
		# harf hucreli kenar: disaridan iceri 6 sutun, satir basina sabit desenle seyrelir (kare basina gurultu yok)
		for sut in 6:
			var x := (sut * hx) if t == 0 else (1920.0 - (sut + 1) * hx)
			var ka := guc * (1.0 - float(sut) / 6.0)
			for sat in 54:
				var hs := fposmod(sin(float(sat * 131 + sut * 71 + t * 17)) * 43758.5453, 1.0)
				if hs < float(sut) / 7.0:
					continue
				draw_rect(Rect2(x, sat * hy, hx, hy), Color(renk.r, renk.g, renk.b, ka * (0.45 + 0.4 * hs)))
