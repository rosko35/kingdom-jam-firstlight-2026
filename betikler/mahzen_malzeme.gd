class_name MahzenMalzeme
extends RefCounted

# Golge Mahzeni ASCII malzeme tablosu (Dokular.MALZEME ile ayni yapi; Dokular.rampa/atlas'a verilir).
# Sira = malzeme kimligi; efektler/mahzen.gdshader ayni sayilari kullanir.
# Renkler yer tutucu: Kaan yeniden cizecek.

enum M { BOS, DOSEME, CATLAK, DUVAR, SUTUN, PERDE, MUHUR, MUHUR_KIRIK, MOLOZ, KEMIK, MESALE, DERZ }

const LISTE := [
	{"g": [" "], "c": ["#000000", "#000000"], "fill": 0.0},
	# tas doseme: soguk gri-mavi
	{"g": [".", ",", ":", ";", "=", "+", "x", "X", "#", "M"],
	 "c": ["#07070a", "#1b1a21", "#36343f", "#5c5866", "#8f8a99"], "fill": 0.5},
	# catlak karo
	{"g": [".", ",", "`", ":", "/", "\\", "x", "#"],
	 "c": ["#060608", "#17161c", "#2e2c35", "#4d4a57", "#78737f"], "fill": 0.46},
	# duvar tuglasi
	{"g": [".", ":", "-", "=", "+", "#", "H", "@"],
	 "c": ["#08070a", "#1f1c24", "#3d3845", "#655d70", "#9a90a6"], "fill": 0.58},
	# sutun: dikey oluklar
	{"g": [".", ":", "|", "!", "I", "#", "@"],
	 "c": ["#09080b", "#221f27", "#433d4a", "#6e6678", "#a69cb2"], "fill": 0.55},
	# ortak perde duvari: ruhlarin gectigi hayalet ortu
	{"g": [".", ":", "|", "!", "}", "{", "%", "@"],
	 "c": ["#0c0618", "#24104a", "#4a2490", "#8a5ad8", "#e0ccff"], "fill": 0.45},
	# muhur: yerde runlu daire, isikta parlar
	{"g": [".", "+", "*", "o", "O", "#", "@"],
	 "c": ["#140a24", "#3e1e78", "#7a44d8", "#c49aff", "#fff0ff"], "fill": 0.5},
	# kirik muhur: catlak ve sonuk
	{"g": [".", ",", "/", "\\", "x", "%"],
	 "c": ["#060507", "#141218", "#26222c", "#3a3442", "#55505e"], "fill": 0.45},
	# moloz
	{"g": [".", ",", "o", "*", "&", "%"],
	 "c": ["#080706", "#1e1a16", "#3a332b", "#5e5446", "#8a7d68"], "fill": 0.55},
	# kemik
	{"g": [".", "-", "=", "o", "%", "8"],
	 "c": ["#0c0b08", "#2a2820", "#545040", "#8c8670", "#d8d0b4"], "fill": 0.4},
	# sonuk mesale kovani (demir)
	{"g": [".", ":", "Y", "V", "T", "#"],
	 "c": ["#060504", "#1a1510", "#3a2e20", "#5e4a30", "#8a6c44"], "fill": 0.55},
	# derz / duvar ustu
	{"g": [".", ":", "-", "="],
	 "c": ["#050506", "#121116", "#24222a", "#38353f", "#504c58"], "fill": 0.6},
]
