extends SceneTree

# Duello olcum betigi: bot maclariyla denge olcer. Oyun kurallari burada KOPYALANMAZ; gercek duello.gd
# dugumu (cizimsiz) surulur, yalniz bot girdisi ve kayit okuma vardir.
#   Godot --headless --path . --script res://betikler/duello_olcumu.gd -- --n 60 [--bas 1] [--zorluk 0.7]
#       [--zorluk-kirmizi X] [--denge ad=deger,ad=deger]
#   --zorluk-kirmizi: kirmizi takim botlarinin zorlugu (verilmezse ayni); taraf avantajini degil bot farkini olcer.
#   --denge: tek seferlik denge denemesi (or. --denge sovalye_can=120,top_hasari=10); dosyayi DEGISTIRMEZ.
# Not: botlar insan degildir; sureler ve oranlar yon gosterir. Mavi / kirmizi ~%50 olmali (yapisal taraf
# avantaji yok); 60 macta +-%13 gurultu olagandir.

const DT := 1.0 / 60.0
const OyunT := preload("res://betikler/duello.gd")
const BotT := preload("res://betikler/duello_bot.gd")

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _arg(ad: String, v: String) -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(ad)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else v

func _yuzdelik(d: Array, q: float) -> float:
	if d.is_empty():
		return 0.0
	var s := d.duplicate()
	s.sort()
	return s[clampi(int(round(q * (s.size() - 1))), 0, s.size() - 1)]

func _ort(d: Array) -> float:
	if d.is_empty():
		return 0.0
	var t := 0.0
	for x in d:
		t += x
	return t / d.size()

func _calis() -> void:
	var n := int(_arg("--n", "60"))
	var bas := int(_arg("--bas", "1"))
	var zorluk := float(_arg("--zorluk", "0.7"))
	var zk := float(_arg("--zorluk-kirmizi", str(zorluk)))
	var ek := _arg("--denge", "")
	var mac_kazanma := [0, 0]
	var raunt_kazanma := [0, 0, 0]
	var skorlar := {}
	var sureler: Array = []
	var toplar: Array = []
	var patlamalar: Array = []
	var deflectler: Array = []
	var sektirmeler: Array = []
	var nedenler := {}
	var bitisler := {}
	var ilk_dusen := {"sovalye": 0, "ruh": 0}
	var takilan := 0
	var mac_sureleri: Array = []
	for i in n:
		var o: Node = OyunT.new()
		o.denge = load("res://betikler/duello_denge.tres").duplicate()
		if ek != "":
			for parca in ek.split(","):
				var kv := parca.split("=")
				if kv.size() == 2:
					if o.denge.get(kv[0]) == null:
						print("UYARI: dengede '%s' yok" % kv[0])
					else:
						o.denge.set(kv[0], float(kv[1]))
		o.sahte_kollar = []
		o.tohum = bas + i
		root.add_child(o)
		o.set_process(false)
		var b = BotT.new(bas + i, zorluk)
		b.zorluklar = [zorluk, zorluk, zk, zk]
		b.bagla(o, [0, 1, 2, 3])
		var kare := 0
		var sinir := int(600.0 / DT)
		while o.faz != "sonuc" and kare < sinir:
			o.adim(DT)
			kare += 1
		if o.faz != "sonuc":
			takilan += 1
		else:
			mac_kazanma[o.mac_kazanan] += 1
			var sk := "%d-%d" % [o.raunt_skor[0], o.raunt_skor[1]]
			skorlar[sk] = skorlar.get(sk, 0) + 1
			mac_sureleri.append(kare * DT)
		for k in o.raunt_kayitlari:
			raunt_kazanma[k["kazanan"]] += 1
			sureler.append(k["sure"])
			toplar.append(k["top"])
			patlamalar.append(k["patlama"])
			deflectler.append(k["deflect"])
			sektirmeler.append(k["sektirme"])
			bitisler[k["bitis"]] = bitisler.get(k["bitis"], 0) + 1
			var ilk := true
			for nk in k["nakavt"]:
				nedenler[nk["neden"]] = nedenler.get(nk["neden"], 0) + 1
				if ilk:
					ilk_dusen["sovalye" if nk["rol"] == 0 else "ruh"] += 1
					ilk = false
		root.remove_child(o)
		o.free()
	var biten := maxi(mac_kazanma[0] + mac_kazanma[1], 1)
	print("=== Duello olcumu: %d mac (tohum %d..%d), zorluk %.2f / %.2f%s ===" % [n, bas, bas + n - 1, zorluk, zk,
			("  denge: " + ek) if ek != "" else ""])
	print("mac: mavi %d (%%%.1f)  kirmizi %d (%%%.1f)  takilan %d  skorlar %s" % [mac_kazanma[0],
			100.0 * mac_kazanma[0] / biten, mac_kazanma[1], 100.0 * mac_kazanma[1] / biten, takilan, str(skorlar)])
	print("raunt: %d  mavi %d  kirmizi %d  berabere (tekrar) %d  bitis %s" % [sureler.size(), raunt_kazanma[0],
			raunt_kazanma[1], raunt_kazanma[2], str(bitisler)])
	print("raunt suresi: ort %.1f sn  p10 %.1f  p50 %.1f  p90 %.1f   mac suresi ort %.1f sn (aralar dahil)" % [
			_ort(sureler), _yuzdelik(sureler, 0.1), _yuzdelik(sureler, 0.5), _yuzdelik(sureler, 0.9),
			_ort(mac_sureleri)])
	print("raunt basina: top %.1f  buyuk patlama %.2f  deflect %.2f  kilicla sektirme %.2f" % [_ort(toplar),
			_ort(patlamalar), _ort(deflectler), _ort(sektirmeler)])
	var toplam := 0
	for ad in nedenler:
		toplam += nedenler[ad]
	var satir := ""
	var adlar := nedenler.keys()
	adlar.sort()
	for ad in adlar:
		satir += "%s %d (%%%.0f)  " % [ad, nedenler[ad], 100.0 * nedenler[ad] / maxi(toplam, 1)]
	print("nakavt nedeni (%d): %s" % [toplam, satir])
	print("rauntta ilk dusen: sovalye %d  ruh %d" % [ilk_dusen["sovalye"], ilk_dusen["ruh"]])
	quit(0)
