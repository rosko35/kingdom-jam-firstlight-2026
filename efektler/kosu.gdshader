shader_type canvas_item;
render_mode unshaded;

// Hayat Kosusu: oluler diyarinda boslukta suzulen kayalardan kopru (ASCII, izometrik). BOLUNMUS EKRAN:
// her yari (ColorRect) kendi koprusunu (serit) kendi kamerasiyla ve SABIT olcekte cizer.
// GORSEL_YON kurallari: malzeme basina harf takimi ve rampa; once dolgu sonra harf; izgara dunyaya
// civili (kamera tam piksele yuvarlanir, olcek degismez); bulaniklik / parlama yok; kare basina gurultu
// yok (akan seyler yalnizca zamanla yavasca kayar).
// Her hucre bir isin: kameraya en yakin kaya parcasi (en buyuk t) gorunur, yoksa asagidaki dipsiz
// bosluk. Bosluk katmanlari (uzaktan yakina): derin sis, ruh nehri (en altta, yavas akan soluk yesil;
// suruklenen yuzler ve eller), dev iskelet elleri ve kaburgalari (orta katman), yakin sis ve ruh
// isiklari. Paralaks: katmanlar kameradan yavas kayar, ama yalnizca TAM HUCRE adimlariyla (harfler
// hucreden tasmaz, izgara sinirlari her katmanda ayni). Baslangic ve bitiste sisten yukselen iki dag;
// bitis "HAYATA DONUS" kapisinin cevresi SICAK ALTIN isik (soguk dunyadaki tek sicak renk).
// Kayalar veri dokusundan gelir (hayat_kosusu.gd _cizim_guncelle; yalnizca bu yarinin koprusu):
//   0: u0, v0, u1, v1   1: ust z, tip (0 kaya, 1 checkpoint, 2 dag), serit, checkpoint yandi
//   2: tuzak turu (-1 yok, 0 dusen, 1 kutuk, 2 alev, 3 ruzgar), durum (0 hazir, 1 uyari, 2 etkin,
//      3 bekleme; +10 kilitli), oran 0..1, tuzakcinin takimi   3: kaya no, yon.u, yon.v, catal

uniform sampler2D rampa : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform sampler2D kayalar : filter_nearest, repeat_disable;
uniform int kaya_sayisi = 0;
uniform int serit = 0;
uniform vec2 hucre = vec2(6.0, 10.0);
uniform ivec2 karo = ivec2(6, 10);
uniform vec2 kam_px = vec2(0.0);       // FRAGCOORD + kam_px = dunya pikseli
uniform vec2 kam_dunya = vec2(0.0);    // yarinin sol ust kosesinin dunya pikseli (paralaks)
uniform float olcek = 72.0;
uniform float zaman = 0.0;
uniform float bitis_v = 200.0;
uniform float serit_u = -5.0;
uniform float alev_boyu = 1.7;

const float IX = 0.70710678;
const float IY = 0.35355339;
const float IZ = 0.8660254;
const float K = 1.2247449;        // 1 m yukseklik = (u + K, v - K)
const vec2 YOL = vec2(0.894427, -0.447214);   // ekranda kopru boyunca (+v)
const vec2 DIK = vec2(0.447214, 0.894427);    // ekranda kopruye dik (asagi-saga)

const int TAS = 1;
const int KENAR = 2;
const int YUZ = 3;
const int SIS = 4;
const int RUH_ISIGI = 5;
const int DAG = 6;
const int RUN = 7;
const int UYARI = 8;
const int ALEV = 9;
const int RUZGAR = 10;
const int YOSUN = 11;
const int DAG_YUZ = 12;
const int NEHIR = 13;
const int KEMIK = 14;
const int ZINCIR = 15;
const int ALTIN = 16;
const int PUS = 17;
// tuzak uyarisi turleri (YER TUTUCU, son cizim Kaan'in): her turun kendi harf takimi ve rengi var
const int UYARI_DUSEN = 18;   // catlak: V Y / \
const int UYARI_KUTUK = 19;   // sarkac seridi: = #
const int OK_Y = 20;          // ruzgar, +u (ekranda sag-asagi): >
const int OK_YS = 21;         // ruzgar, -u (sol-yukari): <
const int OK_G = 22;          // ruzgar, -v (sol-asagi): <
const int OK_I = 23;          // ruzgar, +v (sag-yukari): >
const int UYARI_ALEV = 24;    // ruh alevi: yukselen kivilcim harfleri . ' ^ * +

const vec3 MAVI = vec3(0.290, 0.659, 1.0);
const vec3 KIRMIZI = vec3(1.0, 0.353, 0.290);
const vec3 UYARI_R = vec3(0.86, 0.97, 1.0);    // soguk beyaz (sicak renk yalnizca bitiste)
const vec3 YESIL = vec3(0.55, 1.0, 0.80);
const vec3 ALTIN_R = vec3(1.0, 0.80, 0.42);

// Tuzak turunun uyari rengi (dugme simgesiyle ayni aile; kosu_katmani.gd TUR_RENK): mor / pembe / soguk yesil / buz beyazi
vec3 tur_boya(float tur) {
	if (tur < 0.5) { return vec3(0.72, 0.61, 1.0); }
	if (tur < 1.5) { return vec3(1.0, 0.54, 0.85); }
	if (tur < 2.5) { return vec3(0.35, 1.0, 0.78); }
	return vec3(0.85, 0.96, 1.0);
}

vec3 takim_rengi(float t) {
	return t < 0.5 ? MAVI : KIRMIZI;
}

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

// Kutu [ua,ub]x[va,vb]x[za,zb] ve hucre isini (w + (K,-K) t, z = t): kameraya en yakin nokta (en buyuk t).
// Yoksa -1e9. yuz: 0 ust, 1 +u yani, 2 -v yani.
float kutu_t(vec2 w, vec4 k, float za, float zb, out int yuz) {
	float a0 = (k.x - w.x) / K;
	float a1 = (k.z - w.x) / K;
	float b0 = (w.y - k.w) / K;
	float b1 = (w.y - k.y) / K;
	float t0 = max(za, max(a0, b0));
	float t1 = min(zb, min(a1, b1));
	yuz = 0;
	if (t1 < t0) { return -1e9; }
	if (t1 >= zb - 0.0001) { yuz = 0; }
	else if (a1 <= b1) { yuz = 1; }
	else { yuz = 2; }
	return t1;
}

// Dunya (u, v, z) -> dunya pikseli
vec2 izd(vec3 p) {
	return vec2((p.x + p.y) * IX, (p.x - p.y) * IY - p.z * IZ) * olcek;
}

// Paralaks katmaninin piksel uzayi: kamera f oraninda kayar, ama TAM HUCRE adimlariyla
vec2 katman(vec2 cw, float f) {
	return cw - floor(kam_dunya * (1.0 - f) / hucre) * hucre;
}

// Bir kemigin (kapsul) uzakligi
float kapsul(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h);
}

// Dev iskelet eli: bilek asagida, parmaklar yukari (px; o = bilek). Uzaklik doner.
float el_sdf(vec2 p, vec2 o, float k, float acik) {
	float d = kapsul(p, o + vec2(0.0, 60.0) * k, o);                       // kol kemigi (sisten cikar)
	d = min(d, kapsul(p, o, o + vec2(-6.0, -34.0) * k) - 4.0 * k);         // avuc
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 kok = o + vec2(-26.0 + fi * 16.0, -40.0) * k;
		vec2 eg = vec2((fi - 1.5) * (6.0 + 8.0 * acik), -30.0 - 6.0 * (1.0 - abs(fi - 1.5) / 1.5)) * k;
		vec2 orta = kok + eg;
		vec2 uc = orta + vec2(eg.x * 0.4 - 6.0 * acik * (fi - 1.5), -22.0) * k;
		d = min(d, kapsul(p, o + vec2(-14.0 + fi * 8.0, -18.0) * k, kok));
		d = min(d, kapsul(p, kok, orta));
		d = min(d, kapsul(p, orta, uc));
	}
	vec2 bas_kok = o + vec2(30.0, -20.0) * k;                               // basparmak
	d = min(d, kapsul(p, o + vec2(12.0, -8.0) * k, bas_kok));
	d = min(d, kapsul(p, bas_kok, bas_kok + vec2(18.0, -16.0) * k));
	return d;
}

// Dev kaburga kafesi: omurga ve yay seklinde kaburgalar (px; o = omurganin dibi)
float kaburga_sdf(vec2 p, vec2 o, float k) {
	float d = kapsul(p, o, o + vec2(0.0, -150.0) * k);
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float y = (-30.0 - fi * 26.0) * k;
		float gen = (80.0 - abs(fi - 2.0) * 12.0) * k;
		vec2 q = p - (o + vec2(0.0, y));
		// iki yandaki yay: elips kenari, alt yarisi
		vec2 e = q / vec2(gen, 40.0 * k);
		float r = length(e);
		float yay = abs(r - 1.0) * min(gen, 40.0 * k);
		if (q.y < -6.0 * k) { yay = 1e4; }
		d = min(d, yay);
	}
	return d;
}

// Ruh nehrinde suruklenen yuz (halka, iki goz, acik agiz)
float yuz_sdf(vec2 p, float r) {
	float d = abs(length(p * vec2(1.0, 0.85)) - r);
	d = min(d, length(p - vec2(-r * 0.38, -r * 0.2)) - r * 0.16);
	d = min(d, length(p - vec2(r * 0.38, -r * 0.2)) - r * 0.16);
	d = min(d, abs(length((p - vec2(0.0, r * 0.42)) * vec2(1.0, 1.6)) - r * 0.22));
	return d;
}

// Dipsiz bosluk: katmanlar
void bosluk(vec2 cw, float n, inout int m, inout float s, inout vec3 boya, inout float boya_k) {
	vec2 O = izd(vec3(serit_u, 0.0, 0.0));
	float b = dot(cw - O, DIK);                  // kopruden dik uzaklik (px; + asagi-sag)
	// --- derin sis (f = 0.2) ---
	vec2 lf = katman(cw, 0.2);
	float sis = fbm(lf * 0.006 + vec2(zaman * 0.02, -zaman * 0.012));
	m = SIS;
	s = clamp(0.05 + 0.30 * sis + 0.06 * n, 0.0, 0.42);
	// --- baslangic ve bitis daglari (sisten yukselir; dunyaya bagli) ---
	for (int j = 0; j < 2; j++) {
		vec2 tepe = (j == 0) ? izd(vec3(serit_u - 9.0, -30.0, 16.0)) : izd(vec3(serit_u - 9.0, bitis_v + 26.0, 18.0));
		vec2 q = cw - tepe;
		float gen = 520.0;
		float yuk = 1150.0;
		float kenar = abs(q.x) / gen + vn(vec2(q.x * 0.012, float(j) * 7.0)) * 0.18;
		if (q.y > -20.0 && q.y < yuk && kenar < q.y / yuk + 0.04) {
			float sirt = clamp(q.y / yuk, 0.0, 1.0);
			m = PUS;
			s = clamp(0.62 - 0.55 * sirt + 0.15 * fbm(q * 0.02) + 0.08 * n, 0.05, 0.9);
			// zirve cizgisi aydinlik; bitis daginin yamaci sicak altin isikla yikanir
			if (kenar > q.y / yuk - 0.05) { s = 0.85; }
			if (j == 1) { boya = ALTIN_R; boya_k = 0.55 * (1.0 - sirt); }
		}
	}
	// --- ruh nehri (f = 0.3): koprunun cok altinda, alt-sagda yavas akan soluk yesil serit ---
	vec2 lr = katman(cw, 0.3);
	float a_r = dot(lr - O, YOL);
	float kiyi = 330.0 + 40.0 * vn(vec2(a_r * 0.004, 1.0));
	float kiyi2 = 640.0 + 50.0 * vn(vec2(a_r * 0.003, 5.0));
	if (b > kiyi && b < kiyi2) {
		float akis = a_r * 0.012 + zaman * 0.35;
		float dalga = fbm(vec2(akis, b * 0.02));
		m = NEHIR;
		float kenar_k = min(b - kiyi, kiyi2 - b) / 60.0;
		s = clamp(0.12 + 0.30 * dalga + 0.08 * n, 0.0, 0.55) * clamp(kenar_k + 0.35, 0.0, 1.0);
		if (fract(akis * 1.7 + b * 0.013 + dalga) < 0.06) { s = 0.5; }
		// suruklenen yuzler ve eller: 360 px'lik bolmelerde seyrek, akisla birlikte kayar
		float ak_px = a_r + zaman * 30.0;
		float bol = floor(ak_px / 360.0);
		for (int j = 0; j < 2; j++) {
			float bj = bol + float(j) - 0.5;
			float h = hash1(vec2(bj, 3.7));
			if (h < 0.45) { continue; }
			float yas = fract(zaman * 0.05 + h * 9.0);
			float gor = smoothstep(0.0, 0.2, yas) * smoothstep(1.0, 0.75, yas);
			if (gor < 0.05) { continue; }
			vec2 mrk = vec2((bj + 0.5) * 360.0 + (h - 0.5) * 120.0, mix(kiyi, kiyi2, 0.3 + 0.4 * hash1(vec2(bj, 9.1))));
			vec2 p = vec2(ak_px, b) - mrk;
			float d = (h > 0.78) ? el_sdf(p * vec2(1.0, 1.0), vec2(0.0, 26.0), 0.55, 0.6) - 3.0 : yuz_sdf(p, 30.0);
			if (d < 4.5) {
				s = max(s, 0.55 + 0.4 * gor);
				boya = vec3(0.85, 1.0, 0.95);
				boya_k = 0.4 * gor;
			}
		}
	}
	// --- dev iskelet elleri ve kaburgalar (f = 0.6): koprunun yaninda bosluktan yukselir ---
	vec2 lm = katman(cw, 0.6);
	float a_m = dot(lm - O, YOL);
	float ara = 1150.0;
	float hb = floor(a_m / ara);
	for (int j = 0; j < 2; j++) {
		float bj = hb + float(j) - 0.5;
		float h = hash1(vec2(bj, 1.3));
		float h2 = hash1(vec2(bj, 8.9));
		float yan = (h2 < 0.62) ? -1.0 : 1.0;      // cogunlukla koprunun arkasi (ust-sol)
		float bb = (yan < 0.0) ? -430.0 - 60.0 * h : 300.0;
		vec2 o = O + YOL * ((bj + 0.5) * ara + (h - 0.5) * 300.0) + DIK * bb;
		// mid-katmandan ekrana: lm uzayinda karsilastir
		vec2 p = lm;
		float k = (yan < 0.0) ? 1.6 + 0.6 * h : 1.05;
		float d;
		if (h > 0.55 || yan > 0.0) {
			d = el_sdf(p, o + vec2(0.0, 40.0 * k), k, 0.4 + 0.4 * sin(zaman * 0.3 + h * 6.0)) - 6.0 * k;
		} else {
			d = kaburga_sdf(p, o + vec2(0.0, 120.0), k) - 5.0 * k;
		}
		if (d < 0.0) {
			m = KEMIK;
			// alt kismi sise gomulur (sisten yukseliyor)
			float dip = clamp((p.y - o.y + 20.0 * k) / (90.0 * k), 0.0, 1.0);
			s = clamp(0.30 + 0.5 * clamp(-d / (7.0 * k), 0.0, 1.0) + 0.1 * n, 0.0, 0.9) * (1.0 - 0.75 * dip);
			boya_k = 0.0;
		}
	}
	// --- yakin sis seritleri ve ruh isiklari (f = 0.75): yuvarlak, yumusak halkali, seyrek ---
	vec2 ln = katman(cw, 0.75);
	float sis2 = vn(ln * 0.011 - vec2(zaman * 0.05, zaman * 0.02));
	if (m == SIS && sis2 > 0.62) { s = max(s, 0.16 + 0.45 * (sis2 - 0.62)); }
	vec2 c = floor(ln / 420.0 - 0.5);
	for (int j = 0; j < 4; j++) {
		vec2 cc = c + vec2(float(j % 2), float(j / 2));
		float h = hash1(cc + vec2(3.1, 7.7));
		if (h < 0.55) { continue; }
		float a = zaman * (0.18 + 0.12 * h) + h * 40.0;
		vec2 mrk = (cc + 0.5) * 420.0 + vec2(sin(a), cos(a * 0.8)) * 90.0;
		vec2 q = (ln - mrk) / vec2(1.0, 1.0);
		float dd = length(q);
		vec3 rk = (h > 0.86) ? vec3(0.70, 0.62, 1.0) : YESIL;
		if (dd < 9.0) {
			m = RUH_ISIGI;
			s = 0.95;
			boya = rk;
			boya_k = 0.3;
		} else if (dd < 30.0 && m != RUH_ISIGI && m != KEMIK) {
			// hale: halka halka seyrelen noktalar (kare blok degil)
			float hk = 1.0 - dd / 30.0;
			if (fract(dd / 7.0 - zaman * 0.4) < 0.5 + 0.3 * hk) {
				m = RUH_ISIGI;
				s = 0.18 + 0.4 * hk * hk;
				boya = rk;
				boya_k = 0.3;
			}
		}
	}
}

void fragment() {
	// --- izgara dunyaya civili ---
	vec2 pw = FRAGCOORD.xy + kam_px;
	vec2 hv = floor(pw / hucre);
	vec2 cw = (hv + 0.5) * hucre;
	vec2 pr = cw / olcek;
	float a0 = pr.x / IX;
	float b0 = pr.y / IY;
	vec2 w = vec2((a0 + b0) * 0.5, (a0 - b0) * 0.5);
	float n = hash1(hv);

	int m = 0;
	float s = 0.5;
	float isik = 1.0;
	vec3 boya = vec3(1.0);
	float boya_k = 0.0;
	bool isik_yok = false;
	float yuz_k = 1.0;
	float sis_k = 0.0;          // derinlik sisi (kaya altlari bosluga karisir)

	// --- 1) en yakin kaya (ve kayalari tutan dev zincirler) ---
	float en_t = -1e9;
	int en_i = -1;
	int en_yuz = 0;
	int en_kat = 0;
	for (int i = 0; i < kaya_sayisi; i++) {
		vec4 e0 = texelFetch(kayalar, ivec2(0, i), 0);
		vec4 e1 = texelFetch(kayalar, ivec2(1, i), 0);
		float ust = e1.x;
		bool dag = e1.y > 1.5;
		float alt = dag ? -26.0 : ust - 3.6;
		bool zincirli = !dag && hash1(vec2(floor(e0.y), 2.7)) < 0.4;   // kayalarin ~%40i zincirle asili
		float tepe = (dag || !zincirli) ? ust : ust + 16.0;   // zincirler yukari uzanir
		// hizli ayiklama: isinin bu kayanin z araliginda gectigi v araligi
		float vmin = w.y - K * tepe;
		float vmax = w.y - K * alt;
		if (vmax < e0.y || vmin > e0.w) { continue; }
		float umin = w.x + K * alt;
		float umax = w.x + K * tepe;
		if (umax < e0.x || umin > e0.z) { continue; }
		int yz;
		float t;
		if (dag) {
			t = kutu_t(w, e0, alt, ust, yz);
			if (t > en_t) { en_t = t; en_i = i; en_yuz = yz; en_kat = 0; }
			continue;
		}
		// suzulen kaya: ust kat tam ayak izi, altta gittikce daralan sarkit (3 kat)
		float en = min(e0.z - e0.x, e0.w - e0.y);
		t = kutu_t(w, e0, ust - 0.8, ust, yz);
		if (t > en_t) { en_t = t; en_i = i; en_yuz = yz; en_kat = 0; }
		float i1 = en * 0.17;
		t = kutu_t(w, e0 + vec4(i1, i1, -i1, -i1), ust - 1.7, ust - 0.8, yz);
		if (t > en_t) { en_t = t; en_i = i; en_yuz = (yz == 0) ? 1 : yz; en_kat = 1; }
		float i2 = en * 0.32;
		t = kutu_t(w, e0 + vec4(i2, i2, -i2, -i2), ust - 2.7, ust - 1.7, yz);
		if (t > en_t) { en_t = t; en_i = i; en_yuz = (yz == 0) ? 1 : yz; en_kat = 2; }
		float i3 = en * 0.43;
		t = kutu_t(w, e0 + vec4(i3, i3, -i3, -i3), alt, ust - 2.7, yz);
		if (t > en_t) { en_t = t; en_i = i; en_yuz = (yz == 0) ? 1 : yz; en_kat = 3; }
		// dev zincir: kayanin arka-sol kosesinden yukari (kayayi bosluktan tutar)
		float zu = e0.x + 0.35;
		float zv = e0.w - 0.35;
		if (!zincirli) { continue; }
		t = kutu_t(w, vec4(zu - 0.09, zv - 0.09, zu + 0.09, zv + 0.09), ust - 0.2, tepe, yz);
		if (t > en_t) { en_t = t; en_i = i; en_yuz = yz; en_kat = 9; }
	}

	// --- 2) ruh alevi sutunlari (etkin alev tuzaklari; kayanin ustunde, onde) ---
	float alev_t = -1e9;
	float alev_yuk = 0.0;
	for (int i = 0; i < kaya_sayisi; i++) {
		vec4 e2 = texelFetch(kayalar, ivec2(2, i), 0);
		if (abs(e2.x - 2.0) > 0.1) { continue; }
		float durum = mod(e2.y, 10.0);
		if (abs(durum - 2.0) > 0.1) { continue; }
		vec4 e0 = texelFetch(kayalar, ivec2(0, i), 0);
		float ust = texelFetch(kayalar, ivec2(1, i), 0).x;
		// etkinin basinda ve sonunda alev boyu kisa (fiskirma / sonme)
		float boy = alev_boyu * clamp(min(e2.z * 6.0, (1.0 - e2.z) * 5.0), 0.15, 1.0);
		int yz;
		float t = kutu_t(w, e0 + vec4(0.15, 0.15, -0.15, -0.15), ust, ust + boy, yz);
		if (t > -1e8) {
			for (int k = 0; k < 4; k++) {
				float tt = t - float(k) * 0.35;
				if (tt < ust) { break; }
				vec2 fp = w + vec2(K, -K) * tt;
				if (fp.x < e0.x || fp.x > e0.z || fp.y < e0.y || fp.y > e0.w) { continue; }
				float yuk = clamp((tt - ust) / boy, 0.0, 1.0);
				float dil = fbm(vec2(fp.x * 1.7, fp.y * 1.7 - zaman * 3.4) + vec2(0.0, yuk * 1.6));
				if (dil > 0.18 + 0.80 * yuk * yuk) {
					alev_t = tt;
					alev_yuk = yuk;
					break;
				}
			}
		}
	}

	if (en_i >= 0 && !(alev_t > -1e8 && alev_t >= en_t)) {
		vec4 e0 = texelFetch(kayalar, ivec2(0, en_i), 0);
		vec4 e1 = texelFetch(kayalar, ivec2(1, en_i), 0);
		vec4 e2 = texelFetch(kayalar, ivec2(2, en_i), 0);
		vec4 e3 = texelFetch(kayalar, ivec2(3, en_i), 0);
		vec3 P = vec3(w + vec2(K, -K) * en_t, en_t);
		float ust = e1.x;
		float tip = e1.y;
		vec3 serit_renk = takim_rengi(e1.z);
		float tohum = e3.x * 7.31;
		if (en_kat == 9) {
			// --- zincir halkalari: z boyunca sirayla dik / yan halka ---
			m = ZINCIR;
			float hl = fract(P.z * 1.6);
			s = (hl < 0.5) ? 0.42 + 0.12 * n : 0.2;
			yuz_k = (en_yuz == 1) ? 0.95 : 0.75;
			sis_k = clamp((P.z - ust - 3.0) / 9.0, 0.0, 0.8);
		} else if (tip > 1.5) {
			// --- dag (baslangic / bitis duzlugu) ---
			if (en_yuz == 0) {
				m = DAG;
				float obek = fbm(P.xy * 0.45);
				s = 0.22 + 0.42 * obek + 0.16 * n;
				if (vn(P.xy * 0.9 + vec2(5.0, 2.0)) > 0.72) { m = YOSUN; s = 0.35 + 0.4 * n; }
				// koprunun dag ustundeki yolu: takim renginde soluk kenar taslari
				float dk = abs(abs(P.x - serit_u) - 4.5);
				if (dk < 0.22) {
					m = KENAR;
					s = 0.5 + 0.3 * n;
					boya = takim_rengi(float(serit));
					boya_k = 0.55;
				}
				// bitis: hayata donus kapisinin onu sicak altin isikla yikanir (tek sicak renk)
				float ad = length((P.xy - vec2(serit_u, bitis_v + 1.5)) * vec2(1.0, 0.8));
				if (P.y > bitis_v - 9.0) {
					float isin = clamp(1.0 - ad / 9.0, 0.0, 1.0);
					boya = mix(boya, ALTIN_R, isin);
					boya_k = max(boya_k, 0.85 * isin);
					isik = 1.0 + 0.7 * isin;
				}
				// bitis cizgisi: parlayan altin run seridi
				if (abs(P.y - bitis_v) < 0.55) {
					m = ALTIN;
					s = 0.55 + 0.4 * step(0.5, fract(P.x * 0.8 + P.y * 0.4 - zaman * 0.8));
					boya_k = 0.0;
					isik_yok = true;
				}
				// dag kenari (ucurum dudagi)
				float de = min(min(P.x - e0.x, e0.z - P.x), min(P.y - e0.y, e0.w - P.y));
				if (de < 0.35) { m = KENAR; s = 0.45 + 0.25 * n; boya_k = 0.0; }
			} else {
				m = DAG_YUZ;
				float kat = fract(P.z * 0.8 + vn(P.xy * 0.6) * 0.6);
				s = 0.18 + 0.35 * kat + 0.12 * n;
				yuz_k = (en_yuz == 1) ? 0.95 : 0.7;
				sis_k = clamp(-P.z / 22.0, 0.0, 0.85);
			}
		} else if (en_yuz == 0 && en_kat == 0) {
			// --- suzulen kayanin ustu ---
			vec2 L = P.xy - e0.xy;
			vec2 EB = e0.zw - e0.xy;
			float de = min(min(L.x, EB.x - L.x), min(L.y, EB.y - L.y));
			float tur = e2.x;
			float durum = mod(e2.y, 10.0);
			bool kilitli = e2.y > 9.5;
			float oran = e2.z;
			m = TAS;
			float obek = fbm(P.xy * 0.8 + tohum);
			s = 0.30 + 0.40 * obek + 0.14 * n;
			if (vn(P.xy * 1.3 + tohum) > 0.74) { m = YOSUN; s = 0.35 + 0.45 * n; }
			// kopruyu kimin kostugu: kayanin kenari takim renginde (nereye basilir, net)
			if (de < 0.30) {
				m = KENAR;
				s = 0.62 + 0.25 * n;
				boya = serit_renk;
				boya_k = 0.55;
			}
			// checkpoint: run halkasi; gecilince kosucunun renginde yanar
			if (tip > 0.5) {
				vec2 c = (e0.xy + e0.zw) * 0.5;
				float r = length((P.xy - c) * vec2(1.0, 1.2));
				if (abs(r - 1.7) < 0.22 || (r < 0.5)) {
					m = RUN;
					bool yandi = e1.w > 0.5;
					s = yandi ? 0.85 + 0.15 * sin(zaman * 3.0 + r) : 0.42;
					boya = yandi ? serit_renk : vec3(0.65, 0.85, 0.8);
					boya_k = yandi ? 0.75 : 0.35;
					isik = yandi ? 1.5 : 1.0;
				}
			}
			// --- tuzak isaretleri ---
			if (tur > -0.5) {
				vec3 tc = takim_rengi(e2.w);
				vec2 yon = e3.yz;
				if (durum < 0.5) {
					// hazir: turune gore soluk isaret (kosucu orada tuzak oldugunu bilsin)
					if (tur < 0.5) {
						float cz = abs(fract((P.x - P.y * 0.6) * 0.9 + tohum) - 0.5);
						if (cz < 0.05 && de > 0.5) { m = YUZ; s = 0.12; }
					} else if (tur < 2.5 && tur > 1.5) {
						vec2 g = fract(P.xy * 0.9 + tohum) - 0.5;
						if (length(g) < 0.13 && de > 0.4) { m = ALEV; s = 0.30 + 0.1 * sin(zaman * 2.0 + tohum); }
					} else if (tur > 2.5) {
						float ok = fract(dot(P.xy, yon) * 0.7 + abs(dot(P.xy, vec2(-yon.y, yon.x))) * 0.5);
						if (ok < 0.12 && de > 0.45) { m = RUZGAR; s = 0.32; }
					}
				} else if (durum < 1.5) {
					// UYARI (animasyon uyari ilerlemesine "oran" 0..1 baglidir, saniyeye degil). Tura gore ayri desen:
					// dusen kaya = merkezden yayilan catlaklar, kutuk = sarkacin gececegi serit, ruh alevi = zeminden
					// yukselen kivilcimlar, ruzgar = firlatma yonune akan oklar. Kaya kenari: turun renginde 'X' halkasi.
					vec3 tb = tur_boya(tur);
					float yan = step(0.5, fract(zaman * (3.5 + 9.0 * oran)));
					vec2 mrk = (e0.xy + e0.zw) * 0.5;
					int m_onc = m;
					float s_onc = s;
					vec3 boya_onc = boya;
					float boya_k_onc = boya_k;
					isik_yok = true;
					m = 0;
					if (tur < 0.5) {
						// catlaklar: merkezden 6 kirik isin; oran arttikca daha uzun ve kalin
						vec2 q = (P.xy - mrk) / (0.5 * EB);
						float rr = length(q);
						float aci = atan(q.y, q.x) / 6.2831853 * 6.0;
						float dsp = abs(fract(aci + 0.35 * sin(rr * 9.0 + tohum) * rr) - 0.5) * rr * 2.0;
						float erisim = 0.30 + 0.75 * oran;
						if (rr < erisim && dsp < 0.09 + 0.12 * oran) {
							m = UYARI_DUSEN;
							s = clamp(0.30 + 0.70 * (1.0 - rr / erisim), 0.0, 1.0);
							boya = tb; boya_k = 1.0;
						}
					} else if (tur < 1.5) {
						// kutuk: sarkac kolunun savrulacagi serit (u boyunca), savrulma yonune akan bantlar
						float sg = (yon.x < 0.0) ? -1.0 : 1.0;
						float eg = abs(P.y - mrk.y);
						if (eg < 0.72) {
							float f = fract(P.x * sg * 0.8 - zaman * (1.2 + 1.5 * oran));
							float esik = 0.22 + 0.55 * oran;
							if (f < esik) {
								m = UYARI_KUTUK;
								s = 0.30 + 0.65 * f / esik;
								boya = tb; boya_k = 1.0;
							}
						}
					} else if (tur < 2.5) {
						// ruh alevi: yukari (ekranda yukari = -u,+v) akan kivilcim harfleri; oran arttikca sikilasir
						vec2 g = floor((P.xy + vec2(1.0, -1.0) * zaman * 0.9) * 2.0);
						float hh = hash1(g + tohum);
						if (hh < 0.06 + 0.40 * oran) {
							float yas = fract(hh * 11.0 + zaman * 0.5);
							m = UYARI_ALEV;
							s = clamp(1.0 - 0.8 * yas, 0.0, 1.0);
							boya = tb; boya_k = 1.0;
						}
					} else {
						// ruzgar: firlatma yonune (yon) akan oklar; yonune gore ucu '>' ya da '<'
						float f = fract(dot(P.xy, yon) * 0.9 - zaman * (1.6 + 1.2 * oran));
						float esik = 0.22 + 0.50 * oran;
						if (f < esik) {
							m = (yon.x > 0.5) ? OK_Y : ((yon.x < -0.5) ? OK_YS : ((yon.y < 0.0) ? OK_G : OK_I));
							s = 0.30 + 0.65 * f / esik;
							boya = tb; boya_k = 1.0;
						}
					}
					if (m == 0) {
						// desenin disinda kalan zemin: kendi tas dokusu (uyari yalnizca desende)
						m = m_onc;
						isik_yok = false;
						boya = boya_onc;
						boya_k = boya_k_onc;
						s = s_onc;
					}
					if (de < 0.30) {
						m = UYARI;
						isik_yok = true;
						boya = tb;
						boya_k = 1.0;
						s = 0.45 + 0.55 * yan;
					}
				} else if (durum < 2.5) {
					if (tur > 2.5) {
						float akis = fract(dot(P.xy, yon) * 0.9 - zaman * 6.0 + vn(P.xy * 2.0) * 0.4);
						if (akis < 0.4) { m = RUZGAR; s = 0.9; isik_yok = true; }
					} else if (tur > 1.5) {
						m = ALEV;
						s = 0.55 + 0.4 * vn(P.xy * 3.0 - vec2(0.0, zaman * 2.0));
						isik = 1.6;
					} else if (tur > 0.5) {
						float tar2 = fract((P.x + P.y) * 1.1);
						if (tar2 < 0.3) { m = UYARI; boya = UYARI_R; boya_k = 0.5; s = 0.35; }
					}
				} else {
					if (tur > 1.5 && tur < 2.5) {
						vec2 g = fract(P.xy * 0.9 + tohum) - 0.5;
						if (length(g) < 0.13 && de > 0.4) { m = YUZ; s = 0.16; }
					}
				}
				// kilit (esin yardimi): kenarda takim renginde zincir halkalari
				if (kilitli && de < 0.55) {
					m = RUN;
					isik_yok = true;
					boya = serit_renk;
					boya_k = 1.0;
					s = (fract((L.x + L.y) * 1.6) < 0.5) ? 0.95 : 0.5;
				}
			}
			yuz_k = 1.0;
		} else {
			// --- yan yuz ve sarkit ---
			m = YUZ;
			float kat = fract(P.z * 1.2 + vn(P.xy * 1.1 + tohum) * 0.7);
			s = 0.15 + 0.38 * kat + 0.12 * n;
			yuz_k = (en_yuz == 1) ? 0.92 : 0.68;
			yuz_k *= 1.0 - 0.13 * float(en_kat);
			if (en_kat == 0 && P.z > ust - 0.18) { m = KENAR; s = 0.5; boya = serit_renk; boya_k = 0.4; }
			sis_k = clamp((ust - P.z) / 4.5, 0.0, 0.7);
		}
	} else if (alev_t > -1e8) {
		// --- ruh alevi ---
		m = ALEV;
		s = clamp(1.05 - 0.7 * alev_yuk + 0.1 * n, 0.0, 1.0);
		isik_yok = true;
	} else {
		bosluk(cw, n, m, s, boya, boya_k);
		isik_yok = true;
	}

	if (m == 0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec4 meta = texelFetch(rampa, ivec2(16, m), 0);
		float Li = min(isik, 2.0);
		float sp = s;
		vec3 c;
		if (isik_yok) {
			c = texelFetch(rampa, ivec2(int(round(clamp(sp, 0.0, 1.0) * 15.0)), m), 0).rgb;
		} else {
			sp = clamp(s * (0.78 + 0.22 * min(Li, 1.2)) + 0.22 * (Li - 1.0), 0.0, 0.95);
			c = texelFetch(rampa, ivec2(int(round(sp * 15.0)), m), 0).rgb;
			// soguk, tekinsiz ortam isigi
			c *= vec3(0.86, 0.92, 1.04) * (0.78 + 0.25 * min(Li, 1.3)) * yuz_k;
		}
		if (boya_k > 0.0) {
			c = mix(c, c * boya * 1.3, boya_k);
		}
		if (sis_k > 0.0) {
			c = mix(c, vec3(0.06, 0.06, 0.11), sis_k);
		}
		vec3 hr = c * 1.3 + vec3(8.0, 8.0, 12.0) / 255.0;
		float mx = max(hr.r, max(hr.g, hr.b));
		if (mx > 1.0) { hr /= mx; }
		vec3 dolgu = min(c * meta.g, hr * (meta.g / 1.3));
		float br = clamp((0.2 + 0.8 * s) * (isik_yok ? 1.0 : (0.4 + 0.55 * min(Li, 1.2))), 0.0, 1.0);
		int say = max(1, int(round(meta.r * 16.0)));
		int k = min(say - 1, int(round(clamp(br * 1.1, 0.0, 1.0) * float(say - 1))));
		ivec2 ic2 = ivec2(fract(pw / hucre) * vec2(karo));
		float alfa = texelFetch(atlas, ivec2(k, m) * karo + ic2, 0).a;
		COLOR = vec4(mix(dolgu, hr, alfa), 1.0);
	}
}
