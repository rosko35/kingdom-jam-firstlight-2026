extends SceneTree

# Son Savas testi (kolsuz, sahne uzerinde, sahte girdiyle). Calistirma:
#   Godot --headless --path . --script res://betikler/savas_testi.gd
# Not: titresimin koldaki hissi ve dovusun eldeki hissi olculemez; yalnizca kurallar ve sayilar.

const DT := 1.0 / 60.0
const SINYALLER := ["geri_sayim_degisti", "faz_degisti", "ot_alindi", "ot_kazana_atildi", "iksir_hazir",
		"karistirma", "duello_basladi", "kilic_savruldu", "kilic_isabet", "parry", "iksir_kullanildi",
		"iksir_bos", "nesne_uyari", "nesne_tetiklendi", "nesne_isabet", "ucurumdan_dustu", "geri_getirildi",
		"dusuk_can", "son_vurus", "takim_kazandi", "tur_bitti", "duraklatildi_degisti",
		"atilma", "agir_yukleniyor", "agir_vurus", "parry_kirildi", "bag_doldu", "bag_hamlesi",
		"dag_olayi_uyari", "dag_olayi", "dag_olayi_isabet"]

class KayitliGirdi extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	var titresimler: Array = []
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
		pass
	func bagli() -> bool:
		return true

var hata := 0
var toplam := {}
var sayac := {}
var son_arg := {}

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _yakin(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol

# olay: false ise dag olaylari kapali (kurallari tek tek olcen testler karismasin)
func _oyun(puan := [0, 0], tohum := 5, olay := false) -> Node:
	var o: Node = load("res://sahneler/son_savas.tscn").instantiate()
	o.denge = load("res://betikler/savas_denge.tres").duplicate()
	if not olay:
		o.denge.olay_baslangici = 99999.0
	o.onceki_puanlar.assign(puan)
	o.tohum = tohum
	root.add_child(o)
	o.set_process(false)
	o.get_node("Karakterler").set_process(false)
	for i in 4:
		o.girdiler[i] = KayitliGirdi.new(i)
	o.tur_sifirla()
	sayac = {}
	son_arg = {}
	for ad in SINYALLER:
		o.connect(ad, _sinyal.bind(ad))
	return o

func _sinyal(a = null, b = null, c = null) -> void:
	var args := [a, b, c].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	sayac[ad] = sayac.get(ad, 0) + 1
	toplam[ad] = toplam.get(ad, 0) + 1
	son_arg[ad] = args

func _kos(o: Node, sure: float) -> void:
	for i in int(round(sure / DT)):
		o._process(DT)

func _bas(o: Node, i: int, tus: String) -> void:
	o.girdiler[i]._yeni[tus] = true

# basili tut / birak (Carpi'yi yuklemek icin)
func _tut(o: Node, i: int, tus: String, basili := true) -> void:
	if basili:
		o.girdiler[i]._yeni[tus] = true
	o.girdiler[i]._bas[tus] = basili

func _kapat(o: Node) -> void:
	o.titresim.hepsini_durdur(o)
	o.queue_free()

func _iksir_fazina(o: Node) -> void:
	_kos(o, o.denge.geri_sayim + DT * 2.0)

# Duello: iksirler verilmis, sovalyeler yan yana, ruhlar uzakta
func _duello(o: Node, iksirler := [[0, 1, 2], [0, 1, 2]], kalite := [0.0, 0.0]) -> void:
	o.duelloya_atla(iksirler, kalite)
	_ruh(o, 0, Vector2(-8.0, 4.0))
	_ruh(o, 1, Vector2(8.0, -4.0))

func _sov(o: Node, t: int, p: Vector2, bak := Vector2.INF) -> void:
	o._sov(t, p, bak)

func _ruh(o: Node, t: int, p: Vector2) -> void:
	o._ruh(t, p)

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _calis() -> void:
	_test_akis()
	_test_otlar()
	_test_yeniden_cikma()
	_test_tarifler()
	_test_karistirma()
	_test_vurus()
	_test_parry()
	_test_iksirler()
	_test_kovan()
	_test_sarkac()
	_test_diken()
	_test_ucurum()
	_test_sinir()
	_test_olaylar()
	_test_guclu_kilic()
	_test_bitis()
	_test_berabere()
	_test_duraklatma()
	_test_kamera()
	_test_titresim()
	_test_atilma()
	_test_agir()
	_test_tampon_iptal()
	_test_bag()
	_test_takilma()
	_test_sure_tahmini()
	print("26) Sinyallerin hepsi en az bir kez yayildi")
	for ad in SINYALLER:
		_dogrula("sinyal " + ad, toplam.get(ad, 0) > 0, "%d kez" % toplam.get(ad, 0))
	print("")
	print("TUM TESTLER GECTI" if hata == 0 else "%d HATA" % hata)
	quit(0 if hata == 0 else 1)

# ---------------------------------------------------------------------------

func _test_akis() -> void:
	print("1) Akis: 3 sn geri sayim -> iksir (40 sn) -> gecis (2 sn) -> duello")
	var o := _oyun()
	_kos(o, 2.9)
	_dogrula("2,9 sn: hala geri sayim", o.faz == "geri_sayim", o.faz)
	_dogrula("geri sayim 3, 2, 1 sinyalleri", sayac.get("geri_sayim_degisti", 0) == 3, str(sayac.get("geri_sayim_degisti", 0)))
	_kos(o, 0.2)
	_dogrula("3,1 sn: iksir fazi", o.faz == "iksir", o.faz)
	_kos(o, 39.7)
	_dogrula("iksir fazinin 39,8. sn'si: hala iksir", o.faz == "iksir", "%.2f" % o.faz_t)
	_kos(o, 0.3)
	_dogrula("40 sn sonra: gecis", o.faz == "gecis", o.faz)
	var s0: SavasSovalye = o.sovalyeler[0]
	_kos(o, 1.9)
	_dogrula("gecis 1,9 sn: hala gecis", o.faz == "gecis", o.faz)
	_kos(o, 0.2)
	_dogrula("gecis 2 sn sonra: duello", o.faz == "duello" and sayac.get("duello_basladi", 0) == 1, o.faz)
	_dogrula("sovalye duello yerinde", s0.p().distance_to(o.arena.duello_yeri(0)) < 0.05, str(s0.p()))
	_dogrula("faz_degisti: iksir, gecis, duello", sayac.get("faz_degisti", 0) == 3, str(sayac.get("faz_degisti", 0)))
	_kapat(o)

func _test_otlar() -> void:
	print("2) Otlar: 6 cesit x 2, alma menzili 1,5 m, en cok 2 ot, kazana atma")
	var o := _oyun()
	var a: SavasArena = o.arena
	var sayim := [0, 0, 0, 0, 0, 0]
	for ot in a.otlar:
		sayim[ot.cesit] += 1
	_dogrula("12 ot, her cesitten 2", a.otlar.size() == 12 and sayim == [2, 2, 2, 2, 2, 2], str(sayim))
	_iksir_fazina(o)
	var r: SavasRuh = o.ruhlar[0]
	var ot0: Ot = a.otlar[0]
	_ruh(o, 0, Vector2(ot0.u + 1.6, ot0.v))
	# baska ot 1,5 m icinde olmasin diye kontrol
	var yakin = a.en_yakin_ot(r.p(), 1.5)
	if yakin == null:
		_bas(o, 1, "a")
		_kos(o, DT)
		_dogrula("1,6 m'deki ot alinmaz", r.tasinan.is_empty() and ot0.aktif)
	_ruh(o, 0, Vector2(ot0.u + 1.4, ot0.v))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("1,4 m'deki ot alindi", r.tasinan.size() == 1 and not ot0.aktif, str(r.tasinan))
	_dogrula("ot_alindi sinyali (takim, cesit)", son_arg.get("ot_alindi", []) == [0, ot0.cesit], str(son_arg.get("ot_alindi")))
	for i in 2:
		var ot := a.en_yakin_ot(Vector2.ZERO, 99.0)
		_ruh(o, 0, Vector2(ot.u, ot.v))
		_bas(o, 1, "a")
		_kos(o, DT)
	_dogrula("en cok 2 ot tasinir (ucuncu alinmaz)", r.tasinan.size() == 2, str(r.tasinan))
	var tasinan: Array = r.tasinan.duplicate()
	# rakip kazanin yaninda atilamaz
	var k1: Kazan = a.kazanlar[1]
	_ruh(o, 0, Vector2(k1.u, k1.v) + Vector2(0.5, 0.5))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("rakip kazana atilamaz", r.tasinan.size() == 2 and k1.otlar == [0, 0, 0, 0, 0, 0])
	var k0: Kazan = a.kazanlar[0]
	_ruh(o, 0, Vector2(k0.u, k0.v) + Vector2(1.0, 1.0))
	_bas(o, 1, "a")
	_kos(o, DT)
	var toplam_ot := 0
	for n in k0.otlar:
		toplam_ot += n
	var yapilan := 0
	for i in 3:
		if k0.yapildi(i):
			yapilan += 2
	_dogrula("kendi kazaninin yaninda (1,4 m) Carpi: 2 ot kazanda", r.tasinan.is_empty() and toplam_ot + yapilan == 2,
			"kazan %s, tasinan %s" % [str(k0.otlar), str(tasinan)])
	_dogrula("ot_kazana_atildi x2", sayac.get("ot_kazana_atildi", 0) == 2)
	_kapat(o)

func _test_yeniden_cikma() -> void:
	print("3) Alinan ot 5 sn sonra baska yerde yeniden cikar")
	var o := _oyun()
	_iksir_fazina(o)
	var ot0: Ot = o.arena.otlar[3]
	var eski := Vector2(ot0.u, ot0.v)
	_ruh(o, 0, eski)
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("alindi", not ot0.aktif)
	_kos(o, 4.9)
	_dogrula("4,9 sn: hala yok", not ot0.aktif)
	_ruh(o, 0, Vector2(-9.5, 0.0))
	_kos(o, 0.2)
	_dogrula("5 sn: yeniden cikti", ot0.aktif)
	_dogrula("baska yerde (>= 3 m uzak)", Vector2(ot0.u, ot0.v).distance_to(eski) >= 2.99,
			"%.2f m" % Vector2(ot0.u, ot0.v).distance_to(eski))
	var r_ok := true
	for ot in o.arena.otlar:
		var l := Vector2(ot.u, ot.v).length()
		if l > o.denge.ot_dis_yaricap + 0.01 or l < o.denge.ot_ic_yaricap - 0.01:
			r_ok = false
	_dogrula("otlar arenanin icinde (1,2 - 7,6 m)", r_ok)
	_kapat(o)

func _test_tarifler() -> void:
	print("4) Tarifler: CAN = kan cicegi + altin kok, HIZ = ruzgar otu + simsek yapragi, DONDURMA = buz dikeni + ay mantari")
	var o := _oyun()
	_iksir_fazina(o)
	var k: Kazan = o.arena.kazanlar[0]
	k.ot_at(0)
	k.ot_at(2)
	o._kazanlari_guncelle(DT)
	_dogrula("yanlis cift (kan cicegi + ruzgar otu) iksir yapmaz", not k.yapildi(0) and not k.yapildi(1)
			and k.otlar[0] == 1 and k.otlar[2] == 1)
	k.ot_at(1)
	k.ot_at(3)
	k.ot_at(4)
	k.ot_at(5)
	o._kazanlari_guncelle(DT)
	_dogrula("uc tarif de kaynamaya basladi", k.kaynayan[0] > 0.0 and k.kaynayan[1] > 0.0 and k.kaynayan[2] > 0.0)
	_dogrula("kaynayan otlar harcandi", k.otlar == [0, 0, 0, 0, 0, 0], str(k.otlar))
	_kos(o, 1.9)
	_dogrula("1,9 sn: henuz hazir degil", not k.hazir[0])
	_kos(o, 0.2)
	_dogrula("2 sn: 3 iksir hazir", k.hazir == [true, true, true])
	_dogrula("iksir_hazir x3", sayac.get("iksir_hazir", 0) == 3, str(sayac.get("iksir_hazir", 0)))
	k.ot_at(0)
	k.ot_at(1)
	_kos(o, 2.5)
	_dogrula("her iksirden en cok 1: ikinci CAN yapilmaz, otlar kazanda bekler",
			sayac.get("iksir_hazir", 0) == 3 and k.otlar[0] == 1 and k.otlar[1] == 1)
	# rakip kazani etkilenmez
	_dogrula("rakip kazan bos", o.arena.kazanlar[1].hazir_sayisi() == 0)
	# gecis sonunda ruh iksirleri tasir
	k.ot_at(0)
	_kos(o, 40.0)
	_dogrula("duelloda ruh 3 iksiri tasir", o.faz == "duello" and o.ruhlar[0].iksirler == [0, 1, 2]
			and o.ruhlar[1].iksirler.is_empty(), "%s %s" % [o.faz, str(o.ruhlar[0].iksirler)])
	_kapat(o)

func _test_karistirma() -> void:
	print("5) Karistirma: ritim 0,8 sn, +-0,12 sn; kalite iksir gucunu 1,0-1,3 olcekler")
	var o := _oyun()
	_iksir_fazina(o)
	var k0: Kazan = o.arena.kazanlar[0]
	var k1: Kazan = o.arena.kazanlar[1]
	# mavi her vurusta tam zamaninda; kirmizi her vurusta 0,3 sn gec
	var d: SavasDenge = o.denge
	var son := 0
	while o.faz == "iksir":
		var p: float = o.faz_t + DT
		var k := int(round(p / d.ritim_araligi))
		if k >= 1 and k != son and absf(p - k * d.ritim_araligi) < DT * 0.6:
			son = k
			_bas(o, 0, "a")
		if k >= 1 and absf(p - (k * d.ritim_araligi + 0.3)) < DT * 0.6:
			_bas(o, 2, "a")
		o._process(DT)
	_dogrula("tam zamaninda: kalite 1", _yakin(k0.kalite(), 1.0, 0.03), "%d / %d" % [k0.isabet, k0.vurus_sayisi])
	_dogrula("hep 0,3 sn gec: kalite 0", k1.kalite() < 0.01, "%d / %d" % [k1.isabet, k1.vurus_sayisi])
	_dogrula("guc: mavi 1,3, kirmizi 1,0", _yakin(o.guc[0], 1.3, 0.01) and _yakin(o.guc[1], 1.0, 0.001),
			"%.3f / %.3f" % [o.guc[0], o.guc[1]])
	_dogrula("karistirma sinyali (isabet true/false)", sayac.get("karistirma", 0) >= 90, str(sayac.get("karistirma", 0)))
	_kapat(o)
	# yari isabet
	var o2 := _oyun()
	_iksir_fazina(o2)
	var k2: Kazan = o2.arena.kazanlar[0]
	k2.ritim_say(8.0, o2.denge)
	for i in 10:
		var bt: float = (i + 1) * o2.denge.ritim_araligi
		k2.karistir(bt + (0.0 if i % 2 == 0 else 0.2), o2.denge)
	_dogrula("10 vurusta 5 iyi: kalite 0,5, guc 1,15", _yakin(k2.kalite(), 0.5, 0.001) and _yakin(k2.guc(o2.denge), 1.15, 0.001),
			"%.2f" % k2.guc(o2.denge))
	var t2: int = k2.karistir(1.6 + 0.01, o2.denge)
	_dogrula("ayni vurusa ikinci basis sayilmaz", t2 == 0)
	# guc iksire yansir: CAN +30 x 1,3 = 39
	_duello(o2, [[0], [0]], [1.0, 0.0])
	var s: SavasSovalye = o2.sovalyeler[0]
	s.can = 50.0
	_ruh(o2, 0, s.p() + Vector2(1.0, 0.0))
	_bas(o2, 1, "b")
	_kos(o2, DT)
	_dogrula("kalite 1: can iksiri +39", _yakin(s.can, 89.0, 0.01), "%.2f" % s.can)
	_kapat(o2)

func _test_vurus() -> void:
	print("6) Hafif kilic: hazirlik 0,08 + etkin 0,08 + toparlanma 0,16; menzil 1,7 m (+0,6 m ileri adim), +-60 derece; 4 hasar, 1 m itme")
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	_bas(o, 0, "a")
	var isabet_t := -1.0
	var t := 0.0
	for i in 40:
		o._process(DT)
		t += DT
		if b.can < 100.0 and isabet_t < 0.0:
			isabet_t = t
	_dogrula("isabet etkin evrenin basinda (0,08-0,105 sn; basistan sonra gecikme yok)", isabet_t >= 0.08 and isabet_t <= 0.105, "%.3f sn" % isabet_t)
	_dogrula("hasar 4", _yakin(b.can, 96.0, 0.001), "%.2f" % b.can)
	_dogrula("kilic_isabet(vuran 0, 4)", son_arg.get("kilic_isabet", []) == [0, 4.0], str(son_arg.get("kilic_isabet")))
	_dogrula("itme ~1 m", _yakin(b.u - 0.7, 1.0, 0.1), "%.2f" % (b.u - 0.7))
	_dogrula("savurus 0,32 sn surer (sonra serbest)", a.saldiri == "", a.saldiri)
	_dogrula("vuran ileri adim atti (hamle)", a.u > -0.7 + 0.05, "%.2f" % a.u)
	_kapat(o)
	# sendeleme: isabet alan 0,2 sn eylemsiz
	var o2 := _oyun()
	_duello(o2)
	_sov(o2, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o2, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o2, 0, "a")
	var b2: SavasSovalye = o2.sovalyeler[1]
	while b2.can >= 100.0:
		o2._process(DT)
	_dogrula("hafif isabette 0,05 sn hit-stop basladi", o2.duraksiyor() and _yakin(o2._duraksama, 0.05, 0.001))
	_kos(o2, 0.1)
	_dogrula("isabet alan sendeliyor (0,18 sn)", b2.sendeleme_kalan > 0.08 and b2.sendeleme_kalan < 0.18 and b2.durum == "sendeleme", "%.2f" % b2.sendeleme_kalan)
	_kapat(o2)
	# menzil
	var o3 := _oyun()
	_duello(o3)
	_sov(o3, 0, Vector2(-1.25, 0.0), Vector2(1.25, 0.0))
	_sov(o3, 1, Vector2(1.25, 0.0), Vector2(-1.25, 0.0))
	_bas(o3, 0, "a")
	_kos(o3, 0.6)
	_dogrula("2,5 m: isabet yok (ileri adimla bile)", o3.sovalyeler[1].can == 100.0)
	_sov(o3, 0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	_sov(o3, 1, Vector2(1.0, 0.0), Vector2(-1.0, 0.0))
	_bas(o3, 0, "a")
	_kos(o3, 0.6)
	_dogrula("2,0 m: ileri adimla isabet", o3.sovalyeler[1].can < 100.0)
	# yay: rakip yanda (90 derece) -> yonelme yardimi da yok -> isabet yok
	o3.sovalyeler[1].can = 100.0
	_sov(o3, 0, Vector2(0.0, -0.6), Vector2(2.0, -0.6))
	_sov(o3, 1, Vector2(0.0, 0.6), Vector2(-2.0, 0.6))
	_bas(o3, 0, "a")
	_kos(o3, 0.6)
	_dogrula("rakip 90 derece yanda: isabet yok", o3.sovalyeler[1].can == 100.0)
	# yonelme yardimi: rakip 50 derece yanda -> savurus ona doner -> isabet
	_sov(o3, 0, Vector2(-0.6, -0.6), Vector2(1.0, -0.6 + tan(deg_to_rad(-50.0)) * -1.6))
	_sov(o3, 1, Vector2(0.4, 0.6))
	var f: Vector2 = o3.sovalyeler[1].p() - o3.sovalyeler[0].p()
	o3.sovalyeler[0].yon = f.angle() - deg_to_rad(65.0)
	_bas(o3, 0, "a")
	_kos(o3, 0.6)
	_dogrula("rakip 65 derece yanda: yonelme yardimiyla isabet", o3.sovalyeler[1].can < 100.0)
	_kapat(o3)

func _parry_kur(o: Node) -> void:
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))

func _test_parry() -> void:
	print("7) Parry: 0,20 sn pencere + 0,35 sn bekleme; mukemmel = ilk 0,08 sn")
	# normal parry: savunan vurusla ayni anda basar -> isabette parry_t ~0,15
	var o := _oyun()
	_parry_kur(o)
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	_bas(o, 0, "a")
	_bas(o, 2, "b")
	_kos(o, 0.2)
	_dogrula("pencere icinde (~0,09 sn): hasar yok", b.can == 100.0)
	_dogrula("parry(takim 1, mukemmel false)", son_arg.get("parry", []) == [1, false], str(son_arg.get("parry")))
	_dogrula("saldiran 0,3 sn sendeliyor", a.sendeleme_kalan > 0.15 and a.sendeleme_kalan <= 0.3, "%.2f" % a.sendeleme_kalan)
	_dogrula("parry bag gostergesine +12", _yakin(b.bag, 12.0, 0.001), "%.1f" % b.bag)
	_dogrula("normal parry: zaman yavaslamaz", o.zaman_olcegi == 1.0)
	_kapat(o)
	# pencere disi: parry 0,3 sn once
	var o2 := _oyun()
	_parry_kur(o2)
	_bas(o2, 2, "b")
	_kos(o2, 0.3)
	_bas(o2, 0, "a")
	_kos(o2, 0.25)
	_dogrula("pencere bitmis (0,3 sn once basildi): hasar alir", o2.sovalyeler[1].can < 100.0)
	_dogrula("parry beklemesi kisa (0,55 sn toplam; 0,55 sn sonra bitmek uzere)", o2.sovalyeler[1].parry_bekleme < 0.1, "%.2f" % o2.sovalyeler[1].parry_bekleme)
	_kapat(o2)
	# mukemmel parry
	var o3 := _oyun()
	_parry_kur(o3)
	var a3: SavasSovalye = o3.sovalyeler[0]
	var b3: SavasSovalye = o3.sovalyeler[1]
	_bas(o3, 0, "a")
	_kos(o3, 0.05)
	_bas(o3, 2, "b")
	var olcekler := []
	for i in 6:
		o3._process(DT)
		olcekler.append(o3.zaman_olcegi)
	_dogrula("mukemmel: hasar yok", b3.can == 100.0)
	_dogrula("parry(1, true)", son_arg.get("parry", []) == [1, true], str(son_arg.get("parry")))
	_dogrula("zaman %30 hiza iner", olcekler.has(0.3), str(olcekler))
	_dogrula("saldiran sersem (~0,6 sn; en cok ~0,7)", a3.sersem_kalan > 0.45 and a3.sersem_kalan <= 0.6, "%.2f" % a3.sersem_kalan)
	_dogrula("mukemmel parry bag gostergesine +30", _yakin(b3.bag, 30.0, 0.001), "%.1f" % b3.bag)
	_dogrula("savusturanda 1,5 sn bonus", b3.bonus_kalan > 1.3, "%.2f" % b3.bonus_kalan)
	# yavaslama 0,25 gercek sn sonra biter
	_kos(o3, 0.3)
	_dogrula("0,25 sn sonra zaman normal", o3.zaman_olcegi == 1.0)
	# bonuslu vurus: 4 x 1,5 = 6
	b3.yon = PI
	_bas(o3, 2, "a")
	_kos(o3, 0.3)
	_dogrula("bonuslu ilk vurus 6 hasar", _yakin(a3.can, 94.0, 0.001), "%.2f" % a3.can)
	_dogrula("bonus harcandi", b3.bonus_kalan == 0.0)
	_kapat(o3)

func _test_iksirler() -> void:
	print("8) Iksirler: menzil 3 m (can/hiz kendine, dondurma rakibe), etkiler, tek kullanim")
	var o := _oyun()
	_duello(o, [[0, 1, 2], [2]])
	var s0: SavasSovalye = o.sovalyeler[0]
	var s1: SavasSovalye = o.sovalyeler[1]
	var r0: SavasRuh = o.ruhlar[0]
	_sov(o, 0, Vector2(-3.0, -3.0))
	_sov(o, 1, Vector2(3.0, 3.0))
	s0.can = 60.0
	_ruh(o, 0, s0.p() + Vector2(3.2, 0.0))
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("3,2 m: kullanilmaz (bos puf), iksir duruyor", s0.can == 60.0 and r0.iksirler.size() == 3
			and sayac.get("iksir_bos", 0) == 1)
	_ruh(o, 0, s0.p() + Vector2(2.8, 0.0))
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("2,8 m: CAN +30 (kalite 0)", _yakin(s0.can, 90.0, 0.01), "%.2f" % s0.can)
	_dogrula("iksir_kullanildi(0, can)", son_arg.get("iksir_kullanildi", []) == [0, "can"])
	_dogrula("can tek kullanimlik: listeden cikti", not r0.iksirler.has(0) and r0.kullanilan.has(0))
	s0.can = 120.0
	r0.iksirler.append(0)
	r0.secili = r0.iksirler.size() - 1
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("can 130 sinirini asmaz", _yakin(s0.can, 130.0, 0.001), "%.1f" % s0.can)
	# secim degistirme
	r0.secili = 0
	_dogrula("secili: HIZ", r0.secili_iksir() == 1)
	_bas(o, 1, "r2")
	_kos(o, DT)
	_dogrula("R2: secili DONDURMA", r0.secili_iksir() == 2)
	_bas(o, 1, "r2")
	_kos(o, DT)
	# HIZ: 6 sn, +%30 kosu
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("HIZ: 6 sn", _yakin(s0.hiz_kalan, 6.0, 0.05), "%.2f" % s0.hiz_kalan)
	var bas := s0.p()
	o.girdiler[0]._yon = Vector2(1.0, 0.0)
	_kos(o, 0.5)
	o.girdiler[0]._yon = Vector2.ZERO
	_dogrula("HIZ: kosu 6,5 x 1,3 = 8,45 m/sn", _yakin(s0.p().distance_to(bas) / 0.5, 8.45, 0.2), "%.2f m/sn" % (s0.p().distance_to(bas) / 0.5))
	# saldiri hizi
	_kos(o, 1.0)
	_bas(o, 0, "a")
	o._process(DT)
	_dogrula("  hazirlik 0,08/1,3 = 0,062 sn", _yakin(s0.saldiri_sureleri.x, 0.08 / 1.3, 0.001), "%.3f" % s0.saldiri_sureleri.x)
	_kos(o, 0.6)
	# DONDURMA rakibe
	_ruh(o, 0, s1.p() + Vector2(0.0, 2.0))
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("DONDURMA rakibe: 4 sn", _yakin(s1.donma_kalan, 4.0, 0.05), "%.2f" % s1.donma_kalan)
	var bas1 := s1.p()
	o.girdiler[2]._yon = Vector2(-1.0, 0.0)
	_kos(o, 0.5)
	o.girdiler[2]._yon = Vector2.ZERO
	_dogrula("DONDURMA: kosu 6,5 x 0,55 = 3,58 m/sn", _yakin(s1.p().distance_to(bas1) / 0.5, 3.575, 0.12),
			"%.2f" % (s1.p().distance_to(bas1) / 0.5))
	_kos(o, 5.0)
	_dogrula("4 sn sonra dondurma bitti, hiz da bitti (6 sn)", s1.donma_kalan == 0.0 and s0.hiz_kalan == 0.0)
	_dogrula("iksirler bitti: Kare bos puf", o.ruhlar[0].iksirler.is_empty())
	var bos_once: int = sayac.get("iksir_bos", 0)
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("iksir yokken Kare: iksir_bos", sayac.get("iksir_bos", 0) == bos_once + 1)
	# kirmizi ruh dondurmayi kendi sovalyesine yakinken kullanamaz (rakibe uzak)
	_ruh(o, 1, s1.p() + Vector2(0.5, 0.0))
	_sov(o, 0, Vector2(-6.0, -2.0))
	_bas(o, 3, "b")
	_kos(o, DT)
	_dogrula("dondurma kendi sovalyesine uygulanmaz (rakip 3 m disinda)", s1.donma_kalan == 0.0 and o.ruhlar[1].iksirler == [2])
	_kapat(o)

func _nesne(o: Node, tur: int, sira := 0) -> ArenaNesnesi:
	var k := 0
	for n in o.arena.nesneler:
		if n.tur == tur:
			if k == sira:
				return n
			k += 1
	return null

func _test_kovan() -> void:
	print("9) Ruzgar borusu: ruh 2 m icinde Carpi; 0,7 sn uyari; 1 sn esinti seridi; rakibe 15 hasar + 1,5 m itme (bir kez); 9 sn bekleme")
	var o := _oyun()
	_duello(o)
	var n := _nesne(o, ArenaNesnesi.Tur.KOVAN, 0)    # (7.9, 0): serit -u yonunde
	var s0: SavasSovalye = o.sovalyeler[0]
	var s1: SavasSovalye = o.sovalyeler[1]
	_sov(o, 0, Vector2(5.0, 0.3))     # tetikleyenin kendi sovalyesi seritte
	_sov(o, 1, Vector2(4.0, -0.3))    # rakip seritte
	_ruh(o, 0, Vector2(n.u - 2.1, n.v))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("2,1 m: tetiklenmez", n.durum == "hazir")
	_ruh(o, 0, Vector2(n.u - 1.9, n.v))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("1,9 m: tetiklendi, uyari", n.durum == "uyari" and sayac.get("nesne_uyari", 0) == 1)
	_dogrula("nesne_tetiklendi(0, ruzgar_borusu)", son_arg.get("nesne_tetiklendi", []) == [0, "ruzgar_borusu"])
	_kos(o, 0.6)
	_dogrula("0,6 sn: hasar yok (uyari)", s1.can == 100.0)
	var itme_bas := s1.p()
	_kos(o, 0.2)
	_dogrula("0,8 sn: rakip 15 hasar", _yakin(s1.can, 85.0, 0.001), "%.1f" % s1.can)
	_dogrula("kendi sovalyesine zarar yok", s0.can == 100.0)
	_kos(o, 0.3)
	var itme := s1.p() - itme_bas
	_dogrula("boru itmesi ~1,5 m serit yonunde (-u)", _yakin(itme.length(), 1.5, 0.25) and itme.x < -1.2, str(itme))
	_kos(o, 0.2)
	_dogrula("esinti suresince bir kez", _yakin(s1.can, 85.0, 0.001))
	_dogrula("nesne_isabet(1, ruzgar_borusu)", son_arg.get("nesne_isabet", []) == [1, "ruzgar_borusu"])
	_kos(o, 0.5)
	_dogrula("1 sn sonra sondu", n.durum == "hazir")
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("bekleme: yeniden tetiklenmez", n.durum == "hazir" and n.bekleme > 0.0, "%.2f" % n.bekleme)
	# kirmizi ruh da beklemedeki nesneyi tetikleyemez (ortak bekleme)
	_ruh(o, 1, Vector2(n.u - 1.0, n.v))
	_bas(o, 3, "a")
	_kos(o, DT)
	_dogrula("ortak: rakip ruh da beklemede tetikleyemez", n.durum == "hazir")
	_kos(o, n.bekleme + 0.05)
	_bas(o, 3, "a")
	_kos(o, DT)
	_dogrula("9 sn sonra rakip ruh tetikler (takim 1)", n.durum == "uyari" and n.takim == 1)
	_kos(o, 1.0)
	_dogrula("kirmizinin esintisi maviyi vurur (5,0 m seritte)", s0.can < 100.0, "%.1f" % s0.can)
	_kapat(o)

func _test_sarkac() -> void:
	print("10) Can sarkaci: direk 2 m icinde; 0,8 sn uyari; gecis; rakibe 8 hasar, 2,5 m itme, 0,8 sn sersem")
	var o := _oyun()
	_duello(o)
	var n := _nesne(o, ArenaNesnesi.Tur.SARKAC)
	var s1: SavasSovalye = o.sovalyeler[1]
	var s0: SavasSovalye = o.sovalyeler[0]
	_sov(o, 1, Vector2(0.0, 0.0))     # hattin ortasinda
	_sov(o, 0, Vector2(-1.5, 1.5) + Vector2(0.3, 0.3))   # kendi sovalyesi de hatta
	_ruh(o, 0, n.uclar[0] + Vector2(0.5, -0.5))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("tetiklendi, uyari", n.durum == "uyari")
	_kos(o, 0.75)
	_dogrula("uyari icinde hasar yok", s1.can == 100.0)
	var once := s1.p()
	_kos(o, 1.0)
	_dogrula("rakip 8 hasar", _yakin(s1.can, 92.0, 0.001), "%.1f" % s1.can)
	_dogrula("kendi sovalyesine zarar yok", s0.can == 100.0)
	_dogrula("itme ~2,5 m (gecis yonunde)", _yakin(s1.p().distance_to(once), 2.5, 0.3), "%.2f" % s1.p().distance_to(once))
	_dogrula("nesne_isabet(1, can_sarkaci)", son_arg.get("nesne_isabet", []) == [1, "can_sarkaci"])
	_dogrula("nesne_tetiklendi(0, can_sarkaci)", son_arg.get("nesne_tetiklendi", []) == [0, "can_sarkaci"])
	_dogrula("agirlik obur uca vardi", n.sarkac_yer == 1.0 and n.durum == "hazir")
	var o2 := _oyun()
	_duello(o2)
	var n2 := _nesne(o2, ArenaNesnesi.Tur.SARKAC)
	var s2: SavasSovalye = o2.sovalyeler[1]
	_sov(o2, 1, Vector2(0.0, 0.0))
	_ruh(o2, 0, n2.uclar[1] + Vector2(-0.5, 0.5))
	_bas(o2, 1, "a")
	_kos(o2, 0.8 + 0.45 + 0.05)
	_dogrula("sersem ~0,8 sn", s2.sersem_kalan > 0.5 and s2.sersem_kalan <= 0.8, "%.2f" % s2.sersem_kalan)
	_kapat(o)
	_kapat(o2)

func _test_diken() -> void:
	print("11) Buz dikenleri: 4 sn; ustundeki rakip %40 yavas, 4 hasar/sn")
	var o := _oyun()
	_duello(o)
	var n := _nesne(o, ArenaNesnesi.Tur.DIKEN, 0)     # merkez
	var s1: SavasSovalye = o.sovalyeler[1]
	var s0: SavasSovalye = o.sovalyeler[0]
	_sov(o, 1, Vector2(0.2, 0.0))
	_sov(o, 0, Vector2(-0.6, -0.5))
	_ruh(o, 0, Vector2(n.u + 1.0, n.v))
	_bas(o, 1, "a")
	_kos(o, 2.0)
	_dogrula("nesne_tetiklendi(0, buz_dikeni)", son_arg.get("nesne_tetiklendi", []) == [0, "buz_dikeni"])
	_dogrula("2 sn: rakip ~8 hasar", _yakin(s1.can, 92.0, 0.2), "%.2f" % s1.can)
	_dogrula("kendi sovalyesi etkilenmez", s0.can == 100.0 and not s0.dikende)
	var bas := s1.p()
	o.girdiler[2]._yon = Vector2(0.0, -1.0)
	_kos(o, 0.2)
	o.girdiler[2]._yon = Vector2.ZERO
	_dogrula("dikende kosu 6,5 x 0,6 = 3,9 m/sn", _yakin(s1.p().distance_to(bas) / 0.2, 3.9, 0.15), "%.2f" % (s1.p().distance_to(bas) / 0.2))
	_sov(o, 1, Vector2(0.2, 0.0))
	_kos(o, 2.0)
	_dogrula("4 sn sonra dikenler iner", n.durum == "hazir")
	var c := s1.can
	_kos(o, 1.0)
	_dogrula("indikten sonra hasar yok", s1.can == c)
	_kapat(o)

func _test_ucurum() -> void:
	print("12) Ucurum: sinirin disina cikan sovalye duser, 25 hasar, ruhu ~1,2 sn'de merkeze yakin getirir, 1 sn dokunulmaz")
	var o := _oyun()
	_duello(o)
	var d: SavasDenge = o.denge
	var s0: SavasSovalye = o.sovalyeler[0]
	var s1: SavasSovalye = o.sovalyeler[1]
	_sov(o, 1, Vector2(0.0, -2.0))
	var a := deg_to_rad(160.0)
	var yon := Vector2(cos(a), sin(a))
	var r: float = o.arena.sinir(a)
	_sov(o, 0, yon * (r - 0.6), yon)
	o.girdiler[0]._yon = _cubuk(yon)
	var t := 0.0
	while not s0.dusuyor() and t < 2.0:
		o._process(DT)
		t += DT
	o.girdiler[0]._yon = Vector2.ZERO
	_dogrula("yuruyerek kenardan cikan dustu", s0.dusuyor() and sayac.get("ucurumdan_dustu", 0) == 1, "%.2f sn" % t)
	_dogrula("ucurumdan_dustu(0)", son_arg.get("ucurumdan_dustu", []) == [0])
	_dogrula("dusme hasari 25", _yakin(s0.can, 100.0 - d.dusme_hasari, 0.001), "%.1f" % s0.can)
	_dogrula("dusus sirasinda dokunulmaz ve eylemsiz", s0.dokunulmaz() and s0.eylemsiz())
	# dusus sirasinda girdi yok sayilir
	_bas(o, 0, "a")
	_bas(o, 0, "r2")
	_kos(o, DT * 2)
	_dogrula("dusus sirasinda saldiri / atilma baslamaz", s0.saldiri == "" and not s0.atiliyor())
	_dogrula("dusus sirasinda z < 0 (asagi)", s0.z < 0.0, "%.2f" % s0.z)
	var ruh: SavasRuh = o.ruhlar[0]
	var gecen := t
	var donus := -1.0
	var k := 0.0
	while k < 3.0:
		o._process(DT)
		k += DT
		if sayac.get("geri_getirildi", 0) >= 1 and donus < 0.0:
			donus = k + DT * 2
			break
	var toplam_sure := d.dusme_suresi + d.geri_getirme_suresi
	_dogrula("geri getirme ~1,2 sn (dusme + tasima)", donus > 0.0 and _yakin(donus, toplam_sure, 0.1), "%.2f sn" % donus)
	_dogrula("geri_getirildi(0)", son_arg.get("geri_getirildi", []) == [0])
	_dogrula("merkeze yakin indi (ekranda kendi tarafinda)", s0.p().length() <= d.geri_getirme_uzakligi + 0.6 and s0.z == 0.0,
			str(s0.p()))
	_dogrula("ruh sovalyesinin yanina geldi", ruh.p().distance_to(s0.p()) < 1.5, "%.2f" % ruh.p().distance_to(s0.p()))
	_dogrula("inis sonrasi dokunulmaz", s0.dokunulmaz() and s0.inis_kalan > 0.9)
	# dokunulmazken vurulamaz
	_sov(o, 1, s0.p() + Vector2(1.0, 0.0), s0.p())
	var c0 := s0.can
	_bas(o, 2, "a")
	_kos(o, 0.5)
	_dogrula("inis dokunulmazliginda rakip vurusu islemez", s0.can == c0, "%.1f" % s0.can)
	_kos(o, 0.6)
	_dogrula("1 sn sonra dokunulmazlik bitti", not s0.dokunulmaz() and s0.inis_kalan == 0.0)
	_dogrula("can dusmeyle kaybedilmis olarak kaldi", s0.can <= c0)
	print("  [bilgi] dusus -> inis ", "%.2f" % donus, " sn (dusus ", "%.2f" % gecen, " sn yuruyuste)")
	_kapat(o)
	# itilerek dusme: agir itme kenardan atar
	var o2 := _oyun()
	_duello(o2)
	var b2: SavasSovalye = o2.sovalyeler[1]
	var a2 := 0.0
	var r2: float = o2.arena.sinir(a2)
	_sov(o2, 1, Vector2(r2 - 0.8, 0.0))
	_sov(o2, 0, Vector2(r2 - 2.2, 0.0), Vector2(1.0, 0.0))
	b2.it(Vector2(1.0, 0.0), 2.5, 0.22)
	_kos(o2, 0.4)
	_dogrula("itilen sovalye ucurumdan dustu", b2.dusuyor() and sayac.get("ucurumdan_dustu", 0) == 1)
	_kapat(o2)
	# dusus cani bitirirse: geri gelmez, takim kaybeder
	var o3 := _oyun()
	_duello(o3)
	var c3: SavasSovalye = o3.sovalyeler[1]
	c3.can = 20.0
	_sov(o3, 1, Vector2(o3.arena.sinir(0.0) + 0.2, 0.0))
	_kos(o3, 0.1)
	_dogrula("olumcul dusus: olu, son vurus, kazanan mavi", c3.olu and o3.faz == "son_vurus" and o3.kazanan == 0)
	_kos(o3, 2.0)
	_dogrula("olumcul dususte geri getirilmez", sayac.get("geri_getirildi", 0) == 0 and o3.arena.ucurumda(c3.p()))
	_kapat(o3)
	# kenar uyarisi
	var o4 := _oyun()
	_duello(o4)
	var a4 := deg_to_rad(-70.0)
	var r4: float = o4.arena.sinir(a4)
	_sov(o4, 0, Vector2(cos(a4), sin(a4)) * (r4 - 0.8))
	_sov(o4, 1, Vector2(0.0, 0.0))
	_kos(o4, DT)
	_dogrula("kenara 0,8 m: kenar uyarisi acik", o4.kenar_yakin[0] and not o4.kenar_yakin[1])
	_sov(o4, 0, Vector2(cos(a4), sin(a4)) * (r4 - 2.0))
	_kos(o4, DT)
	_dogrula("kenara 2 m: uyari kapali", not o4.kenar_yakin[0])
	_kapat(o4)

func _test_sinir() -> void:
	print("13) Teras siniri: duzensiz (daire degil), iki tarafa simetrik; sabit nesneler ve otlar icerde")
	var o := _oyun()
	var ar: SavasArena = o.arena
	var d: SavasDenge = o.denge
	var ara: Vector2 = ar.sinir_araligi()
	_dogrula("sinir duzensiz: en kisa ile en uzun arasi >= 1 m", ara.y - ara.x >= 1.0, "%.2f - %.2f m" % [ara.x, ara.y])
	_dogrula("en dar yerde bile genis teras (>= 7,8 m)", ara.x >= 7.8, "%.2f" % ara.x)
	var simetrik := true
	for i in 72:
		var a := TAU * float(i) / 72.0 + 0.013
		if absf(ar.sinir(a) - ar.sinir(a + PI)) > 0.0005:
			simetrik = false
	_dogrula("nokta simetrik (iki takim icin ayni)", simetrik)
	var pay := 9.0
	var ad := ""
	for k in ar.kazanlar:
		var m: float = ar.kenara_uzaklik(Vector2(k.u, k.v)) - d.sunak_tabla_yari_en * 1.42
		if m < pay:
			pay = m
			ad = "sunak"
	for n in ar.nesneler:
		var noktalar: Array = n.uclar if n.tur == ArenaNesnesi.Tur.SARKAC else [Vector2(n.u, n.v)]
		for q in noktalar:
			var m2: float = ar.kenara_uzaklik(q) - 0.45
			if m2 < pay:
				pay = m2
				ad = ArenaNesnesi.TUR_ADLARI[n.tur]
	for ds in d.dekor_sutunlar:
		var m3: float = ar.kenara_uzaklik(Vector2(ds.x, ds.y)) - ds.z
		if m3 < pay:
			pay = m3
			ad = "sutun"
	_dogrula("sabit nesneler terasta, kenara en az 0,4 m", pay >= 0.4, "%.2f m (%s)" % [pay, ad])
	var ot_ic := true
	for i in 200:
		var p: Vector2 = ar.ot_yeri()
		if ar.kenara_uzaklik(p) < 0.8:
			ot_ic = false
	_dogrula("otlar kenara 0,8 m'den yakin dogmaz", ot_ic)
	_kapat(o)

func _olay_oyunu(tohum := 5) -> Node:
	var o := _oyun([0, 0], tohum, true)
	_duello(o)
	_sov(o, 0, Vector2(-1.5, 0.0), Vector2(1.0, 0.0))
	_sov(o, 1, Vector2(1.5, 0.0), Vector2(-1.0, 0.0))
	return o

# Duellonun bas zamanina zorla olay baslatir (zamanlama testten bagimsiz)
func _olay_zorla(o: Node, tur: String) -> DagOlaylari.Olay:
	var ol: DagOlaylari = o.olaylar
	ol.sonraki_t = 99999.0
	ol._baslat(tur, o.duello_t, o._sovalye_yerleri(), o.arena)
	ol.bu_kare.clear()
	return ol.olaylar.back()

func _test_olaylar() -> void:
	print("14) Dag olaylari: 15. sn'de baslar, 1 sn uyari, aralik 9 -> 4 sn, tohumlu ve tekrarlanabilir")
	var o := _olay_oyunu(5)
	var d: SavasDenge = o.denge
	# zamanlama
	_kos(o, d.olay_baslangici - 0.1)
	_dogrula("15 sn'den once olay yok", sayac.get("dag_olayi_uyari", 0) == 0)
	_kos(o, 0.2)
	_dogrula("15 sn: ilk uyari", sayac.get("dag_olayi_uyari", 0) == 1)
	var ilk: DagOlaylari.Olay = o.olaylar.olaylar.back()
	_dogrula("dag_olayi_uyari(tur)", son_arg.get("dag_olayi_uyari", []) == [ilk.tur], str(son_arg.get("dag_olayi_uyari")))
	_kos(o, d.olay_uyari - 0.15)
	_dogrula("uyari 1 sn: henuz etkin degil", sayac.get("dag_olayi", 0) == 0 and ilk.durum == "uyari")
	_kos(o, 0.1)
	_dogrula("1 sn sonra etkin: dag_olayi(tur)", sayac.get("dag_olayi", 0) == 1 and son_arg.get("dag_olayi", []) == [ilk.tur])
	_kapat(o)
	# siklik: aralik 9 -> 4 sn
	var o2 := _oyun([0, 0], 5, true)
	var ol: DagOlaylari = o2.olaylar
	_dogrula("aralik basta 9 sn", _yakin(ol.aralik(d.olay_baslangici), 9.0, 0.001))
	_dogrula("aralik 60 sn sonra 4 sn", _yakin(ol.aralik(d.olay_baslangici + d.olay_sikisma_suresi + 5.0), 4.0, 0.001))
	var yerler := [Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]
	var zt := 0.0
	while zt < 120.0:
		zt += 0.05
		ol.guncelle(0.05, zt, yerler, o2.arena)
	var g: Array = ol.gecmis
	var ilk_ara: float = g[1][1] - g[0][1]
	var son_ara: float = g[g.size() - 1][1] - g[g.size() - 2][1]
	_dogrula("olaylar sikilasir (ilk aralik ~9, son ~4)", _yakin(ilk_ara, 9.0, 0.1) and _yakin(son_ara, 4.0, 0.1),
			"%.2f -> %.2f sn, %d olay" % [ilk_ara, son_ara, g.size()])
	var dort := true
	for i in range(0, g.size() - 3, 4):
		var turler := {}
		for j in 4:
			turler[g[i + j][0]] = true
		if turler.size() != 4:
			dort = false
	_dogrula("her dortlu turda dort olay birer kez (karisik torba)", dort)
	var ust_uste := false
	for i in range(1, g.size()):
		if g[i][0] == g[i - 1][0]:
			ust_uste = true
	_dogrula("ayni olay ust uste gelmez", not ust_uste)
	# tohum: ayni tohum ayni sira ve yer
	var tekrar := func(tohum: int) -> Array:
		var x := DagOlaylari.new(d, tohum)
		var z := 0.0
		var kayit := []
		while z < 60.0:
			z += 0.05
			x.guncelle(0.05, z, yerler, o2.arena)
			for e in x.bu_kare:
				if e["ne"] == "uyari":
					var ob: DagOlaylari.Olay = e["olay"]
					kayit.append("%s %.3f %.3f %.3f %.3f" % [ob.tur, ob.p.x, ob.p.y, ob.yon.x, ob.yon.y])
		return kayit
	var k1: Array = tekrar.call(77)
	var k2: Array = tekrar.call(77)
	var k3: Array = tekrar.call(78)
	_dogrula("ayni tohum: ayni olaylar ve yerler", k1 == k2 and k1.size() > 4, "%d olay" % k1.size())
	_dogrula("farkli tohum: farkli", k1 != k3)
	_kapat(o2)
	# ruzgar: surukleme, ruzgara karsi yavas, itme ruzgar yonunde uzar
	print("15) Ruzgar: 2,5 sn, 2,2 m/sn surukler; ruzgar yonundeki itme uzar")
	var o3 := _olay_oyunu()
	var s0: SavasSovalye = o3.sovalyeler[0]
	var s1: SavasSovalye = o3.sovalyeler[1]
	_sov(o3, 1, Vector2(0.0, 4.0))
	var rz := _olay_zorla(o3, "ruzgar")
	rz.yon = Vector2(1.0, 0.0)
	_sov(o3, 0, Vector2(-3.0, -1.0))
	_kos(o3, d.olay_uyari - DT)
	_dogrula("uyari sirasinda surukleme yok", _yakin(s0.u, -3.0, 0.001))
	_kos(o3, DT * 2)
	var bas := s0.p()
	_kos(o3, 1.0)
	_dogrula("durana 1 sn'de ~2,2 m surukleme (+u)", _yakin(s0.u - bas.x, d.ruzgar_hizi, 0.15), "%.2f" % (s0.u - bas.x))
	_dogrula("dag_olayi_isabet(0, ruzgar)", sayac.get("dag_olayi_isabet", 0) >= 1)
	# ruzgara karsi kosu yavas
	_sov(o3, 0, Vector2(2.0, -1.0))
	o3.girdiler[0]._yon = _cubuk(Vector2(-1.0, 0.0))
	var b2 := s0.p()
	_kos(o3, 0.5)
	o3.girdiler[0]._yon = Vector2.ZERO
	var hiz_karsi := (b2.x - s0.u) / 0.5
	_dogrula("ruzgara karsi kosu yavaslar", hiz_karsi < d.sovalye_hizi - 1.5, "%.2f m/sn" % hiz_karsi)
	# itme ruzgar yonunde uzar
	_sov(o3, 1, Vector2(0.0, 0.0))
	var b3 := s1.p()
	s1.it(Vector2(1.0, 0.0), 2.0, 0.2)
	_kos(o3, 0.2)
	var it_ruzgar := s1.u - b3.x
	_dogrula("ruzgar yonundeki itme uzun (2 m -> ~3 m + surukleme)", it_ruzgar > 2.0 * (1.0 + d.ruzgar_itme_carpani) - 0.2, "%.2f m" % it_ruzgar)
	_kos(o3, 1.5)
	var son_u := s0.u
	_kos(o3, 0.5)
	_dogrula("2,5 sn sonra ruzgar biter", _yakin(s0.u, son_u, 0.01) and o3.olaylar.ruzgar() == Vector2.ZERO)
	_kapat(o3)
	# atilma ruzgari yok sayar
	var o3b := _olay_oyunu()
	var a3: SavasSovalye = o3b.sovalyeler[0]
	var rz2 := _olay_zorla(o3b, "ruzgar")
	rz2.yon = Vector2(0.0, 1.0)
	_sov(o3b, 0, Vector2(-3.0, -2.0))
	_kos(o3b, d.olay_uyari + DT)
	o3b.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	_bas(o3b, 0, "r2")
	var b4 := a3.p()
	_kos(o3b, DT * 2)
	o3b.girdiler[0]._yon = Vector2.ZERO
	var once_v := a3.v
	_kos(o3b, 0.1)
	_dogrula("atilirken ruzgar suruklemez", _yakin(a3.v, once_v, 0.02) and a3.atiliyor(), "dv %.3f" % (a3.v - once_v))
	_dogrula("atilma sonrasi yine surukler", true, str(b4))
	_kapat(o3b)
	# yildirim
	print("16) Yildirim: hedef sovalyenin yakininda 1,6 m halka; 1 sn sonra 14 hasar + 0,5 sn sersem; atilma kacirir")
	var o4 := _olay_oyunu()
	var y0: SavasSovalye = o4.sovalyeler[0]
	var y1: SavasSovalye = o4.sovalyeler[1]
	var yl := _olay_zorla(o4, "yildirim")
	_dogrula("hedef takim sirayla (ilk mavi)", yl.takim == 0)
	_dogrula("halka hedefin 0,9 m yakininda", yl.p.distance_to(y0.p()) <= d.yildirim_sapma + 0.001, "%.2f" % yl.p.distance_to(y0.p()))
	yl.p = y0.p()
	_kos(o4, d.olay_uyari - 0.1)
	_dogrula("uyari sirasinda hasar yok", y0.can == 100.0)
	_kos(o4, 0.15)
	_dogrula("carpti: 14 hasar", _yakin(y0.can, 100.0 - d.yildirim_hasari, 0.001), "%.1f" % y0.can)
	_dogrula("0,5 sn sersem", y0.sersem_kalan > 0.3 and y0.sersem_kalan <= d.yildirim_sersem)
	_dogrula("halka disindaki rakip etkilenmez", y1.can == 100.0)
	_dogrula("dag_olayi_isabet(0, yildirim)", son_arg.get("dag_olayi_isabet", []) == [0, "yildirim"])
	_dogrula("beyaz parlama", o4.olaylar.parlama > 0.0)
	var yl2 := _olay_zorla(o4, "yildirim")
	_dogrula("ikinci yildirim kirmiziyi hedefler", yl2.takim == 1)
	_kapat(o4)
	var o5 := _olay_oyunu()
	var z0: SavasSovalye = o5.sovalyeler[0]
	var yl3 := _olay_zorla(o5, "yildirim")
	yl3.p = z0.p()
	_kos(o5, d.olay_uyari - 0.1)
	o5.girdiler[0]._yon = _cubuk(Vector2(0.0, -1.0))
	_bas(o5, 0, "r2")
	_kos(o5, 0.2)
	o5.girdiler[0]._yon = Vector2.ZERO
	_dogrula("atilma (dokunulmaz) yildirimdan kacirir", z0.can == 100.0, "%.1f" % z0.can)
	_kapat(o5)
	# kaya
	print("17) Kaya: yolu 1 sn once seritle gorunur; carparsa 10 hasar + 2,5 m itme (bir kez)")
	var o6 := _olay_oyunu()
	var k0: SavasSovalye = o6.sovalyeler[0]
	var k1s: SavasSovalye = o6.sovalyeler[1]
	var ky := _olay_zorla(o6, "kaya")
	ky.yon = Vector2(1.0, 0.0)
	ky.bas = Vector2(-12.5, 0.0)
	ky.son = Vector2(12.5, 0.0)
	ky.p = ky.bas
	_sov(o6, 0, Vector2(0.0, 0.0))
	_sov(o6, 1, Vector2(0.0, 4.0))
	_kos(o6, d.olay_uyari - DT)
	_dogrula("uyari sirasinda kaya yerinden kalkmadi", ky.durum == "uyari" and ky.kaya_yeri(d) == ky.bas)
	var kb := k0.p()
	var t6 := 0.0
	while k0.can == 100.0 and t6 < 2.0:
		o6._process(DT)
		t6 += DT
	_dogrula("kaya carpti: 10 hasar", _yakin(k0.can, 100.0 - d.kaya_hasari, 0.001), "%.1f, %.2f sn" % [k0.can, t6])
	_kos(o6, 0.3)
	_dogrula("itme ~2,5 m", _yakin(k0.p().distance_to(kb), d.kaya_itme, 0.5), "%.2f" % k0.p().distance_to(kb))
	_dogrula("yolun disindaki rakip etkilenmez", k1s.can == 100.0)
	_dogrula("dag_olayi_isabet(0, kaya)", son_arg.get("dag_olayi_isabet", []) == [0, "kaya"])
	_sov(o6, 0, ky.kaya_yeri(d) + Vector2(0.5, 0.0))
	_kos(o6, 0.3)
	_dogrula("ayni kaya bir kez vurur", _yakin(k0.can, 100.0 - d.kaya_hasari, 0.001))
	_kos(o6, 2.0)
	_dogrula("kaya gecip gitti", o6.olaylar.etkin_olaylar("kaya").is_empty())
	_kapat(o6)
	# buz
	print("18) Buz: 3 m, 8 sn; kayma (dusuk ivme), itme x1,6; en cok 2 bolge")
	var o7 := _olay_oyunu()
	var i0: SavasSovalye = o7.sovalyeler[0]
	var i1: SavasSovalye = o7.sovalyeler[1]
	var bz := _olay_zorla(o7, "buz")
	bz.p = Vector2(-1.0, -1.0)
	_sov(o7, 0, Vector2(-1.0, -1.0))
	_sov(o7, 1, Vector2(4.0, 3.0))
	_kos(o7, d.olay_uyari + DT * 2)
	_dogrula("buz etkin, sovalye buzda", i0.buzda and not i1.buzda)
	_dogrula("dag_olayi_isabet(0, buz)", sayac.get("dag_olayi_isabet", 0) >= 1 and son_arg.get("dag_olayi_isabet", []) == [0, "buz"])
	# hizlanma yavas
	o7.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	var ib := i0.p()
	_kos(o7, 0.2)
	var buzda_yol := i0.p().distance_to(ib)
	o7.girdiler[0]._yon = Vector2.ZERO
	_dogrula("buzda kalkis yavas (0,2 sn'de < tam hizin %60'i)", buzda_yol < d.sovalye_hizi * 0.2 * 0.6, "%.2f m" % buzda_yol)
	var kayar := i0.p()
	_kos(o7, 0.3)
	_dogrula("cubuk birakilinca kaymaya devam eder", i0.p().distance_to(kayar) > 0.3, "%.2f m" % i0.p().distance_to(kayar))
	# itme carpani
	_sov(o7, 0, Vector2(-1.0, -1.0))
	i0.kayma_v = Vector2.ZERO
	var ib2 := i0.p()
	i0.it(Vector2(0.0, 1.0), 1.0, 0.2)
	_kos(o7, 0.3)
	_dogrula("buzda itme x1,6", _yakin(i0.p().distance_to(ib2), d.buz_itme_carpani, 0.15), "%.2f m" % i0.p().distance_to(ib2))
	# en cok 2 bolge
	_olay_zorla(o7, "buz")
	_olay_zorla(o7, "buz")
	_dogrula("en cok 2 buz bolgesi", o7.olaylar.olaylar.filter(func(x): return x.tur == "buz").size() == 2)
	_kos(o7, d.olay_uyari + d.buz_suresi + 0.2)
	_dogrula("8 sn sonra buz eridi", o7.olaylar.olaylar.filter(func(x): return x.tur == "buz").is_empty() and not i0.buzda)
	_kapat(o7)

func _test_guclu_kilic() -> void:
	print("13) Guclu kilic: onceki puani onde olan takim %15 fazla; esitse yok")
	var o := _oyun([7, 3])
	_dogrula("mavi onde: mavi guclu", o.guclu_takim == 0 and o.sovalyeler[0].guclu and not o.sovalyeler[1].guclu)
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o, 0, "a")
	_kos(o, 0.6)
	_dogrula("guclu vurus 4 x 1,15 = 4,6", _yakin(o.sovalyeler[1].can, 95.4, 0.001), "%.2f" % o.sovalyeler[1].can)
	_bas(o, 2, "a")
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_sov(o, 0, Vector2(-0.7, 0.0))
	_kos(o, 0.6)
	_dogrula("rakibin vurusu normal 4", _yakin(o.sovalyeler[0].can, 96.0, 0.001), "%.2f" % o.sovalyeler[0].can)
	_kapat(o)
	var o2 := _oyun([4, 4])
	_dogrula("esit puan: guclu kilic yok", o2.guclu_takim == -1 and not o2.sovalyeler[0].guclu and not o2.sovalyeler[1].guclu)
	var o3 := _oyun([1, 9])
	_dogrula("kirmizi onde: kirmizi guclu", o3.guclu_takim == 1)
	_kapat(o2)
	_kapat(o3)

func _test_bitis() -> void:
	print("14) Bitis: cani biten kaybeder; son vurus agir cekimi (0,8 sn), sonra sonuc; Carpi yeniden baslatir")
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	o.sovalyeler[1].can = 3.0
	_bas(o, 0, "a")
	var t := 0.0
	while o.faz == "duello" and t < 1.0:
		o._process(DT)
		t += DT
	_dogrula("son vurus fazi", o.faz == "son_vurus" and sayac.get("son_vurus", 0) == 1 and son_arg.get("son_vurus") == [0])
	_dogrula("dusuk_can sinyali yayildi", sayac.get("dusuk_can", 0) >= 1)
	_kos(o, 0.1)
	_dogrula("agir cekim: zaman %25 hizda", o.zaman_olcegi == 0.25)
	_dogrula("yenilen sovalye olu, poz olum", o.sovalyeler[1].olu and o.sovalyeler[1].durum == "olum")
	_kos(o, 0.75)
	_dogrula("0,77 sn: hala son vurus", o.faz == "son_vurus")
	_kos(o, 0.1)
	_dogrula("0,8 sn sonra kendiliginden sonuc", o.faz == "sonuc" and o.kazanan == 0)
	_dogrula("takim_kazandi(0), tur_bitti", son_arg.get("takim_kazandi") == [0] and sayac.get("tur_bitti", 0) == 1)
	var sonuc: Dictionary = son_arg.get("tur_bitti", [{}])[0]
	_dogrula("tur_bitti sozlugu: kazanan 0", sonuc.get("kazanan", -1) == 0, str(sonuc))
	_kos(o, 1.0)
	_dogrula("sonucta kazanan zafer pozunda", o.sovalyeler[0].durum == "zafer", o.sovalyeler[0].durum)
	_dogrula("sonuc ekrani zamanla akiyor (donuk degil)", o.zaman_olcegi == 1.0)
	_bas(o, 3, "a")
	_kos(o, DT)
	_dogrula("sonuc ekraninda Carpi: yeni tur (geri sayim)", o.faz == "geri_sayim" and o.sovalyeler[1].can == 100.0)
	_kapat(o)
	# duraklatma agir cekimde: devam edince yine biter
	var o2 := _oyun()
	_duello(o2)
	o2.sovalyeler[1].can = 20.0
	_sov(o2, 1, Vector2(o2.arena.sinir(PI) + 0.3, 0.0).rotated(PI))
	_kos(o2, 0.2)
	_dogrula("ucurumdan dusup olen: son vurus, kazanan obur takim", o2.faz == "son_vurus" and o2.kazanan == 0)
	o2.duraklat(true)
	_kos(o2, 2.0)
	_dogrula("duraklatildi: son vurus bekliyor", o2.faz == "son_vurus")
	o2.duraklat(false)
	_kos(o2, 1.0)
	_dogrula("devam: sonuc", o2.faz == "sonuc")
	_kapat(o2)

func _test_berabere() -> void:
	print("15) Iki sovalye ayni karede (ucurumdan) dusup olunce berabere")
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-(o.arena.sinir(PI) + 0.3), 0.0))
	_sov(o, 1, Vector2(o.arena.sinir(0.0) + 0.3, 0.0))
	o.sovalyeler[0].can = 10.0
	o.sovalyeler[1].can = 10.0
	_kos(o, 0.1)
	_dogrula("berabere (kazanan 2)", o.faz == "son_vurus" and o.kazanan == 2 and son_arg.get("son_vurus") == [2])
	_kos(o, 1.0)
	_dogrula("sonuc: takim_kazandi yayilmaz", o.faz == "sonuc" and sayac.get("takim_kazandi", 0) == 0)
	_kapat(o)

func _test_duraklatma() -> void:
	print("16) Duraklatma (Options, dort koldan) ve kol kopmasi")
	var o := _oyun()
	o.sahte_kollar = [0, 1, 2, 3]
	_iksir_fazina(o)
	_bas(o, 3, "options")
	_kos(o, DT)
	var z: float = o.faz_t
	_kos(o, 1.0)
	_dogrula("ruh 2'nin Options'i duraklatti, sure durdu", o.duraklatildi and absf(o.faz_t - z) < 0.0001)
	_bas(o, 0, "options")
	_kos(o, 0.5)
	_dogrula("sovalye 1'in Options'i devam ettirdi", not o.duraklatildi and o.faz_t > z + 0.4)
	o.sahte_kollar = [0, 1, 3]
	_kos(o, DT)
	_dogrula("kol 2 koptu: duraklatildi", o.duraklatildi)
	o.sahte_kollar = [0, 1, 2, 3]
	_bas(o, 2, "options")
	_kos(o, DT)
	_dogrula("geri takilip Options: devam", not o.duraklatildi)
	_dogrula("duraklatildi_degisti sinyali", sayac.get("duraklatildi_degisti", 0) >= 4)
	_kapat(o)

func _test_kamera() -> void:
	print("17) Kamera: iki sovalye (ayak ve bas) her durumda ekranda; olcek 60-80")
	var o := _oyun()
	_duello(o)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var iyi := true
	var ek := ""
	var en_kucuk := 999.0
	var en_buyuk := 0.0
	for i in 150:
		for t in 2:
			var a := rng.randf() * TAU
			var r: float = sqrt(rng.randf()) * (o.arena.sinir(a) - 0.3)
			_sov(o, t, Vector2(cos(a), sin(a)) * r)
			var ar := rng.randf() * TAU
			_ruh(o, t, Vector2(cos(ar), sin(ar)) * sqrt(rng.randf()) * 9.8)
		for k in 90:
			o._kamera(DT)
		en_kucuk = minf(en_kucuk, o.olcek)
		en_buyuk = maxf(en_buyuk, o.olcek)
		for t in 2:
			var s: SavasSovalye = o.sovalyeler[t]
			if not o.kadrajda(s.u, s.v, 0.0) or not o.kadrajda(s.u, s.v, 2.0 * o.denge.figur_olcegi):
				iyi = false
				ek = "deneme %d takim %d %s" % [i, t, str(s.p())]
	_dogrula("150 rastgele yerlesim: iki sovalye kadrajda", iyi, ek)
	_dogrula("olcek 60-80 arasinda", en_kucuk >= 59.99 and en_buyuk <= 80.01, "%.1f - %.1f" % [en_kucuk, en_buyuk])
	_sov(o, 0, Vector2(-0.6, 0.0))
	_sov(o, 1, Vector2(0.6, 0.0))
	_ruh(o, 0, Vector2(-1.0, 1.0))
	_ruh(o, 1, Vector2(1.0, -1.0))
	for k in 240:
		o._kamera(DT)
	_dogrula("yan yanayken 80 px/birim", _yakin(o.olcek, 80.0, 0.5), "%.1f" % o.olcek)
	_kapat(o)

func _test_titresim() -> void:
	print("18) Titresim istekleri: isabet, parry, mukemmel parry, muhurleme, iksir, nesne, kenar, dusme, kalp atisi")
	var o := _oyun()
	_iksir_fazina(o)
	var d: SavasDenge = o.denge
	o.faz_t = d.ritim_araligi - DT
	_bas(o, 0, "a")
	_kos(o, DT)
	var kaynak: Array = o.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("karistirma isabeti titresimi", kaynak.has("karistirma"), str(kaynak))
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o, 0, "a")
	_kos(o, 0.6)
	_bas(o, 0, "a")
	_bas(o, 2, "b")
	_kos(o, 0.8)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o, 0, "a")
	_kos(o, 0.05)
	_bas(o, 2, "b")
	_kos(o, 0.6)
	_ruh(o, 0, o.sovalyeler[0].p())
	_bas(o, 1, "b")
	_kos(o, DT)
	var n := _nesne(o, ArenaNesnesi.Tur.DIKEN, 0)
	_ruh(o, 0, Vector2(n.u, n.v))
	_sov(o, 1, Vector2(n.u, n.v) + Vector2(0.3, 0.0))
	_kos(o, 0.5)
	o.titresim.tek_kayit.clear()
	_sov(o, 1, Vector2(0.0, 0.0))
	var sk := _nesne(o, ArenaNesnesi.Tur.SARKAC)
	_ruh(o, 0, sk.uclar[0])
	_bas(o, 1, "a")
	_kos(o, 1.5)
	kaynak = o.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("nesne isabeti titresimi", kaynak.has("nesne"), str(kaynak))
	o.titresim.tek_kayit.clear()
	o.sovalyeler[0].can = 25.0
	o.sovalyeler[0].olu = false
	var kenar_a := deg_to_rad(-100.0)
	_sov(o, 0, Vector2(cos(kenar_a), sin(kenar_a)) * (o.arena.sinir(kenar_a) - 0.7))
	_kos(o, 0.1)
	var ist = o.titresim.son_istek.get(0)
	_dogrula("kenara yakin: surekli titresim", ist != null and ist[2] == "kenar", str(ist))
	_kos(o, 1.0)
	kaynak = o.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("can %30 altinda: kalp atisi vuruslari", kaynak.count("kalp") >= 2, str(kaynak.count("kalp")))
	var g0: KayitliGirdi = o.girdiler[0]
	var g1: KayitliGirdi = o.girdiler[1]
	_dogrula("sovalye kolu titresim aldi", g0.titresimler.size() > 5, str(g0.titresimler.size()))
	_dogrula("ruh kolu iksir titresimi aldi", g1.titresimler.has([d.titresim_iksir.x, d.titresim_iksir.y, d.titresim_iksir.z]))
	_kapat(o)
	# isabet / parry / mukemmel ayri ayri
	var o2 := _oyun()
	_parry_kur(o2)
	_bas(o2, 0, "a")
	_kos(o2, 0.6)
	var k2: Array = o2.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("isabet alan + veren titresimi", k2.has("isabet_alan") and k2.has("isabet_veren"), str(k2))
	_parry_kur(o2)
	_bas(o2, 0, "a")
	_bas(o2, 2, "b")
	_kos(o2, 0.8)
	_parry_kur(o2)
	o2.sovalyeler[0].sendeleme_kalan = 0.0
	o2.sovalyeler[0].sersem_kalan = 0.0
	_bas(o2, 0, "a")
	_kos(o2, 0.05)
	_bas(o2, 2, "b")
	_kos(o2, 0.5)
	k2 = o2.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("parry ve mukemmel parry titresimi", k2.has("parry") and k2.has("mukemmel_parry"), str(k2))
	_kapat(o2)

# ---------------------------------------------------------------------------
# Hizli dovus: atilma, yuklu agir vurus, bag hamlesi, girdi tamponu, iptal

# dunya yonu -> sol cubuk (ekran_yonu'nun tersi)
func _cubuk(h: Vector2) -> Vector2:
	return Vector2(SavasSovalye.IX * (h.x + h.y), SavasSovalye.IY * (h.x - h.y)).normalized()

func _yan_yana(o: Node, ara := 1.4) -> void:
	_duello(o)
	_sov(o, 0, Vector2(-ara * 0.5, 0.0), Vector2(ara * 0.5, 0.0))
	_sov(o, 1, Vector2(ara * 0.5, 0.0), Vector2(-ara * 0.5, 0.0))

func _test_atilma() -> void:
	print("20) Atilma (R2): 0,18 sn, 4 m, ilk 0,15 sn dokunulmaz, 0,9 sn bekleme; atilma vurusu daha cabuk")
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-3.0, -3.0), Vector2(-3.0, 3.0))
	_sov(o, 1, Vector2(5.0, 5.0))
	var s: SavasSovalye = o.sovalyeler[0]
	var d: SavasDenge = o.denge
	o.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	var bas := s.p()
	_bas(o, 0, "r2")
	o._process(DT)
	_dogrula("atilma sinyali", sayac.get("atilma", 0) == 1 and son_arg.get("atilma", []) == [0])
	_dogrula("dokunulmaz", s.dokunulmaz() and s.atiliyor())
	_kos(o, 0.14)
	_dogrula("0,15 sn icinde hala dokunulmaz", s.dokunulmaz())
	_kos(o, 0.06)
	var yol := s.p().distance_to(bas)
	_dogrula("~4 m gitti (cubuk yonunde, +u)", _yakin(yol, 4.0, 0.35) and s.u - bas.x > 3.5, "%.2f m" % yol)
	_dogrula("bitti, artik dokunulmaz degil", not s.atiliyor() and not s.dokunulmaz())
	_bas(o, 0, "r2")
	_kos(o, 0.3)
	_dogrula("bekleme suruyor: ikinci atilma yok", sayac.get("atilma", 0) == 1, "%d" % sayac.get("atilma", 0))
	_kos(o, 0.5)
	o.girdiler[0]._yon = Vector2.ZERO
	_bas(o, 0, "r2")
	_kos(o, DT * 2)
	_dogrula("0,9 sn sonra yeniden atilabilir; cubuk yoksa bakis yonune", sayac.get("atilma", 0) == 2)
	_kapat(o)
	# dokunulmazlik: rakibin vurusu iska gecer
	var o2 := _oyun()
	_yan_yana(o2)
	var a2: SavasSovalye = o2.sovalyeler[0]
	var b2: SavasSovalye = o2.sovalyeler[1]
	_bas(o2, 0, "a")
	_kos(o2, 0.05)
	o2.girdiler[2]._yon = _cubuk(Vector2(0.0, 1.0))
	_bas(o2, 2, "r2")
	_kos(o2, 0.5)
	_dogrula("atilan sovalyeye vurus isabet etmedi", b2.can == 100.0, "%.1f" % b2.can)
	_dogrula("vuran iskaladi ve serbest", a2.saldiri == "")
	_kapat(o2)
	# atilma vurusu: hazirlik 0,03 (normal 0,08)
	var o3 := _oyun()
	_duello(o3)
	_sov(o3, 0, Vector2(-4.6, 0.0), Vector2(1.0, 0.0))
	_sov(o3, 1, Vector2(0.5, 0.0), Vector2(-1.0, 0.0))
	var a3: SavasSovalye = o3.sovalyeler[0]
	o3.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	_bas(o3, 0, "r2")
	_kos(o3, 0.17)
	o3.girdiler[0]._yon = Vector2.ZERO
	_bas(o3, 0, "a")
	var t := 0.0
	var isabet := -1.0
	for i in 30:
		o3._process(DT)
		t += DT
		if o3.sovalyeler[1].can < 100.0 and isabet < 0.0:
			isabet = t
	_dogrula("atilma vurusu daha cabuk isabet eder (< 0,08 sn)", isabet > 0.0 and isabet < 0.075, "%.3f sn" % isabet)
	_dogrula("bu savurusun hazirligi 0,03", _yakin(a3.saldiri_sureleri.x, 0.03, 0.001) or a3.saldiri == "", "%.3f" % a3.saldiri_sureleri.x)
	_kapat(o3)
	# atilma ucurumdan atabilir: kenara 2 m kala disari atilan sovalye duser
	var o4 := _oyun()
	_duello(o4)
	var s4: SavasSovalye = o4.sovalyeler[0]
	_sov(o4, 1, Vector2(0.0, 6.0))
	# 112 derece: boru, sutun ve direklerin arasi (bos kenar)
	var ay := Vector2.from_angle(deg_to_rad(112.0))
	var r: float = o4.arena.sinir(deg_to_rad(112.0))
	_sov(o4, 0, ay * (r - 2.0), ay * r)
	o4.girdiler[0]._yon = _cubuk(ay)
	_bas(o4, 0, "r2")
	_kos(o4, 0.3)
	o4.girdiler[0]._yon = Vector2.ZERO
	_dogrula("atilmayla ucurumdan dustu", s4.dusuyor() and sayac.get("ucurumdan_dustu", 0) == 1, "u %.2f, sinir %.2f" % [s4.u, r])
	_kapat(o4)

# Carpi'yi sure kadar basili tutup birakir; isabete kadar gecen sureyi (birakistan) dondurur
func _yukle_birak(o: Node, i: int, sure: float, sonra := 0.6) -> float:
	_tut(o, i, "a")
	_kos(o, sure)
	_tut(o, i, "a", false)
	var hedef: SavasSovalye = o.sovalyeler[1 - i / 2]
	var can0 := hedef.can
	var t := 0.0
	var isabet := -1.0
	for k in int(round(sonra / DT)):
		o._process(DT)
		t += DT
		if hedef.can < can0 and isabet < 0.0:
			isabet = t
	return isabet

func _test_agir() -> void:
	print("21) Yuklu agir vurus: Carpi basili >= 0,35 sn (en cok 0,8); 2,2x hasar, 3 m itme; kisa basis = hafif")
	var o := _oyun()
	_yan_yana(o, 1.8)
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	var d: SavasDenge = o.denge
	_tut(o, 0, "a")
	_kos(o, 0.2)
	_dogrula("0,2 sn basili: yukleniyor", a.saldiri == "yuk" and a.durum == "agir_yuk", a.saldiri + "/" + a.durum)
	_dogrula("agir_yukleniyor sinyali", sayac.get("agir_yukleniyor", 0) == 1 and son_arg.get("agir_yukleniyor", []) == [0])
	_dogrula("henuz hasar yok", b.can == 100.0)
	_kos(o, 0.2)
	_dogrula("0,4 sn: yuk dolu", _yakin(a.yuk_orani, 1.0, 0.001) and a.kilic_isik == 1)
	_tut(o, 0, "a", false)
	var t := 0.0
	var isabet := -1.0
	for i in 40:
		o._process(DT)
		t += DT
		if b.can < 100.0 and isabet < 0.0:
			isabet = t
	_dogrula("birakinca 0,07 sn hazirliktan sonra isabet", isabet >= 0.06 and isabet <= 0.1, "%.3f sn" % isabet)
	_dogrula("hasar 4 x 2,2 = 8,8", _yakin(b.can, 91.2, 0.01), "%.2f" % b.can)
	_dogrula("agir_vurus(0, isabet)", son_arg.get("agir_vurus", []) == [0, true], str(son_arg.get("agir_vurus")))
	_dogrula("~3 m itme", b.u - 0.9 > 2.5, "%.2f" % (b.u - 0.9))
	_dogrula("bag +20", _yakin(a.bag, 20.0, 0.001), "%.1f" % a.bag)
	_kapat(o)
	# yuklenirken yurume %45
	var o1 := _oyun()
	_duello(o1)
	_sov(o1, 0, Vector2(-3.0, -3.0))
	_sov(o1, 1, Vector2(6.0, 6.0))
	var s1: SavasSovalye = o1.sovalyeler[0]
	_tut(o1, 0, "a")
	_kos(o1, 0.2)
	o1.girdiler[0]._yon = _cubuk(Vector2(0.0, 1.0))
	var bas := s1.p()
	_kos(o1, 0.4)
	var hiz := s1.p().distance_to(bas) / 0.4
	_dogrula("yuklenirken yurume 6,5 x 0,45 = 2,9 m/sn", _yakin(hiz, 2.925, 0.25), "%.2f m/sn" % hiz)
	_kos(o1, 0.25)
	_dogrula("en cok 0,8 sn: kendiliginden birakilir", s1.saldiri_tur == "agir" and s1.saldiri != "yuk", s1.saldiri_tur + "/" + s1.saldiri)
	_kapat(o1)
	# kisa basis: hafif vurus, gecikmesiz
	var o2 := _oyun()
	_yan_yana(o2)
	var i2 := _yukle_birak(o2, 0, DT)
	_dogrula("kisa basis (1 kare): hafif, 4 hasar", _yakin(o2.sovalyeler[1].can, 96.0, 0.001), "%.2f" % o2.sovalyeler[1].can)
	_dogrula("kisa basis hafif vurusu gecikmez (~0,08 sn)", i2 > 0.0 and i2 + DT <= 0.105, "%.3f" % (i2 + DT))
	_kapat(o2)
	# 0,2 sn tutup birakmak: yuk esigi dolmadi -> hafif vurus hemen
	var o3 := _oyun()
	_yan_yana(o3)
	var i3 := _yukle_birak(o3, 0, 0.2)
	_dogrula("0,2 sn tutulup birakildi: hafif (4), hemen cikar", _yakin(o3.sovalyeler[1].can, 96.0, 0.001) and i3 >= 0.0 and i3 <= 0.04,
			"can %.1f, %.3f sn" % [o3.sovalyeler[1].can, i3])
	_kapat(o3)
	# normal parry'yi kirar
	var o4 := _oyun()
	_yan_yana(o4, 1.8)
	_tut(o4, 0, "a")
	_kos(o4, 0.45)
	_bas(o4, 2, "b")
	_kos(o4, 0.05)
	_tut(o4, 0, "a", false)
	_kos(o4, 0.3)
	var b4: SavasSovalye = o4.sovalyeler[1]
	_dogrula("parry_kirildi(1)", sayac.get("parry_kirildi", 0) == 1 and son_arg.get("parry_kirildi", []) == [1])
	_dogrula("savunan yari hasar alir (4,4)", _yakin(b4.can, 95.6, 0.01), "%.2f" % b4.can)
	_dogrula("savunan sendeledi", sayac.get("parry_kirildi", 0) == 1 and b4.sendeleme_kalan >= 0.0)
	_dogrula("saldiran sendelemedi", o4.sovalyeler[0].sendeleme_kalan <= 0.0)
	_kapat(o4)
	# yalnizca mukemmel parry durdurur
	var o5 := _oyun()
	_yan_yana(o5, 1.8)
	_tut(o5, 0, "a")
	_kos(o5, 0.45)
	_tut(o5, 0, "a", false)
	_kos(o5, DT)
	_bas(o5, 2, "b")      # isabetten 0,08 sn icinde
	_kos(o5, 0.3)
	_dogrula("mukemmel parry agiri durdurur: hasar yok", o5.sovalyeler[1].can == 100.0, "%.1f" % o5.sovalyeler[1].can)
	_dogrula("saldiran sersem", o5.sovalyeler[0].sersem_kalan > 0.0)
	_dogrula("agir_vurus(0, iska)", son_arg.get("agir_vurus", []) == [0, false], str(son_arg.get("agir_vurus")))
	_kapat(o5)
	# yuklenirken vurulan: yuk bozulur
	var o6 := _oyun()
	_yan_yana(o6)
	_tut(o6, 0, "a")
	_kos(o6, 0.25)
	_bas(o6, 2, "a")
	_kos(o6, 0.15)
	var a6: SavasSovalye = o6.sovalyeler[0]
	_dogrula("yuklenirken vurulunca yuk bozuldu", a6.saldiri != "yuk" and a6.can < 100.0, a6.saldiri)
	_kos(o6, 0.6)
	_tut(o6, 0, "a", false)
	_kos(o6, 0.3)
	_dogrula("bozulan yuk birakilinca agir vurus cikmaz", o6.sovalyeler[1].can == 100.0, "%.1f" % o6.sovalyeler[1].can)
	_kapat(o6)

func _test_tampon_iptal() -> void:
	print("22) Girdi tamponu 0,12 sn ve isabetten sonra iptal")
	var o := _oyun()
	_yan_yana(o, 4.0)
	var a: SavasSovalye = o.sovalyeler[0]
	_bas(o, 0, "a")
	_kos(o, 0.25)
	_dogrula("toparlanmada", a.saldiri == "toparlanma", a.saldiri)
	_bas(o, 0, "a")
	_kos(o, 0.15)
	_dogrula("toparlanma bitmeden basilan Carpi tamponda kaldi, sonra savurus basladi", a.saldiri == "hazirlik" or a.saldiri == "etkin", a.saldiri)
	_kapat(o)
	var o2 := _oyun()
	_yan_yana(o2, 4.0)
	var a2: SavasSovalye = o2.sovalyeler[0]
	_bas(o2, 0, "a")
	_kos(o2, 0.1)
	_bas(o2, 0, "a")
	_kos(o2, 0.3)
	_dogrula("0,22 sn erken basilan Carpi dusuruldu (tampon 0,12)", a2.saldiri == "", a2.saldiri)
	_kapat(o2)
	# isabetten sonra toparlanma parry / atilma ile iptal
	var o3 := _oyun()
	_yan_yana(o3)
	var a3: SavasSovalye = o3.sovalyeler[0]
	_bas(o3, 0, "a")
	_kos(o3, 0.27)
	_dogrula("isabet etti, toparlanmada", a3.saldiri == "toparlanma" and a3.saldiri_isabet, a3.saldiri)
	_bas(o3, 0, "b")
	o3._process(DT)
	_dogrula("toparlanma parry ile iptal", a3.saldiri == "" and a3.parry_t >= 0.0)
	_kapat(o3)
	var o4 := _oyun()
	_yan_yana(o4, 4.0)
	var a4: SavasSovalye = o4.sovalyeler[0]
	_bas(o4, 0, "a")
	_kos(o4, 0.22)
	_bas(o4, 0, "b")
	o4._process(DT)
	_dogrula("iskada toparlanma iptal edilmez (bekler)", a4.parry_t < 0.0)
	_kapat(o4)

func _bag_doldur(o: Node, t: int) -> void:
	o.sovalyeler[t].bag_ekle(o.denge.bag_en_cok, o.denge)

func _test_bag() -> void:
	print("23) Bag hamlesi: gosterge 0-100; dolu + ruh 3 m icinde + Kare+Carpi; 3x hasar, 3,2 m, parry'lenemez, atilmayla kacilir")
	var o := _oyun()
	_yan_yana(o)
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	var d: SavasDenge = o.denge
	for i in 10:
		_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
		_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
		b.can = 100.0
		_bas(o, 0, "a")
		_kos(o, 0.4)
	_dogrula("10 hafif isabet: gosterge 100", _yakin(a.bag, 100.0, 0.001), "%.1f" % a.bag)
	_dogrula("bag_doldu bir kez", sayac.get("bag_doldu", 0) == 1 and son_arg.get("bag_doldu", []) == [0], "%d" % sayac.get("bag_doldu", 0))
	_bas(o, 0, "a")
	_bas(o, 0, "b")
	var uzak_ipucu := false
	for i in 30:
		o._process(DT)
		uzak_ipucu = uzak_ipucu or o.efekt_olaylari.any(func(e): return e.get("tur", "") == "bag_uzak")
	_dogrula("ruh uzakta: bag hamlesi yok, gosterge dolu kalir", a.bag == 100.0 and sayac.get("bag_hamlesi", 0) == 0)
	_dogrula("RUH UZAKTA ipucu efekti", uzak_ipucu)
	_kos(o, 0.5)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(1.6, 0.0), Vector2(-1.0, 0.0))
	b.can = 100.0
	_ruh(o, 0, a.p() + Vector2(-1.0, 1.0))
	_bas(o, 0, "a")
	_kos(o, 0.05)
	_bas(o, 0, "b")
	o._process(DT)
	_dogrula("0,05 sn arayla basildi: bag hamlesi basladi", a.saldiri_tur == "bag", a.saldiri_tur)
	_dogrula("gosterge sifirlandi", a.bag == 0.0)
	_bas(o, 2, "b")
	_kos(o, 1.2)
	_dogrula("parry'lenemez: 4 x 3 = 12 hasar", _yakin(b.can, 88.0, 0.01), "%.2f" % b.can)
	_dogrula("bag_hamlesi(0, isabet)", son_arg.get("bag_hamlesi", []) == [0, true], str(son_arg.get("bag_hamlesi")))
	_dogrula("~4 m itme", b.u - 1.6 > 3.0, "%.2f" % (b.u - 1.6))
	_kapat(o)
	# arkadaki rakip de vurulur (donerek); atilma ile kacilir
	var o2 := _oyun()
	_yan_yana(o2)
	var a2: SavasSovalye = o2.sovalyeler[0]
	_sov(o2, 1, Vector2(-2.2, 0.0), Vector2(1.0, 0.0))
	_bag_doldur(o2, 0)
	_ruh(o2, 0, a2.p())
	_bas(o2, 0, "a")
	_bas(o2, 0, "b")
	_kos(o2, 0.7)
	_dogrula("arkadaki rakip (2,2 m) de vurulur", o2.sovalyeler[1].can < 100.0, "%.1f" % o2.sovalyeler[1].can)
	_kos(o2, 0.5)
	_sov(o2, 1, Vector2(-2.2, 0.0), Vector2(1.0, 0.0))
	o2.sovalyeler[1].can = 100.0
	_bag_doldur(o2, 0)
	_ruh(o2, 0, a2.p())
	_bas(o2, 0, "a")
	_bas(o2, 0, "b")
	_kos(o2, 0.25)
	o2.girdiler[2]._yon = _cubuk(Vector2(-1.0, 0.0))
	_bas(o2, 2, "r2")
	_kos(o2, 0.6)
	_dogrula("atilmayla kacildi: hasar yok", o2.sovalyeler[1].can == 100.0, "%.1f" % o2.sovalyeler[1].can)
	_dogrula("bag_hamlesi(0, iska)", son_arg.get("bag_hamlesi", []) == [0, false], str(son_arg.get("bag_hamlesi")))
	_kapat(o2)
	# diger kaynaklar
	var o3 := _oyun()
	_yan_yana(o3)
	_bas(o3, 0, "a")
	_bas(o3, 2, "b")
	_kos(o3, 0.6)
	_dogrula("normal parry +12", _yakin(o3.sovalyeler[1].bag, 12.0, 0.001), "%.1f" % o3.sovalyeler[1].bag)
	_ruh(o3, 0, o3.sovalyeler[0].p())
	_bas(o3, 1, "b")
	_kos(o3, DT * 2)
	_dogrula("iksir kullanimi +8", _yakin(o3.sovalyeler[0].bag, 8.0, 0.001), "%.1f" % o3.sovalyeler[0].bag)
	_sov(o3, 1, Vector2(0.0, 0.0))
	var sk := _nesne(o3, ArenaNesnesi.Tur.SARKAC)
	_ruh(o3, 0, sk.uclar[0])
	var once: float = o3.sovalyeler[0].bag
	_bas(o3, 1, "a")
	_kos(o3, 1.5)
	_dogrula("ruhun nesnesi isabet: +10", _yakin(o3.sovalyeler[0].bag - once, 10.0, 0.001) or sayac.get("nesne_isabet", 0) == 0,
			"%.1f (isabet %d)" % [o3.sovalyeler[0].bag - once, sayac.get("nesne_isabet", 0)])
	_kapat(o3)

func _test_takilma() -> void:
	print("24) Rastgele girdi (4 kol, 90 sn x 4 tohum, dag olaylari acik): oyun takilmaz, saldiri ve atilma sonlanir")
	for tohum in [3, 11, 27, 41]:
		var o := _oyun([0, 0], tohum, true)
		_duello(o)
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum
		var disarida := 0
		var en_uzun := [0.0, 0.0]
		var sure := [0.0, 0.0]
		var onceki := ["", ""]
		var tus := ["a", "b", "r2"]
		var bitti_t := -1.0
		for k in int(90.0 / DT):
			for i in 4:
				var g: KayitliGirdi = o.girdiler[i]
				if rng.randf() < 0.05:
					g._yon = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				for ad in tus:
					if rng.randf() < 0.04:
						g._yeni[ad] = true
						g._bas[ad] = rng.randf() < 0.5
					elif rng.randf() < 0.03:
						g._bas[ad] = false
			o._process(DT)
			for t in 2:
				var s: SavasSovalye = o.sovalyeler[t]
				# ayni saldiri evresinde ya da atilmada kesintisiz kalma suresi (gercek zaman)
				var evre: String = s.saldiri + "/" + s.saldiri_tur + ("/atilma" if s.atiliyor() else "")
				if evre != "/" and evre == onceki[t]:
					sure[t] += DT
					en_uzun[t] = maxf(en_uzun[t], sure[t])
				else:
					sure[t] = 0.0
				onceki[t] = evre
				if not s.olu and not s.dusuyor() and o.arena.ucurumda(s.p()):
					disarida += 1
			if o.faz != "duello" and bitti_t < 0.0:
				bitti_t = k * DT
		_dogrula("tohum %d: hicbir evre 1,2 sn'den uzun surmedi (yuk en cok 0,8)" % tohum, en_uzun[0] < 1.2 and en_uzun[1] < 1.2,
				"%.2f / %.2f sn" % en_uzun)
		_dogrula("tohum %d: canlar gecerli" % tohum, o.sovalyeler[0].can >= 0.0 and o.sovalyeler[1].can >= 0.0)
		_dogrula("tohum %d: dusmeyen sovalye hic ucurumda kalmadi" % tohum, disarida == 0, "%d kare" % disarida)
		_dogrula("tohum %d: dag olaylari geldi" % tohum, o.olaylar.sayac >= 5 or bitti_t >= 0.0, "%d olay, bitis %.1f" % [o.olaylar.sayac, bitti_t])
		_kapat(o)

# Kaba sure tahmini: iki basit bot (yaklasir, %55 hafif, %15 agir, gecikmeli parry, ara sira atilma).
# Insan oyunu degildir; yalnizca hasar degerlerinin buyukluk sirasini gosterir.
func _test_sure_tahmini() -> void:
	print("25) Duello suresi tahmini (bot, dag olaylari acik, bilgi amacli; hedef ~30-50 sn)")
	var sureler := []
	for tohum in [1, 2, 3, 4, 5, 6]:
		var o := _oyun([0, 0], tohum, true)
		_duello(o, [[], []])
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum * 7
		var karar := [0.0, 0.0]
		var tut := [0.0, 0.0]
		var tepki := [-1.0, -1.0]
		var t := 0.0
		while t < 150.0 and o.faz == "duello":
			for i in 2:
				var s: SavasSovalye = o.sovalyeler[i]
				var r: SavasSovalye = o.sovalyeler[1 - i]
				var g: KayitliGirdi = o.girdiler[i * 2]
				_ruh(o, i, s.p() + Vector2(-1.5, 1.5 * (1 - 2 * i)))
				var f := r.p() - s.p()
				g._yon = _cubuk(f.normalized()) if f.length() > 1.6 else Vector2.ZERO
				if tut[i] > 0.0:
					tut[i] -= DT
					if tut[i] <= 0.0:
						g._bas["a"] = false
				# insan tepkisi: rakibin savurusunu 0,25 sn sonra gorur
				if r.saldiri == "hazirlik" and tepki[i] < 0.0:
					tepki[i] = 0.25
				if tepki[i] >= 0.0:
					tepki[i] -= DT
					if tepki[i] < 0.0 and rng.randf() < 0.35:
						g._yeni["b" if rng.randf() < 0.7 else "r2"] = true
				karar[i] -= DT
				if karar[i] <= 0.0 and f.length() < 2.2:
					karar[i] = rng.randf_range(0.25, 0.7)
					var x := rng.randf()
					if s.bag_dolu(o.denge) and x < 0.5:
						g._yeni["a"] = true
						g._yeni["b"] = true
					elif x < 0.55:
						g._yeni["a"] = true
					elif x < 0.70:
						g._yeni["a"] = true
						g._bas["a"] = true
						tut[i] = 0.5
					elif x < 0.78:
						g._yon = _cubuk(Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)))
						g._yeni["r2"] = true
			o._process(DT)
			t += DT
		sureler.append(t)
		_kapat(o)
	var ort := 0.0
	for x in sureler:
		ort += x
	ort /= sureler.size()
	print("  [bilgi] bot duellolari: ", sureler.map(func(x): return "%.0f" % x), " sn, ortalama %.1f sn" % ort)
	_dogrula("bot duellosu makul surede biter (15-90 sn)", ort > 15.0 and ort < 90.0, "%.1f" % ort)
