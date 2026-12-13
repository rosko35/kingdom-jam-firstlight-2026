class_name KosuEkran
extends RefCounted

# Hayat Kosusu hata ayiklama araci: ekran goruntusu ve FPS olcumu (oyunda kullanilmaz).
# Kullanim (pencereli): Godot --path . res://sahneler/hayat_kosusu.tscn -- --ekran cikti.png --sahne 2_kosu
#   [--fps-olc --sure 10]  [--kirp kirpim.png]  (kirpim: sahnenin odak noktasi cevresi, %200, en yakin komsu)
#   [--kol-tipi ps,xbox,xbox,ps]  (yuva sirasiyla kol tipi: mavi sovalye, mavi kadin, kirmizi sovalye, kirmizi kadin)
# Sahneler: 0_kok_neden 1_baslangic 2_kosu fark_0 fark_30 fark_100 kamera_hareket 4_dusen_kaya_uyari
#   5_isabet 6_kutuk 7_ruh_alevi 8_ruzgar 9_catal_yol 10_olum 11_yeniden_dogma 12_yardim_kilit
#   13_yakalama menzil ruh_hamlesi genis_bosluk kil_payi yari_gecis izleyenler 15_bitis 16_sonuc
#   poz_montaj dugme_montaj fps

const DT := 1.0 / 60.0
var o: Node
var katmanlar: Array = []
var efektler: Array = []          # piksel efekt katmanlari (kosu_efekt.gd)
var kirp_m := Vector2(-1, -1)     # kirpimin merkezi (tam ekran pikseli); verilmezse mavi kosucu
var _bayrak := {}

func _init(p_oyun: Node) -> void:
	o = p_oyun
	katmanlar = [o.get_node("Yari0/Karakterler"), o.get_node("Yari1/Karakterler")]
	for t in 2:
		var ef := o.get_node_or_null("Yari%d/Efektler" % t)
		if ef != null:
			efektler.append(ef)

static func _arg_s(argv: PackedStringArray, ad: String) -> String:
	var i := argv.find(ad)
	return argv[i + 1] if i >= 0 and i + 1 < argv.size() else ""

static func _arg_f(argv: PackedStringArray, ad: String, varsayilan: float) -> float:
	var s := _arg_s(argv, ad)
	return float(s) if s != "" else varsayilan

func botlar(kosucu_kip := "akilli", tuzakci_kip := "akilli") -> void:
	for i in 4:
		o.girdiler[i] = KosuBot.new(o, i, kosucu_kip if i % 2 == 1 else tuzakci_kip, 3)

func bot(i: int) -> KosuBot:
	return o.girdiler[i]

# Benzetimi hizli ileri sar (karakter katmanlari da isler: parcaciklar)
func sar(sure: float, kosul := Callable()) -> bool:
	var dondu: bool = o.ekran_dondur
	o.ekran_dondur = false
	var n := int(round(sure / DT))
	var sonuc := false
	for j in n:
		o._process(DT)
		for kt in katmanlar:
			kt._process(DT)
		for ef in efektler:
			ef._process(DT)
		if kosul.is_valid() and kosul.call():
			sonuc = true
			break
	o.ekran_dondur = dondu
	return sonuc

func yarisa_gec(ipucusuz := true) -> void:
	sar(o.denge.geri_sayim + 0.05)
	if ipucusuz:
		sar(o.denge.ipucu_suresi + 0.6)   # ipuclari ve "KOS!" kalksin (yalniz ekran goruntusu)

# serit 0'da tur tipindeki n. tuzagin indeksi
func tuzak_bul(tur: int, n := 0) -> int:
	var say := 0
	for i in o.parkur.tuzaklar[0].size():
		if o.parkur.tuzaklar[0][i].tur == tur:
			if say == n:
				return i
			say += 1
	return -1

# v'ye en yakin (tuzaksiz tercihli) kayanin merkezi
func kaya_yakin(t: int, v: float) -> Vector2:
	var p: KosuParkur = o.parkur
	var en := -1
	var en_m := INF
	for i in p.kayalar.size():
		var k: Dictionary = p.kayalar[i]
		var m := absf((float(k["v0"]) + float(k["v1"])) * 0.5 - v)
		if p.tuzagi(t, i) != null:
			m += 3.0
		if m < en_m:
			en_m = m
			en = i
	var c := p.kaya_merkez(t, en, o.zaman)
	if p.kayalar[en]["tip"] == "dag":
		c.x = p.serit_u(t)
	return c

func koy(t: int, u: float, v: float) -> void:
	var k: KosuKosucu = o.kosucular[t]
	k.yerlestir(u, v)
	var kk: int = o.parkur.zemin_bul(t, u, v, o.zaman)
	k.kaya = kk
	k.son_kaya = kk
	k.cp = o.parkur.cp_sirasi_v(v)
	k.durum = "bekle"
	o._kamera(0.0)

func tuzakci_koy(t: int, u: float, v: float, oda := -1) -> void:
	var tc: KosuTuzakci = o.tuzakcilar[t]
	if oda >= 0:
		tc.oda = oda
	tc.u = u
	tc.v = v
	o._tuzakci_sinirla(tc, false)

# Kosucuyu tuzak kayasinin onundeki kayanin kenarina, kirmizi tuzakciyi dugmenin yanina koy
func tuzak_onune(ti: int, geri := 0.9) -> void:
	var p: KosuParkur = o.parkur
	var tz: KosuTuzak = p.tuzaklar[0][ti]
	var c := p.kaya_merkez(0, tz.kaya, o.zaman)
	var v0: float = p.kayalar[tz.kaya]["v0"]
	var once := -1
	for i in p.kayalar.size():
		if float(p.kayalar[i]["v1"]) < v0 + 0.01 and float(p.kayalar[i]["v1"]) > v0 - 6.0:
			once = i
	var ov: float = p.kayalar[once]["v1"] - geri if once >= 0 else v0 - 2.0
	koy(0, p.kaya_merkez(0, once, o.zaman).x if once >= 0 else c.x, ov)
	var dy := p.dugme_yeri(0, ti)
	tuzakci_koy(1, dy.x - 0.4, dy.y - 0.3, 0)
	# obur yari: kirmizi kosucu ayni hizada, mavi tuzakci onun yaninda (kirmizinin koprusunde)
	var c1 := kaya_yakin(1, o.kosucular[0].v - 1.5)
	koy(1, c1.x, c1.y)
	tuzakci_koy(0, p.serit_u(1) - 3.6, o.kosucular[1].v + 2.5, 1)

func _dugme_ekran(s: int, ti: int) -> Vector2:
	var dy: Vector3 = o.parkur.dugme_yeri(s, ti)
	return o.ekran(s, dy.x, dy.y, dy.z)

func _tuzak_tetikle(ti: int) -> void:
	var dy: Vector3 = o.parkur.dugme_yeri(0, ti)
	tuzakci_koy(1, dy.x - 0.3, dy.y, 0)
	o._tuzak_bas(1)

func _goruntu() -> Image:
	await o.get_tree().process_frame
	await o.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return o.get_viewport().get_texture().get_image()

# Iki goruntunun sol yarisini (kamera kaymasi d kadar) karsilastir: B(x - d) == A(x) olan piksel orani
static func _ortusme(a: Image, b: Image, d: Vector2i, x0 := 0, x1 := 954) -> float:
	var esit := 0
	var say := 0
	for y in range(90, 1080, 3):
		var yb := y - d.y
		if yb < 90 or yb >= 1080:
			continue
		for x in range(x0, x1, 3):
			var xb := x - d.x
			if xb < x0 or xb >= x1:
				continue
			var ca := a.get_pixel(x, y)
			if ca.r + ca.g + ca.b < 0.25:
				continue            # koyu zemin sayilmaz (harf ve dolgu piksellerine bakilir)
			say += 1
			var cb := b.get_pixel(xb, yb)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) < 0.02:
				esit += 1
	return float(esit) / maxf(1.0, float(say))

func calis(argv: PackedStringArray) -> void:
	var cikti := _arg_s(argv, "--ekran")
	var fps := argv.has("--fps-olc")
	if fps:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var kt := _arg_s(argv, "--kol-tipi")
	if kt != "":
		var kp := kt.split(",")
		for y in mini(4, kp.size()):
			KolAyari._elle[KolAyari.cihaz(y)] = "xbox" if kp[y].strip_edges() == "xbox" else "ps"
		for kat in katmanlar:
			kat.kol_tiplerini_oku()
	var sahne := _arg_s(argv, "--sahne")
	if sahne == "":
		sahne = "2_kosu"
	o.ekran_dondur = true
	o.tur_sifirla()
	o.sahte_kollar = []
	for s in ["kil_payi", "ruh_yari_degisti", "tuzak_isabet"]:
		o.connect(s, func(_a = null, _b = null, _c = null): _bayrak[s] = true)
	match sahne:
		"poz_montaj":
			await _montaj(cikti)
			o.get_tree().quit()
			return
		"dugme_montaj":
			await _dugme_montaj(cikti, _arg_s(argv, "--kirp"))
			o.get_tree().quit()
			return
		"0_kok_neden":
			await _kok_neden(cikti)
			o.get_tree().quit()
			return
		"kamera_hareket":
			await _kamera_hareket(cikti)
			o.get_tree().quit()
			return
	var canli := 0.0       # gercek zamanda oynatilacak sure (FPS)
	var p: KosuParkur = o.parkur
	match sahne:
		"1_baslangic":
			botlar("dur", "yok")
			sar(1.4)
		"2_kosu":
			botlar("akilli", "yok")
			yarisa_gec(false)
			sar(4.6)
		"fark_0", "fark_30", "fark_100":
			botlar("dur", "yok")
			yarisa_gec()
			var fark: float = {"fark_0": 0.0, "fark_30": 30.0, "fark_100": 100.0}[sahne]
			var c1 := kaya_yakin(1, 30.0)
			koy(1, c1.x, c1.y)
			var c0 := kaya_yakin(0, 30.0 + fark)
			koy(0, c0.x, c0.y)
			o.ekran_dondur = false
			sar(0.6)
			var k0: KosuKosucu = o.kosucular[0]
			kirp_m = o.ekran(0, k0.u, k0.v, 1.0)
		"4_dusen_kaya_uyari", "5_isabet":
			botlar("dur", "yok")
			yarisa_gec()
			var ti := tuzak_bul(KosuTuzak.Tur.DUSEN, 0)
			tuzak_onune(ti)
			var tz: KosuTuzak = p.tuzaklar[0][ti]
			var c: Vector2 = p.kaya_merkez(0, tz.kaya, o.zaman)
			koy(0, c.x + 0.3, c.y - 0.6)
			o._process(DT)
			_tuzak_tetikle(ti)
			if sahne == "4_dusen_kaya_uyari":
				sar(0.28)
			else:
				sar(o.denge.dusen_uyari + 1.0, func(): return o.duraksama > 0.0)
				sar(0.066)
			kirp_m = o.ekran(0, o.kosucular[0].u, o.kosucular[0].v, 1.0)
		"6_kutuk":
			botlar("dur", "yok")
			yarisa_gec()
			var ti2 := tuzak_bul(KosuTuzak.Tur.KUTUK, 0)
			tuzak_onune(ti2)
			var c2: Vector2 = p.kaya_merkez(0, p.tuzaklar[0][ti2].kaya, o.zaman)
			koy(0, c2.x + 0.2, c2.y - 0.4)
			_tuzak_tetikle(ti2)
			sar(o.denge.kutuk_uyari + 0.47)
		"7_ruh_alevi":
			botlar("dur", "yok")
			yarisa_gec()
			var ti3 := tuzak_bul(KosuTuzak.Tur.ALEV, 0)
			tuzak_onune(ti3, 0.7)
			_tuzak_tetikle(ti3)
			sar(o.denge.alev_uyari + 0.35)
		"8_ruzgar":
			botlar("dur", "yok")
			yarisa_gec()
			var ti4 := tuzak_bul(KosuTuzak.Tur.RUZGAR, 0)
			tuzak_onune(ti4)
			var c4: Vector2 = p.kaya_merkez(0, p.tuzaklar[0][ti4].kaya, o.zaman)
			koy(0, c4.x, c4.y - 0.3)
			_tuzak_tetikle(ti4)
			sar(o.denge.ruzgar_uyari + 0.16)
		"9_catal_yol":
			botlar("dur", "yok")
			yarisa_gec()
			var cat: Dictionary = p.catallar[0]
			koy(0, p.serit_u(0) - 0.3, float(cat["v0"]) - 2.6)
			koy(1, p.serit_u(1) + 0.4, float(cat["v0"]) - 4.0)
			var ts: KosuTuzak = p.tuzagi(0, cat["sol"])
			var dy: Vector3 = p.dugme_yeri(0, ts.sira)
			tuzakci_koy(1, dy.x + 0.6, dy.y - 0.9, 0)
			tuzakci_koy(0, p.serit_u(1) - 3.5, float(cat["v0"]) - 1.0, 1)
			sar(0.1)
		"10_olum":
			botlar("dur", "yok")
			yarisa_gec()
			var cpk2: Dictionary = p.kayalar[p.cpler[1]]
			var bv: float = float(cpk2["v1"]) + 0.9
			koy(0, p.serit_u(0), bv)
			var c10 := kaya_yakin(1, bv - 3.0)
			koy(1, c10.x, c10.y)
			o.kosucular[0].cp = 1
			o.kosucular[1].cp = 1
			o.kosucular[0].yerde = false
			o.kosucular[0].kaya = -1
			tuzakci_koy(1, p.serit_u(0) - 3.5, bv + 2.0, 0)
			sar(2.0, func(): return o.kosucular[0].durum == "olu")
			sar(0.3)
		"11_yeniden_dogma":
			botlar("dur", "yok")
			yarisa_gec()
			var cpk: Dictionary = p.kayalar[p.cpler[1]]
			koy(0, p.serit_u(0), float(cpk["v1"]) + 2.0)
			o.kosucular[0].cp = 1
			koy(1, p.serit_u(1), float(cpk["v1"]) - 1.0)
			o.kosucular[1].cp = 1
			o.kosucular[0].oldur(o.zaman, o.denge, "bosluk")
			o._olum_bildir(0)
			sar(o.denge.olum_suresi + 0.25)
		"12_yardim_kilit":
			botlar("dur", "yok")
			yarisa_gec()
			var ti6 := tuzak_bul(KosuTuzak.Tur.KUTUK, 1)
			tuzak_onune(ti6, 1.2)
			# kirmizi sovalye (t 1) bu sahnede mavi koprude; mavi sovalye (t 0) kendi esinin koprusune
			# gecmis olsun: esinin onundeki tuzagi kilitler
			var c6: Vector2 = p.kaya_merkez(0, p.tuzaklar[0][ti6].kaya, o.zaman)
			tuzakci_koy(0, c6.x - 2.0, c6.y, 0)
			tuzakci_koy(1, c6.x - 5.0, c6.y + 4.0, 0)
			o._yardim(0)
			sar(0.3)
		"13_yakalama":
			botlar("dur", "yok")
			yarisa_gec()
			var cat2: Dictionary = p.catallar[0]
			var ok: Dictionary = p.kayalar[cat2["sol"]]
			var k: KosuKosucu = o.kosucular[0]
			koy(0, p.serit_u(0) - 0.4, float(ok["v0"]) - 0.6)
			k.yerde = false
			k.kaya = -1
			k.z = -0.6
			k.vz = -2.0
			k.son_kaya = p.zemin_bul(0, p.serit_u(0), float(ok["v0"]) - 2.0, o.zaman)
			k.durum = "dusus"
			k.dusus_kalan = o.denge.dusus_suresi
			tuzakci_koy(0, k.u - 1.2, k.v - 0.5, 0)
			tuzakci_koy(1, p.serit_u(0) - 4.0, k.v + 3.0, 0)
			sar(0.1)
			o._yardim(0)
			sar(0.17)
		"menzil":
			botlar("dur", "yok")
			yarisa_gec()
			var ti7 := tuzak_bul(KosuTuzak.Tur.DUSEN, 1)
			var tz7: KosuTuzak = p.tuzaklar[0][ti7]
			var c7: Vector2 = p.kaya_merkez(0, tz7.kaya, o.zaman)
			koy(0, c7.x, c7.y - 6.0)
			var dy7: Vector3 = p.dugme_yeri(0, ti7)
			tuzakci_koy(1, dy7.x - 1.6, dy7.y - 2.4, 0)
			sar(0.05)
			kirp_m = _dugme_ekran(0, ti7)
		"ruh_hamlesi":
			botlar("dur", "yok")
			yarisa_gec()
			var c8 := kaya_yakin(0, 40.0)
			koy(0, c8.x, c8.y)
			tuzakci_koy(1, c8.x - 3.0, c8.y + 1.0, 0)
			o.ekran_dondur = false
			sar(0.05)
			bot(2)._yon = Vector2(0.9, -0.45).normalized()
			o._hamle(1)
			sar(0.07)
			var tc8: KosuTuzakci = o.tuzakcilar[1]
			kirp_m = o.ekran(0, tc8.u, tc8.v, tc8.z)
		"genis_bosluk":
			botlar("kor", "yok")
			yarisa_gec()
			var gb: Dictionary = p.genis_bosluklar[0]
			var once_c := kaya_yakin(0, float(gb["v0"]) - 2.0)
			koy(0, once_c.x, float(gb["v0"]) - 3.5)
			var c9 := kaya_yakin(1, float(gb["v0"]) - 8.0)
			koy(1, c9.x, c9.y)
			var k9: KosuKosucu = o.kosucular[0]
			sar(4.0, func(): return k9.atilma_kalan > 0.0 and not k9.yerde)
			sar(0.08)
			kirp_m = o.ekran(0, k9.u, k9.v, k9.z)
		"kil_payi":
			botlar("kor", "yok")
			yarisa_gec()
			bot(3).kip = "dur"
			var ti9 := tuzak_bul(KosuTuzak.Tur.DUSEN, 0)
			var tz9: KosuTuzak = p.tuzaklar[0][ti9]
			var r9 := p.kaya_kutu(0, tz9.kaya, o.zaman)
			var d9: float = o.denge.kosu_hizi * (o.denge.dusen_uyari - 0.12)
			koy(0, r9.get_center().x, maxf(r9.position.y + 0.3, r9.end.y - d9))
			_tuzak_tetikle(ti9)
			_bayrak.erase("kil_payi")
			sar(2.0, func(): return _bayrak.has("kil_payi"))
			sar(0.12)
			kirp_m = o.ekran(0, o.kosucular[0].u, o.kosucular[0].v, 1.0)
			print("kil payi sinyali: %s" % _bayrak.has("kil_payi"))
		"yari_gecis":
			botlar("dur", "yardimci")
			bot(2).kip = "yok"
			_bayrak.erase("ruh_yari_degisti")
			# ipucu beklemesi yok: gecis, yarisa_gec'in bekleme suresinde olup biterdi (kare ~4 sn gec kaliyordu)
			yarisa_gec(false)
			sar(6.0, func(): return _bayrak.has("ruh_yari_degisti"))
			sar(0.1)
			var tc0: KosuTuzakci = o.tuzakcilar[0]
			kirp_m = Vector2(960.0, o.ekran(tc0.oda, tc0.u, tc0.v, tc0.z).y)
		"izleyenler":
			botlar("akilli", "yok")
			yarisa_gec()
			sar(9.0)
		"15_bitis":
			botlar("kor", "yok")
			yarisa_gec()
			koy(0, p.serit_u(0), p.bitis_v - 9.0)
			var c15 := kaya_yakin(1, p.bitis_v - 17.0)
			koy(1, c15.x, c15.y)
			sar(6.0, func(): return o.kosucular[0].bitirdi)
			sar(0.5)
		"16_sonuc":
			botlar("kor", "yok")
			yarisa_gec()
			koy(0, p.serit_u(0), p.bitis_v - 6.0)
			var c16 := kaya_yakin(1, p.bitis_v - 14.0)
			koy(1, c16.x, c16.y)
			o.kosucular[1].olum_sayisi = 2
			o.kosucular[0].olum_sayisi = 1
			sar(10.0, func(): return o.faz == "sonuc")
			sar(1.2)
		"fps":
			botlar("akilli", "akilli")
			yarisa_gec(false)
			canli = _arg_f(argv, "--sure", 10.0)
		_:
			push_warning("bilinmeyen sahne %s" % sahne)
	var kare := 0
	var baslangic := Time.get_ticks_usec()
	var onceki := baslangic
	var en_uzun := 0
	var sureler: Array = []
	if canli > 0.0:
		o.ekran_dondur = false
		while (Time.get_ticks_usec() - baslangic) / 1000000.0 < canli:
			await o.get_tree().process_frame
			var simdi := Time.get_ticks_usec()
			en_uzun = maxi(en_uzun, simdi - onceki)
			sureler.append(simdi - onceki)
			onceki = simdi
			kare += 1
	o.ekran_dondur = true
	var img: Image = await _goruntu()
	if canli > 0.0:
		var gecen := (Time.get_ticks_usec() - baslangic) / 1000000.0
		sureler.sort()
		var p95: float = sureler[int(sureler.size() * 0.95)] / 1000.0 if not sureler.is_empty() else 0.0
		print("FPS olcumu: ortalama %.1f  (%d kare / %.2f sn)  en uzun kare %.1f ms  p95 %.1f ms  karakter cizimi %.2f / %.2f ms  arayuz %.2f ms" % [
				kare / gecen, kare, gecen, en_uzun / 1000.0, p95, katmanlar[0].cizim_ms, katmanlar[1].cizim_ms, o._arayuz.cizim_ms])
		if efektler.size() == 2:
			print("piksel efekt cizimi %.3f / %.3f ms  oynayan kagitlar %s %s" % [efektler[0].cizim_ms, efektler[1].cizim_ms, str(efektler[0].kullanilan), str(efektler[1].kullanilan)])
	print("sahne %s  faz %s  t %.2f  v %.1f / %.1f  olum %d / %d  kam %s %s" % [sahne, o.faz, o.zaman,
			o.kosucular[0].v, o.kosucular[1].v, o.kosucular[0].olum_sayisi, o.kosucular[1].olum_sayisi, o.kam[0], o.kam[1]])
	for t in 2:
		var kk: KosuKosucu = o.kosucular[t]
		var tc: KosuTuzakci = o.tuzakcilar[t]
		print("  kosucu %d v %.2f durum %s ekran %s | tuzakci %d oda %d ekran %s" % [t, kk.v, kk.durum,
				str(o.ekran(t, kk.u, kk.v, kk.z).round()), t, tc.oda, str(o.ekran(tc.oda, tc.u, tc.v, tc.z).round())])
	img.save_png(cikti)
	var kirp := _arg_s(argv, "--kirp")
	if kirp != "":
		if kirp_m.x < 0.0:
			var k0: KosuKosucu = o.kosucular[0]
			kirp_m = o.ekran(0, k0.u, k0.v, 1.0)
		_kirp_kaydet(img, kirp_m, kirp)
	o.get_tree().quit()

static func _kirp_kaydet(img: Image, m: Vector2, yol: String, en := 360) -> void:
	var x := clampi(int(m.x) - en / 2, 0, 1920 - en)
	var y := clampi(int(m.y) - en / 2, 0, 1080 - en)
	var parca := img.get_region(Rect2i(x, y, en, en))
	parca.resize(en * 2, en * 2, Image.INTERPOLATE_NEAREST)
	parca.save_png(yol)

# Kok neden kaniti: sabit olcekte tam piksel kamera kaymasi goruntuyu yalnizca oteler (ayni harfler);
# olcek degisimi ya da yarim piksel kamera butun harf izgarasini yeniden ornekler (eski titreme).
func _kok_neden(cikti: String) -> void:
	botlar("dur", "yok")
	yarisa_gec()
	o.ekran_dondur = true
	var kam0: Vector2 = o.kam[0]
	var a: Image = await _goruntu()
	a.save_png(cikti.replace(".png", "_a.png"))
	# 1) tam piksel kayma (kamera kayarken olan)
	o.kam[0] = kam0 + Vector2(13.0, 7.0)
	var b: Image = await _goruntu()
	b.save_png(cikti.replace(".png", "_b_kayma.png"))
	var o_kayma := _ortusme(a, b, Vector2i(13, 7))
	# 2) olcek degisimi (eski surekli yakinlasma: tek karede 72 -> 72.5)
	o.kam[0] = kam0
	o.olcek = o.denge.kamera_olcegi + 0.5
	var c: Image = await _goruntu()
	c.save_png(cikti.replace(".png", "_c_olcek.png"))
	o.olcek = o.denge.kamera_olcegi
	var o_olcek := _ortusme(a, c, Vector2i.ZERO)
	# 3) yarim piksel kamera (eski yuvarlanmamis kamera)
	o.kam[0] = kam0 + Vector2(0.5, 0.5)
	var e: Image = await _goruntu()
	var o_yarim := _ortusme(a, e, Vector2i.ZERO)
	o.kam[0] = kam0
	print("KOK NEDEN: tam piksel kayma sonrasi otelenmis ortusme %%%.1f; olcek 72->72.5 sonrasi ayni yerde ortusme %%%.1f; yarim piksel kamera sonrasi %%%.1f" % [
			o_kayma * 100.0, o_olcek * 100.0, o_yarim * 100.0])
	# On plan (paralaks katmanlari haric): kopru seridi ve kosucu cevresi
	var k0: KosuKosucu = o.kosucular[0]
	var m: Vector2 = o.ekran(0, k0.u, k0.v, 0.0)
	var x0 := clampi(int(m.x) - 200, 0, 700)
	print("KOK NEDEN (kosucu cevresi 400 px serit): kayma %%%.1f" % (_ortusme(a, b, Vector2i(13, 7), x0, x0 + 400) * 100.0))

# Kamera kayarken ardisik iki kare
func _kamera_hareket(cikti: String) -> void:
	botlar("kor", "yok")
	yarisa_gec()
	sar(2.0)
	o.ekran_dondur = true
	var kam_a: Vector2 = o.kam[0]
	var a: Image = await _goruntu()
	a.save_png(cikti.replace(".png", "_1.png"))
	sar(DT)
	o.ekran_dondur = true
	var kam_b: Vector2 = o.kam[0]
	var b: Image = await _goruntu()
	b.save_png(cikti.replace(".png", "_2.png"))
	var d := Vector2i(kam_b - kam_a)
	print("KAMERA HAREKET: kamera kaymasi %s px (tam piksel: %s); otelenmis ortusme %%%.1f (animasyonlu isiklar ve paralaks dahil)" % [
			str(kam_b - kam_a), str((kam_b - kam_a) == (kam_b - kam_a).round()), _ortusme(a, b, d) * 100.0])
	var k0: KosuKosucu = o.kosucular[0]
	_kirp_kaydet(a, o.ekran(0, k0.u, k0.v, 1.0) + (kam_b - kam_a) * 0.0, cikti.replace(".png", "_1_kirp.png"))
	_kirp_kaydet(b, o.ekran(0, k0.u, k0.v, 1.0), cikti.replace(".png", "_2_kirp.png"))

# Poz montaji: kadin (sol yari) ve sovalye ruhu (sag yari) pozlari yakin olcekte
func _montaj(cikti: String) -> void:
	o.ekran_dondur = true
	o._arayuz.visible = false
	o.olcek = 130.0
	var kadin := ["bekle", "kosu", "havada", "atilma", "itildi", "dusus", "dogma", "denge", "zafer", "yenilgi"]
	var ruh := ["bekle", "ucus", "hamle", "bas", "yardim", "bosa"]
	var l0 := []
	for j in kadin.size():
		var e := Vector2(100.0 + (j % 5) * 190.0, 430.0 + (j / 5) * 470.0)
		var w: Vector2 = o.dunya(0, e, 0.0)
		l0.append({"tur": "kadin", "durum": kadin[j], "t": j % 2, "u": w.x, "v": w.y})
	var l1 := []
	for j in ruh.size():
		var e2 := Vector2(170.0 + (j % 3) * 300.0, 470.0 + (j / 3) * 470.0)
		var w2: Vector2 = o.dunya(1, e2, 0.0)
		l1.append({"tur": "ruh", "durum": ruh[j], "t": j % 2, "u": w2.x, "v": w2.y})
	katmanlar[0].k_montaj = l0
	katmanlar[1].k_montaj = l1
	var img: Image = await _goruntu()
	img.save_png(cikti)

# Dugme durumlari montaji (her tuzak turu x hazir / menzilde / uyari / etkin / bekleme / kilitli)
func _dugme_montaj(cikti: String, kirp: String) -> void:
	o.ekran_dondur = true
	o._arayuz.visible = false
	katmanlar[0].k_dugme_montaj = true
	var img: Image = await _goruntu()
	img.save_png(cikti)
	if kirp != "":
		var parca := img.get_region(Rect2i(0, 20, 960, 600))
		parca.resize(1920, 1200, Image.INTERPOLATE_NEAREST)
		parca.save_png(kirp)
