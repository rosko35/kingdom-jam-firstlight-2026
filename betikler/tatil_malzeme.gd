class_name TatilMalzeme
extends RefCounted

# Vice City Tatili ASCII malzeme tablosu (Dokular.MALZEME ile ayni yapi; Dokular.rampa/atlas'a verilir).
# Sira = malzeme kimligi; efektler/tatil.gdshader ayni sayilari kullanir. Renkler YER TUTUCU (Kaan).
#
# RENK YONU (takim karari, Emre 12-13 Aralik, ucuncu hali): "dogal renk + renk derecelendirme + neon isik".
# 1) Malzemeler GERCEK DUNYA renginde (asagidaki rampalar): kum kum rengi, cimen / yaprak yesil, govde
#    kahverengi, deniz mavi-turkuaz, tezgah ahsap ve boyali tente. Karakterler ve maskotlar kendi renginde.
# 2) Ustune golgelendiricide split-toning (efektler/tatil_renk.gdshaderinc): golgeler mora (#3B146B -> #7B208F),
#    orta tonlar hafifce macenta-pembeye, acik tonlar mercan / turuncu-sariya. Guc: denge > renk_tonlama
#    (0 = ham dogal renk). Figur katmani ayni fonksiyonu daha hafif kullanir (figur_tonlama, zayif).
# 3) Neon isik: iki tabela (macenta, pembe-turuncu), palmiye dibi lambalari ve ufuktaki gun batimi hucre
#    rengine renkli isik ekler (mesafeyle yumusak azalir). Bloom / bulaniklik / kare basina gurultu yok.
# 4) Gok alacakaranlik (koyu mor-lacivert -> ufukta macenta / mercan serit); oynanis alani orta parlaklikta.
# 5) Buyuk yuzeylerde doygunluk ~%60 ile sinirli (denge > doygunluk_siniri); harf / dolgu farki kucuk.
# Palet (derecelendirme ve vurgu renkleri): koyu mor #3B146B, mor #7B208F, macenta #C9349B, mercan pembe
# #F36A78, mercan #F87572, turuncu #FF9B55, sicak sari #FFB458.
const KOYU_MOR := Color("#3B146B")
const MOR := Color("#7B208F")
const MACENTA := Color("#C9349B")       # neon, tabela
const MERCAN_PEMBE := Color("#F36A78")
const MERCAN := Color("#F87572")
const TURUNCU := Color("#FF9B55")
const SICAK_SARI := Color("#FFB458")    # isik, altin
const PALET := [KOYU_MOR, MOR, MACENTA, MERCAN_PEMBE, MERCAN, TURUNCU, SICAK_SARI]

enum M { BOS, KUM, ISLAK_KUM, DENIZ, KOPUK, CIMEN, TOPRAK, YAPRAK, GOVDE, AHSAP, TENTE, GOK, GUNES, TABELA, CALI }

const LISTE := [
	{"g": [" "], "c": ["#000000", "#000000"], "fill": 0.0},
	# kum
	{"g": [".", ",", ":", "'", "-", "~"],
	 "c": ["#2e2418", "#6a5638", "#a88c60", "#d6bc8c", "#f0dcb0"], "fill": 0.8},
	# islak kum
	{"g": [".", ",", "-", "~"],
	 "c": ["#221c14", "#4a3e2c", "#76644a", "#9a8668", "#b8a686"], "fill": 0.8},
	# deniz: mavi-turkuaz
	{"g": [".", "-", "~", "="],
	 "c": ["#06141e", "#0c3450", "#16607c", "#2a8ea4", "#78c8cc"], "fill": 0.8},
	# kopuk
	{"g": [".", "o", "~", "*"],
	 "c": ["#34424c", "#6c808c", "#a8bac2", "#dce6ea", "#ffffff"], "fill": 0.8},
	# cimen
	{"g": [".", ",", "'", ";", "v", "w"],
	 "c": ["#4a4824", "#787236", "#a49c50", "#c8be74", "#ebe2a6"], "fill": 0.8},
	# orman zemini (toprak, yaprak dokuntusu)
	{"g": [".", ",", ":", ";", "%"],
	 "c": ["#4a4028", "#706240", "#968458", "#b8a676", "#d8c898"], "fill": 0.8},
	# palmiye yapragi
	{"g": [".", "/", "\\", "|", "Y"],
	 "c": ["#08160c", "#163c1e", "#26642e", "#3e8c3c", "#78b45a"], "fill": 0.8},
	# palmiye govdesi
	{"g": [".", ":", "=", "#"],
	 "c": ["#160e08", "#3a2612", "#5e4222", "#86623a", "#ae8a5a"], "fill": 0.8},
	# dukkan ahsabi
	{"g": [".", ":", "-", "=", "+"],
	 "c": ["#160e08", "#402a16", "#6e4c28", "#a07840", "#d0aa6c"], "fill": 0.8},
	# tente / boya (notr; golgelendirici boyar)
	{"g": [".", ":", "=", "#"],
	 "c": ["#303030", "#6a6a6a", "#a4a4a4", "#d8d8d8", "#ffffff"], "fill": 0.8},
	# gok (notr; golgelendirici gecis rengini basar)
	{"g": [" ", ".", "'", "-"],
	 "c": ["#d0d0d0", "#e0e0e0", "#ececec", "#f6f6f6", "#ffffff"], "fill": 0.88},
	# gunes
	{"g": ["=", "#", "@"],
	 "c": ["#b03a3a", "#e05a44", "#ff8a50", "#ffb870", "#ffe0a8"], "fill": 0.85},
	# tabela zemini (koyu)
	{"g": [".", ":", "-"],
	 "c": ["#0c0a10", "#16121c", "#201a2a", "#2a2238", "#362c46"], "fill": 0.8},
	# cali
	{"g": [".", ",", "*", "&", "%"],
	 "c": ["#24361e", "#3e5a30", "#5e7e44", "#80a05a", "#aac47e"], "fill": 0.8},
]
