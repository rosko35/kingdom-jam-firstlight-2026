extends SceneTree

# Tur akisi, duraklatma, kol kopmasi, titresim, kisa duraksama, ses sinyalleri,
# tetik olaylari (plan 2.8.1) ve tek ekran kamerasi testi (kolsuz, ana sahne uzerinde). Calistirma:
#   Godot --headless --path . --script res://betikler/entegrasyon_testi.gd
# Not: titresimin koldaki hissi olculemez; burada yalnizca kola giden istekler sayilir.

const DT := 1.0 / 60.0

class KayitliGirdi extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	var titresimler: Array = []    # [zayif, guclu, sure]
	var durdurma := 0
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return _yon
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return v
	func titret(z: float, g: float, s: float) -> void:
		if titresim_acik:
			titresimler.append([z, g, s])
	func titresimi_durdur() -> void:
		durdurma += 1
	func bagli() -> bool:
		return true

var hata := 0
var sayac := {}
var son_arg := {}
var tum_arg := {}        # sinyal adi -> her yayilmanin argumanlari

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _oyun() -> Node:
	var d: Denge = load("res://betikler/denge.tres").duplicate()
	var o: Node = load("res://sahneler/alev_diyari.tscn").instantiate()
	o.denge = d
	root.add_child(o)
	o.set_process(false)
	for i in 4:
		o.girdiler[i] = KayitliGirdi.new(i)
	for s in o.get_signal_list():
		var ad: String = s["name"]
		if ad in ["geri_sayim_degisti", "tur_basladi", "odun_isi_degisti", "odun_tutustu",
				"odun_kurtarildi", "odun_yandi", "yeni_odun", "sondurdu", "enerji_yetersiz",
				"ruzgar_verdi", "ruzgar_hazir_degil", "kopru_coktu", "gayzer_puskurdu",
				"sunak_yandi", "sicradi", "indi", "atildi",
				"takim_bitirdi", "takim_yandi", "tur_bitti", "duraklatildi_degisti",
				"buhar_sicramasi", "tam_zamaninda", "kil_payi"]:
			o.connect(ad, _sinyal.bind(ad))
	return o

func _sinyal(a = null, b = null, c = null) -> void:
	# bind edilen ad her zaman son dolu argumandir
	var args := [a, b, c].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	sayac[ad] = sayac.get(ad, 0) + 1
	son_arg[ad] = args
	if not tum_arg.has(ad):
		tum_arg[ad] = []
	tum_arg[ad].append(args)

func _kos(o: Node, sure: float) -> void:
	for i in int(round(sure / DT)):
		o._process(DT)

func _bas(o: Node, i: int, tus: String) -> void:
	o.girdiler[i]._yeni[tus] = true

func _oyuna_gec(o: Node) -> void:
	_kos(o, 3.1)

func _sifirla_sayac() -> void:
	sayac.clear()
	son_arg.clear()
	tum_arg.clear()

func _initialize() -> void:
	# sahne agaci ilk karede hazir; betik hatasinda asili kalmasin diye zaman asimi
	process_frame.connect(_calis, CONNECT_ONE_SHOT)
	create_timer(60.0).timeout.connect(func() -> void:
		print("ZAMAN ASIMI: test yarida kaldi")
		quit(1))

# Taze oyun: geri sayim bitmis, lav cok geride.
func _taze() -> Node:
	var o := _oyun()
	_oyuna_gec(o)
	o.lav_v = -60.0
	_sifirla_sayac()
	return o

# Sinyal yayilana kadar kare ilerletir; olay o karenin hemen sonunda denetlenir.
func _olay_bekle(o: Node, sinyal: String, en_cok := 30) -> bool:
	for i in en_cok:
		o._process(DT)
		if sayac.get(sinyal, 0) >= 1:
			return true
	return false

func _olay_denetle(o: Node, ad: String, takim: int, sinyal: String, dur: float, sars: float, tam_sars := true) -> void:
	var eslesen: Array = o.kare_olaylari.filter(func(x): return x["ad"] == ad and x["takim"] == takim)
	_dogrula("%s: kare_olaylari'nda tam 1 kayit" % ad, eslesen.size() == 1, str(o.kare_olaylari))
	_dogrula("%s: %s sinyali tam 1" % [ad, sinyal], sayac.get(sinyal, 0) == 1, str(sayac.get(sinyal, 0)))
	if eslesen.size() == 1:
		var og: Dictionary = eslesen[0]
		_dogrula("%s: duraksama alani %.2f" % [ad, dur], absf(og["duraksama"] - dur) < 1e-6, str(og["duraksama"]))
		if tam_sars:
			_dogrula("%s: sarsinti alani %.1f" % [ad, sars], absf(og["sarsinti"] - sars) < 1e-6, str(og["sarsinti"]))
		else:
			_dogrula("%s: sarsinti %.1f ile %.1f arasinda" % [ad, sars * 0.5, sars],
					og["sarsinti"] >= sars * 0.5 - 1e-6 and og["sarsinti"] <= sars + 1e-6, str(og["sarsinti"]))
	if dur > 0.0:
		_dogrula("%s: oyun duraksadi (>= %.2f)" % [ad, dur], o._duraksama >= dur - 1e-6, str(o._duraksama))
	else:
		_dogrula("%s: duraksama yok" % ad, o._duraksama == 0.0, str(o._duraksama))

func _olay_testleri() -> void:
	var o: Node
	var d: Denge
	var s: Sovalye
	var r: Ruh

	# tutustu
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	r = o.ruhlar[0]
	s.v = 5.0
	r.v = 5.0
	s.isi = 100.0
	s.tutustu = true
	s.tutusma_kalan = d.tutusma_suresi
	_olay_bekle(o, "odun_tutustu")
	_olay_denetle(o, "tutustu", 0, "odun_tutustu", d.duraksama_tutusma, d.sarsinti_tutusma)

	# yandi_odun
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	s.v = 5.0
	s.isi = 100.0
	s.tutustu = true
	s.tutusma_kalan = 0.001
	o._onceki[0]["tutustu"] = true
	_olay_bekle(o, "odun_yandi")
	_olay_denetle(o, "yandi_odun", 0, "odun_yandi", d.duraksama_yanma, d.sarsinti_yanma)
	_dogrula("yandi_odun: sovalye sersemledi (diz_kalan > 0)", s.diz_kalan > 0.0 and s.durum == "diz", s.durum)

	# kurtardi
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	r = o.ruhlar[0]
	s.v = 5.0
	s.isi = 100.0
	s.tutustu = true
	s.tutusma_kalan = d.tutusma_suresi
	r.v = s.v
	r.u = s.u
	r.kurtarma_bekleme = 0.0
	o._onceki[0]["tutustu"] = true
	_bas(o, 1, "a")
	_olay_bekle(o, "odun_kurtarildi")
	_olay_denetle(o, "kurtardi", 0, "odun_kurtarildi", d.duraksama_kurtarma, d.sarsinti_kurtarma)
	_dogrula("kurtardi: ruh.durum == kurtarma", r.durum == "kurtarma", r.durum)

	# sondurdu
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	r = o.ruhlar[0]
	s.v = 10.0
	s.u = o.parkur.serit_u[0] + 3.0
	r.v = 12.0
	r.u = o.parkur.serit_u[0] - 2.0
	r.enerji = d.enerji_ust_siniri
	_bas(o, 1, "a")
	_olay_bekle(o, "sondurdu")
	_olay_denetle(o, "sondurdu", 0, "sondurdu", 0.0, d.sarsinti_sondurme)
	_dogrula("sondurdu: ruh.durum == sondurme", r.durum == "sondurme", r.durum)

	# enerji_yetmedi
	o = _taze()
	d = o.denge
	o.ruhlar[0].enerji = 0.0
	_bas(o, 1, "a")
	_olay_bekle(o, "enerji_yetersiz")
	_olay_denetle(o, "enerji_yetmedi", 0, "enerji_yetersiz", 0.0, 0.0)

	# ruzgar_hazir_degil
	o = _taze()
	o.ruhlar[0].enerji = 40.0
	_bas(o, 1, "b")
	_olay_bekle(o, "ruzgar_hazir_degil")
	_olay_denetle(o, "ruzgar_hazir_degil", 0, "ruzgar_hazir_degil", 0.0, 0.0)
	_dogrula("ruzgar_hazir_degil: enerji_yetersiz sinyali yok", sayac.get("enerji_yetersiz", 0) == 0)

	# sunak
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	s.v = 79.8
	s.onceki_v = 79.8
	s.u = o.parkur.serit_u[0]
	o.girdiler[0]._yon = Vector2(0.0, -1.0)
	_olay_bekle(o, "sunak_yandi")
	_olay_denetle(o, "sunak", 0, "sunak_yandi", 0.0, 0.0)

	# bitis
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	s.v = 239.8
	s.onceki_v = 239.8
	s.u = o.parkur.serit_u[0]
	o.girdiler[0]._yon = Vector2(0.0, -1.0)
	_olay_bekle(o, "takim_bitirdi")
	var bitis_kare: Array = o.kare_olaylari.filter(func(x): return x["ad"] == "bitis")
	_dogrula("bitis: kare_olaylari'nda tam 1 kayit", bitis_kare.size() == 1, str(o.kare_olaylari))
	_dogrula("bitis: takim_bitirdi tam 1", sayac.get("takim_bitirdi", 0) == 1)
	if bitis_kare.size() == 1:
		_dogrula("bitis: duraksama %.2f sarsinti 0" % d.duraksama_bitis,
				absf(bitis_kare[0]["duraksama"] - d.duraksama_bitis) < 1e-6 and bitis_kare[0]["sarsinti"] == 0.0)
	# bitis + son sunak ayni karede: duraksamalar toplanmaz (sunak 0, bitis 0,15 -> 0,15)
	var sunak_kare: Array = o.kare_olaylari.filter(func(x): return x["ad"] == "sunak")
	_dogrula("bitis + sunak ayni karede", sunak_kare.size() == 1, str(o.kare_olaylari))
	_dogrula("ust uste olaylarda duraksama maks (0,15), toplam degil", absf(o._duraksama - d.duraksama_bitis) < 1e-6,
			str(o._duraksama))

	# lavda_yandi
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	s.v = 5.0
	o.sovalyeler[1].v = 20.0           # kirmizi lavin onunde kalsin
	o.lav_v = s.v + 0.5
	_olay_bekle(o, "takim_yandi")
	_olay_denetle(o, "lavda_yandi", 0, "takim_yandi", d.duraksama_lav, d.sarsinti_lav)

	# diz cokmus (sersemlemis) sovalyeyi lav gecerse ayni karede yanar (plan 2.5: degdigi an yanar)
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	s.v = 5.0
	s.diz_kalan = 2.0
	s.durum = "diz"
	o.sovalyeler[1].v = 20.0
	o.lav_v = s.v + 0.5
	o._process(DT)
	_dogrula("diz sirasinda lav gecince ayni karede yandi=true, durum olum",
			s.yandi and s.durum == "olum", "%s %s" % [s.yandi, s.durum])
	_dogrula("diz sirasinda lav: takim_yandi ve 'lavda_yandi' AYNI karede",
			sayac.get("takim_yandi", 0) == 1
			and o.kare_olaylari.any(func(x): return x["ad"] == "lavda_yandi" and x["takim"] == 0), str(o.kare_olaylari))

	# tutustu + lav ayni karede: duraksama maks(0.10, 0.10)
	o = _taze()
	d = o.denge
	s = o.sovalyeler[1]
	s.v = 5.0
	s.isi = 100.0
	s.tutustu = true
	s.tutusma_kalan = d.tutusma_suresi
	s.v = 20.0
	o.sovalyeler[0].v = 5.0            # mavi lavda yanar, kirmizi ayni karede tutusur
	o.lav_v = 5.5
	o._process(DT)
	_dogrula("tutustu ve lavda_yandi ayni karede kaydedildi",
			o.kare_olaylari.any(func(x): return x["ad"] == "tutustu" and x["takim"] == 1)
			and o.kare_olaylari.any(func(x): return x["ad"] == "lavda_yandi" and x["takim"] == 0), str(o.kare_olaylari))
	_dogrula("tutustu ve lav ayni karede: duraksama maks = %.2f (toplam degil)" % maxf(d.duraksama_tutusma, d.duraksama_lav),
			absf(o._duraksama - maxf(d.duraksama_tutusma, d.duraksama_lav)) < 1e-6, str(o._duraksama))

	# kopru_coktu: sovalye 3,5 m otede, mesafeye gore olceklenir
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	var kopru: Engel = null
	for e in o.parkur.engeller:
		if e.tur == Engel.Tur.KOPRU and absf(e.v - 60.0) < 0.1:
			kopru = e
	kopru.kopru_sayac[0] = d.kopru_cokme_suresi - DT * 0.5
	s.v = 63.5
	s.u = o.parkur.serit_u[0]
	var kuzak := absf(kopru.v - s.v)
	var kguc := 1.0 - kuzak / d.tetik_olay_menzili
	_olay_bekle(o, "kopru_coktu")
	_olay_denetle(o, "kopru_coktu", 0, "kopru_coktu", 0.0, d.sarsinti_kopru * (0.5 + 0.5 * kguc))
	_dogrula("kopru_coktu: rakip takima olay gitmedi (uzak)", o.kare_olaylari.filter(func(x): return x["takim"] == 1).is_empty())

	# gayzer: puskurme aninda
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	var gz: Engel = null
	for e in o.parkur.engeller:
		if e.tur == Engel.Tur.GAYZER and absf(e.v - 36.0) < 0.1:
			gz = e
	gz.faz = d.gayzer_uyari - DT * 0.5
	s.v = 33.0
	s.u = o.parkur.serit_u[0]
	var gguc := 1.0 - absf(gz.v - s.v) / d.tetik_olay_menzili
	_olay_bekle(o, "gayzer_puskurdu")
	_olay_denetle(o, "gayzer", 0, "gayzer_puskurdu", 0.0, d.sarsinti_gayzer * (0.5 + 0.5 * gguc))

	# uzaktaki gayzer spam yapmaz
	o = _taze()
	d = o.denge
	gz = null
	for e in o.parkur.engeller:
		if e.tur == Engel.Tur.GAYZER and absf(e.v - 36.0) < 0.1:
			gz = e
	gz.faz = d.gayzer_uyari - DT * 0.5
	o.sovalyeler[0].v = 5.0
	o.sovalyeler[1].v = 5.0
	for i in 6:
		o._process(DT)
	_dogrula("14 m'den uzaktaki gayzer olay uretmedi", sayac.get("gayzer_puskurdu", 0) == 0)

	# donuk karede olay tekrar etmez
	o = _taze()
	d = o.denge
	s = o.sovalyeler[0]
	s.v = 5.0
	s.isi = 100.0
	s.tutustu = true
	s.tutusma_kalan = d.tutusma_suresi
	o._process(DT)
	var ilk: int = o.kare_olaylari.size()
	o._process(DT)                       # duraksama: donuk kare
	_dogrula("tutustu: ilk karede olay var, donuk karede kare_olaylari bos", ilk >= 1 and o.kare_olaylari.is_empty(),
			"%d / %d" % [ilk, o.kare_olaylari.size()])


func _calis() -> void:
	# ------------------------------------------------------------------
	print("1) Geri sayim ve tur basi sinyalleri")
	var o := _oyun()
	o.sahte_kollar = [0, 1]          # gelistirici 2 kolla deniyor
	_kos(o, 3.1)
	_dogrula("geri_sayim_degisti 3 kez (3,2,1)", sayac.get("geri_sayim_degisti", 0) == 3,
			str(sayac.get("geri_sayim_degisti", 0)))
	_dogrula("tur_basladi 1 kez", sayac.get("tur_basladi", 0) == 1)
	_dogrula("durum oyun", o.durum == "oyun")

	# ------------------------------------------------------------------
	print("2) Duraklatma: dort oyuncudan herhangi biri, yalniz oyun sirasinda")
	for i in 4:
		_bas(o, i, "options")
		_kos(o, DT)
		_dogrula("oyuncu %d Options -> duraklatildi=%s" % [i, i % 2 == 0], o.duraklatildi == (i % 2 == 0))
	_dogrula("duraklatildi_degisti 4 kez", sayac.get("duraklatildi_degisti", 0) == 4)
	var z0: float = o.zaman
	o.duraklat(true)
	_kos(o, 0.5)
	_dogrula("duraklatilmisken zaman ilerlemez", is_equal_approx(o.zaman, z0))
	o.duraklat(false)
	var o2 := _oyun()
	_bas(o2, 3, "options")
	_kos(o2, DT)
	_dogrula("geri sayimda Options duraklatmaz", not o2.duraklatildi)

	# ------------------------------------------------------------------
	print("3) Kol kopmasi: yalnizca tur basinda bagli olan kol")
	_dogrula("izlenen kollar = tur basinda bagli olanlar [0,1]", o._izlenen_kollar == [0, 1],
			str(o._izlenen_kollar))
	_kos(o, 0.2)
	_dogrula("hic bagli olmayan kol (2,3) duraklatmaz", not o.duraklatildi)
	o.sahte_kollar = [1]
	_kos(o, DT)
	_dogrula("bagli kol 0 kopunca duraklar", o.duraklatildi)
	_bas(o, 1, "options")
	_kos(o, DT)
	_kos(o, 0.2)
	_dogrula("diger kolla devam edilebilir (kopuk kol ayni kopmayla tekrar durdurmaz)", not o.duraklatildi)
	o.sahte_kollar = [0, 1]
	_kos(o, DT)
	o.sahte_kollar = [0]
	_kos(o, DT)
	_dogrula("geri takilip yeniden kopunca yine duraklar", o.duraklatildi)
	o.duraklat(false)
	o2.girdiler[3]._yeni.clear()      # sahte girdide basis kendiliginden silinmez
	o2.sahte_kollar = []
	_kos(o2, 3.5)
	_dogrula("hic kol yokken (klavye) oyun duraklamaz", not o2.duraklatildi and o2.durum == "oyun")

	# ------------------------------------------------------------------
	print("4) Titresim: tutusma kesik kesik, sovalye ve ruh; kurtarinca kesilir")
	var o3 := _oyun()
	o3.sahte_kollar = [0, 1, 2, 3]
	_oyuna_gec(o3)
	var s: Sovalye = o3.sovalyeler[0]
	var r: Ruh = o3.ruhlar[0]
	s.v = 5.0
	r.v = 5.0
	r.u = s.u
	o3.lav_v = -30.0
	o3.sovalyeler[1].v = 9.0          # kirmizi lavdan uzakta kalsin, lavi da one cekmesin
	o3.ruhlar[1].v = 9.0
	s.isi = 100.0
	s.tutustu = true
	s.tutusma_kalan = o3.denge.tutusma_suresi
	var acik_kare := 0
	var kapali_kare := 0
	var gecis := 0
	var onceki := ""
	var ruh_da := true
	for i in 120:                     # 2 sn
		o3._process(DT)
		var ist: Array = o3.titresim.son_istek.get(0, [0.0, 0.0, "yok"])
		var ist_r: Array = o3.titresim.son_istek.get(1, [0.0, 0.0, "yok"])
		if ist[2] != ist_r[2]:
			ruh_da = false
		if ist[2] == "tutusma":
			acik_kare += 1
		elif ist[2] == "tutusma_ara":
			kapali_kare += 1
		if ist[2] != onceki:
			gecis += 1
			onceki = ist[2]
	_dogrula("tutusmada acik ve kapali araliklar var", acik_kare > 20 and kapali_kare > 20,
			"acik %d kare, kapali %d kare / 120" % [acik_kare, kapali_kare])
	_dogrula("~0,15 sn'de bir degisiyor (2 sn'de ~13 gecis)", gecis >= 10 and gecis <= 16, "%d gecis" % gecis)
	_dogrula("ruh kolu da ayni titresimi aliyor", ruh_da)
	var g0: KayitliGirdi = o3.girdiler[0]
	var g1: KayitliGirdi = o3.girdiler[1]
	var guclu := g0.titresimler.filter(func(x): return x[1] >= 0.99).size()
	_dogrula("sovalye koluna guclu titresim gitti", guclu >= 5, "%d istek" % guclu)
	_dogrula("ruh koluna guclu titresim gitti", g1.titresimler.filter(func(x): return x[1] >= 0.99).size() >= 5)
	var durdur_once := g0.durdurma
	var tit_once := [g0.titresimler.size(), g1.titresimler.size()]
	_bas(o3, 1, "a")                  # ruh odunu kurtarir
	_kos(o3, DT * 2)
	_dogrula("kurtarildi", not s.tutustu and sayac.get("odun_kurtarildi", 0) == 1)
	_dogrula("kurtarilinca tutusma titresimi kesildi",
			not o3.titresim.son_istek.has(0) and not o3.titresim.son_istek.has(1),
			"durdurma %d -> %d" % [durdur_once, g0.durdurma])

	# kurtarma: iki kola cift kisa vurus (0,09 sn), arada ara
	_kos(o3, 0.3)
	for kol in [0, 1]:
		var gk: KayitliGirdi = o3.girdiler[kol]
		var vurus := gk.titresimler.slice(tit_once[kol]).filter(
				func(x): return absf(x[0] - 0.5) < 0.001 and absf(x[1] - 0.8) < 0.001 and absf(x[2] - 0.09) < 0.001)
		_dogrula("kurtarma: kol %d cift vurus (0.5, 0.8, 0.09) x2" % kol, vurus.size() == 2, str(gk.titresimler.slice(-4)))

	print("5) Titresim: lav yakinken sovalye, mesafe azaldikca artar")
	o3.zaman = maxf(o3.zaman, o3.denge.lav_gecikmesi)
	s.isi = 0.0
	var gucler := []
	for uz in [11.0, 8.0, 4.0, 1.5]:
		o3.lav_v = s.v - uz
		o3._process(DT)
		var ist: Array = o3.titresim.son_istek.get(0, [0.0, 0.0, "yok"])
		gucler.append(ist[0])
		_dogrula("lav %.1f m: kaynak lav" % uz, ist[2] == "lav", str(ist))
	_dogrula("mesafe azaldikca guc artiyor", gucler[0] < gucler[1] and gucler[1] < gucler[2] and gucler[2] < gucler[3],
			str(gucler))
	_dogrula("lav titresimi ruha gitmiyor", not o3.titresim.son_istek.has(1))
	o3.lav_v = s.v - 13.0
	o3._process(DT)
	_dogrula("12 m'den uzakta lav titresimi yok", not o3.titresim.son_istek.has(0))

	print("6) Titresim: duraklatilmis oyun ve yanan takim titremez")
	o3.lav_v = s.v - 3.0
	o3.duraklat(true)
	o3._process(DT)
	var hepsi_kapali := true
	for i in 4:
		if o3.girdiler[i].titresim_acik:
			hepsi_kapali = false
	_dogrula("duraklatinca dort kolun titresimi kapali", hepsi_kapali and o3.titresim.son_istek.is_empty())
	var sayi := g0.titresimler.size()
	g0.titret(1.0, 1.0, 1.0)
	_dogrula("kapaliyken gelen titresim istegi kola gitmiyor", g0.titresimler.size() == sayi)
	o3.duraklat(false)
	_kos(o3, 0.3)
	_dogrula("devam edince lav titresimi geri geldi", o3.titresim.son_istek.has(0))
	var ol0: Array = o3.girdiler[0].titresimler.duplicate()
	var ol1: Array = o3.girdiler[1].titresimler.duplicate()
	o3.lav_v = s.v + 0.5               # mavi lavda yanar
	o3._process(DT)
	var yeni0: Array = o3.girdiler[0].titresimler.slice(ol0.size())
	var yeni1: Array = o3.girdiler[1].titresimler.slice(ol1.size())
	_dogrula("lavda yanma: iki kola da (1.0, 1.0, 0.3) olum vurusu gitti",
			yeni0.any(func(x): return absf(x[0] - 1.0) < 0.001 and absf(x[1] - 1.0) < 0.001 and absf(x[2] - 0.3) < 0.001) \
			and yeni1.any(func(x): return absf(x[0] - 1.0) < 0.001 and absf(x[1] - 1.0) < 0.001 and absf(x[2] - 0.3) < 0.001), "%s / %s" % [str(yeni0), str(yeni1)])
	_kos(o3, 0.35)
	_dogrula("mavi yandi", s.yandi and sayac.get("takim_yandi", 0) == 1)
	_dogrula("olum vurusu bitince iki kol titresim_acik false ve istek yok",
			not o3.girdiler[0].titresim_acik and not o3.girdiler[1].titresim_acik
			and not o3.titresim.son_istek.has(0) and not o3.titresim.son_istek.has(1))
	_dogrula("yanan takimin iki kolu da kapali",
			not o3.girdiler[0].titresim_acik and not o3.girdiler[1].titresim_acik)
	_dogrula("rakip takimin kollari acik", o3.girdiler[2].titresim_acik and o3.girdiler[3].titresim_acik)

	# ------------------------------------------------------------------
	print("7) Kisa duraksama (hit-stop)")
	var o4 := _oyun()
	_oyuna_gec(o4)
	var s4: Sovalye = o4.sovalyeler[1]
	s4.v = 5.0
	o4.ruhlar[1].v = 5.0
	s4.isi = 99.9
	s4.tutusma_kalan = 0.0
	# kizgin zeminde duruyormus gibi: bir kare isit
	s4.isi = 100.0
	s4.tutustu = true
	s4.tutusma_kalan = o4.denge.tutusma_suresi
	o4._process(DT)
	_dogrula("tutusma duraksama baslatti", o4.duraksiyor())
	var zt: float = o4.zaman
	var tk: float = s4.tutusma_kalan
	var kare := 0
	while o4.duraksiyor() and kare < 60:
		o4._process(DT)
		kare += 1
	_dogrula("duraksamada zaman ve tutusma sayaci durdu",
			is_equal_approx(o4.zaman, zt) and is_equal_approx(s4.tutusma_kalan, tk))
	_dogrula("~0,1 sn surdu (6 kare)", kare >= 5 and kare <= 7, "%d kare" % kare)
	o4._process(DT)
	_dogrula("sonra kendiliginden devam etti", o4.zaman > zt)
	o4.duraksat(0.1)
	o4.duraklat(true)
	_dogrula("duraklatma duraksamayi iptal eder", not o4.duraksiyor())
	o4.duraksat(0.1)
	_dogrula("duraklatilmisken duraksama baslamaz", not o4.duraksiyor())
	o4.duraklat(false)
	o4.lav_v = o4.sovalyeler[0].v + 0.5
	o4._process(DT)
	_dogrula("takim lavda yaninca duraksama", o4.duraksiyor())

	# ------------------------------------------------------------------
	print("8) Ses sinyalleri")
	_sifirla_sayac()
	var o5 := _oyun()
	_oyuna_gec(o5)
	var s5: Sovalye = o5.sovalyeler[0]
	var r5: Ruh = o5.ruhlar[0]
	o5.lav_v = -60.0
	_bas(o5, 0, "a")
	_kos(o5, DT)
	_dogrula("sicradi", sayac.get("sicradi", 0) == 1)
	_kos(o5, 1.0)
	_dogrula("indi", sayac.get("indi", 0) == 1)
	_bas(o5, 0, "b")
	_kos(o5, DT)
	_dogrula("atildi", sayac.get("atildi", 0) == 1)
	_dogrula("atilma isitti -> odun_isi_degisti", sayac.get("odun_isi_degisti", 0) >= 1)
	_kos(o5, 1.5)
	# ruh alev duvarini (v=12, u=-2) sondurur
	s5.v = 10.0
	s5.u = o5.parkur.serit_u[0] + 3.0
	r5.v = 12.0
	r5.u = o5.parkur.serit_u[0] - 2.0
	r5.enerji = o5.denge.enerji_ust_siniri
	_bas(o5, 1, "a")
	_kos(o5, DT)
	_dogrula("sondurdu", sayac.get("sondurdu", 0) == 1)
	r5.enerji = 0.0
	_bas(o5, 1, "a")
	_kos(o5, DT)
	_dogrula("enerji_yetersiz (Carpi, enerji < sondurme)", sayac.get("enerji_yetersiz", 0) == 1)
	r5.enerji = 50.0
	_bas(o5, 1, "b")
	_kos(o5, DT)
	_dogrula("Kare, enerji 50: ruzgar_hazir_degil 1, enerji_yetersiz hala 1",
			sayac.get("ruzgar_hazir_degil", 0) == 1 and sayac.get("enerji_yetersiz", 0) == 1,
			"%d / %d" % [sayac.get("ruzgar_hazir_degil", 0), sayac.get("enerji_yetersiz", 0)])
	r5.enerji = o5.denge.enerji_ust_siniri
	_bas(o5, 1, "b")
	_kos(o5, DT)
	_dogrula("ruzgar_verdi", sayac.get("ruzgar_verdi", 0) == 1)
	# odun tutusur, kurtarilmaz: yanar, diz coker, yeni odun
	s5.isi = 100.0
	s5.tutustu = true
	s5.tutusma_kalan = 0.05
	r5.u = s5.u + 10.0
	_kos(o5, 0.3)
	_dogrula("odun_tutustu", sayac.get("odun_tutustu", 0) == 1)
	_dogrula("odun_yandi", sayac.get("odun_yandi", 0) == 1)
	_dogrula("odun_kurtarildi yok", sayac.get("odun_kurtarildi", 0) == 0)
	_kos(o5, o5.denge.yeni_odun_beklemesi + 0.2)
	_dogrula("yeni_odun", sayac.get("yeni_odun", 0) == 1)
	# sunak ve bitis (sunaktan once isi 60: gecince 0 olmali; onceden 0 kurulu oldugu icin hicbir sey dogrulamiyordu)
	s5.isi = 60.0
	s5.u = o5.parkur.serit_u[0]
	s5.v = 79.8
	r5.u = s5.u
	r5.v = s5.v
	o5.girdiler[0]._yon = Vector2(0.0, -1.0)
	_kos(o5, 0.2)
	_dogrula("sunak_yandi(0, 0)", sayac.get("sunak_yandi", 0) == 1 and son_arg.get("sunak_yandi", []) == [0, 0],
			str(son_arg.get("sunak_yandi", [])))
	_dogrula("sunaktan gecince odun isisi sifirlandi (60 -> 0)", s5.isi == 0.0, "isi=%.1f" % s5.isi)
	s5.v = 239.8
	r5.v = s5.v
	_kos(o5, 0.2)
	_dogrula("takim_bitirdi(0, 1)", sayac.get("takim_bitirdi", 0) == 1 and son_arg.get("takim_bitirdi", []) == [0, 1],
			str(son_arg.get("takim_bitirdi", [])))
	o5.lav_v = o5.sovalyeler[1].v + 0.5
	_kos(o5, 0.3)
	_dogrula("takim_yandi(1)", sayac.get("takim_yandi", 0) == 1 and son_arg.get("takim_yandi", []) == [1])
	_dogrula("tur_bitti(puanlar)", sayac.get("tur_bitti", 0) == 1 and son_arg.get("tur_bitti", [[]])[0] == o5.puan,
			str(son_arg.get("tur_bitti", [])))
	_dogrula("puanlar: bitiren 5, yanan 0 (plan 2.7)", o5.puan == [5, 0], str(o5.puan))
	var sayi_once: int = sayac.get("sondurdu", 0) + sayac.get("odun_isi_degisti", 0)
	_kos(o5, 0.5)
	_dogrula("tur bittikten sonra olay sinyali yok",
			sayac.get("sondurdu", 0) + sayac.get("odun_isi_degisti", 0) == sayi_once)

	# ------------------------------------------------------------------
	print("8b) Sonuc kenar durumlari (Denetim #01 karar 7: beraberlik 5-5 / 1-1)")
	_sifirla_sayac()
	var ok1 := _oyun()
	_oyuna_gec(ok1)
	ok1.lav_v = -60.0
	for t in 2:
		ok1.sovalyeler[t].v = 239.9
		ok1.sovalyeler[t].onceki_v = 239.9
		ok1.sovalyeler[t].u = ok1.parkur.serit_u[t]
		ok1.ruhlar[t].v = 239.9
		ok1.ruhlar[t].u = ok1.parkur.serit_u[t]
		ok1.girdiler[t * 2]._yon = Vector2(0.0, -1.0)
	_kos(ok1, 0.2)
	_dogrula("ayni karede bitis: sonuc ekrani acildi", ok1.durum == "sonuc", ok1.durum)
	_dogrula("ayni karede bitis: puan [5, 5]", ok1.puan == [5, 5], str(ok1.puan))
	_dogrula("ayni karede bitis: metin", ok1.sonuc_metni == "Iki takim ayni anda vardi", ok1.sonuc_metni)
	_dogrula("takim_bitirdi iki kez, ikisi de sira 1",
			sayac.get("takim_bitirdi", 0) == 2 and tum_arg.get("takim_bitirdi", []).has([0, 1])
			and tum_arg.get("takim_bitirdi", []).has([1, 1]), str(tum_arg.get("takim_bitirdi", [])))
	# 0,1 sn farkla bitis (0,5 m = 0,1 sn): once biten 5, sonraki 2; takas edilince tersi
	for once in [0, 1]:
		var ob := _oyun()
		_oyuna_gec(ob)
		ob.lav_v = -60.0
		for t in 2:
			var v0 := 239.9 if t == once else 239.4
			ob.sovalyeler[t].v = v0
			ob.sovalyeler[t].onceki_v = v0
			ob.sovalyeler[t].u = ob.parkur.serit_u[t]
			ob.ruhlar[t].v = v0
			ob.ruhlar[t].u = ob.parkur.serit_u[t]
			ob.girdiler[t * 2]._yon = Vector2(0.0, -1.0)
		_kos(ob, 0.4)
		var beklenen := [5, 2] if once == 0 else [2, 5]
		_dogrula("%s 0,1 sn once biterse puan %s" % ["mavi" if once == 0 else "kirmizi", str(beklenen)],
				ob.durum == "sonuc" and ob.puan == beklenen, "%s %s" % [ob.durum, str(ob.puan)])
	var ok2 := _oyun()
	_oyuna_gec(ok2)
	for t in 2:
		ok2.sovalyeler[t].v = 50.0
		ok2.sovalyeler[t].onceki_v = 50.0
		ok2.sovalyeler[t].u = ok2.parkur.serit_u[t]
	ok2.lav_v = 60.0
	_kos(ok2, 0.2)
	_dogrula("ayni yerde yanis: sonuc ekrani acildi", ok2.durum == "sonuc", ok2.durum)
	_dogrula("ayni yerde yanis: puan [1, 1]", ok2.puan == [1, 1], str(ok2.puan))
	for once in [0, 1]:
		var oy := _oyun()
		_oyuna_gec(oy)
		oy.sovalyeler[once].v = 52.0
		oy.sovalyeler[once].onceki_v = 52.0
		oy.sovalyeler[1 - once].v = 50.0
		oy.sovalyeler[1 - once].onceki_v = 50.0
		for t in 2:
			oy.sovalyeler[t].u = oy.parkur.serit_u[t]
		oy.lav_v = 60.0
		_kos(oy, 0.2)
		var bek := [1, 0] if once == 0 else [0, 1]
		_dogrula("%s 2 m onde yanarsa puan %s" % ["mavi" if once == 0 else "kirmizi", str(bek)],
				oy.durum == "sonuc" and oy.puan == bek, str(oy.puan))

	# ------------------------------------------------------------------
	print("9) Tetik olaylari (plan 2.8.1): kare_olaylari + sinyal + duraksama + sarsinti")
	_olay_testleri()

	# ------------------------------------------------------------------
	print("10) Tek ekran kamerasi: iki sovalye ve ruhlari kadrajda, olabildigince yakin")
	var o8 := _oyun()
	_oyuna_gec(o8)
	o8.duraklat(true)                  # simulasyon dursun, kamera calisir
	var alan: Rect2 = o8.TEK_ALAN
	var ekran := Rect2(0, 0, 1920, 1080)
	# [ad, mavi v, kirmizi v, mavi ruh (du, dv), kirmizi ruh (du, dv)]
	var kameralar := [
		["ayni hiza v=40", 40.0, 40.0, Vector2(-0.8, -1.5), Vector2(-0.8, -1.5)],
		["mavi 12 m onde", 52.0, 40.0, Vector2(-0.8, -1.5), Vector2(-0.8, -1.5)],
		["mavi 24 m onde (lav siniri)", 64.0, 40.0, Vector2(-0.8, -1.5), Vector2(-0.8, -1.5)],
		["ruh sinirda: mavi ruh 12 m onde", 40.0, 40.0, Vector2(0.0, 12.0), Vector2(-0.8, -1.5)],
		["ruh sinirda: mavi ruh 12 m disari yana", 40.0, 40.0, Vector2(-12.0, 0.0), Vector2(-0.8, -1.5)],
		["ruh sinirda: kirmizi ruh 12 m geride", 40.0, 40.0, Vector2(-0.8, -1.5), Vector2(0.0, -12.0)],
		["ruh sinirda: kirmizi ruh 12 m disari yana", 40.0, 40.0, Vector2(-0.8, -1.5), Vector2(12.0, 0.0)],
		["en kotu: 24 m fark + ondeki ruh 12 m onde", 64.0, 40.0, Vector2(0.0, 12.0), Vector2(0.0, -12.0)],
	]
	var olcekler := {}
	for kk in kameralar:
		var ruh_fark := [kk[3], kk[4]]
		for t in 2:
			o8.sovalyeler[t].u = o8.parkur.serit_u[t]
			o8.sovalyeler[t].v = kk[1 + t]
			var rf: Vector2 = ruh_fark[t]
			o8.ruhlar[t].u = o8.sovalyeler[t].u + rf.x
			o8.ruhlar[t].v = o8.sovalyeler[t].v + rf.y
		o8.lav_v = minf(kk[1], kk[2]) - 12.0
		_kos(o8, 3.0)
		var ek := "olcek %.1f" % o8.olcek
		var iyi := true
		var alanda := true
		for t in 2:
			var sk: Sovalye = o8.sovalyeler[t]
			var rk: Ruh = o8.ruhlar[t]
			var noktalar := [["s%d ayak" % t, sk.u, sk.v, 0.0], ["s%d bas" % t, sk.u, sk.v, 2.5],
					["r%d alt" % t, rk.u, rk.v, rk.z - 1.0], ["r%d ust" % t, rk.u, rk.v, rk.z + 0.8]]
			for n in noktalar:
				var p: Vector2 = o8._izdusum(n[1], n[2], n[3]) * o8.olcek - o8.kam_px
				if not ekran.has_point(p):
					iyi = false
					ek += "  %s EKRAN DISI %s" % [n[0], str(p.round())]
				elif not alan.has_point(p):
					alanda = false
					ek += "  %s gosterge bandinda %s" % [n[0], str(p.round())]
		olcekler[kk[0]] = o8.olcek
		_dogrula(kk[0] + ": dort karakter ekranda", iyi, ek)
		_dogrula(kk[0] + ": gostergelerin altinda kalmiyor", alanda, ek)
	_dogrula("ayni hizada en yakin olcek (%.0f)" % o8.denge.kamera_yakin,
			absf(olcekler["ayni hiza v=40"] - o8.denge.kamera_yakin) < 0.5, "%.1f" % olcekler["ayni hiza v=40"])
	_dogrula("fark acildikca uzaklasir: 0 > 12 > 24 m",
			olcekler["ayni hiza v=40"] > olcekler["mavi 12 m onde"] and olcekler["mavi 12 m onde"] > olcekler["mavi 24 m onde (lav siniri)"],
			"%.1f / %.1f / %.1f" % [olcekler["ayni hiza v=40"], olcekler["mavi 12 m onde"], olcekler["mavi 24 m onde (lav siniri)"]])
	# ondeki sovalyenin onunde ~2 engel: 12 m ilerideki serit ortasi ekranda
	var on: Sovalye = o8.sovalyeler[0]
	o8.sovalyeler[0].v = 40.0
	o8.ruhlar[0].u = on.u - 0.8
	o8.ruhlar[0].v = 38.5
	o8.ruhlar[1].u = o8.sovalyeler[1].u - 0.8
	o8.ruhlar[1].v = 38.5
	_kos(o8, 3.0)
	var ileri_px: Vector2 = o8._izdusum(on.u, on.v + o8.denge.kamera_ileri, 0.0) * o8.olcek - o8.kam_px
	_dogrula("sovalyenin %.0f m onundeki yol kadrajda" % o8.denge.kamera_ileri, alan.has_point(ileri_px), str(ileri_px.round()))
	# lav yakin: kadraja girer
	o8.zaman = o8.denge.lav_gecikmesi + 1.0
	o8.lav_v = 34.0
	_kos(o8, 3.0)
	var lav_ekran: Vector2 = o8._izdusum(o8.sovalyeler[1].u, o8.lav_v, 0.0) * o8.olcek - o8.kam_px
	_dogrula("lav 6 m gerideyken kadrajda", ekran.has_point(lav_ekran), "%s olcek %.1f" % [str(lav_ekran.round()), o8.olcek])

	print("11) Tek ekran kamerasi: ani ziplama ve titreme yok")
	# fark 0'dan 24 m'ye 8 m/sn ile acilir (atilma hizinda), sonra kapanir; her kare olculur
	o8.zaman = 0.0
	o8.lav_v = 0.0
	for t in 2:
		o8.sovalyeler[t].v = 40.0
		o8.ruhlar[t].v = 38.5
	_kos(o8, 3.0)
	var en_buyuk_olcek_adimi := 0.0
	var en_buyuk_kayma := 0.0
	var disari := 0
	var onceki_ol: float = o8.olcek
	var arka: Sovalye = o8.sovalyeler[1]          # dunyada duran sovalye: ekrandaki kaymasi yalnizca kameradan
	var onceki_kp: Vector2 = o8._izdusum(arka.u, arka.v, 0.0) * o8.olcek - o8.kam_px
	for i in 360:                       # 6 sn: 3 sn acilir, 3 sn kapanir
		var fark := 24.0 * (float(i) / 180.0 if i < 180 else float(360 - i) / 180.0)
		o8.sovalyeler[0].v = 40.0 + fark
		o8.ruhlar[0].v = 38.5 + fark
		o8._process(DT)
		en_buyuk_olcek_adimi = maxf(en_buyuk_olcek_adimi, absf(o8.olcek - onceki_ol))
		var arka_px: Vector2 = o8._izdusum(arka.u, arka.v, 0.0) * o8.olcek - o8.kam_px
		en_buyuk_kayma = maxf(en_buyuk_kayma, arka_px.distance_to(onceki_kp))
		onceki_ol = o8.olcek
		onceki_kp = arka_px
		for t in 2:
			var sk: Sovalye = o8.sovalyeler[t]
			for z in [0.0, 2.5]:
				if not ekran.has_point(o8._izdusum(sk.u, sk.v, z) * o8.olcek - o8.kam_px):
					disari += 1
	_dogrula("fark acilip kapanirken sovalyeler hic ekran disina cikmadi", disari == 0, "%d nokta-kare" % disari)
	_dogrula("olcek kare basina en cok %.2f px/birim degisti (< 1,5)" % en_buyuk_olcek_adimi, en_buyuk_olcek_adimi < 1.5)
	_dogrula("duran sovalye ekranda kare basina en cok %.1f px kaydi (< 12; ani ziplama yok)" % en_buyuk_kayma, en_buyuk_kayma < 12.0)
	# titreme: simulasyon akarken (ruh suzulurken, sovalye serit icinde hafif kayarken) olcek sabit
	o8.duraklat(false)
	for t in 2:
		o8.sovalyeler[t].v = 30.0 + (12.0 if t == 0 else 0.0)   # 12 m fark: olcek sinirda degil (v=60 koprudur, coker)
		o8.ruhlar[t].v = o8.sovalyeler[t].v - 1.5
	o8.lav_v = 0.0
	o8.zaman = 0.0
	_kos(o8, 3.0)
	var ol_min: float = o8.olcek
	var ol_max: float = o8.olcek
	for i in 180:
		o8.sovalyeler[0].u = o8.parkur.serit_u[0] + sin(i * 0.2) * 0.4
		o8._process(DT)
		ol_min = minf(ol_min, o8.olcek)
		ol_max = maxf(ol_max, o8.olcek)
	_dogrula("ruh suzulurken ve sovalye 0,4 m kayarken olcek sabit (titreme yok)", ol_max - ol_min < 0.01,
			"%.2f - %.2f" % [ol_min, ol_max])

	print("12) His eklemeleri (13 Aralik): sinyal + kare_olaylari + titresim deseni")
	_his_testleri()

	print("")
	if hata == 0:
		print("TUM TESTLER GECTI")
	else:
		print("%d TEST BASARISIZ" % hata)
	# sahneleri kaldirip bir kare bekle (yarim kalan atlas cizimleri temizlensin), sonra cik
	for c in root.get_children():
		c.queue_free()
	await process_frame
	await process_frame
	quit(0 if hata == 0 else 1)

# His eklemeleri (13 Aralik, Emre karari): sahne uzerinden sinyal, kare_olaylari ve titresim deseni.
func _his_testleri() -> void:
	var o := _taze()
	var duvar: Engel = null
	for e in o.parkur.engeller:
		if e.tur == Engel.Tur.ALEV_DUVARI and absf(e.v - 12.0) < 0.1:
			duvar = e
	o.parkur.engeller = [duvar]
	var su: float = o.parkur.serit_u[0]
	var s: Sovalye = o.sovalyeler[0]
	var r: Ruh = o.ruhlar[0]
	s.u = su - 2.0
	s.v = 9.0
	s.onceki_v = 9.0
	r.u = su - 2.0
	r.v = 12.0
	o.girdiler[0]._yon = Vector2(0.0, -1.0)
	_bas(o, 1, "a")
	o._process(DT)
	_dogrula("tam_zamaninda: sinyal tam 1 (mavi)", sayac.get("tam_zamaninda", 0) == 1 and son_arg["tam_zamaninda"] == [0],
			str(sayac.get("tam_zamaninda", 0)))
	_dogrula("tam_zamaninda: kare_olaylari'nda kayit", o.kare_olaylari.any(func(x): return x["ad"] == "tam_zamaninda" and x["takim"] == 0),
			str(o.kare_olaylari))
	_dogrula("tam_zamaninda: ruh koluna desen", str(o.titresim.son_istek.get(1, [])).contains("tam_zamaninda"),
			str(o.titresim.son_istek))
	var geldi := _olay_bekle(o, "buhar_sicramasi", 40)
	_dogrula("buhar_sicramasi: sinyal geldi (mavi)", geldi and son_arg["buhar_sicramasi"] == [0], str(sayac))
	_dogrula("buhar_sicramasi: kare_olaylari'nda kayit", o.kare_olaylari.any(func(x): return x["ad"] == "buhar_sicramasi"),
			str(o.kare_olaylari))
	_dogrula("buhar_sicramasi: sovalye koluna desen", str(o.titresim.son_istek.get(0, [])).contains("buhar"),
			str(o.titresim.son_istek))
	_kos(o, 1.0)
	_dogrula("buhar_sicramasi: tek kez", sayac.get("buhar_sicramasi", 0) == 1, str(sayac.get("buhar_sicramasi", 0)))
	_dogrula("kirmizi takima his olayi gitmedi", tum_arg.get("buhar_sicramasi", []).all(func(a): return a == [0])
			and tum_arg.get("tam_zamaninda", []).all(func(a): return a == [0]))

	var o2 := _taze()
	o2.parkur.engeller = o2.parkur.engeller.filter(func(e): return e.tur == Engel.Tur.ALEV_DUVARI and absf(e.v - 12.0) < 0.1)
	var s2: Sovalye = o2.sovalyeler[0]
	s2.u = o2.parkur.serit_u[0] + 0.3     # duvar u -4..0: kenara 0,3 m
	s2.v = 8.0
	s2.onceki_v = 8.0
	o2.ruhlar[0].v = 6.0                  # ruh duvarin menzilinde degil
	o2.girdiler[0]._yon = Vector2(0.0, -1.0)
	var geldi2 := _olay_bekle(o2, "kil_payi", 120)
	_dogrula("kil_payi: sinyal (0, duvar)", geldi2 and son_arg["kil_payi"] == [0, "duvar"], str(son_arg.get("kil_payi")))
	_dogrula("kil_payi: kare_olaylari'nda tur=duvar",
			o2.kare_olaylari.any(func(x): return x["ad"] == "kil_payi" and x.get("tur", "") == "duvar"), str(o2.kare_olaylari))
	_dogrula("kil_payi: sovalye koluna desen", str(o2.titresim.son_istek.get(0, [])).contains("kil_payi"),
			str(o2.titresim.son_istek))
