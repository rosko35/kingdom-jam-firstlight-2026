extends SceneTree

# Son Dans testi (kolsuz, sahne uzerinde, sahte girdiyle). Calistirma:
#   Godot --headless --path . --script res://betikler/dans_testi.gd
# Not: gercek kolun hissi, gecikme (latency) ve muzikle senkron olculemez; yalnizca kurallar ve sayilar.

const DT := 1.0 / 60.0
const SINYALLER := ["geri_sayim_degisti", "tur_basladi", "vurus", "asama_degisti", "nota_isabet", "nota_kacti",
		"yanlis_tus", "tutma_basladi", "tutma_bitti", "carpan_degisti", "bag_bonusu_basladi", "bag_bonusu_bitti",
		"esli_figur", "final_pozu", "seyirci", "takim_kazandi", "tur_bitti", "duraklatildi_degisti"]

class KayitliGirdi extends Girdi:
	var _bas := {}
	var _yeni := {}
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return v
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true

var hata := 0
var toplam := {}
var sayac := {}
var kayit: Array = []    # [ad, argumanlar]

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _oyun(tohum := 5) -> Node:
	var o: Node = load("res://sahneler/son_dans.tscn").instantiate()
	o.denge = load("res://betikler/dans_denge.tres").duplicate()
	o.tohum = tohum
	root.add_child(o)
	o.set_process(false)
	o.get_node("Karakterler").set_process(false)
	o.get_node("Arayuz/Gosterge").set_process(false)
	for i in 4:
		o.girdiler[i] = KayitliGirdi.new(i)
	o.tur_sifirla()
	sayac = {}
	kayit = []
	for ad in SINYALLER:
		o.connect(ad, _sinyal.bind(ad))
	return o

func _sinyal(a = null, b = null, c = null, d = null, e = null) -> void:
	var args := [a, b, c, d, e].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	sayac[ad] = sayac.get(ad, 0) + 1
	toplam[ad] = toplam.get(ad, 0) + 1
	kayit.append([ad, args])

func _kayitlar(ad: String) -> Array:
	return kayit.filter(func(k): return k[0] == ad).map(func(k): return k[1])

func _kos(o: Node, sure: float) -> void:
	for i in int(round(sure / DT)):
		o._process(DT)

func _dansa(o: Node) -> void:
	var n := 0
	while o.faz == "geri_sayim" and n < 1000:
		o._process(DT)
		n += 1

func _botlar(o: Node, kusurlar: Array) -> void:
	for i in 4:
		if kusurlar[i] >= 0.0:
			var b := DansBot.new(o, i, 3)
			b.kusur = kusurlar[i]
			o.girdiler[i] = b

func _sonuna(o: Node) -> int:
	var n := 0
	while o.faz != "sonuc" and n < 60 * 120:
		o._process(DT)
		n += 1
	return n

func _kapat(o: Node) -> void:
	o.titresim.hepsini_durdur(o)
	o.queue_free()

# Rolun akisinda, komsularindan en az 'bosluk' uzak, verilen turde ve t_min'den sonraki ilk nota
func _yalniz_nota(o: Node, oi: int, tur: String, t_min := 0.0, bosluk := 0.3) -> int:
	var ns: Array = o.oyuncular[oi].notalar
	for i in ns.size():
		var n: Dictionary = ns[i]
		if n["tur"] != tur or float(n["t"]) < t_min:
			continue
		var once := 99.0 if i == 0 else float(n["t"]) - float(ns[i - 1]["t"])
		var sonra := 99.0 if i == ns.size() - 1 else float(ns[i + 1]["t"]) - float(n["t"])
		if once >= bosluk and sonra >= bosluk:
			return i
	return -1

# Belli bir anda dogrudan tus (zamanlama testleri): muzik saatini ayarla, basisi isle
func _anlik(o: Node, oi: int, t: float, tus: String) -> void:
	o.muzik_t = t
	o._basis(o.oyuncular[oi], tus)

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _calis() -> void:
	_test_dizi()
	_test_asamalar()
	_test_calinabilirlik()
	_test_pencereler()
	_test_carpan()
	_test_hata()
	_test_bag()
	_test_esli()
	_test_tutma()
	_test_kombo()
	_test_final()
	_test_kazanan()
	_test_berabere()
	_test_duraklatma()
	_test_takilma()
	_test_sunum()
	print("\n== Sinyaller (butun testler boyunca) ==")
	for ad in SINYALLER:
		_dogrula("sinyal yayildi: " + ad, toplam.get(ad, 0) > 0, str(toplam.get(ad, 0)))
	print("TUM TESTLER GECTI" if hata == 0 else "%d HATA" % hata)
	quit(0 if hata == 0 else 1)

# --- 1. dizi: tohum, adalet ---
func _test_dizi() -> void:
	print("\n== Nota dizisi: tohum ve adalet ==")
	var d: DansDenge = load("res://betikler/dans_denge.tres")
	var a := DansDizisi.uret(d, 7)
	var b := DansDizisi.uret(d, 7)
	var c := DansDizisi.uret(d, 8)
	_dogrula("ayni tohum = ayni dizi", str(a.akislar) == str(b.akislar), "%d + %d nota" % [a.akislar[0].size(), a.akislar[1].size()])
	_dogrula("farkli tohum = farkli dizi", str(a.akislar) != str(c.akislar))
	_dogrula("esler farkli notalar alir", str(a.akislar[0]) != str(a.akislar[1]))
	var o := _oyun(7)
	_dogrula("iki takimin sovalyeleri ayni dizi", str(o.oyuncular[0].notalar) == str(o.oyuncular[2].notalar))
	_dogrula("iki takimin ruhlari ayni dizi", str(o.oyuncular[1].notalar) == str(o.oyuncular[3].notalar))
	_dogrula("final notasi tur sonunda (60 sn civari)", absf(a.final_t - d.tur_suresi) < 0.5, "%.2f" % a.final_t)
	_kapat(o)

# --- 2. asamalar, tempo, tus takimlari ---
func _test_asamalar() -> void:
	print("\n== Asamalar, tempo, tus takimlari ==")
	var d: DansDenge = load("res://betikler/dans_denge.tres")
	_dogrula("asama 1 / 2 / 3 (10, 25, 45 sn)", d.asama(10.0) == 1 and d.asama(25.0) == 2 and d.asama(45.0) == 3)
	_dogrula("tempo 90 -> 126 BPM (eski 100 -> 140, %10 yavas)", absf(d.bpm(0.0) - 90.0) < 0.01 and absf(d.bpm(60.0) - 126.0) < 0.01,
			"%.1f / %.1f / %.1f" % [d.bpm(0.0), d.bpm(30.0), d.bpm(60.0)])
	var z := DansDizisi.uret(d, 11)
	var ilk_ara := z.vuruslar[1] - z.vuruslar[0]
	var son_i := z.vuruslar.size() - 1
	var k := 0
	for i in z.vuruslar.size():
		if z.vuruslar[i] <= 59.0:
			k = i
	var son_ara := z.vuruslar[k + 1] - z.vuruslar[k]
	_dogrula("zorluk %10 az: dusme 1,76 sn, aralik 0,286 / 0,374 / 0,33 sn, doluluk x0,9",
			is_equal_approx(d.nota_dusme_suresi, 1.76) and is_equal_approx(d.en_kisa_aralik, 0.286)
			and is_equal_approx(d.ayni_tus_araligi, 0.374) and is_equal_approx(d.tutma_sonrasi_aralik, 0.33)
			and is_equal_approx(d.yuva_doluluk[0], 0.405) and is_equal_approx(d.yuva_doluluk[1], 0.648)
			and is_equal_approx(d.yuva_doluluk[2], 0.558))
	_dogrula("vurus araligi kisalir", son_ara < ilk_ara - 0.1, "%.3f -> %.3f sn" % [ilk_ara, son_ara])
	son_i = son_i
	# tus takimlari
	var tus_a := [{}, {}, {}]
	var tur_a := [{}, {}, {}]
	var sayi := [0, 0, 0]
	var yogunluk := [0.0, 0.0, 0.0]
	for rol in 2:
		for n in z.akislar[rol]:
			if n["tur"] == "final":
				continue
			var a: int = n["asama"] - 1
			sayi[a] += 1
			tur_a[a][n["tur"]] = true
			for tu in n["tuslar"]:
				tus_a[a][tu] = true
	for a in 3:
		yogunluk[a] = sayi[a] / 2.0 / 20.0
	_dogrula("asama 1: yalniz X, Kare, Daire", tus_a[0].keys().all(func(t): return t in ["a", "b", "daire"]), str(tus_a[0].keys()))
	_dogrula("asama 2: Ucgen ve tutma eklenir", tus_a[1].has("ucgen") and tur_a[1].has("tutma")
			and tus_a[1].keys().all(func(t): return t in ["a", "b", "daire", "ucgen"]), "%s %s" % [tus_a[1].keys(), tur_a[1].keys()])
	_dogrula("asama 3: yalniz dort tus ve kombo", tus_a[2].keys().all(func(t): return t in ["a", "b", "daire", "ucgen"])
			and tus_a[2].size() == 4 and tur_a[2].has("kombo"), "%s %s" % [tus_a[2].keys(), tur_a[2].keys()])
	_dogrula("asama asama sikisir (nota/sn/oyuncu)", yogunluk[0] < yogunluk[1] and yogunluk[1] < yogunluk[2],
			"%.2f / %.2f / %.2f" % yogunluk)
	# yogunluk, 10 tohum ortalamasi; ayni uretecle ESKI denge degerleri (100-140 BPM, doluluk 0,45/0,72/0,62,
	# aralik 0,26/0,34/0,3, kombo 0,3, tutarken 0,5) ile karsilastirilir.
	var eski_d: DansDenge = d.duplicate()
	eski_d.bpm_bas = 100.0
	eski_d.bpm_son = 140.0
	eski_d.nota_dusme_suresi = 1.6
	var eski_doluluk: Array[float] = [0.45, 0.72, 0.62]
	eski_d.yuva_doluluk = eski_doluluk
	eski_d.en_kisa_aralik = 0.26
	eski_d.ayni_tus_araligi = 0.34
	eski_d.tutma_sonrasi_aralik = 0.3
	eski_d.kombo_olasiligi = 0.3
	eski_d.tutarken_nota_olasiligi = 0.5
	eski_d.yarim_vurus_komsu = false
	var ort := _yogunluk(d)
	var eski := _yogunluk(eski_d)
	var dusuk := true
	for a in 3:
		if ort[a] > eski[a] * 0.9:
			dusuk = false
	_dogrula("yogunluk eski degerlerden en az %10 dusuk (10 tohum)", dusuk,
			"yeni %.2f / %.2f / %.2f, eski %.2f / %.2f / %.2f nota/sn; oran %.2f / %.2f / %.2f" % [ort[0], ort[1], ort[2],
			eski[0], eski[1], eski[2], ort[0] / eski[0], ort[1] / eski[1], ort[2] / eski[2]])
	print("  [bilgi] onceki raporda olculen yogunluk 0,80 / 0,90 / 1,20 nota/sn; yeni / o deger: %.2f / %.2f / %.2f" % [
			ort[0] / 0.80, ort[1] / 0.90, ort[2] / 1.20])
	# oyunda asama_degisti sinyali sirasiyla
	var o := _oyun(11)
	_kos(o, d.geri_sayim + 61.0)
	var asamalar := _kayitlar("asama_degisti").map(func(x): return x[0])
	_dogrula("asama_degisti 1, 2, 3", asamalar == [1, 2, 3], str(asamalar))
	_dogrula("geri sayim 3, 2, 1", _kayitlar("geri_sayim_degisti").map(func(x): return x[0]) == [3, 2, 1])
	_dogrula("vurus sinyali her vurusta", sayac.get("vurus", 0) >= 105, "%d vurus" % sayac.get("vurus", 0))
	_kapat(o)

# Asama basina nota/sn/oyuncu (final haric), 10 tohum ortalamasi
func _yogunluk(d: DansDenge) -> Array:
	var ort := [0.0, 0.0, 0.0]
	var sure := [d.asama_sinirlari[0], d.asama_sinirlari[1] - d.asama_sinirlari[0], d.tur_suresi - d.asama_sinirlari[1]]
	for tohum in range(1, 11):
		var zz := DansDizisi.uret(d, tohum)
		for rol in 2:
			for n in zz.akislar[rol]:
				if n["tur"] != "final":
					ort[n["asama"] - 1] += 1.0 / 2.0 / sure[n["asama"] - 1] / 10.0
	return ort

# --- 3. calinabilirlik ---
func _test_calinabilirlik() -> void:
	print("\n== Calinabilirlik (10 tohum) ==")
	var d: DansDenge = load("res://betikler/dans_denge.tres")
	var en_kisa := 99.0
	var en_kisa_ayni := 99.0
	var tutma_cakisma := 0
	var tutarken_ayni := 0
	var esli_esit := true
	var tutma_say := 0
	var kombo_say := 0
	var tutarken_say := 0
	var toplam_nota := 0
	var yabanci_tus := 0       # dort tus disinda tus (omuz tuslari dahil)
	var yasak_kombo := 0       # izinli komsu ciftler disinda kombo
	var kombo_ciftleri := {}
	var yarim_say := 0
	var yarim_ziplama := 0     # yarim vurusta karsilikli tusa ziplama
	var tutarken_uzak := 0     # tutulan tusa komsu olmayan tutarken notasi
	for tohum in range(1, 11):
		var z := DansDizisi.uret(d, tohum)
		for rol in 2:
			var ns: Array = z.akislar[rol]
			var son_tus := {}
			var tutma := {}
			var onceki_tus := ""
			for i in ns.size():
				var n: Dictionary = ns[i]
				toplam_nota += 1
				for tu in n["tuslar"]:
					if not tu in ["a", "b", "daire", "ucgen"]:
						yabanci_tus += 1
				if n["tur"] == "kombo":
					kombo_ciftleri["+".join(n["tuslar"])] = true
					if not d.komsu(n["tuslar"][0], n["tuslar"][1]):
						yasak_kombo += 1
				if n.get("tutarken", false) and not tutma.is_empty() and not d.komsu(n["tuslar"][0], tutma["tuslar"][0]):
					tutarken_uzak += 1
				if n["tur"] != "esli" and n["tur"] != "final":
					var vk := z.vurus_konumu(float(n["t"]))
					if absf(vk - roundf(vk)) > 0.2 and onceki_tus != "":
						yarim_say += 1
						for tu in n["tuslar"]:
							if tu != onceki_tus and not d.komsu(tu, onceki_tus):
								yarim_ziplama += 1
					onceki_tus = n["tuslar"][0]
				if i > 0:
					en_kisa = minf(en_kisa, float(n["t"]) - float(ns[i - 1]["t"]))
				for tu in n["tuslar"]:
					if son_tus.has(tu):
						en_kisa_ayni = minf(en_kisa_ayni, float(n["t"]) - son_tus[tu])
					son_tus[tu] = float(n["t"]) if n["tur"] != "tutma" else float(n["bitis"])
				if not tutma.is_empty() and float(n["t"]) <= float(tutma["bitis"]):
					if not n.get("tutarken", false):
						tutma_cakisma += 1
					elif n["tuslar"][0] == tutma["tuslar"][0]:
						tutarken_ayni += 1
				if n["tur"] == "tutma":
					tutma = n
					tutma_say += 1
				if n["tur"] == "kombo":
					kombo_say += 1
				if n.get("tutarken", false):
					tutarken_say += 1
		var e0 := (z.akislar[0] as Array).filter(func(n): return n["tur"] == "esli").map(func(n): return n["t"])
		var e1 := (z.akislar[1] as Array).filter(func(n): return n["tur"] == "esli").map(func(n): return n["t"])
		if e0 != e1 or e0.size() != z.esli_t.size():
			esli_esit = false
	_dogrula("ardisik notalar arasi >= en_kisa_aralik", en_kisa >= d.en_kisa_aralik - 0.001, "en kisa %.3f sn" % en_kisa)
	_dogrula("ayni tus tekrari >= ayni_tus_araligi", en_kisa_ayni >= d.ayni_tus_araligi - 0.001, "en kisa %.3f sn" % en_kisa_ayni)
	_dogrula("tutma suresince yalniz 'tutarken' notalari", tutma_cakisma == 0, "%d tutma, %d tutarken" % [tutma_say, tutarken_say])
	_dogrula("tutarken notasi tutulan tustan farkli", tutarken_ayni == 0)
	_dogrula("esli figur notalari iki este ayni anda", esli_esit)
	_dogrula("kombolar uretiliyor (seyrek)", kombo_say > 10, "%d kombo / %d nota" % [kombo_say, toplam_nota])
	_dogrula("dizide yalniz dort tus (omuz tusu yok)", yabanci_tus == 0, "%d" % yabanci_tus)
	_dogrula("kombolar yalniz komsu ciftler (X+Kare, X+Daire, Ucgen+Kare, Ucgen+Daire)", yasak_kombo == 0,
			"%s" % str(kombo_ciftleri.keys()))
	_dogrula("karsilikli kombo yok (X+Ucgen, Kare+Daire)", not kombo_ciftleri.has("a+ucgen") and not kombo_ciftleri.has("ucgen+a")
			and not kombo_ciftleri.has("b+daire") and not kombo_ciftleri.has("daire+b"))
	_dogrula("yarim vurus notasi ayni ya da komsu tus", yarim_ziplama == 0, "%d yarim vurus notasi" % yarim_say)
	_dogrula("tutarken notasi tutulan tusa komsu", tutarken_uzak == 0)

# --- 4. zamanlama pencereleri ---
func _test_pencereler() -> void:
	print("\n== Zamanlama pencereleri ==")
	var olcum := [[0.0, "MUKEMMEL"], [0.054, "MUKEMMEL"], [-0.054, "MUKEMMEL"], [0.065, "IYI"], [-0.115, "IYI"],
		[0.119, "IYI"], [0.14, "KACTI"], [-0.22, "KACTI"], [0.45, "YANLIS"]]
	for m in olcum:
		var o := _oyun(5)
		_dansa(o)
		var i := _yalniz_nota(o, 0, "tek", 3.0, 0.75 if m[1] == "YANLIS" else 0.5)
		var n: Dictionary = o.oyuncular[0].notalar[i]
		_anlik(o, 0, float(n["t"]) + m[0], n["tuslar"][0])
		var p: DansOyuncu = o.oyuncular[0]
		_dogrula("%+.3f sn -> %s" % [m[0], m[1]], p.son_karar == m[1], p.son_karar)
		_kapat(o)
	var d: DansDenge = load("res://betikler/dans_denge.tres")
	_dogrula("pencereler 0,055 / 0,12 sn (eski 0,05 / 0,11; +%10)", is_equal_approx(d.pencere_mukemmel, 0.055) and is_equal_approx(d.pencere_iyi, 0.12))
	# basilmayan nota pencere bitince kacar
	var o2 := _oyun(5)
	_dansa(o2)
	var j := _yalniz_nota(o2, 0, "tek", 3.0, 0.5)
	var t: float = o2.oyuncular[0].notalar[j]["t"]
	while o2.muzik_t < t + 0.10:
		o2._process(DT)
	_dogrula("pencere icinde henuz kacmadi", o2.oyuncular[0].durum[j] == DansOyuncu.D.BEKLIYOR)
	while o2.muzik_t < t + 0.14:
		o2._process(DT)
	_dogrula("pencere bitince KACTI", o2.oyuncular[0].durum[j] == DansOyuncu.D.KACTI)
	_kapat(o2)

# --- 5. puan ve carpan ---
func _test_carpan() -> void:
	print("\n== Puan ve carpan ==")
	var d: DansDenge = load("res://betikler/dans_denge.tres")
	_dogrula("taban carpan 7->x1, 8->x2, 16->x3, 24->x4, 99->x4",
			d.taban_carpan(7) == 1 and d.taban_carpan(8) == 2 and d.taban_carpan(15) == 2 and d.taban_carpan(16) == 3
			and d.taban_carpan(23) == 3 and d.taban_carpan(24) == 4 and d.taban_carpan(99) == 4)
	# mavi sovalye kusursuz, esi oynamaz (bag olmasin)
	var o := _oyun(5)
	_botlar(o, [0.0, -1.0, -1.0, -1.0])
	var p: DansOyuncu = o.oyuncular[0]
	var puanlar := {}
	var n := 0
	while p.seri < 25 and n < 60 * 70:
		var onceki := p.puan
		o._process(DT)
		if p.seri != puanlar.get("seri", 0):
			puanlar["seri"] = p.seri
			puanlar[p.seri] = p.puan - onceki
		n += 1
	var carpanlar := _kayitlar("carpan_degisti").filter(func(x): return x[0] == 0 and x[1] == 0).map(func(x): return x[2])
	_dogrula("carpan_degisti 2, 3, 4", carpanlar.slice(0, 3) == [2, 3, 4], str(carpanlar))
	# tek notanin puani (tutma akisi olmayan anlar): mukemmel 100 x carpan
	_dogrula("7. isabet 100, 8. isabet 200 (x2)", is_equal_approx(puanlar.get(7, 0.0), 100.0) and is_equal_approx(puanlar.get(8, 0.0), 200.0),
			"%s / %s" % [puanlar.get(7), puanlar.get(8)])
	_dogrula("16. isabet 300 (x3), 24. isabet 400 (x4)", is_equal_approx(puanlar.get(16, 0.0), 300.0) and is_equal_approx(puanlar.get(24, 0.0), 400.0),
			"%s / %s" % [puanlar.get(16), puanlar.get(24)])
	_kapat(o)
	# iyi isabet 60 puan
	var o2 := _oyun(5)
	_dansa(o2)
	var i := _yalniz_nota(o2, 0, "tek", 3.0, 0.5)
	var nt: Dictionary = o2.oyuncular[0].notalar[i]
	_anlik(o2, 0, float(nt["t"]) + 0.08, nt["tuslar"][0])
	_dogrula("iyi isabet 60 puan", is_equal_approx(o2.oyuncular[0].puan, 60.0), str(o2.oyuncular[0].puan))
	_kapat(o2)

# --- 6. hata: yalniz o oyuncunun carpani, puan dusmez; bos basis da hata ---
func _test_hata() -> void:
	print("\n== Hata ==")
	var o := _oyun(5)
	_botlar(o, [0.0, 0.0, -1.0, -1.0])
	var n := 0
	while o.oyuncular[0].seri < 10 and n < 60 * 40:
		o._process(DT)
		n += 1
	var a: DansOyuncu = o.oyuncular[0]
	var b: DansOyuncu = o.oyuncular[1]
	var puan_once := a.puan
	var es_seri := b.seri
	# bos basis: yakinda nota yokken (en yakin nota > pencere_bos)
	var bos_t := -1.0
	for i in range(a.ilk, a.notalar.size() - 1):
		var t1: float = a.notalar[i]["t"]
		var t2: float = a.notalar[i + 1]["t"]
		if t1 > o.muzik_t and t2 - t1 > 0.6:
			bos_t = (t1 + t2) * 0.5
			break
	var es_puan := b.puan
	var once_yanlis: int = sayac.get("yanlis_tus", 0)
	o.muzik_t = bos_t
	o._basis(a, "a")
	_dogrula("bos basis = yanlis_tus sinyali", sayac.get("yanlis_tus", 0) == once_yanlis + 1)
	_dogrula("bos basis seriyi sifirlar, carpan x1", a.seri == 0 and o.etkin_carpan(a) == 1)
	_dogrula("puan dusmez", a.puan == puan_once, "%.0f" % a.puan)
	_dogrula("esin serisi ve puani degismez", b.seri == es_seri and b.puan == es_puan, "es seri %d" % b.seri)
	_dogrula("hata yapan tekler", a.tekle_kalan > 0.0)
	_kapat(o)
	# yanlis tus: notanin zamaninda baska tus
	var o2 := _oyun(5)
	_dansa(o2)
	var j := _yalniz_nota(o2, 0, "tek", 3.0, 0.5)
	var nt: Dictionary = o2.oyuncular[0].notalar[j]
	o2.oyuncular[0].seri = 12
	var baska := "b" if nt["tuslar"][0] != "b" else "a"
	_anlik(o2, 0, float(nt["t"]), baska)
	_dogrula("yanlis tus = YANLIS, seri 0", o2.oyuncular[0].son_karar == "YANLIS" and o2.oyuncular[0].seri == 0)
	_kapat(o2)

# --- 7. bag bonusu ---
func _test_bag() -> void:
	print("\n== Bag bonusu ==")
	var o := _oyun(5)
	_botlar(o, [0.0, 0.0, -1.0, -1.0])
	var a: DansOyuncu = o.oyuncular[0]
	var b: DansOyuncu = o.oyuncular[1]
	var n := 0
	var hazir_an := [-1, -1]
	var basladi_an := [-1, -1]
	var hazir_carpan := 0
	while not o.bag_aktif[0] and n < 60 * 50:
		o._process(DT)
		if o.bag_hazir[0] and hazir_an[0] < 0:
			hazir_an = [a.seri, b.seri]
			hazir_carpan = o.etkin_carpan(a)
		n += 1
	basladi_an = [a.seri, b.seri]
	_dogrula("bag ancak ikisi de x2 iken hazirlanir", hazir_an[0] >= 8 and hazir_an[1] >= 8 and hazir_carpan == 2, "seriler %s" % str(hazir_an))
	_dogrula("bag bonusu basladi sinyali", sayac.get("bag_bonusu_basladi", 0) == 1)
	_dogrula("her biri 3 isabet daha yapinca (sonuncusunun 3.su)", mini(a.bag_sayac, b.bag_sayac) == 3,
			"sayaclar %d / %d, seriler %s" % [a.bag_sayac, b.bag_sayac, str(basladi_an)])
	_dogrula("bagda ikisinin carpani 2 kat", o.etkin_carpan(a) == 2 * o.denge.taban_carpan(a.seri)
			and o.etkin_carpan(b) == 2 * o.denge.taban_carpan(b.seri), "x%d / x%d" % [o.etkin_carpan(a), o.etkin_carpan(b)])
	var es_ci := _kayitlar("carpan_degisti").filter(func(x): return x[0] == 0).map(func(x): return [x[1], x[2]])
	_dogrula("bagda esin carpan_degisti de yayilir", es_ci.has([0, o.etkin_carpan(a)]) and es_ci.has([1, o.etkin_carpan(b)]), str(es_ci))
	# bag biri hata yapana kadar surer
	_kos(o, 2.0)
	_dogrula("bag hata olmadan surer", o.bag_aktif[0])
	(o.girdiler[1] as DansBot).zorla_kacir = 1
	var a_seri_once := a.seri
	n = 0
	while o.bag_aktif[0] and n < 60 * 10:
		o._process(DT)
		n += 1
	_dogrula("es hata yapinca bag biter", not o.bag_aktif[0] and sayac.get("bag_bonusu_bitti", 0) == 1)
	_dogrula("bag bitince hata yapmayanin serisi kalir, carpani tabana iner", a.seri >= a_seri_once
			and o.etkin_carpan(a) == o.denge.taban_carpan(a.seri) and b.seri <= 1, "seri %d x%d, es seri %d" % [a.seri, o.etkin_carpan(a), b.seri])
	_kapat(o)

# --- 8. esli figur ---
func _test_esli() -> void:
	print("\n== Esli figur ==")
	var o := _oyun(5)
	_botlar(o, [0.0, 0.0, 0.0, 0.0])
	var r: DansBot = o.girdiler[3]
	var sira := -1
	for i in o.oyuncular[3].notalar.size():
		if o.oyuncular[3].notalar[i]["tur"] == "esli":
			sira = i
			break
	r._karar[sira] = "atla"    # kirmizi ruh ilk figuru kacirir
	var ilk_t: float = o.oyuncular[3].notalar[sira]["t"]
	var k_seri := 0
	var kr_seri := 0
	while o.muzik_t < ilk_t - 0.05 or o.faz == "geri_sayim":
		o._process(DT)
	k_seri = o.oyuncular[2].seri
	var bonus_once: float = o.bonus_puan[0]
	var ca: int = o.etkin_carpan(o.oyuncular[0])
	var cb: int = o.etkin_carpan(o.oyuncular[1])
	while o.muzik_t < ilk_t + 0.2:
		o._process(DT)
	kr_seri = o.oyuncular[3].seri
	var e := _kayitlar("esli_figur")
	_dogrula("figur notasi iki takimda karara baglandi", e.size() == 2, str(e))
	var mavi := e.filter(func(x): return x[0] == 0)
	var kirmizi := e.filter(func(x): return x[0] == 1)
	_dogrula("mavi: basarili figur (tur 0 dondurme)", mavi.size() == 1 and mavi[0][1] == true and mavi[0][2] == 0)
	var bek: float = o.denge.esli_bonus * (ca + cb) * 0.5
	var ca2: int = o.etkin_carpan(o.oyuncular[0])
	_dogrula("figur bonusu 300 x ortalama carpan", absf(o.bonus_puan[0] - bonus_once - o.denge.esli_bonus * (ca2 + o.etkin_carpan(o.oyuncular[1])) * 0.5) < 0.01
			or absf(o.bonus_puan[0] - bonus_once - bek) < 0.01, "+%.0f" % (o.bonus_puan[0] - bonus_once))
	_dogrula("mavi ikisi de figur pozunda", o.oyuncular[0].figur == 0 and o.oyuncular[1].figur == 0)
	_dogrula("kirmizi: figur bozuldu", kirmizi.size() == 1 and kirmizi[0][1] == false)
	_dogrula("kirmizi ikisi de tekler", o.oyuncular[2].tekle_kalan > 0.0 or o.oyuncular[2].poz == "tekle")
	_dogrula("yalniz kaciranin serisi sifirlandi", o.oyuncular[2].seri >= k_seri and kr_seri <= 1,
			"sovalye %d -> %d, ruh %d" % [k_seri, o.oyuncular[2].seri, kr_seri])
	_dogrula("kirmiziya figur bonusu yok", o.bonus_puan[1] == 0.0)
	_sonuna(o)
	var tum := _kayitlar("esli_figur")
	_dogrula("butun figurler oynandi", tum.size() == 2 * o.dizi.esli_t.size(), "%d figur x 2 takim" % o.dizi.esli_t.size())
	var turler := tum.map(func(x): return x[2])
	_dogrula("uc figur turu da cikar", turler.has(0) and turler.has(1) and turler.has(2), str(turler))
	_kapat(o)

# --- 9. tutma ---
func _test_tutma() -> void:
	print("\n== Tutma notasi ==")
	# kusursuz: bastan sona tutar
	var o := _oyun(5)
	_botlar(o, [0.0, -1.0, -1.0, -1.0])
	var i := -1
	for k in o.oyuncular[0].notalar.size():
		var n0: Dictionary = o.oyuncular[0].notalar[k]
		if n0["tur"] == "tutma" and float(n0["t"]) > 20.0:
			i = k
			break
	var ruh := false
	if i < 0:
		_dogrula("sovalye akisinda tutma var", false)
		_kapat(o)
		return
	var n: Dictionary = o.oyuncular[0].notalar[i]
	var p: DansOyuncu = o.oyuncular[0]
	while o.muzik_t < float(n["t"]) + 0.03 or o.faz == "geri_sayim":
		o._process(DT)
	_dogrula("tutma basladi", p.tutulan == i and sayac.get("tutma_basladi", 0) >= 1)
	var puan_bas := p.puan
	var c: int = o.etkin_carpan(p)
	while o.muzik_t < float(n["bitis"]) - 0.05:
		o._process(DT)
	var akan := p.puan - puan_bas
	var bek: float = o.denge.tutma_puani_sn * (float(n["bitis"]) - 0.05 - float(n["t"]) - 0.03) * c
	_dogrula("tutarken puan akar (40/sn x carpan)", absf(akan - bek) < o.denge.tutma_puani_sn * c * 0.06, "%.1f ~ %.1f" % [akan, bek])
	while o.muzik_t < float(n["bitis"]) + 0.1:
		o._process(DT)
	var tb := _kayitlar("tutma_bitti").filter(func(x): return x[0] == 0 and x[1] == 0)
	_dogrula("sonuna kadar tutunca basarili", tb.size() >= 1 and tb[0][2] == true and p.durum[i] == DansOyuncu.D.ISABET)
	_kapat(o)
	ruh = ruh
	# erken birakma: elle bas, yarida birak
	var o2 := _oyun(5)
	var p2: DansOyuncu = o2.oyuncular[0]
	var g: KayitliGirdi = o2.girdiler[0]
	_dansa(o2)
	var tus: String = n["tuslar"][0]
	p2.seri = 9
	while o2.muzik_t < float(n["t"]) - DT * 0.5:
		o2._process(DT)
	g._yeni[tus] = true
	g._bas[tus] = true
	o2._process(DT)
	_dogrula("elle basinca tutma basladi", p2.tutulan == i, "seri %d" % p2.seri)
	var yari := (float(n["t"]) + float(n["bitis"])) * 0.5
	while o2.muzik_t < yari:
		o2._process(DT)
	var puan_once := p2.puan
	g._bas[tus] = false
	o2._process(DT)
	var tb2 := _kayitlar("tutma_bitti").filter(func(x): return x[0] == 0 and x[1] == 0)
	_dogrula("erken birakma = basarisiz, ERKEN, seri 0", tb2.size() == 1 and tb2[0][2] == false and p2.son_karar == "ERKEN" and p2.seri == 0)
	_dogrula("erken birakmada puan dusmez", p2.puan >= puan_once)
	_kapat(o2)
	# 3. asamada tutarken baska nota
	# tutarken notasi artik seyrek: icinde tutarken notasi olan ilk tohum
	var o3: Node = null
	var bulundu := false
	var t3 := 5
	while t3 < 40 and not bulundu:
		o3 = _oyun(t3)
		for rol in 2:
			for n3 in o3.oyuncular[rol].notalar:
				if n3.get("tutarken", false):
					bulundu = true
		if not bulundu:
			_kapat(o3)
			t3 += 1
	_dogrula("3. asamada tutarken baska nota var", bulundu, "tohum %d" % t3)
	_botlar(o3, [0.0, 0.0, -1.0, -1.0])
	_sonuna(o3)
	var tutarken_kacan := 0
	for rol in 2:
		var pp: DansOyuncu = o3.oyuncular[rol]
		for k in pp.notalar.size():
			if pp.notalar[k].get("tutarken", false) and pp.durum[k] != DansOyuncu.D.ISABET:
				tutarken_kacan += 1
	_dogrula("kusursuz bot tutarken notalarini da vurur", tutarken_kacan == 0)
	_kapat(o3)

# --- 10. kombo ---
func _test_kombo() -> void:
	print("\n== Kombo ==")
	# kombo seyrek: sovalye akisinda yalniz duran bir kombosu olan ilk tohum
	var tohum := 5
	var o: Node = null
	var i := -1
	while tohum < 40:
		o = _oyun(tohum)
		i = _yalniz_nota(o, 0, "kombo", 40.0, 0.3)
		if i >= 0:
			break
		_kapat(o)
		tohum += 1
	_dansa(o)
	var n: Dictionary = o.oyuncular[0].notalar[i]
	var p: DansOyuncu = o.oyuncular[0]
	_anlik(o, 0, float(n["t"]) - 0.02, n["tuslar"][0])
	_dogrula("tek tus kombo icin yetmez (bekler)", p.durum[i] == DansOyuncu.D.BEKLIYOR and p.isabet == 0, DansDizisi.tus_metni(n["tuslar"]))
	_anlik(o, 0, float(n["t"]) + 0.01, n["tuslar"][1])
	_dogrula("iki tus da gelince isabet (kalite kotu olanin: mukemmel)", p.durum[i] == DansOyuncu.D.ISABET and p.son_karar == "MUKEMMEL")
	var ki := _kayitlar("nota_isabet")
	_dogrula("nota_isabet tus metni kombo", ki.size() > 0 and ki[-1][2] == DansDizisi.tus_metni(n["tuslar"]), str(ki[-1]))
	_kapat(o)
	var o2 := _oyun(tohum)
	_dansa(o2)
	var p2: DansOyuncu = o2.oyuncular[0]
	p2.seri = 10
	_anlik(o2, 0, float(n["t"]), n["tuslar"][0])
	o2.muzik_t = float(n["t"]) + o2.denge.pencere_iyi + 0.01
	o2._kacanlari_isle(p2)
	_dogrula("tek tusu eksik kombo KACTI ve hata", p2.durum[i] == DansOyuncu.D.KACTI and p2.seri == 0)
	_kapat(o2)

# --- 11. final ---
func _test_final() -> void:
	print("\n== Final pozu ==")
	var o := _oyun(5)
	_botlar(o, [0.0, 0.0, 0.0, 0.0])
	var r: DansBot = o.girdiler[2]
	r._karar[o.oyuncular[2].notalar.size() - 1] = "atla"   # kirmizi sovalye finali kacirir
	_sonuna(o)
	var f := _kayitlar("final_pozu")
	var mavi := f.filter(func(x): return x[0] == 0)
	var kirmizi := f.filter(func(x): return x[0] == 1)
	var ft: float = o.dizi.final_t
	var hepsi := true
	for p: DansOyuncu in o.oyuncular:
		if p.notalar[-1]["tur"] != "final" or not is_equal_approx(float(p.notalar[-1]["t"]), ft):
			hepsi = false
	_dogrula("final notasi dort oyuncuya ayni anda", hepsi)
	_dogrula("mavi kapanis basarili (+1500)", mavi.size() == 1 and mavi[0][1] == true and o.bonus_puan[0] >= o.denge.final_bonus)
	_dogrula("kirmizi kapanis bozuk", kirmizi.size() == 1 and kirmizi[0][1] == false)
	_dogrula("kapanis pozlari", o.oyuncular[0].final_poz == "final" and o.oyuncular[2].final_poz == "basarisiz")
	_kapat(o)

# --- 12. kazanan ---
func _test_kazanan() -> void:
	print("\n== Kusursuz bot > kusurlu bot ==")
	var o := _oyun(5)
	_botlar(o, [0.0, 0.0, 0.2, 0.2])
	var kare := _sonuna(o)
	var s: Dictionary = o.sonuc
	_dogrula("tur sonuca ulasti", o.faz == "sonuc", "%.1f sn" % (kare * DT))
	_dogrula("kusursuz mavi kazanir", s.get("kazanan", -1) == 0, "%s" % str(s.get("skor")))
	_dogrula("turnuva puani 5 / 2", s.get("puanlar", []) == [5, 2])
	_dogrula("takim_kazandi(0)", _kayitlar("takim_kazandi").size() == 1 and _kayitlar("takim_kazandi")[0][0] == 0)
	_dogrula("sonuc: en uzun seri ve isabet", s["en_uzun_seri"][0] > s["en_uzun_seri"][1] and s["isabet_yuzdesi"][0] > 99.0
			and s["isabet_yuzdesi"][1] < 90.0, "seri %s, isabet %s" % [str(s["en_uzun_seri"]), str(s["isabet_yuzdesi"])])
	var sey := _kayitlar("seyirci").map(func(x): return x[1])
	_dogrula("seyirci tepkileri (tezahurat ve sessiz)", sey.has("tezahurat") and sey.has("sessiz"), str(sey.slice(0, 8)))
	print("  [bilgi] skor kusursuz %d, %%20 kusurlu %d" % s["skor"])
	# Carpi ile yeniden
	_kos(o, 1.0)
	o.girdiler[0] = KayitliGirdi.new(0)
	o.girdiler[0]._yeni["a"] = true
	o._process(DT)
	_dogrula("sonucta Carpi turu yeniden baslatir", o.faz == "geri_sayim" and o.takim_puani(0) == 0)
	_kapat(o)
	# kotu takim yuhlanir
	var o2 := _oyun(5)
	_botlar(o2, [0.0, 0.0, 0.6, 0.6])
	_sonuna(o2)
	var sey2 := _kayitlar("seyirci").filter(func(x): return x[0] == 1).map(func(x): return x[1])
	_dogrula("cok hata yapan takim yuhlanir", sey2.has("yuh"))
	_kapat(o2)

func _test_berabere() -> void:
	print("\n== Beraberlik ==")
	var o := _oyun(9)
	_botlar(o, [0.0, 0.0, 0.0, 0.0])
	_sonuna(o)
	var s: Dictionary = o.sonuc
	_dogrula("esit skor = BERABERE, 2-2", s["kazanan"] == 2 and s["puanlar"] == [2, 2] and s["metin"] == "BERABERE",
			"%s" % str(s["skor"]))
	_dogrula("berabere: takim_kazandi yayilmaz", _kayitlar("takim_kazandi").is_empty())
	print("  [bilgi] kusursuz takim skoru (tohum 9): %d" % s["skor"][0])
	_kapat(o)

# --- 13. duraklatma, kol kopmasi ---
func _test_duraklatma() -> void:
	print("\n== Duraklatma ve kol ==")
	var o := _oyun(5)
	o.sahte_kollar = [0, 1, 2, 3]
	_dansa(o)
	_kos(o, 2.0)
	o.girdiler[3]._yeni["options"] = true
	o._process(DT)
	var t: float = o.muzik_t
	_kos(o, 1.0)
	_dogrula("Options duraklatir, muzik saati durur", o.duraklatildi and is_equal_approx(o.muzik_t, t))
	o.girdiler[0]._yeni["options"] = true
	o._process(DT)
	_kos(o, 0.5)
	_dogrula("Options devam ettirir", not o.duraklatildi and o.muzik_t > t + 0.4)
	o.sahte_kollar = [0, 1, 3]
	o._process(DT)
	_dogrula("kol kopunca duraklar", o.duraklatildi)
	var dd := _kayitlar("duraklatildi_degisti").map(func(x): return x[0])
	_dogrula("duraklatildi_degisti sinyalleri", dd == [true, false, true], str(dd))
	_kapat(o)

# --- 14. donmaz: hic oynamasalar da tur biter ---
func _test_takilma() -> void:
	print("\n== Takilma yok ==")
	var o := _oyun(5)
	var kare := _sonuna(o)
	_dogrula("kimse basmasa da sure dolunca sonuc", o.faz == "sonuc", "%.1f sn" % (kare * DT))
	_dogrula("bos tur: iki takim 0, berabere", o.sonuc["skor"] == [0, 0] and o.sonuc["kazanan"] == 2)
	_dogrula("bos turda final bozuk", _kayitlar("final_pozu").all(func(x): return x[1] == false) and _kayitlar("final_pozu").size() == 2)
	_dogrula("bos turda butun notalar kacti", o.oyuncular.all(func(p): return p.kacan == p.notalar.size()),
			"%d / %d" % [o.oyuncular[0].kacan, o.oyuncular[0].notalar.size()])
	_kapat(o)

# --- 15. sunum (12 Aralik takim karari): notalar karakterin ustunden hedef halkasina duser ---
func _test_sunum() -> void:
	print("\n== Sunum: dusen notalar, hedef halkasi, hatlar ==")
	var o := _oyun(5)
	var ar: Control = o.get_node("Arayuz/Gosterge")
	var kt: Node2D = o.get_node("Karakterler")
	var d: DansDenge = o.denge
	_dogrula("arayuz (notalar) karakter katmaninin ustunde", (o.get_node("Arayuz") as CanvasLayer).layer >= 1)
	# 1) halka yerleri: dort hat ekranda, ust uste binmiyor
	var halkalar := []
	for oi in 4:
		halkalar.append(ar.halka(oi))
	var ekranda := true
	for h: Vector2 in halkalar:
		if h.x < 80.0 or h.x > 1840.0 or h.y < d.hat_ust_y + 400.0 or h.y > 1080.0 - 250.0:
			ekranda = false
	_dogrula("dort hat ve halka ekran icinde, dusme mesafesi >= 400 px", ekranda, str(halkalar))
	var xs := halkalar.map(func(h): return h.x)
	xs.sort()
	var en_yakin := INF
	for i in 3:
		en_yakin = minf(en_yakin, xs[i + 1] - xs[i])
	var hat_yari: float = ar.KOMBO_ARA + ar.NOTA_R + 6.0    # kombo + esli altin halka payi
	_dogrula("komsu hatlar ust uste binmez (kombo dahil)", en_yakin >= hat_yari * 2.0 + 20.0,
			"en yakin %.0f px, gereken %.0f" % [en_yakin, hat_yari * 2.0 + 20.0])
	_dogrula("hat sirasi: mavi sovalye, mavi ruh, kirmizi ruh, kirmizi sovalye (soldan saga)",
			halkalar[0].x < halkalar[1].x and halkalar[1].x < halkalar[3].x and halkalar[3].x < halkalar[2].x)
	var kesisme := false
	for k: Rect2 in ar.ust_kutular():
		for oi in 4:
			var h: Vector2 = halkalar[oi]
			var hat := Rect2(h.x - hat_yari, d.hat_ust_y - ar.NOTA_R, hat_yari * 2.0, h.y - d.hat_ust_y + ar.NOTA_R)
			if k.intersects(hat):
				kesisme = true
	_dogrula("ust gostergeler (puan, sure) hatlarin ustune binmez", not kesisme)
	for oi in 4:
		var r: Vector2 = ar.rozet_yeri(oi)
		var uzak := true
		for oj in 4:
			if absf(r.x - halkalar[oj].x) < hat_yari + 30.0 and r.y < halkalar[oj].y + ar.HALKA_R:
				uzak = false
		_dogrula("carpan rozeti %d hatlarin disinda, karakterin yaninda" % oi, uzak and r.y > halkalar[oi].y, str(r))
	# 2) halka poza gore oynamaz (durus yerine sabit), ama figur oynar
	_dansa(o)
	kt._ol = o.olcek
	kt._kp = o.kam_px
	var once := halkalar.duplicate()
	var ruh_once: Vector3 = kt.figur_koku(1)
	var sabit := true
	for poz in ["bekle", "a", "daire", "ucgen", "tekle", "dondurme", "kaldirma", "egilme", "final"]:
		o.zorla_poz = poz
		o._pozlari_guncelle(DT)
		kt.d_yaklas = [1.0, 1.0, 1.0, 1.0]
		kt.d_gri = [1.0, 1.0, 1.0, 1.0]
		for oi in 4:
			if ar.halka(oi).distance_to(once[oi]) > 0.001:
				sabit = false
	_dogrula("hedef halkasi poza, ruhun yaklasmasina ve titremeye gore oynamaz", sabit)
	_dogrula("(karsilastirma) ayni durumda ruh figuru yer degistiriyor", kt.figur_koku(1).distance_to(ruh_once) > 0.1)
	kt.d_yaklas = [0.0, 0.0, 0.0, 0.0]
	kt.d_gri = [0.0, 0.0, 0.0, 0.0]
	# 3) halka basin ustunde: bekleme ve dort tus pozunda figurun tepesi halkanin altinda
	for oi in 4:
		var oy: DansOyuncu = o.oyuncular[oi]
		var en_ust := INF
		var en_kotu_poz := ""
		for poz in ["bekle", "a", "b", "daire", "ucgen"]:
			oy.poz = poz
			var c: Dictionary = kt.hedef_poz(oy)
			var uz: Array = DansFigur.sovalye_uzuvlar(c, 0.0) if oy.rol == 0 else DansFigur.ruh_uzuvlar(c, 0.0, d.ruh_olcegi)
			for s in uz:
				var r_px: float = s["r"] * o.olcek * d.figur_olcegi * 0.95
				var y := minf(kt.yerel_ekran(oi, s["a"]).y, kt.yerel_ekran(oi, s["b"]).y) - r_px
				if y < en_ust:
					en_ust = y
					en_kotu_poz = poz
		var alt: float = ar.halka(oi).y + ar.HALKA_R
		_dogrula("oyuncu %d: halka basin ustunde (bekle + dort tus pozu)" % oi, en_ust >= alt,
				"figur tepesi %.0f, halka alti %.0f, en yuksek poz %s" % [en_ust, alt, en_kotu_poz])
	o.zorla_poz = ""
	# 4) nota tam vurus aninda halkada; dusme suresi kadar once hattin tepesinde
	var dogru := true
	var tepe := true
	var tekduze := true
	for oi in 4:
		var oy: DansOyuncu = o.oyuncular[oi]
		for n in oy.notalar.slice(0, 12):
			var t: float = n["t"]
			o.muzik_t = t
			if absf(ar.nota_y(oi, t) - ar.halka(oi).y) > 0.01:
				dogru = false
			o.muzik_t = t - d.nota_dusme_suresi
			if absf(ar.nota_y(oi, t) - d.hat_ust_y) > 0.01:
				tepe = false
			o.muzik_t = t - 1.0
			var y1: float = ar.nota_y(oi, t)
			o.muzik_t = t - 0.5
			if ar.nota_y(oi, t) <= y1:
				tekduze = false
	_dogrula("nota tam vurus aninda halkanin merkezinde", dogru)
	_dogrula("nota dusme suresi kadar once hattin tepesinde (%.2f sn)" % d.nota_dusme_suresi, tepe)
	_dogrula("nota zamanla asagi iner", tekduze)
	# 5) seffaflik: tepede uzak, halkada yakin opaklik
	var hy: float = ar.halka(0).y
	var a_ust: float = ar.nota_alfa(0, d.hat_ust_y + 36.0)
	var a_halka: float = ar.nota_alfa(0, hy)
	_dogrula("nota yari saydam: tepede ~%%%d, halkada %%%d" % [roundi(d.nota_alfa_uzak * 100), roundi(d.nota_alfa_yakin * 100)],
			absf(a_halka - d.nota_alfa_yakin) < 0.01 and a_ust < 0.55 and a_ust >= d.nota_alfa_uzak - 0.01,
			"%.2f -> %.2f" % [a_ust, a_halka])
	_kapat(o)