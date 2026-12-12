extends Label
# YER TUTUCU GOSTERGE: yalniz test icin. Gostergeler D'nin isi; D bunu degistirecek/silecek.

@export var tur_yolu: NodePath

@onready var tur: AlevDiyari = get_node(tur_yolu)

const ADLAR := ["Mavi", "Kirmizi"]
const DURUM_ADI := ["yarista", "BITIRDI", "YANDI"]


func _process(_delta: float) -> void:
	var satirlar: PackedStringArray = []
	match tur.asama:
		AlevDiyari.Asama.GERI_SAYIM:
			satirlar.append("GERI SAYIM: %d" % ceili(tur.geri_sayim))
		AlevDiyari.Asama.OYUN:
			satirlar.append("SURE: %.1f" % tur.sure)
		AlevDiyari.Asama.SONUC:
			satirlar.append("SONUC  sure %.1f" % tur.sure)
	for i in 2:
		var s: Sovalye = tur.sovalyeler[i]
		var r: Ruh = tur.ruhlar[i]
		var odun := "isi %3.0f" % s.odun.isi
		match s.odun.durum:
			Odun.Durum.TUTUSTU:
				odun += " TUTUSTU %.1f" % s.odun.kalan
			Odun.Durum.YANDI:
				odun += " YANDI %.1f" % s.odun.kalan
		satirlar.append("%s: %s | enerji %3.0f | lava %.1f m | %s" % [ADLAR[i], odun,
				r.enerji, tur.lav.uzaklik(s), DURUM_ADI[tur.durumlar[i]]])
	if tur.asama == AlevDiyari.Asama.SONUC:
		satirlar.append("PUAN  Mavi %d - Kirmizi %d" % [tur.puanlar[1], tur.puanlar[2]])
	if tur.get_tree().paused:
		satirlar.append("DURAKLATILDI")
	text = "\n".join(satirlar)
