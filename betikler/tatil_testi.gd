extends SceneTree

# Vice City Tatili testi (kolsuz, sahne uzerinde, sahte girdiyle). Calistirma:
#   Godot --headless --path . --script res://betikler/tatil_testi.gd
# Not: gercek kolun hissi ve tarayici performansi olculemez; yalnizca kurallar, sinyaller ve sure.

const DT := 1.0 / 60.0
const SINYALLER := ["geri_sayim_degisti", "tur_basladi", "gorev_basladi", "altin_toplandi", "altin_verildi",
		"satin_alindi", "altin_yetmedi", "hediye_verildi", "gorev_tamam", "bolum_tamam", "tur_bitti",
		"duraklatildi_degisti", "maskot_tepki"]

class KayitliGirdi extends Girdi:
	var _bas := {}
	var _yeni := {}
	var y := Vector2.ZERO
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return y
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return v
	func bas(ad: String) -> void:
		_yeni[ad] = true
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true

var hata := 0
var sayac := {}
var kayit: Array = []

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _oyun(tohum := 5) -> Node:
	var o: Node = load("res://sahneler/vice_city_tatili.tscn").instantiate()
	o.denge = load("res://betikler/tatil_denge.tres").duplicate()
	o.tohum = tohum
	root.add_child(o)
	o.set_process(false)
	o.get_node("Karakterler").set_process(false)
	o.get_node("Arayuz/Gosterge").set_process(false)
	# Not: SceneTree _initialize icinde _ready henuz calismaz; girdileri test kurar
	o.girdiler = []
	for i in 4:
		o.girdiler.append(KayitliGirdi.new(i))
	o.tur_sifirla()
	sayac = {}
	kayit = []
	for ad in SINYALLER:
		o.connect(ad, _sinyal.bind(ad))
	return o

func _sinyal(a = null, b = null, c = null) -> void:
	var args := [a, b, c].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	sayac[ad] = sayac.get(ad, 0) + 1
	kayit.append([ad, args])

func _kayitlar(ad: String) -> Array:
	return kayit.filter(func(k): return k[0] == ad).map(func(k): return k[1])

func _kos(o: Node, sure: float) -> void:
	for i in int(round(sure / DT)):
		o._process(DT)

func _oyuna(o: Node) -> void:
	var n := 0
	while o.faz == "giris" and n < 1000:
		o._process(DT)
		n += 1

func _g(o: Node, i: int) -> KayitliGirdi:
	return o.girdiler[i]

# Oyuncuyu (a, b) noktasina isinla (testte hareketten bagimsiz kurallar icin)
func _koy(x, a: float, b: float) -> void:
	x.a = a
	x.b = b

func _initialize() -> void:
	print("== Vice City Tatili testi ==")
	_test_akis()
	_test_altin()
	_test_satin_alma()
	_test_hediye_ve_gorev_sirasi()
	_test_carpisma_ve_alan()
	_test_bitis()
	_test_duraklatma_ve_kol()
	_test_bot()
	print("")
	if hata == 0:
		print("TUM TESTLER GECTI")
	else:
		print("%d TEST BASARISIZ" % hata)
	quit(1 if hata > 0 else 0)

func _test_akis() -> void:
	print("-- giris ve gorev karti")
	var o := _oyun()
	_dogrula("giris fazinda baslar", o.faz == "giris")
	_kos(o, 1.0)
	_dogrula("giriste hareket yok", not o.hareket_serbest())
	_oyuna(o)
	_dogrula("geri sayim 3, 2, 1", _kayitlar("geri_sayim_degisti").map(func(x): return x[0]) == [3, 2, 1])
	_dogrula("tur_basladi bir kez", sayac.get("tur_basladi", 0) == 1)
	var gb := _kayitlar("gorev_basladi")
	_dogrula("iki takima 1. gorev (cicek)", gb.size() == 2 and gb[0][1] == 1 and gb[1][1] == 1)
	_dogrula("oyun fazi ve sure siniri yok", o.faz == "oyun")
	o.queue_free()

func _test_altin() -> void:
	print("-- altin toplama ve aktarma")
	var o := _oyun()
	_oyuna(o)
	var d: TatilDenge = o.denge
	var aktif = o.altinlar.filter(func(k): return k["aktif"])
	_dogrula("haritada %d altin" % d.altin_sayisi, aktif.size() == d.altin_sayisi)
	var r: TatilRuh = o.ruhlar[0]
	var s: TatilSovalye = o.sovalyeler[0]
	_koy(s, -10.0, 10.0)   # sovalye uzakta, aktarma olmasin
	var k: Dictionary = aktif[0]
	_koy(r, k["a"], k["b"])
	o._process(DT)
	_dogrula("ruh dokununca altin alinir", r.tasinan == 1 and sayac.get("altin_toplandi", 0) == 1)
	_dogrula("alinan altin kaybolur", not k["aktif"])
	_kos(o, d.altin_yeniden + 0.1)
	_dogrula("altin yeniden cikar", k["aktif"])
	# en cok ruh_tasima
	r.tasinan = d.ruh_tasima
	var k2: Dictionary = o.altinlar.filter(func(x): return x["aktif"])[0]
	_koy(r, k2["a"], k2["b"])
	o._process(DT)
	_dogrula("ruh en cok %d altin tasir" % d.ruh_tasima, r.tasinan == d.ruh_tasima and k2["aktif"])
	# rakibin ruhu ayni altini alabilir, ama mavi sovalyeye vermez
	_koy(r, s.a + d.aktarma_menzili * 0.5, s.b)
	o._process(DT)
	_dogrula("sovalyeye yakin ruh altini aktarir", r.tasinan == 0 and s.altin == d.ruh_tasima)
	var av := _kayitlar("altin_verildi")
	_dogrula("altin_verildi(takim, adet)", av.size() == 1 and av[0] == [0, d.ruh_tasima])
	var s2: TatilSovalye = o.sovalyeler[1]
	_dogrula("rakip sovalyeye altin gecmez", s2.altin == 0)
	o.queue_free()

func _test_satin_alma() -> void:
	print("-- satin alma")
	var o := _oyun()
	_oyuna(o)
	var d: TatilDenge = o.denge
	var s: TatilSovalye = o.sovalyeler[0]
	_koy(o.ruhlar[0], 12.0, 10.0)
	var on: Vector2 = o.dukkan_onu(0)
	_koy(s, on.x, on.y)
	s.altin = d.cicek_fiyati - 1
	_g(o, 0).bas("a")
	o._process(DT)
	var ay := _kayitlar("altin_yetmedi")
	_dogrula("altin yetmezse altin_yetmedi", ay.size() == 1 and ay[0] == [0, "cicek"])
	_dogrula("altin yetmezse altin harcanmaz", s.altin == d.cicek_fiyati - 1 and s.hediye == "")
	_dogrula("Kanzi kizar (red)", o.maskot_durumu(0) == "red")
	# yanlis dukkan: kolyeciden cicek gorevinde alinamaz
	var on2: Vector2 = o.dukkan_onu(1)
	_koy(s, on2.x, on2.y)
	s.altin = 99
	_g(o, 0).bas("a")
	o._process(DT)
	_dogrula("gorev sirasi: once cicek (kolye alinmaz)", s.hediye == "" and s.altin == 99)
	_koy(s, on.x, on.y)
	s.altin = d.cicek_fiyati + 1
	_g(o, 0).bas("a")
	o._process(DT)
	_dogrula("cicek alinir, fiyat duser", s.hediye == "cicek" and s.altin == 1)
	_dogrula("satin_alindi(0, cicek)", _kayitlar("satin_alindi") == [[0, "cicek"]])
	_dogrula("Kanzi satis tepkisi", o.maskot_durumu(0) == "satis")
	_g(o, 0).bas("a")
	s.altin = 99
	o._process(DT)
	_dogrula("hediye tasirken ikinci kez alinmaz", sayac.get("satin_alindi", 0) == 1)
	# uzaktan alinmaz
	var o2 := _oyun()
	_oyuna(o2)
	var s3: TatilSovalye = o2.sovalyeler[1]
	s3.altin = 99
	_koy(s3, 0.0, 6.0)
	_g(o2, 2).bas("a")
	o2._process(DT)
	_dogrula("tezgahtan uzakta alinmaz", s3.hediye == "")
	o.queue_free()
	o2.queue_free()

func _test_hediye_ve_gorev_sirasi() -> void:
	print("-- hediye verme ve gorev sirasi")
	var o := _oyun()
	_oyuna(o)
	var d: TatilDenge = o.denge
	var s: TatilSovalye = o.sovalyeler[1]
	var r: TatilRuh = o.ruhlar[1]
	s.hediye = "cicek"
	_koy(s, 0.0, 4.0)
	_koy(r, 8.0, 10.0)
	_g(o, 2).bas("a")
	o._process(DT)
	_dogrula("esi uzaktayken verilmez", s.hediye == "cicek" and sayac.get("hediye_verildi", 0) == 0)
	_koy(r, s.a + d.verme_menzili * 0.6, s.b)
	_g(o, 2).bas("a")
	o._process(DT)
	_dogrula("esine yakin Carpi = hediye verildi", _kayitlar("hediye_verildi") == [[1, "cicek"]])
	_dogrula("gorev_tamam(1, 1) ve 2. gorev basladi", _kayitlar("gorev_tamam") == [[1, 1]]
			and _kayitlar("gorev_basladi").has([1, 2]))
	_dogrula("ruh sevinir", r.sevinc_kalan > 0.0)
	_dogrula("siradaki urun kolye", s.urun() == "kolye")
	s.hediye = "kolye"
	_g(o, 2).bas("a")
	o._process(DT)
	_dogrula("kolye verilince takim bitti", s.bitti() and s.gorev == 3)
	_dogrula("bitis suresi kaydedildi", s.bitis_t >= 0.0)
	_dogrula("bir takim bitince bolum bitmez", o.faz == "oyun" and sayac.get("bolum_tamam", 0) == 0)
	o.queue_free()

func _test_carpisma_ve_alan() -> void:
	print("-- carpisma ve alan")
	var o := _oyun()
	_oyuna(o)
	var d: TatilDenge = o.denge
	var s0: TatilSovalye = o.sovalyeler[0]
	var s1: TatilSovalye = o.sovalyeler[1]
	_koy(s0, 0.0, 5.0)
	_koy(s1, 0.0, 5.0)
	_kos(o, 0.2)
	_dogrula("oyuncular arasi carpisma yok", is_equal_approx(s0.a, s1.a) and is_equal_approx(s0.b, s1.b))
	var c: Vector2 = o.dukkan_yeri(0)
	_koy(s0, c.x, c.y + 0.2)
	o._process(DT)
	_dogrula("sovalye tezgahin icine giremez", Vector2(s0.a, s0.b).distance_to(c) >= d.dukkan_carpisma - 0.01)
	_g(o, 0).y = Vector2(0.0, -1.0)
	_koy(s0, 0.0, 0.0)
	_kos(o, 4.0)
	_dogrula("sovalye denize giremez", s0.b >= d.sovalye_alani.position.y - 0.01)
	_g(o, 0).y = Vector2.ZERO
	_g(o, 1).y = Vector2(1.0, 1.0).normalized()
	_kos(o, 6.0)
	var r: TatilRuh = o.ruhlar[0]
	_dogrula("ruh alanin disina cikamaz", d.ruh_alani.grow(0.01).has_point(Vector2(r.a, r.b)))
	o.queue_free()

func _test_bitis() -> void:
	print("-- bolum sonu")
	var o := _oyun()
	_oyuna(o)
	var d: TatilDenge = o.denge
	for t in 2:
		var s: TatilSovalye = o.sovalyeler[t]
		var r: TatilRuh = o.ruhlar[t]
		_koy(r, s.a + 0.5, s.b)
		for gorev in [1, 2]:
			s.hediye = s.urun()
			_g(o, t * 2).bas("a")
			o._process(DT)
	_dogrula("iki takim bitince GOREV TAMAM", o.faz == "tamam" and sayac.get("bolum_tamam", 0) == 1)
	_dogrula("maskotlar sevinir", o.maskot_durumu(0) == "sevinc" and o.maskot_durumu(1) == "sevinc")
	_kos(o, d.tamam_suresi + 0.1)
	_dogrula("sonuc ekrani", o.faz == "sonuc" and sayac.get("tur_bitti", 0) == 1)
	var sonuc: Dictionary = _kayitlar("tur_bitti")[0][0]
	_dogrula("sonucta puan yok", sonuc.get("puan", true) == false)
	_g(o, 1).bas("a")
	o._process(DT)
	_dogrula("hemen Carpi yeniden baslatmaz", o.faz == "sonuc")
	_kos(o, d.yeniden_bekleme + 0.1)
	_g(o, 1).bas("a")
	o._process(DT)
	_dogrula("Carpi turu yeniden baslatir", o.faz == "giris" and o.sovalyeler[0].gorev == 1 and o.sovalyeler[0].altin == 0)
	o.queue_free()

func _test_duraklatma_ve_kol() -> void:
	print("-- duraklatma ve kol kopmasi")
	var o := _oyun()
	o.sahte_kollar = [0, 1, 2, 3]
	_oyuna(o)
	_g(o, 3).bas("options")
	o._process(DT)
	_dogrula("Options duraklatir", o.duraklatildi)
	var s: TatilSovalye = o.sovalyeler[0]
	_g(o, 0).y = Vector2(1.0, 0.0)
	var a0: float = s.a
	_kos(o, 0.5)
	_dogrula("duraklatilmisken kimse kipirdamaz", is_equal_approx(s.a, a0))
	_g(o, 0).bas("options")
	o._process(DT)
	_dogrula("Options devam ettirir", not o.duraklatildi)
	o.sahte_kollar = [0, 1, 3]
	o._process(DT)
	_dogrula("kol kopunca oyun durur", o.duraklatildi)
	_dogrula("duraklatildi_degisti sinyali", sayac.get("duraklatildi_degisti", 0) == 3)
	o.queue_free()

func _test_bot() -> void:
	print("-- bot ile bastan sona")
	var sureler := []
	for tohum in [1, 2, 3, 4, 5, 6]:
		var o := _oyun(tohum)
		o.botlari_kur(tohum)
		var n := 0
		while o.faz != "sonuc" and n < 60 * 240:
			o._process(DT)
			n += 1
		var biten: bool = o.faz == "sonuc"
		var t0: float = o.sovalyeler[0].bitis_t
		var t1: float = o.sovalyeler[1].bitis_t
		sureler.append(maxf(t0, t1))
		_dogrula("tohum %d: bolum sonuna varildi" % tohum, biten, "mavi %.1f sn, kirmizi %.1f sn" % [t0, t1])
		o.queue_free()
	var ort := 0.0
	for x in sureler:
		ort += x
	ort /= sureler.size()
	_dogrula("bot ortalamasi 60 sn alti (kisa mola bolumu; Emre 13 Aralik: fiyat 3 / 3)", ort > 0.0 and ort < 60.0, "%.1f sn" % ort)
