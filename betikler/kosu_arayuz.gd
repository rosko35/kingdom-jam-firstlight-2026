extends Control

# Hayat Kosusu gostergeleri (YER TUTUCU; son hali Emirhan'in). BOLUNMUS EKRAN, sade:
# - Ortada iki yariyi ayiran ince cizgi.
# - Ust orta: ince ilerleme cubugu (iki kosucu takim renginde isaret, checkpoint centikleri, bitis);
#   rakibin nerede oldugu buradan okunur. Altinda kalan sure.
# - Her yarinin ust kosesinde kucuk bilgi: hangi kopru, kim kosuyor, sure ve olum sayaci.
# - Geri sayimda her yarida buyuk rakam ve rol yazisi (hangi kopruda kim kosar, kim tuzak kurar).
# - Kisa bildirimler (bitirdi vb.) kendi yarisinda, kisa omurlu.
# - Sonucta ortada kucuk sonuc kutusu; duraklatma yazisi. Dugmeler ve sayaclar dunyada (kosu_katmani.gd).

const Stil = preload("res://betikler/arayuz_stil.gd")

var oyun: Node = null
var yazi: SystemFont
var cizim_ms := 0.0

const CUBUK := Rect2(640.0, 22.0, 640.0, 7.0)
const SOLUK := Color("#8a90a0")

func _ready() -> void:
	yazi = Dokular.yazi_tipi(700)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func temizle() -> void:
	pass

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	if oyun == null or oyun.parkur == null:
		return
	var t0 := Time.get_ticks_usec()
	# yarilari ayiran ince cizgi
	draw_rect(Rect2(957.0, 0.0, 6.0, 1080.0), Color(0, 0, 0, 0.9))
	draw_rect(Rect2(959.0, 0.0, 2.0, 1080.0), Color("#3a4058"))
	_ilerleme()
	_koseler()
	_bildirimler()
	if oyun.faz != "sonuc":
		_karolar()
	if oyun.faz == "geri_sayim":
		var n := int(ceil(oyun.geri_sayim))
		for t in 2:
			_roller(t)
			# rakam kapinin ve kosucunun ustunu kapatmasin: ustte, ruhun ve ipucu panelinin arasinda
			Stil.gotik_orta(self, "%d" % maxi(1, n), 480.0 + 960.0 * t, 250.0, Color("#e8f0ff"), 110, 12)
	elif oyun.faz == "yaris" and oyun.zaman < 0.8:
		var c := Color("#9cf0c8")
		c.a = 1.0 - oyun.zaman / 0.8
		for t in 2:
			Stil.gotik_orta(self, "KOS!", 480.0 + 960.0 * t, 570.0, c, 112, 12)
	if oyun.faz == "sonuc":
		_sonuc()
	# secenekli duraklatma menusu varsa (DuraklatmaMenusu) kendi yazimizi ve karartmayi cizme
	if oyun.duraklatildi and not oyun.has_node("DuraklatmaMenusu"):
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.45))
		Stil.gotik_orta(self, "DURAKLATILDI", 960.0, 524.0, Color.WHITE, 64, 10)
		Stil.susleme(self, 960.0, 550.0, Color(Stil.ALTIN, 0.7), 8, 14)
		if not oyun._kopuk_kollar.is_empty():
			_orta("Kol koptu: %s" % str(oyun._kopuk_kollar), Vector2(960.0, 580.0), 24, Color("#ffb0a0"))
		_orta("Options: devam", Vector2(960.0, 620.0), 20, SOLUK)
	cizim_ms = lerpf(cizim_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.1)

func _orta(metin: String, p: Vector2, boy: int, c: Color) -> void:
	var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	draw_string_outline(yazi, p - Vector2(en * 0.5, 0.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 6,
			Color(0, 0, 0, c.a * 0.85))
	draw_string(yazi, p - Vector2(en * 0.5, 0.0), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

# Geri sayimda yarinin rol yazisi: kim kosuyor, kim tuzak kuruyor
func _roller(t: int) -> void:
	var x := 480.0 + 960.0 * t
	var kc: Color = Figur.TAKIM_RENGI[t].lerp(Color.WHITE, 0.25)
	var rc: Color = Figur.TAKIM_RENGI[1 - t].lerp(Color.WHITE, 0.25)
	var rr := Rect2(x - 300.0, 880.0, 600.0, 150.0)
	Stil.panel(self, rr, Color("#8a90b0"), 18, Color(0, 0, 0, 0.62))
	Stil.ust_susleme(self, rr, Color("#c8d0e8"), 18, "†")
	Stil.gotik_orta(self, "%d. KOPRU" % (t + 1), x, 926.0, Color("#d8dce8"), 34, 4)
	_orta("%s KADIN KOSAR" % oyun.AD[t], Vector2(x, 964.0), 30, kc)
	_orta("%s SOVALYE RUHU TUZAK KURAR" % oyun.AD[1 - t], Vector2(x, 1006.0), 24, rc)

func _ilerleme() -> void:
	var p: KosuParkur = oyun.parkur
	# seffaf HUD (13 Aralik, Emre): koyu zemin yok; cubugun bos kismi yari saydam
	draw_rect(CUBUK, Color(0, 0, 0, 0.35))
	for j in range(1, p.cpler.size()):
		var k: Dictionary = p.kayalar[p.cpler[j]]
		var x := CUBUK.position.x + CUBUK.size.x * p.ilerleme((float(k["v0"]) + float(k["v1"])) * 0.5)
		draw_rect(Rect2(x - 1.0, CUBUK.position.y - 3.0, 2.0, CUBUK.size.y + 6.0), Color("#5ad8a8"))
	# bitis: sicak altin (hayata donus)
	draw_rect(Rect2(CUBUK.end.x - 2.0, CUBUK.position.y - 5.0, 4.0, CUBUK.size.y + 10.0), Color("#ffd23a"))
	for t in 2:
		var k2: KosuKosucu = oyun.kosucular[t]
		var x2 := CUBUK.position.x + CUBUK.size.x * (1.0 if k2.bitirdi else p.ilerleme(maxf(0.0, k2.v)))
		var c: Color = Figur.TAKIM_RENGI[t]
		var y := CUBUK.position.y + (-7.0 if t == 0 else CUBUK.size.y + 7.0)
		var uc := Vector2(x2, CUBUK.get_center().y)
		var yon := -1.0 if t == 0 else 1.0
		draw_colored_polygon(PackedVector2Array([uc + Vector2(0, yon * 4.0), Vector2(x2 - 7.0, y + yon * 6.0),
				Vector2(x2 + 7.0, y + yon * 6.0)]), c)
	var kalan: float = oyun.kalan_sure()
	var sc := Color("#d8dce8") if kalan > 20.0 else Color("#ffb070")
	_orta("%d:%02d" % [int(kalan) / 60, int(kalan) % 60], Vector2(960.0, 60.0), 20, sc)

# Her yarinin ust kosesinde kucuk bilgi
func _koseler() -> void:
	for t in 2:
		var k: KosuKosucu = oyun.kosucular[t]
		var c: Color = Figur.TAKIM_RENGI[t].lerp(Color.WHITE, 0.2)
		var sure: float = k.bitis_suresi if k.bitirdi else oyun.zaman
		var satir1: String = "%d. KOPRU  %s KADIN" % [t + 1, oyun.AD[t]]
		var satir2 := "%s %.1f sn   olum %d" % ["BITTI" if k.bitirdi else "", sure, k.olum_sayisi]
		var en := 250.0
		var sol := 16.0 if t == 0 else 1920.0 - 16.0 - en
		# seffaf HUD: kutu ve cerceve yok, yazi ince koyu konturla
		draw_string_outline(yazi, Vector2(sol, 28.0), satir1, HORIZONTAL_ALIGNMENT_LEFT, en, 17, 5, Color(0, 0, 0, 0.85))
		draw_string(yazi, Vector2(sol, 28.0), satir1, HORIZONTAL_ALIGNMENT_LEFT, en, 17, c)
		draw_string_outline(yazi, Vector2(sol, 51.0), satir2.strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, en, 16, 5, Color(0, 0, 0, 0.85))
		draw_string(yazi, Vector2(sol, 51.0), satir2.strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, en, 16,
				Color("#ffb0a0") if k.olum_sayisi > 0 else Color("#d8dce8"))

func _bildirimler() -> void:
	var y := [104.0, 104.0, 104.0]
	for b in oyun.bildirim:
		var c: Color = b["renk"]
		c.a = clampf((b["omur"] - b["t"]) / 0.4, 0.0, 1.0)
		var yr: int = b.get("yari", -1)
		var x := 960.0 if yr < 0 else 480.0 + 960.0 * yr
		_orta(b["metin"], Vector2(x, y[yr + 1]), 22, c)
		y[yr + 1] += 28.0

func _sonuc() -> void:
	var s: Dictionary = oyun.sonuc
	if s.is_empty():
		return
	var kutu := Rect2(660.0, 380.0, 600.0, 250.0)
	var kaz: int = s["kazanan"]
	var bc: Color = Color.WHITE if kaz == 2 else Figur.TAKIM_RENGI[kaz].lerp(Color.WHITE, 0.25)
	Stil.panel(self, kutu, Color("#d8b04a"), 18, Color(0.02, 0.02, 0.05, 0.88))
	Stil.ust_susleme(self, kutu, Color("#ffd23a"), 18, "†")
	Stil.gotik_orta(self, s["metin"], 960.0, 434.0, bc, 46, 0)
	for t in 2:
		var x := 800.0 if t == 0 else 1120.0
		var c: Color = Figur.TAKIM_RENGI[t].lerp(Color.WHITE, 0.25)
		var sure: float = s["sureler"][t]
		Stil.gotik_orta(self, oyun.AD[t], x, 482.0, c, 28, 0)
		_orta("bitirmedi %%%d" % int(s["ilerleme"][t] * 100.0) if sure < 0.0 else "%.1f sn" % sure, Vector2(x, 512.0), 20, Color("#d8dce8"))
		_orta("olum %d" % s["olumler"][t], Vector2(x, 540.0), 18, SOLUK)
		_orta("+%d puan" % s["puanlar"][t], Vector2(x, 574.0), 26, c)
	if oyun._sonuc_zaman > 0.8:
		_yeniden_notu(Vector2(960.0, 614.0))

# "yeniden" notu: bagli kol tiplerinin alt dugmesi ikonla (PS Carpi / Xbox A; karisiksa ikisi de)
func _yeniden_notu(p: Vector2) -> void:
	var kat = oyun.get_node_or_null("Yari0/Karakterler")
	var tipler: Array = []
	if kat != null:
		for y in 4:
			if not tipler.has(kat.kol_tip[y]):
				tipler.append(kat.kol_tip[y])
	var metin := "devam" if AkisDurum.zincir else "yeniden"      # Akis: sonuc ekraninda Carpi = sonraki oyun
	var ib := 20
	var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + tipler.size() * (ib + 5.0)
	var x := p.x - en * 0.5
	for tip in tipler:
		var m := Vector2(x + ib * 0.5, p.y - 6.0).round()
		draw_circle(m, ib * 0.5 + 1.0, Color(0.05, 0.06, 0.1, 0.9))
		var d: Texture2D = kat.tus_doku(tip, "carpi", ib)
		if d != null:
			draw_texture(d, m - Vector2(ib, ib) * 0.5, kat.tus_rengi(tip, "carpi"))
		x += ib + 5.0
	if tipler.is_empty():
		metin = "alt dugme: " + ("devam" if AkisDurum.zincir else "yeniden")
		x = p.x - yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5
	draw_string_outline(yazi, Vector2(x, p.y), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0, 0, 0, SOLUK.a * 0.85))
	draw_string(yazi, Vector2(x, p.y), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, SOLUK)

# --- Beceri karolari (13 Aralik, Emre: MMORPG beceri cubugu tarzi; yazili ipuclarinin yerine) ---
# Yari basina alt kenarda: SOL altta kosucunun atilmasi (dash), SAG altta o yarida bulunan sovalye
# ruhunun iki karosu: ruh hamlesi (isinlanma) ve yardim (blok). Ruh yari degistirince karolari da gecer.
# Karonun altinda o oyuncunun kol tipine gore tus ikonu. Cerceve takim renginde. Yalniz gosterge.
const KARO_BOY := 44.0
const KARO_ARA := 10.0
const KARO_KENAR := 18.0
const KARO_TUS := 26

func _karolar() -> void:
	var kat = oyun.get_node_or_null("Yari0/Karakterler")
	if kat == null:
		return
	var d = oyun.denge
	var y := 1080.0 - KARO_KENAR - KARO_TUS - 6.0 - KARO_BOY
	for s in 2:
		var x0 := 960.0 * s
		# kosucu: atilma
		var k = oyun.kosucular[s]
		_karo(kat, Vector2(x0 + KARO_KENAR, y), "dash", k.atilma_bekleme, d.atilma_beklemesi, s, s * 2 + 1, "kare", true)
		# bu yaridaki sovalye ruhlari (sagdan sola)
		var x := x0 + 960.0 - KARO_KENAR - KARO_BOY
		for t in 2:
			var tc = oyun.tuzakcilar[t]
			if tc.oda != s:
				continue
			var rakipte: bool = tc.rakip_kopruda()
			_karo(kat, Vector2(x, y), "blok", tc.yardim_bekleme, d.yardim_beklemesi, t, t * 2, "kare", not rakipte)
			x -= KARO_BOY + KARO_ARA
			_karo(kat, Vector2(x, y), "isinlanma", tc.hamle_bekleme, d.hamle_beklemesi, t, t * 2, "kare", rakipte)
			x -= KARO_BOY + KARO_ARA * 2.5

func _karo(kat, p: Vector2, ad: String, kalan: float, toplam: float, takim: int, yuva: int, tus: String, etkin: bool) -> void:
	var c: Color = Figur.TAKIM_RENGI[takim].lerp(Color.WHITE, 0.2)
	c.a = 0.9 if etkin else 0.4
	SkillKaro.ciz(self, p, KARO_BOY, ad, kalan / maxf(toplam, 0.01) if kalan > 0.0 else 0.0, kalan, c, yazi, etkin)
	var tip: String = kat.kol_tip[yuva]
	var dk: Texture2D = kat.tus_doku(tip, tus, KARO_TUS)
	if dk != null:
		var tr: Color = kat.tus_rengi(tip, tus)
		tr.a = 1.0 if etkin else 0.4
		var m := Vector2(p.x + KARO_BOY * 0.5, p.y + KARO_BOY + 6.0 + KARO_TUS * 0.5).round()
		draw_circle(m, KARO_TUS * 0.5 + 1.0, Color(0.05, 0.06, 0.1, 0.9 * tr.a))
		draw_texture(dk, m - Vector2(KARO_TUS, KARO_TUS) * 0.5, tr)
