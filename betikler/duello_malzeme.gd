class_name DuelloMalzeme
extends RefCounted

# Duello ASCII malzeme tablosu (Dokular.rampa / Dokular.atlas'a verilir). Sira = malzeme kimligi;
# efektler/duello.gdshader ayni sayilari kullanir. Renkler yer tutucu (Kaan yeniden cizer).
# Mekan: gece, tas bir kale avlusu / kucuk kolezyum. Zemin notr-soguk gri (takim renkleri, bronz zirh
# ve piksel efektler one ciksin), isik havuzlari mesalelerden sicak.

enum M { BOS, TAS, DERZ, ARMA, YOSUN, KENAR, DUVAR, NIS, SUTUN, BASAMAK, SANCAK, SEYIRCI, GOK, DEMIR }

const LISTE := [
	{"g": [" "], "c": ["#000000", "#000000"], "fill": 0.0},
	# buyuk kesme tas plakalar
	{"g": [".", ",", ":", ";", "-", "=", "+", "o", "%", "#"],
	 "c": ["#0d0e13", "#262a33", "#474d58", "#6d7480", "#9aa1ab"], "fill": 0.54},
	# derz ve catlak
	{"g": [".", ",", ":", "-", "="],
	 "c": ["#050508", "#101218", "#1c2028", "#2a2f39", "#3b414c"], "fill": 0.6},
	# ortadaki silik arma (asinmis bronz kakma)
	{"g": [".", ":", "+", "x", "X", "#"],
	 "c": ["#0e0b08", "#2b2218", "#51412a", "#7c6540", "#b09562"], "fill": 0.52},
	# yosun
	{"g": [".", ",", ";", ":", "*", "%"],
	 "c": ["#04080a", "#0e1c14", "#1c3222", "#30502f", "#4f7444"], "fill": 0.55},
	# kenar taslari / korkuluk
	{"g": [".", ":", "=", "#", "H", "M"],
	 "c": ["#0a0b10", "#2a2e38", "#525a66", "#808894", "#b6bcc6"], "fill": 0.58},
	# arka duvar (kaba yontu bloklar)
	{"g": [".", ":", ";", "-", "=", "#", "H"],
	 "c": ["#08080c", "#1b1c24", "#30333e", "#4a4f5b", "#6e7480"], "fill": 0.56},
	# kemer nisi (karanlik)
	{"g": [".", ":", "|", "!"],
	 "c": ["#020204", "#07070b", "#0e0f15", "#171922", "#242733"], "fill": 0.6},
	# kolon
	{"g": [".", ":", "|", "!", "I", "#"],
	 "c": ["#0a0b0f", "#22252e", "#424854", "#6c7482", "#a4acb8"], "fill": 0.56},
	# basamak
	{"g": [".", ":", "-", "=", "#"],
	 "c": ["#050609", "#14161d", "#262a33", "#3d434e", "#5a616d"], "fill": 0.58},
	# sancak (notr; golgelendirici takim rengine boyar)
	{"g": [".", ":", "|", "!", "#", "@"],
	 "c": ["#0c0c0c", "#343434", "#6c6c6c", "#a8a8a8", "#e8e8e8"], "fill": 0.6},
	# seyirci siluetleri
	{"g": [".", ":", "o", "n"],
	 "c": ["#030305", "#0a0a10", "#14151d", "#20222c", "#2e313d"], "fill": 0.62},
	# puslu gece gogu
	{"g": [".", "'", ".", "*"],
	 "c": ["#020206", "#06070f", "#0c0f1c", "#151a2c", "#262d44"], "fill": 0.66},
	# demir (ates canagi, parmaklik)
	{"g": [".", ":", "=", "#"],
	 "c": ["#040404", "#14110f", "#2c2620", "#4a4036", "#70624f"], "fill": 0.6},
]

const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254

# SUNUM KAMERASI (varsayim): ASCII izgarasi olcek her kare degisince butun ekranda harf titremesi yapar
# (Hayat Kosusu H2'de olculen kok neden). Bu yuzden sunum katmanlari sim'in yumusak yakinlasmasini
# KULLANMAZ: olcek sabit (taban olcek, butun arena kadrajda), kamera tam piksel ve yalniz sarsintiyla oynar.
# false yapilirsa sim'in kamerasi (oyun.olcek / oyun.kam) aynen kullanilir.
const SABIT_KAMERA := true

# Donus: [olcek (px/m), kam (dunya pikseli; ekran = izdusum * olcek - kam, sarsinti dahil)]
static func gorus(oyun) -> Array:
	if not SABIT_KAMERA or oyun.kamera_sinemada:      # bond ulti sinematigi: kisa sureli yakin kamera
		return [oyun.olcek, oyun.kam - oyun.sarsinti]
	var ol: float = oyun.taban_olcek()
	var merkez := Vector2(0.0, -oyun.denge.kamera_ust_z * IZ * 0.5)
	var alan: Rect2 = oyun.denge.kamera_alan
	return [ol, (merkez * ol - alan.get_center()).round() - oyun.sarsinti]

# Mesaleler (u, v, z): golgelendiricideki isik havuzlari ve duello_efekt'teki alev sprite'lari ayni
# listeyi kullanir. Arka duvarlarin payandalarinda. yer tutucu
static func mesaleler(yari: Vector2) -> Array[Vector3]:
	var l: Array[Vector3] = []
	var z := 2.3
	l.append(Vector3(-yari.x + 0.25, -yari.y * 0.5, z))
	l.append(Vector3(-yari.x + 0.25, yari.y * 0.5, z))
	l.append(Vector3(-yari.x * 2.0 / 3.0, yari.y - 0.25, z))
	l.append(Vector3(0.0, yari.y - 0.25, z))
	l.append(Vector3(yari.x * 2.0 / 3.0, yari.y - 0.25, z))
	# on taraftaki ates canaklari (zeminin DISINDA, basamaklarda; z < 1,5 = canak): on yariyi aydinlatir
	l.append(Vector3(yari.x + 1.0, yari.y * 0.35, 0.75))
	l.append(Vector3(yari.x + 1.0, -yari.y - 1.0, 0.75))
	l.append(Vector3(-yari.x * 0.35, -yari.y - 1.0, 0.75))
	return l
