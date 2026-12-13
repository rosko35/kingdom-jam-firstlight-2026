extends Control

# Son Savas gostergeleri (YER TUTUCU; son hali Emirhan'in). Tek ekran:
# - Sol ust mavi, sag ust kirmizi takim paneli. Iksir fazinda: tarifler + sunaktaki otlar +
#   hazir/islenen iksir + muhurleme kalitesi. Duelloda: can cubugu, iksir yuvalari
#   (hazir / secili / kullanildi), guclu kilic, etkiler.
# - Ust ortada faz ve kalan sure (iksir fazi); duelloda siradaki dag olayi ve ona kalan sure.
# - Ortada geri sayim, "DUELLO!", sonuc ve duraklatma; altta ilk 5 sn tus ipuclari.
# - Can %30'un altindaysa o takimin ekran kenari harf hucreleriyle kalp atisi gibi kizarir.

const Stil = preload("res://betikler/arayuz_stil.gd")
const IkonIpucu = preload("res://betikler/ikon_ipucu.gd")

var oyun: Node = null
var yazi: SystemFont

const PANEL_EN := 690.0
const PANEL_BOY := 150.0
const SOLUK := Color("#5a5462")
const OLAY_ADLARI := {"ruzgar": "RUZGAR", "yildirim": "YILDIRIM", "kaya": "KAYA", "buz": "BUZ"}

func _ready() -> void:
	yazi = Dokular.yazi_tipi(700)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if oyun == null or oyun.arena == null:
		return
	queue_redraw()

func _yaz(metin: String, yer: Vector2, c: Color, boy := 16) -> float:
	draw_string_outline(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 4, Color(0.02, 0.02, 0.04, 0.85 * c.a))   # seffaf HUD: ince koyu kontur
	draw_string(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)
	return yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

func _en(metin: String, boy: int) -> float:
	return yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x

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
	_yaz(metin, Vector2(x - _en(metin, boy) * 0.5, y), c, boy)

func _draw() -> void:
	if oyun == null or oyun.arena == null:
		return
	_kenar_kizarmasi()
	for t in 2:
		_panel(t)
	_orta_ust()
	_mukemmel_flas()
	_ani_olum_yazisi()
	match oyun.faz:
		"geri_sayim":
			var n := int(ceil(oyun.geri_sayim))
			Stil.gotik_orta(self, str(n) if n > 0 else "BASLA", 960.0, 505.0, Color("#ffd9a0"), 120, 12)
			Stil.susleme(self, 960.0, 545.0, Color(Stil.ALTIN, 0.85), 6, 18)
		"gecis":
			var a := clampf(oyun.faz_t * 4.0, 0.0, 1.0)
			var dc := Color("#ff9a4a").lerp(Color.WHITE, 0.3 * sin(oyun.faz_t * 10.0))
			Stil.gotik_orta(self, "DUELLO!", 960.0, 505.0, Color(dc, a), 112, 12)
			Stil.susleme(self, 960.0, 545.0, Color(Stil.KOR, 0.85 * a), 8, 18)
		"sonuc":
			_sonuc()
	if ipuclari_goster and oyun.ipucu_orani() > 0.0:
		_ipuclari(oyun.ipucu_orani())
	if oyun.faz == "duello" or oyun.faz == "son_vurus":
		# sovalye becerileri alt koselerde: atilma (dash ikonu) ve parry (blok ikonu)
		for t in 2:
			var sv: SavasSovalye = oyun.sovalyeler[t]
			var dn: SavasDenge = oyun.denge
			var kx := 36.0 if t == 0 else 1920.0 - 36.0 - 104.0
			var ktr: Color = Figur.TAKIM_RENGI[t]
			_beceri_karosu(kx, 984.0, "dash", "r2", t * 2, sv.atilma_bekleme, dn.atilma_beklemesi, ktr)
			_beceri_karosu(kx + 56.0, 984.0, "blok", "kare", t * 2, sv.parry_bekleme, dn.parry_penceresi + dn.parry_beklemesi, ktr)
	if oyun.montaj_etiket != "":
		_yaz(oyun.montaj_etiket, oyun.montaj_yer, Color("#ffd9a0"), 18)
	if oyun.duraklatildi and not oyun.has_node("DuraklatmaMenusu"):     # secenekli menu varsa o cizer
		Stil.panel(self, Rect2(660.0, 450.0, 600.0, 130.0), Stil.ALTIN.darkened(0.2), 18, Color(0, 0, 0, 0.85))
		Stil.gotik_orta(self, "DURAKLATILDI", 960.0, 518.0, Color("#ffd9a0"), 56, 0)
		IkonIpucu.ciz(self, 960.0, 560.0, [["options", "Devam"]], IkonIpucu.menu_tipi(), true, 18, Color("#9a8fa8"), 34.0)

func _panel(t: int) -> void:
	var x0 := 10.0 if t == 0 else 1920.0 - 10.0 - PANEL_EN
	var tr: Color = Figur.TAKIM_RENGI[t]
	var pr := Rect2(x0, 8.0, PANEL_EN, PANEL_BOY)
	# seffaf HUD (13 Aralik, Emre): panel zemini ve cercevesi yok
	#Stil.ust_susleme(self, pr, tr, 18, "†")
	var sol := x0 + 16.0
	var w := Stil.gotik_yaz(self, "%s TAKIM" % oyun._ad(t), Vector2(sol, 38.0), tr.lerp(Color.WHITE, 0.1), 30, 4)
	if oyun.guclu_takim == t:
		# iksir fazinda panel kalabalik: kisa etiket (muhurleme cubuguyla cakismasin)
		var kisa: bool = oyun.faz == "geri_sayim" or oyun.faz == "iksir" or oyun.faz == "gecis"
		var yuzde := roundi((oyun.denge.guclu_kilic_carpani - 1.0) * 100.0)
		var metin := ("GUCLU +%d%%" if kisa else "GUCLU KILIC +%d%%") % yuzde
		var gx := sol + w + 18.0
		var gw := _en(metin, 17)
		draw_rect(Rect2(gx - 6.0, 16.0, gw + 12.0, 26.0), Color("#3a2a06"))
		_yaz(metin, Vector2(gx, 35.0), Color("#ffd23a"), 17)
	if oyun.faz == "geri_sayim" or oyun.faz == "iksir" or oyun.faz == "gecis":
		_iksir_paneli(t, sol)
	else:
		_duello_paneli(t, sol)

func _iksir_paneli(t: int, sol: float) -> void:
	var d: SavasDenge = oyun.denge
	var k: Kazan = oyun.arena.kazanlar[t]
	# muhurleme kalitesi
	var q := k.kalite()
	var bx := sol + 400.0
	_yaz("muhurleme", Vector2(bx - 108.0, 34.0), Color("#c8bcb4"), 15)
	Stil.cubuk(self, Vector2(bx, 18.0), Stil.hucre_sayisi(170.0, 18), q, Color("#b8ffb0").lerp(Color("#ffd23a"), q), 18)
	_yaz("x%.2f" % k.guc(d), Vector2(bx + 178.0, 35.0), Color("#ffd23a"), 16)
	# tarifler: iksir = ot + ot ; sunakta olan ot parlak, sonda durum
	for i in 3:
		var y := 70.0 + i * 28.0
		var ic: Color = Kazan.IKSIR_RENKLERI[i]
		var x := sol
		x += _yaz(Kazan.IKSIR_ADLARI[i], Vector2(x, y), ic, 18)
		x = sol + 112.0
		var tr2: Vector2i = d.tarifler[i]
		for j in 2:
			var c: int = tr2.x if j == 0 else tr2.y
			var var_mi: bool = k.otlar[c] > 0 or k.yapildi(i)
			var oc: Color = Ot.RENKLER[c] if var_mi else Ot.RENKLER[c].darkened(0.55)
			draw_rect(Rect2(x - 2.0, y - 17.0, 24.0, 22.0), oc.darkened(0.7) if var_mi else Color("#141216"))
			draw_rect(Rect2(x - 2.0, y - 17.0, 24.0, 22.0), oc, false, 1.5 if var_mi else 1.0)
			_yaz(Ot.SIMGE[c], Vector2(x + 4.0, y), oc, 17)
			x += 30.0
			x += _yaz(Ot.ADLAR[c], Vector2(x, y), oc if var_mi else SOLUK, 15)
			if j == 0:
				x += _yaz("  +  ", Vector2(x, y), Color("#8a8090"), 15)
		var durum := ""
		var dc := SOLUK
		if k.hazir[i]:
			durum = "HAZIR"
			dc = ic
		elif k.kaynayan[i] > 0.0:
			durum = "isleniyor %.1f" % k.kaynayan[i]
			dc = ic.darkened(0.2)
		if durum != "":
			_yaz(durum, Vector2(sol + 540.0, y), dc, 16)
	# sunakta bekleyen ise yaramaz otlar
	var fazla := ""
	for c2 in 6:
		var tarifte := false
		for i2 in 3:
			var tr3: Vector2i = d.tarifler[i2]
			if (tr3.x == c2 or tr3.y == c2) and not k.yapildi(i2):
				tarifte = true
		if k.otlar[c2] > 0 and not tarifte:
			fazla += "%s " % Ot.SIMGE[c2]
	if fazla != "":
		_yaz("fazla: " + fazla, Vector2(sol + 540.0, 140.0), SOLUK, 14)

func _duello_paneli(t: int, sol: float) -> void:
	var d: SavasDenge = oyun.denge
	var s: SavasSovalye = oyun.sovalyeler[t]
	var r: SavasRuh = oyun.ruhlar[t]
	var tr: Color = Figur.TAKIM_RENGI[t]
	# can cubugu (100'e gore; ustu altin)
	var bx := sol
	var by := 52.0
	var en := PANEL_EN - 140.0
	var oran := clampf(s.can / d.can, 0.0, 1.0)
	var fazla := clampf((s.can - d.can) / (d.can_ust_siniri - d.can), 0.0, 1.0)
	var dusuk := s.can < d.can * d.dusuk_can_esigi
	var nabiz_hizi := 6.0 if oyun.ani_olum else 3.0     # ani olumde kirmizi nabiz hizlanir
	var cc := tr if not dusuk else Color("#ff3a2a").lerp(Color.WHITE, 0.25 * (1.0 if fposmod(oyun.zaman * nabiz_hizi, 1.0) >= 0.5 else 0.0))
	# harf hucreli can cubugu (█ ▓ ▒ ░); 100 ustu altin alt yarim hucrelerle (▄)
	var can_n := Stil.hucre_sayisi(en, 24)
	Stil.cubuk(self, Vector2(bx, by - 1.0), can_n, oran, cc, 24, Color(1, 1, 1, 0.2))
	if fazla > 0.0:
		var fk := maxi(1, int(round(can_n * fazla)))
		draw_string(Stil.mono(), Vector2(bx, by - 1.0 + Stil.mono().get_ascent(24)), "▄".repeat(fk),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ffd23a"))
	_yaz("%d" % ceili(s.can), Vector2(bx + en + 12.0, by + 24.0), Color.WHITE if not dusuk else Color("#ff6a4a"), 26)
	# bag gostergesi (can cubugunun altinda): dolunca yanip soner, "BAG HAZIR" / "RUH UZAKTA"
	var gy := by + 32.0
	var gen := en - 210.0
	var bo := clampf(s.bag / d.bag_en_cok, 0.0, 1.0)
	var hazir := s.bag_dolu(d)
	var yan := fposmod(oyun.zaman * 4.0, 1.0) >= 0.5
	var bc := tr.lerp(Color("#e8d8ff"), 0.35)
	if hazir:
		bc = tr.lerp(Color.WHITE, 0.6 if yan else 0.2)
	# bag: 10 kalp (her biri %10)
	var kw := Stil.kalpler(self, Vector2(bx, gy - 4.0), 10, bo, bc, 16, Color(1, 1, 1, 0.14))
	gen = minf(gen, kw + 4.0)
	var bag_metin := "BAG"
	var bag_renk := Color("#c8bcb4")
	if hazir:
		var yakin: bool = oyun.ruh_yakin(t)
		bag_metin = ("HAZIR %s+%s" % [_tus("kare", [t * 2]), _tus("carpi", [t * 2])]) if yakin else "RUH UZAKTA"
		bag_renk = tr.lerp(Color.WHITE, 0.5) if yakin else Color("#ffb08a")
	_yaz(bag_metin, Vector2(bx + gen + 8.0, gy + 12.0), bag_renk, 14)
	# atilma beklemesi (kucuk cubuk, sagda)
	var ax := bx + en + 40.0
	var ao := 1.0 - clampf(s.atilma_bekleme / maxf(d.atilma_beklemesi, 0.001), 0.0, 1.0)
	if ipuclari_goster:                        # eski yazili atilma cubugu (yerine alt kosedeki karo geldi)
		_yaz("ATILMA", Vector2(ax, gy + 8.0), Color("#dfe8ff") if ao >= 1.0 else SOLUK, 13)
		draw_rect(Rect2(ax, gy + 11.0, 64.0, 5.0), Color("#1e1a22"))
		draw_rect(Rect2(ax, gy + 11.0, 64.0 * ao, 5.0), Color("#dfe8ff") if ao >= 1.0 else Color("#5a6470"))
	# iksir yuvalari
	var x := sol
	var y := 126.0
	for i in 3:
		var ic: Color = Kazan.IKSIR_RENKLERI[i]
		var var_mi: bool = r.iksirler.has(i)
		var kullanildi: bool = r.kullanilan.has(i)
		var secili: bool = var_mi and r.secili_iksir() == i
		var ad: String = Kazan.IKSIR_ADLARI[i]
		var kutu := Rect2(x, y - 20.0, 128.0, 28.0)
		if secili:
			Stil.ince_kutu(self, kutu, ic.lerp(Color.WHITE, 0.4), ic.darkened(0.55))
			_yaz("►" + ad, Vector2(x + 6.0, y), Color.WHITE, 17)
		elif var_mi:
			Stil.ince_kutu(self, kutu, ic.darkened(0.2), ic.darkened(0.75))
			_yaz(ad, Vector2(x + 14.0, y), ic, 17)
		elif kullanildi:
			draw_rect(kutu, Color("#141216"))
			_yaz(ad, Vector2(x + 14.0, y), SOLUK, 17)
			draw_line(Vector2(x + 10.0, y - 6.0), Vector2(x + 118.0, y - 6.0), SOLUK, 2.0)
		else:
			draw_rect(kutu, Color("#0e0c10"))
			_yaz("-", Vector2(x + 58.0, y), Color("#3a3640"), 17)
		x += 138.0
	# etkiler. Denetim #01: son vurus ve sonuc karelerinde rozetler gizli (kare temiz kalsin).
	var etki := ""
	var bitti: bool = oyun.faz == "son_vurus" or oyun.faz == "sonuc"
	if not bitti:
		# Karar 8: ruh Carpi'ya basip yakaladi (yer tutucu yazi, son metin Emirhan'in; Emirhan'a haber)
		if s.kurtarma_karari == "ruh" and s.son_dusus_yakin and (s.dusuyor() or s.inis_kalan > 0.0):
			etki += "RUHUN YETISTI  "
		elif s.kurtarma_karari == "uzak" and s.dusuyor() and not s.dusus_olumcul:
			etki += "RUH YETISEMEDI  "
		if s.hiz_kalan > 0.0:
			etki += "HIZ %.1f  " % s.hiz_kalan
		if s.donma_kalan > 0.0:
			etki += "DONMUS %.1f  " % s.donma_kalan
		if s.dikende:
			etki += "BUZ DIKENI!  "
		if s.buzda:
			etki += "BUZDA  "
		if s.inis_kalan > 0.0:
			etki += "KORUNUYOR  "
		if s.sersem_kalan > 0.0:
			etki += "SERSEM"
	if etki != "":
		var ec := Color("#ffe08a")
		if etki.begins_with("RUHUN YETISTI"):
			ec = tr.lerp(Color.WHITE, 0.55)
		_yaz(etki, Vector2(sol + 420.0, y), ec, 17 if etki.begins_with("RUHUN YETISTI") else 15)
	# Karar 8: kurtarma penceresi acikken ruh oyuncusuna tus ipucu + kalan pencere cubugu (yer tutucu, Emirhan'a haber)
	var kd: Dictionary = oyun.kurtarma_durumu(t)
	if kd["acik"] and not bitti:
		var q := clampf(kd["kalan"] / maxf(d.kurtarma_penceresi, 0.001), 0.0, 1.0)
		var menzilde: bool = kd["menzilde"]
		var kc := tr.lerp(Color.WHITE, 0.85) if menzilde else Color("#d8d0e0")
		# Rev2: panelin altina bitisik kendi kutusu (panel kenarina tasmaz, koyu zemin, yuksek kontrast)
		var kutu := Rect2(sol - 16.0, 8.0 + PANEL_BOY, PANEL_EN, 36.0)
		Stil.ince_kutu(self, kutu, tr.darkened(0.1) if menzilde else Color("#5a5466"), Color(0, 0, 0, 0.85))
		_yaz(("RUH: %s YAKALA!" % _tus("carpi", [t * 2 + 1])) if menzilde else "RUH: YAKLAS!", Vector2(sol, kutu.position.y + 25.0), kc, 20)
		Stil.cubuk(self, Vector2(sol + 250.0, kutu.position.y + 9.0), Stil.hucre_sayisi(160.0, 16), q, kc, 16)

func _orta_ust() -> void:
	var d: SavasDenge = oyun.denge
	var baslik := ""
	var metin := ""
	var kirmizi := false
	var dolum := -1.0       # duelloda siradaki dag olayina ilerleme: kutunun alt kenari dolar
	match oyun.faz:
		"geri_sayim", "iksir":
			baslik = "IKSIR"
			var k: float = d.iksir_fazi_suresi - (oyun.faz_t if oyun.faz == "iksir" else 0.0)
			metin = "%d:%02d" % [int(ceil(k)) / 60, int(ceil(k)) % 60]
			kirmizi = k < 8.0
		"gecis":
			baslik = "HAZIRLAN"
			metin = "-"
		"duello":
			# siradaki dag olayi: adi ve uyarisina kalan sure; suren olay varsa onun adi
			var ol: DagOlaylari = oyun.olaylar
			var suren: DagOlaylari.Olay = ol.suren()
			if suren != null:
				baslik = "DAG OLAYI"
				metin = OLAY_ADLARI.get(suren.tur, suren.tur) + ("!" if suren.durum == "uyari" else "")
				kirmizi = true
			else:
				var kalan: float = ol.kalan(oyun.duello_t)
				baslik = "SIRADAKI: " + OLAY_ADLARI.get(ol.siradaki, ol.siradaki)
				metin = "%.0f sn" % ceilf(kalan) if kalan > 0.0 and kalan < 60.0 else "-"
				kirmizi = kalan <= 3.0
			dolum = clampf(1.0 - ol.kalan(oyun.duello_t) / maxf(ol.aralik(oyun.duello_t), 0.001), 0.0, 1.0)
		"son_vurus":
			# Denetim #01: son vurusta dag olayi kutusu yok (final kare temiz; kamera hedefi degismez)
			return
		"sonuc":
			baslik = "DUELLO SURESI"
			metin = "%d:%02d" % [int(oyun.duello_t) / 60, int(oyun.duello_t) % 60]
	var ok := Rect2(830.0, 12.0, 260.0, 74.0)
	# seffaf HUD: ust orta kutunun zemini yok
	if dolum >= 0.0:
		Stil.alt_kenar_dolum(self, ok, dolum, Color("#9ad8f6"), 16)
	_orta_x(baslik, 960.0, 38.0, Color("#c8bcb4"), 16)
	var mc := Color("#ff8a6a") if kirmizi else Color("#f0e6dc")
	if kirmizi:
		mc = mc.lerp(Color.WHITE, 0.35 * (1.0 if fposmod(oyun.zaman * 2.5, 1.0) >= 0.5 else 0.0))
	_orta_x(metin, 960.0, 76.0, mc, 32)

# Dusuk can: o takimin tarafindaki ekran kenari 6x10 harf hucreleriyle kizarir (kalp atisi ritmi).
func _kenar_kizarmasi() -> void:
	if oyun.faz != "duello" and oyun.faz != "son_vurus":
		return
	var d: SavasDenge = oyun.denge
	for t in 2:
		var s: SavasSovalye = oyun.sovalyeler[t]
		if s.olu or s.can >= d.can * d.dusuk_can_esigi:
			continue
		var ag := 1.0 - s.can / (d.can * d.dusuk_can_esigi)       # 0..1 can azaldikca
		var dongu := fposmod(oyun.zaman, d.kalp_araligi)
		var atis := maxf(exp(-dongu * 14.0), 0.7 * exp(-absf(dongu - 0.18) * 14.0))
		var genis := 3 + int(ag * 4.0)
		for sy in 108:
			for k in genis:
				var sx := k if t == 0 else 319 - k
				var derin := 1.0 - float(k) / float(genis)
				var h := hash(Vector2i(sx, sy)) % 7
				var a := clampf((0.25 + 0.75 * atis) * derin * (0.5 + 0.5 * ag), 0.0, 1.0)
				if a < 0.08:
					continue
				var c := Color("#ff3a2a")
				c.a = a
				draw_rect(Rect2(sx * 6.0, sy * 10.0, 6.4, 10.4), Color(0.25, 0.02, 0.0, a * 0.8))
				draw_char(yazi, Vector2(sx * 6.0 + 0.5, sy * 10.0 + 8.5), ["#", "%", "*", "+", ":", ".", "#"][h], 10, c)

func _ipuclari(a: float) -> void:
	var c := Color("#e8ded4")
	c.a = a
	Stil.panel(self, Rect2(260.0, 1006.0, 1400.0, 80.0), Color(Stil.SOLUK, a), 16, Color(0, 0, 0, 0.7 * a))
	var sv := [0, 2]
	var rh := [1, 3]
	if oyun.faz == "iksir":
		_orta_x("SOVALYE  %s: halka SUNAGA degince runu muhurle (ritim)" % _tus("carpi", sv), 960.0, 1034.0, c, 17)
		_orta_x("RUH  sol cubuk uc   %s: ot al (en cok 2) / kendi sunaginin yaninda sunaga birak" % _tus("carpi", rh), 960.0, 1062.0, c, 17)
	else:
		_orta_x("SOVALYE  kos   %s kilic (basili tut: AGIR)   %s parry   %s atilma   %s+%s: BAG (dolu, ruh yakin)" % [_tus("carpi", sv),
				_tus("kare", sv), _tus("r2", sv), _tus("kare", sv), _tus("carpi", sv)], 960.0, 1030.0, c, 17)
		_orta_x("RUH  %s iksir sec   %s iksir kullan (3 m)   %s yakindaki boru / can / buz dikenini tetikle (rakibe)" % [_tus("r2", rh),
				_tus("kare", rh), _tus("carpi", rh)], 960.0, 1050.0, c, 17)
		_orta_x("Kenardan dusme!  Sovalye duserken (0,45 sn) ruh yakindaysa %s: yakala (hasar 15, kisa geri getirme)" % _tus("carpi", rh), 960.0, 1070.0, c, 17)

# Sonuc paneli ust ortada ve kisa: altta zafer / olum pozlari gorunsun.
func _sonuc() -> void:
	var r := Rect2(560.0, 172.0, 800.0, 214.0)
	var baslik := "BERABERE"
	var bc := Color("#ffd9a0")
	if oyun.kazanan == 0 or oyun.kazanan == 1:
		baslik = "%s TAKIM KAZANDI" % oyun._ad(oyun.kazanan)
		bc = Figur.TAKIM_RENGI[oyun.kazanan]
	# 13 Aralik (Emre): ortak skor tablosu (ana menuyle ayni gorsel dil); ust ortada kalir, pozlar gorunsun.
	var s0: SavasSovalye = oyun.sovalyeler[0]
	var s1: SavasSovalye = oyun.sovalyeler[1]
	SonucTablosu.ciz(self, {"baslik": Stil.gotik(baslik), "baslik_renk": bc,
		"ust": Stil.gotik(str(oyun.sonuc_metni)),
		"sutunlar": ["Mavi", "Kırmızı"], "sutun_renk": [Figur.TAKIM_RENGI[0], Figur.TAKIM_RENGI[1]],
		"satirlar": [["Şövalye Canı", str(ceili(s0.can)), str(ceili(s1.can))]],
		"vurgu": 0, "alt": "Devam" if AkisDurum.zincir else "Yeniden Oyna", "merkez": Vector2(960, r.get_center().y + 90.0)})

# Ani olum (Ali karari 10): baslayinca ortada buyuk yazi, sonra duello boyunca sure kutusunun altinda kalici not.
# Yer tutucu metinler, Emirhan'a haber.
func _ani_olum_yazisi() -> void:
	if not oyun.ani_olum or oyun.faz == "sonuc":
		return
	if oyun._ani_olum_yazi > 0.0:
		var a := clampf(oyun._ani_olum_yazi / 0.4, 0.0, 1.0)
		Stil.gotik_orta(self, "ANI OLUM!", 960.0, 330.0, Color("#ff5a3a").lerp(Color.WHITE, 0.3 * a), 80, 10)
	if oyun.faz == "duello":
		# Rev2: koyu zemin kutusu (sure kutusunun altinda, arka planla karismasin)
		var yazi_t := "ANI OLUM: ilk kilic isabeti kazanir"
		var w := _en(yazi_t, 17) + 24.0
		var kr := Rect2(960.0 - w * 0.5, 92.0, w, 26.0)
		Stil.ince_kutu(self, kr, Color("#a84a32"), Color(0, 0, 0, 0.85))
		_orta_x(yazi_t, 960.0, 111.0, Color("#ff9a7a"), 17)

# Mukemmel parry: yavaslama boyunca altin cerceve ve kisa yazi (bulanik parlama yok).
func _mukemmel_flas() -> void:
	var a: float = oyun._yavas_kalan / maxf(oyun._yavas_sure, 0.001)
	if a <= 0.0 or oyun._yavas_tur != "mukemmel":
		return
	var c := Color("#ffd23a")
	draw_rect(Rect2(0, 0, 1920, 1080), Color(1.0, 0.95, 0.7, 0.10 * a))
	draw_rect(Rect2(6, 6, 1908, 1068), Color(c, 0.9 * a), false, 12.0)
	Stil.gotik_orta(self, "MUKEMMEL PARRY!", 960.0, 236.0, Color(c, a), 64, 10)
