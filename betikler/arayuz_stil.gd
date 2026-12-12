extends RefCounted

# Ortak gotik ASCII gosterge stili (12-13 Aralik, Kaan; Emirhan / Emre onayiyla). Bes oyunun *_arayuz.gd
# dosyalari bunu kullanir: const Stil = preload("res://betikler/arayuz_stil.gd")
# - Basliklar (takim adi, geri sayim, sonuc, duraklatma) Grenze Gotisch ile (OFL, arayuz/yazi/).
#   Gotik buyuk harf okunmaz: gotik() "MAVI TAKIM KAZANDI" -> "Mavi Takım Kazandı" yapar.
# - Govde yazilari ve sayilar eskisi gibi tek aralikli sistem yazi tipiyle (Dokular.yazi_tipi).
# - Cerceveler kutu cizim harfleriyle (╔═╗ ║ ╚═╝), kutunun KENAR CIZGISININ USTUNE oturur: icerik yerlesimi
#   degismez. Cubuklar harf hucreleriyle (▓ dolu, ▒ kismi, ░ bos). Gorsel dosya yok.
# - Yalniz WGL4 harfleri (Windows Consolas'ta da var): ═ ║ ╔ ╗ ╚ ╝ ─ │ ┌ ┐ └ ┘ ▓ ▒ ░ ▄ ♦ ♥ † ►.

const ALTIN := Color("#e8c46e")
const KEMIK := Color("#e6dcc6")
const SOLUK := Color("#7a7068")
const KOR := Color("#ff8a4a")
const ZEMIN := Color(0.035, 0.028, 0.045, 0.84)
const GOLGE := Color(0.02, 0.01, 0.02, 0.92)

const GOTIK_YOL := "res://arayuz/yazi/GrenzeGotisch-Bold.ttf"

static var _gotik: Font = null
static var _mono: Font = null

static func mono() -> Font:
	if _mono == null:
		_mono = Dokular.yazi_tipi(700)
	return _mono

static func gotik_yazi() -> Font:
	if _gotik == null:
		var f = load(GOTIK_YOL) if ResourceLoader.exists(GOTIK_YOL) else null
		_gotik = f if f is Font else mono()
	return _gotik

# Oyunun buyuk harfli Turkce-karaktersiz metinleri gotik baslik icin: kelime kelime Turkce yazim.
const _KELIME := {
	"MAVI": "Mavi", "KIRMIZI": "Kırmızı", "TAKIM": "Takım", "TAKIMI": "Takımı", "KAZANDI": "Kazandı",
	"BERABERE": "Berabere", "CIFT": "Çift", "CIFTI": "Çifti", "DUELLO": "Düello", "BASLA": "Başla",
	"DURAKLATILDI": "Duraklatıldı", "KOS": "Koş", "DANS": "Dans", "MUKEMMEL": "Mükemmel", "PARRY": "Parry",
	"ANI": "Ani", "OLUM": "Ölüm", "KOPRU": "Köprü", "IKSIR": "İksir", "HAZIRLAN": "Hazırlan", "SON": "Son",
	"SAVAS": "Savaş", "SURESI": "Süresi", "SURE": "Süre", "DOLDU": "Doldu", "BITTI": "Bitti",
}

static func gotik(metin: String) -> String:
	var parcalar := metin.split(" ")
	var sonuc := PackedStringArray()
	for p in parcalar:
		var kok := p
		var ek := ""
		while kok.length() > 0 and "!?.,:;".contains(kok.right(1)):
			ek = kok.right(1) + ek
			kok = kok.left(kok.length() - 1)
		var buyuk := kok.to_upper()
		if _KELIME.has(buyuk):
			sonuc.append(_KELIME[buyuk] + ek)
		elif kok == buyuk and kok.length() > 1:
			sonuc.append(kok.left(1) + kok.substr(1).to_lower() + ek)
		else:
			sonuc.append(p)
	return " ".join(sonuc)

static func gotik_en(metin: String, boy: int) -> float:
	return gotik_yazi().get_string_size(gotik(metin), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

# Sol hizali gotik yazi; genisligi doner. kontur > 0: koyu kontur (ASCII zemin uzerinde okunsun).
static func gotik_yaz(ci: CanvasItem, metin: String, yer: Vector2, renk: Color, boy: int, kontur := 0) -> float:
	var f := gotik_yazi()
	var m := gotik(metin)
	if kontur > 0:
		ci.draw_string_outline(f, yer, m, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, kontur, Color(GOLGE, GOLGE.a * renk.a))
	ci.draw_string(f, yer, m, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
	return f.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

static func gotik_orta(ci: CanvasItem, metin: String, x: float, y: float, renk: Color, boy: int, kontur := 8) -> void:
	gotik_yaz(ci, metin, Vector2(roundf(x - gotik_en(metin, boy) * 0.5), y), renk, boy, kontur)

static func hucre(boy: int) -> Vector2:
	var f := mono()
	return Vector2(f.get_char_size(0x2550, boy).x, f.get_height(boy))

# Tek harfi, hucresinin MERKEZI m olacak sekilde basar.
static func _harf(ci: CanvasItem, kod: String, m: Vector2, renk: Color, boy: int) -> void:
	var f := mono()
	var h := hucre(boy)
	ci.draw_string(f, Vector2(m.x - h.x * 0.5, m.y - h.y * 0.5 + f.get_ascent(boy)), kod,
			HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)

# a -> b arasi (yatay ya da dikey) harf dizisi; uclar haric, bosluk ve tasma olmadan (son harf geriye bindirilir).
static func _dizi(ci: CanvasItem, kod: String, a: Vector2, b: Vector2, renk: Color, boy: int) -> void:
	var h := hucre(boy)
	var yatay := absf(b.x - a.x) >= absf(b.y - a.y)
	var adim := h.x if yatay else h.y
	var uz := (b - a).length() - adim       # iki kose hucresinin yarilari dusulur
	if uz <= 0.5:
		return
	var yon := (b - a).normalized()
	var n := int(ceil(uz / adim))
	var bas := a + yon * adim              # ilk hucrenin merkezi
	if yatay and n > 1:
		# yatay dizi tek cagrida (n - 1 harf), son harf ayrica koseye dayali
		var f := mono()
		var sol := minf(bas.x, (bas + yon * (adim * float(n - 2))).x) - h.x * 0.5
		ci.draw_string(f, Vector2(sol, bas.y - h.y * 0.5 + f.get_ascent(boy)), kod.repeat(n - 1),
				HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
		_harf(ci, kod, b - yon * adim, renk, boy)
		return
	for i in n:
		var m := bas + yon * (adim * float(i))
		if i == n - 1:
			m = b - yon * adim             # son hucre: koseye dayanir, geriye biner
		_harf(ci, kod, m, renk, boy)

# Kutu: koyu zemin + kenar cizgisinin ustune oturan cift cizgili harf cercevesi.
static func panel(ci: CanvasItem, r: Rect2, renk: Color, boy := 18, zemin := ZEMIN, cift := true) -> void:
	if zemin.a > 0.0:
		ci.draw_rect(r, zemin)
	var y_h := "═" if cift else "─"
	var d_h := "║" if cift else "│"
	var k := ["╔", "╗", "╚", "╝"] if cift else ["┌", "┐", "└", "┘"]
	var tl := r.position
	var tr := Vector2(r.end.x, r.position.y)
	var bl := Vector2(r.position.x, r.end.y)
	var br := r.end
	_dizi(ci, y_h, tl, tr, renk, boy)
	_dizi(ci, y_h, bl, br, renk, boy)
	_dizi(ci, d_h, tl, bl, renk, boy)
	_dizi(ci, d_h, tr, br, renk, boy)
	_harf(ci, k[0], tl, renk, boy)
	_harf(ci, k[1], tr, renk, boy)
	_harf(ci, k[2], bl, renk, boy)
	_harf(ci, k[3], br, renk, boy)

# Alt kenar cizgisinin soldan 'oran' kadari baska renkte (cerceve ayni zamanda ilerleme cubugu).
static func alt_kenar_dolum(ci: CanvasItem, r: Rect2, oran: float, renk: Color, boy := 12) -> void:
	var o := clampf(oran, 0.0, 1.0)
	if o <= 0.0:
		return
	var h := hucre(boy)
	var a := Vector2(r.position.x, r.end.y)
	var b := Vector2(r.position.x + h.x + (r.size.x - h.x) * o, r.end.y)
	if o >= 0.999:
		b = r.end
	_dizi(ci, "═", a, b, renk, boy)

# Ust kenarin ortasina kucuk susleme: ═♦═ ya da † (paneli baslik yazisi olmadan da gotik gosterir).
static func ust_susleme(ci: CanvasItem, r: Rect2, renk: Color, boy := 12, isaret := "♦") -> void:
	var m := Vector2(roundf(r.get_center().x), r.position.y)
	var h := hucre(boy)
	ci.draw_rect(Rect2(m.x - h.x * 1.5, m.y - h.y * 0.5, h.x * 3.0, h.y), ZEMIN.lerp(Color.BLACK, 0.5))
	_harf(ci, "═", m - Vector2(h.x, 0.0), renk, boy)
	_harf(ci, isaret, m, renk.lerp(Color.WHITE, 0.25), boy)
	_harf(ci, "═", m + Vector2(h.x, 0.0), renk, boy)

# Ortalanmis susleme cizgisi:  ═══♦═══ † ═══♦═══  (n = bir yandaki ═ sayisi)
static func susleme(ci: CanvasItem, x: float, y: float, renk: Color, n := 6, boy := 16) -> void:
	var yan := "═".repeat(n / 2) + "♦" + "═".repeat(n - n / 2)
	var metin := "─" + yan + " † " + yan.reverse() + "─"
	var f := mono()
	var en := f.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	ci.draw_string(f, Vector2(roundf(x - en * 0.5), y), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)

# Harf hucreli cubuk; yer = ilk hucrenin sol ust kosesi. Genisligi doner.
# Dolu hucre ▓, sinirdaki hucre doluluguna gore ▒ / ░, bos hucreler ░ (bos_renk).
static func cubuk(ci: CanvasItem, yer: Vector2, n: int, oran: float, renk: Color, boy := 16,
		bos_renk := Color(1, 1, 1, 0.22)) -> float:
	var f := mono()
	var h := hucre(boy)
	var taban := yer.y + f.get_ascent(boy)
	var o := clampf(oran, 0.0, 1.0) * n
	var dolu := int(floor(o + 0.0001))
	var artik := o - dolu
	var x := yer.x
	if dolu > 0:
		ci.draw_string(f, Vector2(x, taban), "▓".repeat(dolu), HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
		x += h.x * dolu
	var bos := n - dolu
	if bos > 0 and artik > 0.12:
		var kismi := "▒" if artik > 0.5 else "░"
		ci.draw_string(f, Vector2(x, taban), kismi, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
		x += h.x
		bos -= 1
	if bos > 0:
		ci.draw_string(f, Vector2(x, taban), "░".repeat(bos), HORIZONTAL_ALIGNMENT_LEFT, -1, boy, bos_renk)
	return h.x * n

# Cubuk icin genislige gore hucre sayisi (eski piksel genisligi korunsun).
static func hucre_sayisi(genislik: float, boy: int) -> int:
	return maxi(1, int(round(genislik / hucre(boy).x)))

# Kalp gostergesi (bag): n kalp, dolu olanlar renkli, kismi olan yarim parlak, bos olanlar soluk.
static func kalpler(ci: CanvasItem, yer: Vector2, n: int, oran: float, renk: Color, boy := 16,
		bos_renk := Color(1, 1, 1, 0.16)) -> float:
	var f := mono()
	var h := hucre(boy)
	var taban := yer.y + f.get_ascent(boy)
	var o := clampf(oran, 0.0, 1.0) * n
	for i in n:
		var c := bos_renk
		if o >= i + 1:
			c = renk
		elif o > i:
			c = bos_renk.lerp(renk, 0.35 + 0.5 * (o - i))
		ci.draw_string(f, Vector2(yer.x + h.x * 2.0 * i, taban), "♥", HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
	return h.x * (2.0 * n - 1.0)

# Kucuk kutular (yazi sigmali): koyu zemin + ince cift cizgi (harf cercevesi bu boyda yaziyi orter).
static func ince_kutu(ci: CanvasItem, r: Rect2, renk: Color, zemin := ZEMIN) -> void:
	if zemin.a > 0.0:
		ci.draw_rect(r, zemin)
	ci.draw_rect(r, renk, false, 1.0)
	ci.draw_rect(r.grow(-3.0), Color(renk, renk.a * 0.55), false, 1.0)

# Takim adlari gotik baslik icin
static func takim_adi(t: int) -> String:
	return "Mavi" if t == 0 else "Kırmızı"
