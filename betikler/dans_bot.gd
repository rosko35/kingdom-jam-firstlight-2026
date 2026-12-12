class_name DansBot
extends Girdi

# Olum Dansi icin sahte oyuncu (yalnizca test ve ekran goruntusu araci; oyunda kullanilmaz).
# Notalari zamaninda basar, tutmalari sonuna kadar tutar. kusur: notayi atlama olasiligi,
# yanlis: yanlis tusa basma olasiligi, sapma: zamanlama kaymasi (sn, + gec).
# zorla_kacir: bir sonraki notayi kesin atlar (ekran araci: tekleme goruntusu).

var oyun: Node = null
var oyuncu_i := 0
var kusur := 0.0
var yanlis := 0.0
var sapma := 0.0
var zorla_kacir := 0
var acik := true
var _rng := RandomNumberGenerator.new()
var _karar := {}                 # nota sirasi -> "vur" / "atla" / "yanlis"
var _yanlis_tus := {}

func _init(p_oyun: Node, p_oyuncu: int, tohum := 1) -> void:
	super(p_oyuncu, -1)
	oyun = p_oyun
	oyuncu_i = p_oyuncu
	_rng.seed = tohum * 977 + p_oyuncu

func guncelle() -> void:
	_onceki = _basili.duplicate()
	_basili = {}
	if not acik or oyun == null or not oyun.dans_suruyor():
		return
	var o: DansOyuncu = oyun.oyuncular[oyuncu_i]
	var simdi: float = oyun.muzik_t - oyun.denge.ses_gecikmesi
	var sonra: float = simdi + oyun.son_dt
	# tutulan nota: sonuna kadar basili
	if o.tutulan >= 0:
		var tn: Dictionary = o.notalar[o.tutulan]
		if sonra < float(tn["bitis"]) + 0.02:
			_basili[tn["tuslar"][0]] = true
	for i in range(o.ilk, o.notalar.size()):
		var n: Dictionary = o.notalar[i]
		var hedef: float = n["t"] + sapma
		if hedef > sonra + 0.5:
			break
		if o.durum[i] != DansOyuncu.D.BEKLIYOR:
			continue
		if hedef <= simdi or hedef > sonra:
			continue
		var k: String = _karar.get(i, "")
		if k == "":
			k = "vur"
			if zorla_kacir > 0:
				zorla_kacir -= 1
				k = "atla"
			elif _rng.randf() < kusur:
				k = "atla"
			elif _rng.randf() < yanlis:
				k = "yanlis"
			_karar[i] = k
		match k:
			"vur":
				for tu in n["tuslar"]:
					_basili[tu] = true
			"yanlis":
				var tus: String = n["tuslar"][0]
				var baska := "b" if tus != "b" else "daire"
				_basili[baska] = true

func titret(_z: float, _g: float, _s: float) -> void:
	pass

func titresimi_durdur() -> void:
	pass

func bagli() -> bool:
	return true
