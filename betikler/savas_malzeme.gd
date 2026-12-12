class_name SavasMalzeme
extends RefCounted

# Son Savas ASCII malzeme tablosu (Dokular.MALZEME ile ayni yapi; Dokular.rampa/atlas'a verilir).
# Sira = malzeme kimligi; efektler/savas.gdshader ayni sayilari kullanir. Renkler yer tutucu (Kaan).
# 12 Aralik takim karari: dag zirvesinde eski tapinak terasi. Soguk palet: tas grisi, kar beyazi,
# buz mavisi, gokyuzu; takim renkleri ve efektler one ciksin diye zemin dusuk doygunlukta.

enum M { BOS, TAS, DERZ, RUN, KAR, YOSUN, KENAR, UCURUM, BULUT, ZIRVE, SUNAK, SUNAK_RUN, BORU, AHSAP,
		BUZ, SUTUN, UYARI, RUZGAR }

const LISTE := [
	{"g": [" "], "c": ["#000000", "#000000"], "fill": 0.0},
	# teras tasi: soguk gri, duzensiz dosemeler
	{"g": [".", ",", ":", ";", "-", "=", "+", "o", "%", "#"],
	 "c": ["#161a20", "#3a414b", "#626a76", "#8c95a0", "#bac2cc"], "fill": 0.52},
	# dosemelerin derzleri ve catlaklar
	{"g": [".", ",", ":", "-", "="],
	 "c": ["#0a0c10", "#1c2026", "#2e343c", "#424952", "#5a626c"], "fill": 0.6},
	# asinmis run halkasi parcalari (sonuk buz mavisi oyma)
	{"g": [".", ":", "+", "x", "X", "#"],
	 "c": ["#060c14", "#122236", "#24486a", "#4f86b2", "#a8d8f6"], "fill": 0.5},
	# kar ortusu
	{"g": [".", ",", "'", ":", "*", "o"],
	 "c": ["#1c2430", "#4c5a6c", "#8a9aae", "#c6d2e0", "#f2f6ff"], "fill": 0.55},
	# yosun (derzlerde, kuytuda)
	{"g": [".", ",", ";", ":", "*", "%"],
	 "c": ["#05090a", "#122016", "#223826", "#3c5a38", "#62804e"], "fill": 0.55},
	# kenar taslari (ucurumun dudagi): acik ve keskin, zeminden ayrisir
	{"g": [".", ":", "=", "#", "H", "M"],
	 "c": ["#0a0c10", "#2e343e", "#5c6672", "#94a0ae", "#d0d8e2"], "fill": 0.58},
	# ucurum yuzu (kaya, katmanli)
	{"g": [".", ":", ";", "|", "!", "#"],
	 "c": ["#080b12", "#1a2230", "#323e50", "#506078", "#7888a2"], "fill": 0.55},
	# bulut denizi
	{"g": [".", "-", "~", "=", "o", "O"],
	 "c": ["#2c3848", "#5a6a82", "#94a4ba", "#cad4e4", "#f4f8ff"], "fill": 0.62},
	# uzak zirveler (pusla soluk mavi; tepeleri karli ama bulut kadar parlak degil)
	{"g": [".", "/", "\\", "^", "A", "#"],
	 "c": ["#3a4658", "#56647a", "#76869e", "#a2b0c4", "#d0dae8"], "fill": 0.6},
	# tas sunak (eski, hafif sicak gri)
	{"g": [".", ":", "=", "+", "#", "M"],
	 "c": ["#1a1612", "#4a4038", "#7a6c5e", "#ab9b8a", "#ddd0bf"], "fill": 0.55},
	# sunak runleri (notr; golgelendirici takim rengine boyar)
	{"g": [".", "+", "*", "x", "#", "@"],
	 "c": ["#101010", "#3a3a3a", "#7a7a7a", "#c0c0c0", "#ffffff"], "fill": 0.6},
	# ruzgar borusu (yesil pas tutmus tunc boynuz)
	{"g": [".", ":", "=", "#", "%", "@"],
	 "c": ["#050c0c", "#10282a", "#224c4a", "#3e7a72", "#80c0b0"], "fill": 0.55},
	# ahsap (can diregi, cati kirisi)
	{"g": [".", ":", "|", "!", "#"],
	 "c": ["#120c08", "#3a2a1c", "#5e4630", "#8a6a48", "#b89470"], "fill": 0.55},
	# buz (plaka, dikenler, buzlu zemin)
	{"g": [".", "-", "=", "/", "^", "A"],
	 "c": ["#06101a", "#143048", "#2a6088", "#64b0dc", "#e0f6ff"], "fill": 0.55},
	# kirik sutun ve kaya sivrisi
	{"g": [".", ":", "|", "!", "I", "#"],
	 "c": ["#08090c", "#20242c", "#3e4450", "#687080", "#a0a8b6"], "fill": 0.55},
	# uyari tarama (notr; takim / olay rengine boyanir)
	{"g": ["/", "/", "\\", "x", "X"],
	 "c": ["#101010", "#404040", "#909090", "#d8d8d8", "#ffffff"], "fill": 0.5},
	# ruzgar cizgileri (notr beyaz)
	{"g": [".", "-", "~", "=", "#"],
	 "c": ["#101418", "#40505c", "#8ca0b0", "#d0e0ec", "#ffffff"], "fill": 0.45},
]
