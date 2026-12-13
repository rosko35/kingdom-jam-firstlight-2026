shader_type canvas_item;
render_mode unshaded;

// Duello golgelendiricisi (tek ekran): gece, tas bir kale avlusu / kucuk kolezyum.
// Diger oyunlarla ayni ASCII kurallari: malzeme basina harf takimi ve rampa, once dolgu sonra harf,
// isik rampada KONUM secer, izgara dunyaya civili, bulaniklik / bloom yok, kare basina gurultu yok.
// Arena merkezi (0,0), zemin z = 0, dikdortgen (yari.x, yari.y). Ekranda uzak iki kenarda
// (u = -yari.x ve v = +yari.y) kemerli yuksek duvar, mesaleler, sancaklar, ustte silik seyirci;
// yakin iki kenarda asagi inen basamaklar ve karanlik. Kolonlar gercek silindir (zemine golge duser).
// Alev toplari ve patlamalar zemine kisa sureli renkli isik dusurur (isiklar[]). yer tutucu (Kaan)

uniform sampler2D rampa : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec2 hucre = vec2(6.0, 10.0);
uniform ivec2 karo = ivec2(6, 10);
uniform vec2 kam_px = vec2(0.0);
uniform float olcek = 62.0;
uniform float zaman = 0.0;

uniform vec2 yari = vec2(13.0, 8.0);
uniform float duvar_h = 4.4;
uniform float kolon_h = 3.3;
uniform vec4 kolonlar[8];          // u, v, yaricap, -
uniform int kolon_sayisi = 0;
uniform vec4 mesaleler[8];         // u, v, z, guc
uniform int mesale_sayisi = 0;
uniform vec4 isiklar[8];           // u, v, z, yaricap
uniform vec4 isik_renk[8];         // rgb, guc
uniform int isik_sayisi = 0;
uniform float parlama = 0.0;       // buyuk patlama: 1 -> 0 (hucre parlakligi; beyaz flas degil)
uniform float kararma = 0.0;       // nakavt / son vurus: cevre kararir

const float IX = 0.70710678;
const float IY = 0.35355339;
const float K = 1.2247449;

const int TAS = 1;
const int DERZ = 2;
const int ARMA = 3;
const int YOSUN = 4;
const int KENAR = 5;
const int DUVAR = 6;
const int NIS = 7;
const int SUTUN = 8;
const int BASAMAK = 9;
const int SANCAK = 10;
const int SEYIRCI = 11;
const int GOK = 12;
const int DEMIR = 13;

const vec3 MAVI = vec3(0.290, 0.659, 1.0);
const vec3 KIRMIZI = vec3(1.0, 0.353, 0.290);
const vec3 ALTIN = vec3(0.95, 0.74, 0.30);
const vec3 SICAK = vec3(1.22, 0.86, 0.52);
const vec3 SOGUK = vec3(0.80, 0.88, 1.06);
// ay isigi golge yonu (kolon golgeleri bu yone duser)
const vec2 GOLGE_YON = vec2(0.86, -0.51);

float hash1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash1(i);
	float b = hash1(i + vec2(1.0, 0.0));
	float c = hash1(i + vec2(0.0, 1.0));
	float d = hash1(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	return 0.6 * vn(p) + 0.3 * vn(p * 2.1 + 7.3) + 0.1 * vn(p * 4.3 + 19.1);
}

float cizgi_uzakligi(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	return length(p - a - ab * h);
}

// Dikey silindir [z0, z1]: hucre isininda kameraya en yakin nokta (en buyuk t). Yoksa -99.
float silindir_t(vec2 w, vec2 c, float r, float z0, float z1, out bool ust) {
	vec2 q = w - c;
	vec2 d = vec2(K, -K);
	float A = dot(d, d);
	float B = 2.0 * dot(q, d);
	float C = dot(q, q) - r * r;
	float D = B * B - 4.0 * A * C;
	ust = false;
	if (D < 0.0) { return -99.0; }
	float s = sqrt(D);
	float t1 = (-B - s) / (2.0 * A);
	float t2 = (-B + s) / (2.0 * A);
	if (t2 < z0 || t1 > z1) { return -99.0; }
	if (t2 >= z1) { ust = true; return z1; }
	return t2;
}

// Mesalelerin toplam isigi (p: dunya noktasi). Yavas, yumusak titresim (gurultu degil).
float mesale_isigi(vec3 p, out float en_yakin) {
	float g = 0.0;
	en_yakin = 99.0;
	for (int i = 0; i < mesale_sayisi; i++) {
		vec4 m = mesaleler[i];
		vec3 f = p - m.xyz;
		float d2 = dot(f, f);
		float tit = 0.92 + 0.08 * sin(zaman * 6.3 + float(i) * 2.1) * sin(zaman * 2.7 + float(i) * 1.3);
		g += m.w * tit * 1.7 / (1.0 + 0.20 * d2);
		en_yakin = min(en_yakin, d2);
	}
	return g;
}

void fragment() {
	// --- izgara dunyaya civili ---
	vec2 pw = FRAGCOORD.xy + kam_px;
	vec2 hv = floor(pw / hucre);
	vec2 pr = ((hv + 0.5) * hucre) / olcek;
	float a0 = pr.x / IX;
	float b0 = pr.y / IY;
	vec2 w = vec2((a0 + b0) * 0.5, (a0 - b0) * 0.5);
	float n = hash1(hv);
	vec2 dr = vec2(K, -K);

	// --- 1) taban: zemin, arka duvar, basamak ya da bosluk ---
	float en_t = 0.0;
	int tip = 0;            // 0 zemin, 1 duvar, 2 basamak (ust), 3 basamak (alin), 4 bosluk, 5 kolon
	int duvar_no = 0;       // 0: u = -yari.x duvari (boyunca v), 1: v = +yari.y duvari (boyunca u)
	float basamak_o = 0.0;
	int basamak_no = 0;
	bool icerde = abs(w.x) <= yari.x && abs(w.y) <= yari.y;
	if (!icerde) {
		float tu = (-yari.x - w.x) / K;
		float tv = (w.y - yari.y) / K;
		if (tu > 0.0 || tv > 0.0) {
			tip = 4;
			if (tu >= tv) {
				float vh = w.y - K * tu;
				if (vh >= -yari.y - 1.6) { tip = 1; duvar_no = 0; en_t = tu; }
			} else {
				float uh = w.x + K * tv;
				if (uh <= yari.x + 1.6) { tip = 1; duvar_no = 1; en_t = tv; }
			}
			if (tip == 4) { en_t = -6.0; }
		} else {
			// yakin kenarlar: uc basamak asagi iner, sonra karanlik
			float o0 = max(w.x - yari.x, -yari.y - w.y);
			const float BH = 0.28;
			const float BW = 0.62;
			tip = 4;
			en_t = -6.0;
			for (int lv = 1; lv <= 3; lv++) {
				float kenar_o = BW * float(lv - 1);
				float s_r = (o0 - kenar_o) / K;
				if (s_r >= BH * float(lv - 1) && s_r <= BH * float(lv)) {
					tip = 3; en_t = -s_r; basamak_o = kenar_o; basamak_no = lv;
					break;
				}
				float o = o0 - K * BH * float(lv);
				if (o > kenar_o && (o <= BW * float(lv) || lv == 3)) {
					tip = 2; en_t = -BH * float(lv); basamak_o = o; basamak_no = lv;
					break;
				}
			}
		}
	}

	// --- 2) kolonlar (kaide, govde, baslik) ---
	// --- 1b) on korkuluk: yakin iki kenarda alcak tas duvar (oyuncunun carptigi sinir okunur olsun) ---
	bool kork_ust = false;
	int kork_no = 0;
	if (tip != 1) {
		const float KH = 0.42;
		const float KW = 0.34;
		float ta = (yari.x - w.x) / K;
		float tb = (yari.x + KW - w.x) / K;
		float th_ = min(KH, tb);
		if (th_ >= max(ta, -0.9) && th_ > en_t + 0.0005 && ta <= KH) {
			float vv = w.y - K * th_;
			if (vv >= -yari.y - KW && vv <= yari.y) { en_t = th_; tip = 6; kork_ust = tb >= KH; kork_no = 0; }
		}
		ta = (w.y + yari.y) / K;
		tb = (w.y + yari.y + KW) / K;
		th_ = min(KH, tb);
		if (th_ >= max(ta, -0.9) && th_ > en_t + 0.0005 && ta <= KH) {
			float uu = w.x + K * th_;
			if (uu >= -yari.x && uu <= yari.x + KW) { en_t = th_; tip = 6; kork_ust = tb >= KH; kork_no = 1; }
		}
	}
	int kol_i = -1;
	int kol_parca = 0;
	bool kol_ust = false;
	float sx = (w.x + w.y) * IX;
	for (int i = 0; i < kolon_sayisi; i++) {
		vec4 c = kolonlar[i];
		if (abs(sx - (c.x + c.y) * IX) > c.z * 1.35) { continue; }
		for (int k = 0; k < 3; k++) {
			float r = k == 1 ? c.z * 0.86 : c.z * 1.12;
			float z0 = k == 0 ? 0.0 : (k == 1 ? 0.22 : kolon_h - 0.34);
			float z1 = k == 0 ? 0.22 : (k == 1 ? kolon_h - 0.34 : kolon_h);
			bool ust;
			float t = silindir_t(w, c.xy, r, z0, z1, ust);
			if (t > en_t + 0.0005) {
				en_t = t; tip = 5; kol_i = i; kol_parca = k; kol_ust = ust;
			}
		}
	}

	vec3 P = vec3(w + dr * en_t, en_t);
	int m = 0;
	float s = 0.5;
	float yuz_k = 1.0;
	bool isik_yok = false;
	vec3 boya = vec3(1.0);
	float boya_k = 0.0;
	float ortam = 0.62;
	if (tip == 0) { ortam = 0.84; }          // ay isigi
	float sicak = 0.0;           // mesale isigi
	float my;

	if (tip == 5) {
		// --- kolon: yivli govde, kaide ve baslik halkalari ---
		vec4 c = kolonlar[kol_i];
		vec2 nr = normalize(P.xy - c.xy + vec2(0.0001));
		float ac = atan(nr.y, nr.x);
		m = SUTUN;
		float yuz = clamp(dot(nr, vec2(0.55, -0.83)) * 0.5 + 0.5, 0.0, 1.0);    // kameraya bakan yuz
		float ay = clamp(dot(nr, -GOLGE_YON) * 0.6 + 0.4, 0.0, 1.0);
		if (kol_parca == 1) {
			s = 0.26 + 0.20 * abs(sin(ac * 7.0)) + 0.26 * ay + 0.05 * n;
			if (fract(P.z / 1.1 + 0.07) < 0.045) { m = DERZ; s = 0.5; }       // tambur derzleri
			if (hash1(vec2(floor(ac * 3.0), floor(P.z * 2.0) + float(kol_i) * 7.0)) > 0.93) { s -= 0.14; }
		} else {
			s = 0.40 + 0.30 * ay + 0.05 * n;
			if (kol_ust) { s = 0.62 + 0.08 * vn(P.xy * 4.0); }
		}
		yuz_k = 0.78 + 0.22 * yuz;
		sicak = mesale_isigi(P, my) * (0.45 + 0.55 * clamp(dot(nr, vec2(-0.6, 0.8)) + 0.6, 0.0, 1.0));
	} else if (tip == 1) {
		// --- arka duvar ---
		float a = duvar_no == 0 ? P.y : P.x;
		float yrm = duvar_no == 0 ? yari.y : yari.x;
		float bw = duvar_no == 0 ? yrm * 0.5 : yrm / 3.0;
		float z = P.z;
		float fa = fract((a + yrm) / bw);
		float x = (fa - 0.5) * bw;
		float bay = floor((a + yrm) / bw);
		bool disarda = abs(a) > yrm;
		m = DUVAR;
		// kaba yontu bloklar (saskin orgu)
		vec2 g = vec2(a / 0.95, z / 0.47);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 bid = floor(g);
		vec2 bf = fract(g);
		float bth = hash1(bid + float(duvar_no) * 31.0);
		s = 0.30 + 0.20 * bth + 0.05 * vn(vec2(a, z) * 2.0) + 0.04 * n;
		if (bf.x < 0.05 || bf.y < 0.09) { m = DERZ; s = 0.45; }
		yuz_k = duvar_no == 0 ? 0.80 : 0.96;
		float aw = bw * 0.5 - 0.78;
		float kemer_z = 2.1;
		bool payanda = abs(x) > bw * 0.5 - 0.36;
		if (!disarda && z < duvar_h) {
			// kemerli nis: karanlik, demir parmaklikli
			float ust_d = length(vec2(x, max(z - kemer_z, 0.0)));
			bool nis = abs(x) < aw && z > 0.55 && ust_d < aw;
			float kenar_d = z > kemer_z ? abs(ust_d - aw) : abs(abs(x) - aw);
			if (nis) {
				m = NIS;
				s = 0.25 + 0.12 * n;
				if (fract(x / 0.42 + 0.5) < 0.16 || abs(z - 1.5) < 0.04) { m = DEMIR; s = 0.42; }
				if (kenar_d < 0.10) { m = NIS; s = 0.08; }             // ic golge
			} else if (kenar_d < 0.20 && z > 0.55 && abs(x) < aw + 0.2 && ust_d < aw + 0.2) {
				m = KENAR;                                              // kemer taslari
				float tas = z > kemer_z ? fract(atan(z - kemer_z, x) * 2.6) : fract(z / 0.45);
				s = tas < 0.12 ? 0.25 : 0.46 + 0.1 * bth;
			}
			if (payanda) {
				m = DUVAR;
				s = 0.44 + 0.12 * bth + 0.04 * n;
				if (bf.y < 0.09) { m = DERZ; s = 0.5; }
			}
			if (z < 0.5) { m = KENAR; s = 0.40 + 0.12 * bth; if (bf.x < 0.05) { m = DERZ; s = 0.4; } }
			if (z > duvar_h - 0.26) { m = KENAR; s = 0.66 + 0.06 * n; }
			if (z > duvar_h - 0.34 && z <= duvar_h - 0.26) { m = DERZ; s = 0.2; }
		}
		// payandalardaki mesale canaklari ve sancaklar
		float pa = (floor((a + yrm) / bw + 0.5)) * bw - yrm;     // en yakin payanda ekseni
		float px = a - pa;
		int pn = int(floor((a + yrm) / bw + 0.5));
		bool mesale_var = duvar_no == 0 ? (pn == 1 || pn == 3) : (pn == 1 || pn == 3 || pn == 5);
		bool sancak_var = duvar_no == 0 ? (pn == 2) : (pn == 2 || pn == 4);
		if (!disarda && mesale_var) {
			if (abs(px) < 0.30 - 0.5 * (2.28 - z) && z > 1.98 && z < 2.28) { m = DEMIR; s = 0.6; }
			if (abs(px) < 0.05 && z > 1.45 && z <= 1.98) { m = DEMIR; s = 0.4; }
		}
		if (!disarda && sancak_var) {
			float alt = 1.45 + 0.42 * (1.0 - abs(px) / 0.5);
			if (abs(px) < 0.5 && z > alt && z < 3.85) {
				m = SANCAK;
				isik_yok = false;
				vec3 tr = duvar_no == 0 ? ALTIN : (pn == 2 ? MAVI : KIRMIZI);
				boya = tr;
				boya_k = 0.85;
				s = 0.42 + 0.14 * sin(px * 7.0 + zaman * 1.1 + z * 1.7) + 0.04 * n;
				if (abs(px) > 0.42) { s = 0.75; }
				float amb = length(vec2(px, (z - 3.0) * 0.9));
				if (abs(amb - 0.24) < 0.06 || amb < 0.07) { s = 0.92; }
				if (z > 3.75) { m = DEMIR; s = 0.7; boya_k = 0.0; }
			}
		}
		// duvarin ustu: mazgal disleri, arkasinda silik seyirci, sonra puslu gok
		if (z >= duvar_h || disarda) {
			float zz = z - duvar_h;
			bool dis = fract(a / 1.3 + 0.2) < 0.58 && zz < 0.42;
			if (disarda) {
				m = GOK; s = 0.10;
			} else if (dis) {
				m = DUVAR; s = 0.34 + 0.08 * bth;
				if (zz > 0.34) { m = KENAR; s = 0.5; }
			} else {
				// seyirci: bas + omuz siluetleri (iki sira), cok yavas salinir
				m = GOK;
				s = clamp(0.42 - 0.07 * zz, 0.04, 0.5) + 0.05 * vn(vec2(a * 0.35 + zaman * 0.02, zz * 0.7));
				if (hash1(hv * 0.37 + 3.0) > 0.992 && zz > 1.8) { s = 0.95; }           // tek tuk yildiz
				for (int sr = 0; sr < 2; sr++) {
					float aa = a / 0.66 + float(sr) * 0.5;
					float cid = floor(aa);
					float hh = hash1(vec2(cid, float(sr) * 5.0 + float(duvar_no) * 11.0));
					if (hh < 0.18) { continue; }
					float hz = 0.36 + float(sr) * 0.42 + 0.16 * hh + 0.03 * sin(zaman * 1.3 + cid * 2.4);
					vec2 q = vec2((fract(aa) - 0.5) * 0.66, zz - hz);
					if (length(q) < 0.15 || (q.y < -0.10 && abs(q.x) < 0.24 - 0.2 * (q.y + 0.10) && q.y > -0.6)) {
						m = SEYIRCI;
						s = 0.30 + 0.5 * hh - 0.18 * float(sr);
						if (hh > 0.80) { boya = fract(cid * 0.5) < 0.25 ? MAVI : KIRMIZI; boya_k = 0.45; }
					}
				}
			}
		}
		// duvara vuran mesale isigi (duvar duzleminde)
		vec3 dp = duvar_no == 0 ? vec3(-yari.x + 0.2, a, z) : vec3(a, yari.y - 0.2, z);
		sicak = mesale_isigi(dp, my) * 0.9;
		if (z < 0.5) { ortam *= 0.8; }
	} else if (tip == 6) {
		// --- on korkuluk ---
		float boyk = kork_no == 0 ? P.y : P.x;
		m = KENAR;
		if (kork_ust) {
			s = 0.62 + 0.10 * hash1(vec2(floor(boyk / 1.2), 9.0)) + 0.04 * n;
			if (fract(boyk / 1.2) < 0.05) { m = DERZ; s = 0.3; }
		} else {
			s = 0.30 + 0.10 * hash1(vec2(floor(boyk / 1.2), 3.0)) + 0.04 * n;
			if (fract(boyk / 1.2) < 0.05 || P.z < -0.05) { m = DERZ; s = 0.22; }
			yuz_k = kork_no == 0 ? 0.95 : 0.8;
		}
		sicak = mesale_isigi(P, my) * 0.8;
		ortam = 0.8;
	} else if (tip == 2 || tip == 3) {
		// --- basamaklar ---
		m = BASAMAK;
		float boy = (w.x - yari.x > -yari.y - w.y) ? P.y : P.x;
		float sol = clamp(1.0 - float(basamak_no - 1) * 0.16, 0.0, 1.0);
		if (tip == 3) {
			s = 0.20 * sol + 0.04 * n;
		} else {
			s = (0.42 + 0.10 * hash1(vec2(floor(boy / 1.4), float(basamak_no)))) * sol + 0.04 * n;
			if (fract(boy / 1.4) < 0.04) { m = DERZ; s = 0.35 * sol; }
			if (basamak_no == 3) { s *= exp(-max(basamak_o - 2.5, 0.0) * 0.22); }
		}
		sicak = mesale_isigi(P, my) * 0.6;
		ortam = 0.74;
	} else if (tip == 4) {
		m = GOK;
		s = 0.05 + 0.03 * n;
		isik_yok = true;
	} else {
		// --- zemin: buyuk kesme tas plakalar ---
		vec2 g = P.xy / vec2(2.0, 1.55);
		float sat = floor(g.y);
		g.x += 0.5 * mod(sat, 2.0);
		vec2 id = floor(g);
		vec2 f = fract(g);
		float dx = min(f.x, 1.0 - f.x) * 2.0;
		float dy = min(f.y, 1.0 - f.y) * 1.55;
		float derz = min(dx, dy);
		float th = hash1(id + vec2(3.1, 7.7));
		float asinma = fbm(P.xy * 0.27 + vec2(4.0, 9.0));
		m = TAS;
		s = 0.38 + 0.15 * th + 0.07 * vn(P.xy * 1.4) + 0.10 * (asinma - 0.5) + 0.04 * n;
		// plaka kenarina dogru hafif pah
		s -= 0.05 * (1.0 - smoothstep(0.0, 0.16, derz));
		bool yarik = false;
		if (th > 0.84) {
			vec2 cy = vec2(cos(th * 40.0), sin(th * 40.0));
			float cz = dot(P.xy, cy) * 2.2 + th * 9.0 + 0.5 * vn(P.xy * 2.0);
			if (abs(sin(cz)) < 0.07 && vn(P.xy * 0.9 + th) > 0.35) { yarik = true; }
		}
		// kirik kose
		if (th < 0.14 && dx < 0.26 && dy < 0.22 && (dx + dy) < 0.30 + 0.1 * vn(P.xy * 6.0)) { yarik = true; }
		if (derz < 0.035 || yarik) {
			m = DERZ;
			s = 0.34 + 0.14 * n;
			yarik = true;
		}
		// asinmis lekeler
		if (asinma < 0.30 && vn(P.xy * 3.1) > 0.55) { s -= 0.07; }
		// ortadaki silik arma: iki halka + pusula yildizi
		float d = length(P.xy);
		float ra = atan(P.y, P.x);
		float silik = vn(P.xy * 1.9 + 13.0);
		bool arma = false;
		float as_ = 0.0;
		if (abs(d - 3.55) < 0.15) { arma = true; as_ = 0.50 + 0.2 * step(0.5, fract(ra * 3.55 / 0.5)); }
		if (abs(d - 3.05) < 0.05) { arma = true; as_ = 0.62; }
		float y1 = 2.75 / (1.0 + 2.6 * abs(sin(2.0 * ra)));
		float y2 = 1.55 / (1.0 + 2.6 * abs(cos(2.0 * ra)));
		if (d < y1) { arma = true; as_ = 0.44 + 0.22 * step(0.0, sin(2.0 * ra)) ; if (y1 - d < 0.06) { as_ = 0.7; } }
		if (d < y2) { arma = true; as_ = 0.56 - 0.18 * step(0.0, cos(2.0 * ra)); if (y2 - d < 0.05) { as_ = 0.72; } }
		if (d < 0.34) { arma = true; as_ = 0.75; }
		if (arma && !yarik && silik > 0.26) {
			m = ARMA;
			s = as_ * (0.72 + 0.28 * silik) + 0.04 * n;
		}
		// derzlerde ve duvar dibinde yosun
		float yos = fbm(P.xy * 0.5 + vec2(11.0, 4.0));
		float dd = min(P.x + yari.x, yari.y - P.y);          // arka duvarlara uzaklik
		if ((yarik && yos > 0.56) || (yos > 0.70 - 0.16 * clamp(1.0 - dd / 2.5, 0.0, 1.0) && vn(P.xy * 4.0) > 0.5 && m != ARMA)) {
			m = YOSUN;
			s = 0.36 + 0.3 * vn(P.xy * 3.0);
		}
		// kenar taslari
		float kd = min(yari.x - abs(P.x), yari.y - abs(P.y));
		if (kd < 0.6) {
			float boy = (yari.x - abs(P.x) < yari.y - abs(P.y)) ? P.y : P.x;
			m = KENAR;
			s = 0.40 + 0.16 * hash1(vec2(floor(boy / 1.1), 5.0)) + 0.05 * n;
			if (fract(boy / 1.1) < 0.045 || kd > 0.54) { m = DERZ; s = 0.3; }
			// yakin kenarin dudagi parlak (basamagin kirilma cizgisi)
			if (kd < 0.09 && (P.x > 0.0 && yari.x - P.x < 0.09 || P.y < 0.0 && yari.y + P.y < 0.09)) { m = KENAR; s = 0.88; }
		}
		// duvar dibi golgesi
		ortam *= 1.0 - 0.38 * clamp(1.0 - dd / 1.3, 0.0, 1.0);
		// kolon golgeleri (ay isigi) ve temas golgesi
		for (int i = 0; i < kolon_sayisi; i++) {
			vec4 c = kolonlar[i];
			vec2 q = P.xy - c.xy;
			if (abs(q.x) > 5.0 || abs(q.y) > 5.0) { continue; }
			float gl = cizgi_uzakligi(P.xy, c.xy, c.xy + GOLGE_YON * 3.0);
			float boyunca = dot(q, GOLGE_YON);
			if (gl < c.z * 0.9) { ortam *= 0.52 + 0.30 * clamp(boyunca / 3.0, 0.0, 1.0); }
			float l = length(q);
			if (l < c.z * 1.4) { ortam *= 0.7; }
		}
		sicak = mesale_isigi(P, my);
	}

	// --- dinamik isiklar (alev toplari, patlamalar): hucre rengine renkli isik ---
	float din = 0.0;
	vec3 din_renk = vec3(0.0);
	if (tip != 4) {
		for (int i = 0; i < isik_sayisi; i++) {
			vec4 L = isiklar[i];
			vec3 f = P - L.xyz;
			float k = clamp(1.0 - length(f) / max(L.w, 0.01), 0.0, 1.0);
			k = k * k * isik_renk[i].a;
			din += k;
			din_renk += isik_renk[i].rgb * k;
		}
	}

	if (m == 0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec4 meta = texelFetch(rampa, ivec2(16, m), 0);
		float sc = clamp(sicak, 0.0, 1.5);
		float L = ortam + 0.85 * sc + 0.9 * din + 0.5 * parlama;
		L *= 1.0 - 0.45 * kararma;
		L = min(L, 2.2);
		float sp = s;
		vec3 c;
		if (isik_yok) {
			c = texelFetch(rampa, ivec2(int(round(clamp(sp, 0.0, 1.0) * 15.0)), m), 0).rgb;
		} else {
			sp = clamp(s * (0.55 + 0.45 * min(L, 1.3)) + 0.22 * (L - 0.8), 0.0, 0.96);
			c = texelFetch(rampa, ivec2(int(round(sp * 15.0)), m), 0).rgb;
			// soguk ay isigi; mesaleye yaklastikca sicak
			vec3 ton = mix(SOGUK, SICAK, clamp(sc * 1.25, 0.0, 1.0));
			c *= ton * (0.62 + 0.40 * min(L, 1.4)) * yuz_k;
		}
		if (boya_k > 0.0) {
			c = mix(c, c * boya * 1.35, boya_k);
		}
		if (din > 0.001) {
			vec3 dr2 = din_renk / max(din, 0.001);
			float dk = clamp(din * 1.1, 0.0, 0.85);
			c = mix(c, c * dr2 * 1.7 + dr2 * 0.10 * dk, dk);
		}
		vec3 hr = c * 1.3 + vec3(7.0, 7.0, 9.0) / 255.0;
		float mx = max(hr.r, max(hr.g, hr.b));
		if (mx > 1.0) { hr /= mx; }
		vec3 dolgu = min(c * meta.g, hr * (meta.g / 1.3));
		float br = clamp((0.2 + 0.8 * s) * (isik_yok ? 1.0 : (0.30 + 0.62 * min(L, 1.25))), 0.0, 1.0);
		int say = max(1, int(round(meta.r * 16.0)));
		int k = min(say - 1, int(round(clamp(br * 1.1, 0.0, 1.0) * float(say - 1))));
		ivec2 ic2 = ivec2(fract(pw / hucre) * vec2(karo));
		float alfa = texelFetch(atlas, ivec2(k, m) * karo + ic2, 0).a;
		COLOR = vec4(mix(dolgu, hr, alfa), 1.0);
	}
}
