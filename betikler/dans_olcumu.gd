extends SceneTree

# Olum Dansi olcum araci (12 Aralik, Ali karari 1-2: skor kartopu ve bag bonusu bandi). Yalniz olcer, deger degistirmez.
# Calistirma: Godot --headless --path . --script res://betikler/dans_olcumu.gd
# Isteke bagli: -- --tohum 10 (tohum sayisi), -- --hizli (yalniz 6 tohum)
# 20 tohum x kusur 0 / %5 / %10 / %20 (iki takim ayni kusurla oynar, her biri ayri ornek). Cikti tek tablo + "BANT:" satiri.
# Kabul bandi (opus_lead modeli): kusursuz/%20 3,5-4,0; kusursuz/%5 <= 1,6; bagin kusursuza katkisi >= +%50;
# bag suresi %10 kaciranda >= 10 sn. Bant tutmazsa deger degistirilmez, olcum raporlanir.

const DT := 1.0 / 60.0
const KUSURLAR := [0.0, 0.05, 0.10, 0.20]

var tohum_sayisi := 20

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _oyun(tohum: int, bag_katsayi := -1) -> Node:
	var o: Node = load("res://sahneler/olum_dansi.tscn").instantiate()
	o.denge = load("res://betikler/dans_denge.tres").duplicate()
	if bag_katsayi >= 0:
		o.denge.bag_katsayi = bag_katsayi
	o.tohum = tohum
	root.add_child(o)
	o.set_process(false)
	o.get_node("Karakterler").set_process(false)
	o.get_node("Arayuz/Gosterge").set_process(false)
	o.tur_sifirla()
	return o

func _bot_kur(o: Node, kusurlar: Array) -> void:
	for i in 4:
		var b := DansBot.new(o, i, 3)
		b.kusur = kusurlar[i]
		o.girdiler[i] = b

# Bir tur oynar; takim basina {skor, bag_sure, ilk_bag, ortak_asama[3], ortak_toplam, nota[2]}
func _tur(tohum: int, kusurlar: Array, bag_katsayi := -1) -> Array:
	var o := _oyun(tohum, bag_katsayi)
	_bot_kur(o, kusurlar)
	var n := 0
	while o.faz == "geri_sayim" and n < 1000:
		o._process(DT)
		n += 1
	var bag_kare := [0, 0]
	var ilk_bag := [-1.0, -1.0]
	n = 0
	while o.faz != "sonuc" and n < 60 * 150:
		o._process(DT)
		for t in 2:
			if o.bag_aktif[t]:
				bag_kare[t] += 1
				if ilk_bag[t] < 0.0:
					ilk_bag[t] = o.muzik_t
		n += 1
	var sonuc := []
	for t in 2:
		var sv: DansOyuncu = o.oyuncular[t * 2]
		var rh: DansOyuncu = o.oyuncular[t * 2 + 1]
		var asama := [0, 0, 0]
		var mevcut := [0, 0, 0]
		for i in sv.notalar.size():
			var nn: Dictionary = sv.notalar[i]
			if not nn.get("ortak", false):
				continue
			var a: int = nn["asama"] - 1
			mevcut[a] += 1
			# es notasi ayni t'de
			for j in rh.notalar.size():
				if is_equal_approx(float(rh.notalar[j]["t"]), float(nn["t"])):
					if sv.durum[i] == DansOyuncu.D.ISABET and rh.durum[j] == DansOyuncu.D.ISABET and sv.kalite[i] > 0 and rh.kalite[j] > 0:
						asama[a] += 1
					break
		sonuc.append({"skor": o.takim_puani(t), "bag_sure": bag_kare[t] * DT, "ilk_bag": ilk_bag[t],
				"ortak_asama": asama, "ortak_mevcut": mevcut, "nota": [sv.notalar.size(), rh.notalar.size()],
				"ortak_hamle": sv.notalar.filter(func(x): return x.get("ortak", false)).size()})
	o.titresim.hepsini_durdur(o)
	o.queue_free()
	return sonuc

func _ort(a: Array) -> float:
	var s := 0.0
	for x in a:
		s += float(x)
	return s / maxf(a.size(), 1)

func _calis() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--hizli"):
		tohum_sayisi = 6
	var ix := args.find("--tohum")
	if ix >= 0 and ix + 1 < args.size():
		tohum_sayisi = int(args[ix + 1])
	var tohumlar := range(1, tohum_sayisi + 1)
	var skor := {}      # kusur -> [skorlar]
	var bag_sure := {}
	var ilk_bag := {}
	var ilk_bag_yok := {}
	var ortak_as := [[], [], []]   # kusursuz: asama basina tur basina ortak isabet
	var ortak_mev := [[], [], []]
	var nota_rol := [[], []]
	var ortak_hamle := []
	var d: DansDenge = load("res://betikler/dans_denge.tres")
	for k in KUSURLAR:
		skor[k] = []
		bag_sure[k] = []
		ilk_bag[k] = []
		ilk_bag_yok[k] = 0
	for th in tohumlar:
		for k in KUSURLAR:
			var r := _tur(th, [k, k, k, k])
			for takim in r:
				skor[k].append(takim["skor"])
				bag_sure[k].append(takim["bag_sure"])
				if takim["ilk_bag"] >= 0.0:
					ilk_bag[k].append(takim["ilk_bag"])
				else:
					ilk_bag_yok[k] += 1
				if k == 0.0:
					for a in 3:
						ortak_as[a].append(takim["ortak_asama"][a])
						ortak_mev[a].append(takim["ortak_mevcut"][a])
		# rol basina nota (dizi): bir kez
		var z := DansDizisi.uret(d, th)
		for rol in 2:
			nota_rol[rol].append(z.akislar[rol].size())
		ortak_hamle.append(z.akislar[0].filter(func(x): return x.get("ortak", false)).size())
	# tasima ve bag'siz kusursuz (az ornek: 10 tohum)
	var tasima_sv := []
	var tasima_rh := []
	var bagsiz := []
	for th in tohumlar:
		var r1 := _tur(th, [0.0, 0.2, 0.0, 0.2])        # mavi: sovalye kusursuz + ruh %20
		var r2 := _tur(th, [0.2, 0.0, 0.2, 0.0])        # mavi: sovalye %20 + ruh kusursuz
		tasima_sv.append(r1[0]["skor"])
		tasima_rh.append(r2[0]["skor"])
		var r3 := _tur(th, [0.0, 0.0, 0.0, 0.0], 1)      # bag katsayisi 1 = bag bonusu etkisiz
		bagsiz.append(r3[0]["skor"])
	var s0 := _ort(skor[0.0])
	var oran: Dictionary = {}
	for k in KUSURLAR:
		oran[k] = s0 / maxf(_ort(skor[k]), 1.0)
	var bag_katki := s0 / maxf(_ort(bagsiz), 1.0) - 1.0
	print("\n== OLUM DANSI OLCUMU: %d tohum x 4 kusur (her tur iki takim) ==" % tohum_sayisi)
	print("denge: esik %s, tavan x%d, bag x%d, ortak isabet %d, x2 sarti %s, ses gecikmesi %.2f" % [
			str(d.carpan_esikleri), d.carpan_tavani, d.bag_katsayi, d.bag_ortak_isabet, str(d.bag_x2_sarti), d.ses_gecikmesi])
	print("\nkusur   ort.skor   kusursuz/x   bag suresi(sn)  ilk bag ort / en gec (sn)   bag hic acilmayan")
	for k in KUSURLAR:
		var gec := 0.0
		for x in ilk_bag[k]:
			gec = maxf(gec, x)
		print("%%%-5d %9.0f %11.2f %15.1f   %10.1f / %-6.1f          %d / %d" % [roundi(k * 100), _ort(skor[k]), oran[k],
				_ort(bag_sure[k]), _ort(ilk_bag[k]), gec, ilk_bag_yok[k], skor[k].size()])
	print("\ntasima: sovalye kusursuz + ruh %%20 -> %.0f (kusursuza %.2f kat asagi); sovalye %%20 + ruh kusursuz -> %.0f (%.2f)" % [
			_ort(tasima_sv), s0 / maxf(_ort(tasima_sv), 1.0), _ort(tasima_rh), s0 / maxf(_ort(tasima_rh), 1.0)])
	print("bag'siz kusursuz skor %.0f, bagli %.0f -> bagin katkisi %+.0f%%" % [_ort(bagsiz), s0, bag_katki * 100.0])
	print("\nkusursuz turda ortak vurus (iki esin ayni notayi isabetle vurdugu; dizideki ortak nota):")
	for a in 3:
		print("  asama %d: tur basina ort %.1f (en az %d, en cok %d); dizide %.1f" % [a + 1, _ort(ortak_as[a]),
				ortak_as[a].min(), ortak_as[a].max(), _ort(ortak_mev[a])])
	var toplam := []
	for i in ortak_as[0].size():
		toplam.append(ortak_as[0][i] + ortak_as[1][i] + ortak_as[2][i])
	print("  toplam: ort %.1f (en az %d, en cok %d); dizideki ortak nota ort %.1f" % [_ort(toplam), toplam.min(), toplam.max(), _ort(ortak_hamle)])
	print("rol basina nota (final dahil): sovalye ort %.1f, ruh ort %.1f, fark ort %+.1f (sovalye - ruh)" % [
			_ort(nota_rol[0]), _ort(nota_rol[1]), _ort(nota_rol[0]) - _ort(nota_rol[1])])
	var farklar := []
	for i in nota_rol[0].size():
		farklar.append(nota_rol[0][i] - nota_rol[1][i])
	print("  tohum basina fark: en az %d, en cok %d" % [farklar.min(), farklar.max()])
	var b1: bool = oran[0.2] >= 3.5 and oran[0.2] <= 4.0
	var b2: bool = oran[0.05] <= 1.6
	var b3 := bag_katki >= 0.5
	var b4 := _ort(bag_sure[0.10]) >= 10.0
	print("\nBANT: kusursuz/%%20 = %.2f (hedef 3,5-4,0) %s | kusursuz/%%5 = %.2f (<= 1,6) %s | bag katkisi %+.0f%% (>= +50) %s | bag suresi %%10 = %.1f sn (>= 10) %s" % [
			oran[0.2], "TUTTU" if b1 else "TUTMADI", oran[0.05], "TUTTU" if b2 else "TUTMADI", bag_katki * 100.0,
			"TUTTU" if b3 else "TUTMADI", _ort(bag_sure[0.10]), "TUTTU" if b4 else "TUTMADI"])
	quit(0)
