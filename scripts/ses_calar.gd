class_name SesCalar
extends RefCounted
## Plandaki ses kurallari (CLAUDE.md Bolum 9 ve 5.2):
## - Sik calan seslerin 3-4 cesidi olur; her calista rastgele biri secilir.
## - Her calista perde +-%10 oynatilir.
## - Dunyadaki sesler normal AudioStreamPlayer ile calinir (konumlu degil).
## - Sol seridin sesleri hafif sola, sagdakinin hafif saga kaydirilir
##   (kaydirma EfektSol / EfektSag bus'larindaki AudioEffectPanner ile yapilir).
##
## Kullanim:
##   const ADIM := [preload("res://assets/audio/adim_1.wav"), preload("res://assets/audio/adim_2.wav")]
##   SesCalar.cal(self, ADIM, SesCalar.Serit.SOL)
##   var dongu := SesCalar.cal(self, [tutme_sesi], SesCalar.Serit.SAG)  # dongulu ses: durdurmak icin dongu.queue_free()

enum Serit { ORTA, SOL, SAG }

const PERDE_OYNAMASI := 0.1  # +-%10

const BUS_MUZIK := &"Muzik"
const BUS_EFEKT := &"Efekt"
const BUS_ORTAM := &"Ortam"
const BUS_EFEKT_SOL := &"EfektSol"
const BUS_EFEKT_SAG := &"EfektSag"


## Cesitlerden rastgele birini, perdesi +-%10 oynatilmis olarak calar.
## Ses `sahip` dugumunun cocugu olarak eklenir; sahip silinirse ses de durur.
## Tek seferlik sesler bitince kendini siler. Dongulu sesler calmaya devam eder;
## donen oynaticiyi saklayip queue_free() ile durdurun.
## `bus` verilirse seritten bagimsiz o bus kullanilir (or. BUS_ORTAM).
static func cal(sahip: Node, cesitler: Array, serit := Serit.ORTA,
		ses_db := 0.0, bus := &"") -> AudioStreamPlayer:
	if cesitler.is_empty():
		push_warning("SesCalar.cal: cesit listesi bos")
		return null
	var oynatici := AudioStreamPlayer.new()
	oynatici.stream = cesitler.pick_random()
	oynatici.pitch_scale = randf_range(1.0 - PERDE_OYNAMASI, 1.0 + PERDE_OYNAMASI)
	oynatici.volume_db = ses_db
	oynatici.bus = bus if bus != &"" else serit_busu(serit)
	oynatici.finished.connect(oynatici.queue_free)
	sahip.add_child(oynatici)
	if oynatici.is_inside_tree():
		oynatici.play()
	else:
		oynatici.autoplay = true  # sahip sahne agacina girince calar
	return oynatici


## Seride gore efekt bus'i: SOL -> EfektSol, SAG -> EfektSag, ORTA -> Efekt.
static func serit_busu(serit: Serit) -> StringName:
	match serit:
		Serit.SOL:
			return BUS_EFEKT_SOL
		Serit.SAG:
			return BUS_EFEKT_SAG
	return BUS_EFEKT
