class_name DansMalzeme
extends RefCounted

# Olum Dansi ASCII malzeme tablosu (Dokular.MALZEME ile ayni yapi; Dokular.rampa/atlas'a verilir).
# Sira = malzeme kimligi; efektler/dans.gdshader ayni sayilari kullanir. Renkler yer tutucu (Kaan).
# Ortacag tavernasi: sicak palet (ahsap kahve, mum sarisi, somine turuncusu); takim renkleri one ciksin
# diye zemin orta doygunlukta.

enum M { BOS, TAHTA, DERZ, PIST, PIRINC, DUVAR, KIRIS, TAS, ATES, KOR, MASA, FICI, DEMIR, MESALE, RAF, TAVAN }

const LISTE := [
	{"g": [" "], "c": ["#000000", "#000000"], "fill": 0.0},
	# doseme tahtalari
	{"g": [".", ",", ":", ";", "-", "=", "~", "+", "#"],
	 "c": ["#120a05", "#33200f", "#5a3a1c", "#86592c", "#b07c44"], "fill": 0.52},
	# tahta derzleri, catlaklar
	{"g": [".", ",", ":", "-", "_"],
	 "c": ["#050302", "#140c06", "#26170b", "#3a2412", "#4e321a"], "fill": 0.6},
	# dans pisti: cilali bal rengi parke
	{"g": [".", ":", "-", "=", "+", "*", "#", "%"],
	 "c": ["#1c1006", "#4e2e10", "#8a5a24", "#c48c44", "#ecc47e"], "fill": 0.55},
	# pirinc kakma (pist halkasi, metronom dalgasi)
	{"g": [".", "o", "*", "O", "@", "#"],
	 "c": ["#2a1a04", "#6a4a10", "#b8862a", "#f2c45a", "#fff2b8"], "fill": 0.5},
	# siva duvar (mum isiginda sicak bej)
	{"g": [".", ",", ":", ";", "'", "-", "~"],
	 "c": ["#140e0a", "#33271e", "#5a4838", "#86705a", "#b49c80"], "fill": 0.5},
	# kalin ahsap kiris ve dikmeler
	{"g": [".", ":", "|", "=", "#", "H"],
	 "c": ["#0a0604", "#24160c", "#40281a", "#5e3c26", "#80563a"], "fill": 0.58},
	# somine tasi
	{"g": [".", ",", ":", "o", "O", "#", "&"],
	 "c": ["#0c0a09", "#2a2420", "#4c423a", "#76685a", "#a49280"], "fill": 0.55},
	# ates (somine)
	{"g": [".", "'", "^", "*", "#", "@"],
	 "c": ["#4a0f03", "#a32a06", "#ff6a16", "#ffb13c", "#fff0b4"], "fill": 0.5},
	# kor ve ocak ici
	{"g": [".", ",", ":", "x", "%"],
	 "c": ["#0a0302", "#2a0804", "#5a1406", "#9a2a0a", "#e05a14"], "fill": 0.6},
	# masa, tabure, tezgah
	{"g": [".", ":", "-", "=", "+", "#"],
	 "c": ["#100804", "#2e1a0c", "#54331a", "#7e5028", "#a8723c"], "fill": 0.55},
	# fici (kizilimsi ahsap)
	{"g": [".", ":", "|", "!", "#"],
	 "c": ["#100604", "#341608", "#5c2c12", "#88461e", "#b0663a"], "fill": 0.55},
	# demir (cember, mesale kolu)
	{"g": [".", ":", "=", "#"],
	 "c": ["#060606", "#18181c", "#2e2e34", "#4a4a54", "#74747e"], "fill": 0.55},
	# mesale alevi (notr; golgelendirici sari ya da takim rengine boyar)
	{"g": [".", "'", "^", "*", "#", "@"],
	 "c": ["#202020", "#606060", "#a0a0a0", "#e0e0e0", "#ffffff"], "fill": 0.5},
	# raf siseleri (yesil, kehribar cam)
	{"g": [".", "i", "!", "I", "0"],
	 "c": ["#06100a", "#16402a", "#2a7a4a", "#c08a2a", "#ffe08a"], "fill": 0.55},
	# tavan kirisleri (karanlik)
	{"g": [".", "-", "=", "#"],
	 "c": ["#020101", "#0a0604", "#160e08", "#24160c", "#32200f"], "fill": 0.6},
]

# Hat arkasi karartma (12 Aralik, adalet): dort nota hattinin arkasindaki zemin/duvar/dekor hucreleri ayni oranda
# kararir; iki takimin notalari ayni zeminde okunur. Hat x'leri dans_arayuz.gd ile ayni kaynaktan
# (oyun.hedef_yeri). Oran denge.hat_golge (0 = kapali, cikti eskisiyle ayni). Yer tutucu (Kaan).
const HAT_YARI_EN := 30.0   # px: hat x'inin her iki yani

static func hat_uygula(oyun) -> void:
	var m: ShaderMaterial = oyun._malzeme
	if m == null or oyun.oyuncular.size() < 4:
		return
	var x := Vector4()
	var alt := Vector4()
	for i in 4:
		var y: Vector2 = oyun.hedef_yeri(i)
		x[i] = y.x
		alt[i] = y.y
	m.set_shader_parameter("hat_x", x)
	m.set_shader_parameter("hat_alt", alt)
	m.set_shader_parameter("hat_ust", oyun.denge.hat_ust_y)
	m.set_shader_parameter("hat_en", HAT_YARI_EN)
	m.set_shader_parameter("hat_golge", oyun.denge.hat_golge)
