class_name KosuMalzeme
extends RefCounted

# Hayat Kosusu ASCII malzeme tablosu (Dokular.MALZEME ile ayni yapi; Dokular.rampa/atlas'a verilir).
# Sira = malzeme kimligi; efektler/kosu.gdshader ayni sayilari kullanir. Renkler yer tutucu (Kaan).
# Oluler diyari: soguk ve tekinsiz palet (mor-gri kaya, soluk yesil ruh isiklari, dipsiz sisli bosluk);
# takim renkleri (mavi / kirmizi) kaya kenarlarinda ve karakterlerde one ciksin diye zemin dusuk doygun.

enum M { BOS, TAS, KENAR, YUZ, SIS, RUH_ISIGI, DAG, RUN, UYARI, ALEV, RUZGAR, YOSUN, DAG_YUZ, NEHIR, KEMIK, ZINCIR, ALTIN, PUS, UYARI_DUSEN, UYARI_KUTUK, OK_Y, OK_YS, OK_G, OK_I, UYARI_ALEV }

const LISTE := [
	{"g": [" "], "c": ["#000000", "#000000"], "fill": 0.0},
	# suzulen kayanin ustu: soguk mor-gri tas
	{"g": [".", ",", ":", ";", "-", "=", "+", "o", "%", "#"],
	 "c": ["#0e0c14", "#2a2636", "#4a4560", "#77708e", "#aaa3c0"], "fill": 0.52},
	# kaya ustunun kenari: acik, keskin (golgelendirici serit takiminin rengine boyar)
	{"g": [".", ":", "-", "=", "#", "H"],
	 "c": ["#10141a", "#3a4656", "#7a8aa0", "#bccadc", "#f4f8ff"], "fill": 0.58},
	# kayanin yan yuzu ve sarkiti: koyu, katmanli
	{"g": [".", ":", ";", "|", "!", "#"],
	 "c": ["#0a0a10", "#201e2c", "#383450", "#565070", "#7e7696"], "fill": 0.55},
	# dipsiz bosluk: koyu mor sis, yavasca akar
	{"g": [".", "-", "~", "~", "=", "≈"],
	 "c": ["#04050a", "#0c0e18", "#1a1c2e", "#2c2c48", "#484268"], "fill": 0.5, "neutral": 0.1},
	# bosluktaki ruh isiklari: soluk yesil
	{"g": [".", ":", "o", "o", "*"],
	 "c": ["#0a1a14", "#1e5a40", "#4ab88a", "#9cf0c8", "#effff6"], "fill": 0.55},
	# dag duzlugu (baslangic ve bitis): koyu tas, seyrek soluk ot
	{"g": [".", ",", ":", ";", "=", "+", "#", "M"],
	 "c": ["#0c0d10", "#24262e", "#41434e", "#646776", "#9296a6"], "fill": 0.52},
	# runler (checkpoint halkasi, bitis cizgisi; notr, golgelendirici boyar)
	{"g": [".", "+", "*", "x", "#", "@"],
	 "c": ["#101010", "#3a3a3a", "#7a7a7a", "#c0c0c0", "#ffffff"], "fill": 0.6},
	# tuzak uyarisi: taranmis alan (notr; golgelendirici uyari rengine boyar)
	{"g": ["/", "/", "\\", "x", "X"],
	 "c": ["#101010", "#404040", "#909090", "#d8d8d8", "#ffffff"], "fill": 0.55},
	# ruh alevi: soluk yesil-turkuaz hayalet ates
	{"g": [".", "'", "^", "*", "#", "@"],
	 "c": ["#04140e", "#0a4a36", "#1fb08a", "#7affd8", "#eafff8"], "fill": 0.5},
	# ruzgar cizgileri (notr beyaz-mavi)
	{"g": [".", "-", "~", "=", "#"],
	 "c": ["#101418", "#40505c", "#8ca0b0", "#d0e0ec", "#ffffff"], "fill": 0.45},
	# kaya ustunde soluk parlayan yosun
	{"g": [".", ",", ";", ":", "*", "%"],
	 "c": ["#05080a", "#0e2420", "#1e4a3e", "#3a7a66", "#6ab09a"], "fill": 0.55},
	# dag yamaci (ucurum)
	{"g": [".", ":", ";", "|", "!", "#"],
	 "c": ["#060608", "#15151c", "#272733", "#3d3d4e", "#5a5a70"], "fill": 0.55},
	# 13 ruh nehri: en altta yavas akan soluk yesil (suruklenen yuzler ve eller)
	{"g": [".", "-", "~", "~", "=", "o", "@"],
	 "c": ["#02100c", "#0a3428", "#1c6e58", "#58cfa8", "#d6fff0"], "fill": 0.55},
	# 14 dev iskelet kemigi (soguk soluk kemik)
	{"g": [".", ":", "-", "=", "o", "O", "@"],
	 "c": ["#08090a", "#252a2a", "#565e5c", "#9aa6a2", "#e2ebe6"], "fill": 0.55},
	# 15 kayalari tutan dev zincir
	{"g": [".", ":", "o", "8", "0", "@"],
	 "c": ["#07080b", "#1e222a", "#454c5a", "#808a9c", "#c8d0e0"], "fill": 0.5},
	# 16 altin: hayata donus kapisinin sicak isigi (soguk dunyadaki TEK sicak renk)
	{"g": [".", "+", "*", "#", "@"],
	 "c": ["#1a0e02", "#5a3a08", "#c08a1a", "#ffd23a", "#fff8d0"], "fill": 0.55},
	# 17 sisten yukselen daglar (uzak, puslu)
	{"g": [".", ":", ";", "^", "A", "M"],
	 "c": ["#05060a", "#0f111a", "#1c2030", "#323850", "#5a6282"], "fill": 0.55},
	# 18-19 tuzak uyarilari (YER TUTUCU; notr gri, golgelendirici turun rengine boyar; son cizim Kaan'in)
	# 18 dusen kaya: catlak ve asagi yonlu V / Y harfleri
	{"g": [".", "'", "/", "\\", "V", "Y"],
	 "c": ["#101010", "#505050", "#a0a0a0", "#e0e0e0", "#ffffff"], "fill": 0.55},
	# 19 kutuk: sarkac seridi
	{"g": [".", "-", "=", "#", "H"],
	 "c": ["#101010", "#484848", "#989898", "#dcdcdc", "#ffffff"], "fill": 0.55},
	# 20 ruzgar +u (sag-asagi): govde \ ve = , ucu >
	{"g": [".", "-", "\\", "=", ">"],
	 "c": ["#101010", "#505050", "#a0a0a0", "#e0e0e0", "#ffffff"], "fill": 0.5},
	# 21 ruzgar -u (sol-yukari): govde \ ve = , ucu <
	{"g": [".", "-", "\\", "=", "<"],
	 "c": ["#101010", "#505050", "#a0a0a0", "#e0e0e0", "#ffffff"], "fill": 0.5},
	# 22 ruzgar -v (sol-asagi): govde / ve = , ucu <
	{"g": [".", "-", "/", "=", "<"],
	 "c": ["#101010", "#505050", "#a0a0a0", "#e0e0e0", "#ffffff"], "fill": 0.5},
	# 23 ruzgar +v (sag-yukari): govde / ve = , ucu >
	{"g": [".", "-", "/", "=", ">"],
	 "c": ["#101010", "#505050", "#a0a0a0", "#e0e0e0", "#ffffff"], "fill": 0.5},
	# 24 ruh alevi uyarisi: yukselen kivilcim harfleri (seyrek dolgu, soguk yesile boyanir)
	{"g": [".", "'", "^", "*", "+"],
	 "c": ["#101010", "#505050", "#a0a0a0", "#e0e0e0", "#ffffff"], "fill": 0.28},
]
