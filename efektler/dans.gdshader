shader_type canvas_item;
render_mode unshaded;

// Olum Dansi golgelendiricisi (tek ekran): ortacag tavernasinin ici ve ortadaki yuvarlak dans pisti.
// Alev Diyari / Golge Mahzeni / Son Savas ile ayni ASCII kurallari: malzeme basina harf takimi ve rampa,
// once dolgu sonra harf, isik rampada KONUM secer, izgara dunyaya civili, bulaniklik / bloom yok,
// kare basina gurultu yok (ates ve mesaleler yalnizca zamanla yavasca kipirdar).
// Oda (u, v) icinde +-oda.x; iki arka duvar (u = -W sol, v = +W sag) ekranin ustunde V cizer, on
// duvarlar kesik (izometrik kesit). Pist merkezde yukseltilmis silindir. Somine sol duvarda, tezgah ve
// raflar sag duvarda, masalar / tabureler / ficilar silindir. Hucrenin isininda kameraya en yakin kati
// yuzey (en buyuk t) cizilir. Isik: somine, dort mesale (vurusta nabiz atar; bag bonusunda o tarafin
// mesaleleri takim rengine doner), ciftlerin ustunde iki isik havuzu.
// Dekor yerleri cizim sabitidir (oyun kurali degil); oyun degerleri dans_denge.tres'ten gelir.

uniform sampler2D rampa : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec2 hucre = vec2(6.0, 10.0);
uniform ivec2 karo = ivec2(6, 10);
uniform vec2 kam_px = vec2(0.0);
uniform float olcek = 96.0;
uniform float zaman = 0.0;
uniform float nabiz = 0.0;               // 1 -> 0 her vurusta (gorsel metronom)
uniform vec2 oda = vec2(6.2, 3.6);       // yari en, duvar boyu
uniform vec2 pist = vec2(4.9, 0.18);     // yaricap, yukseklik
uniform vec2 bag = vec2(0.0);            // takim basina bag bonusu (0 / 1)
uniform vec4 hat_x = vec4(0.0);          // dort hattin ekran x'i (hedef halkasi)
uniform vec4 hat_alt = vec4(0.0);        // her hattin hedef halkasi y'si
uniform float hat_ust = 34.0;            // hat tepesi (ekran y)
uniform float hat_en = 30.0;             // hat x'inin yani (px)
uniform float hat_golge = 0.0;           // 0 = kapali
uniform vec4 spotlar[2];                 // u, v, yaricap, guc (mavi, kirmizi ciftin isik havuzu)
uniform vec4 masalar[6];                 // u, v, yaricap, boy
uniform int masa_sayisi = 0;
uniform vec4 ficilar[6];                 // u, v, yaricap, boy
uniform int fici_sayisi = 0;

const float IX = 0.70710678;
const float IY = 0.35355339;
const float K = 1.2247449;        // 1 m yukseklik = (u + K, v - K)

const int TAHTA = 1;
const int DERZ = 2;
const int PIST = 3;
const int PIRINC = 4;
const int DUVAR = 5;
const int KIRIS = 6;
const int TAS = 7;
const int ATES = 8;
const int KOR = 9;
const int MASA = 10;
const int FICI = 11;
const int DEMIR = 12;
const int MESALE = 13;
const int RAF = 14;
const int TAVAN = 15;

const vec3 MAVI = vec3(0.290, 0.659, 1.0);
const vec3 KIRMIZI = vec3(1.0, 0.353, 0.290);
const vec3 SICAK = vec3(1.0, 0.84, 0.62);
const vec3 ATES_R = vec3(1.0, 0.55, 0.22);

// --- dekor (cizim sabitleri, oda yari eni 6,2 m icin) ---
// somine: sol duvarda (u = -W), v araligi, cikinti, boy; ocak agzi
const vec2 SOMINE_V = vec2(0.2, 2.6);
const float SOMINE_CIKINTI = 0.75;
const float SOMINE_BOY = 1.9;
const vec2 OCAK_V = vec2(0.55, 2.25);
const float OCAK_BOY = 1.1;
// tezgah: sag duvarda (v = +W), u araligi, derinlik, boy; ustunde raflar
const vec2 TEZGAH_U = vec2(-4.0, -0.5);
const float TEZGAH_DERIN = 0.85;
const float TEZGAH_BOY = 1.1;
// mesaleler: sol duvarda v = -0,4 ve 4,9; sag duvarda u = -4,9 ve 0,4; yukseklik 1,95
const float MESALE_Z = 1.95;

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

// Dikey silindir [z0, tepe]: hucre isininda kameraya en yakin nokta (en buyuk t). Yoksa -99.
float silindir_t(vec2 w, vec4 c, float z0, out bool ust) {
	vec2 q = w - c.xy;
	vec2 d = vec2(K, -K);
	float A = dot(d, d);
	float B = 2.0 * dot(q, d);
	float C = dot(q, q) - c.z * c.z;
	float D = B * B - 4.0 * A * C;
	ust = false;
	if (D < 0.0) { return -99.0; }
	float s = sqrt(D);
	float t1 = (-B - s) / (2.0 * A);
	float t2 = (-B + s) / (2.0 * A);
	float a = max(t1, z0);
	float b = min(t2, c.w);
	if (b < a) { return -99.0; }
	ust = b >= c.w - 0.0001;
	return b;
}

// Eksen hizali kutu (u, v, z): kameraya en yakin nokta. yuz: 0 +u yuzu, 1 -v yuzu, 2 ust.
float kutu_t(vec2 w, vec3 mn, vec3 mx, out int yuz) {
	float xa = (mn.x - w.x) / K;
	float xb = (mx.x - w.x) / K;
	float ya = (w.y - mx.y) / K;
	float yb = (w.y - mn.y) / K;
	float t0 = max(max(xa, ya), mn.z);
	float t1 = min(min(xb, yb), mx.z);
	yuz = 2;
	if (t1 < t0) { return -99.0; }
	if (t1 == xb) { yuz = 0; } else if (t1 == yb) { yuz = 1; }
	return t1;
}

// Mesale konumlari (yerel duvar noktasi) ve tarafi (0 mavi / sol, 1 kirmizi / sag)
vec4 mesale(int i, float W) {
	if (i == 0) { return vec4(-W, -0.4, MESALE_Z, 0.0); }
	if (i == 1) { return vec4(-W, 4.9, MESALE_Z, 0.0); }
	if (i == 2) { return vec4(-4.9, W, MESALE_Z, 1.0); }
	return vec4(0.4, W, MESALE_Z, 1.0);
}

vec3 takim_rengi(float t) {
	return t < 0.5 ? MAVI : KIRMIZI;
}

// Mesale alevinin rengi: sicak sari; o tarafin takimi bag bonusundaysa takim rengi
vec3 mesale_rengi(float taraf) {
	float b = taraf < 0.5 ? bag.x : bag.y;
	return mix(vec3(1.0, 0.78, 0.35), takim_rengi(taraf) * 1.15, b);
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
	float W = oda.x;
	float H = oda.y;

	float en_t = -99.0;
	int tip = 0;        // 1 zemin, 2 zemin kesiti, 3 sol duvar, 4 sag duvar, 5 pist, 6 masa, 7 tabure,
	                    // 8 fici, 9 somine, 10 baca, 11 tezgah
	int yuz = 2;
	bool ust = false;
	int sira = -1;

	if (w.x >= -W && w.x <= W && w.y >= -W && w.y <= W) {
		en_t = 0.0;
		tip = 1;
	}
	// on kesik: zemin dosemesinin kalinligi (u = +W ve v = -W yuzleri)
	{
		float t = (W - w.x) / K;
		vec2 P = w + dr * t;
		if (t <= 0.0 && t >= -0.35 && P.y >= -W && P.y <= W && t > en_t) { en_t = t; tip = 2; }
		t = (w.y + W) / K;
		P = w + dr * t;
		if (t <= 0.0 && t >= -0.35 && P.x >= -W && P.x <= W && t > en_t) { en_t = t; tip = 2; }
	}
	// arka duvarlar
	{
		float t = (-W - w.x) / K;
		vec2 P = w + dr * t;
		if (t > 0.0 && t <= H && P.y >= -W && P.y <= W && t > en_t) { en_t = t; tip = 3; }
		t = (w.y - W) / K;
		P = w + dr * t;
		if (t > 0.0 && t <= H && P.x >= -W && P.x <= W && t > en_t) { en_t = t; tip = 4; }
	}
	// pist
	{
		bool u2;
		float t = silindir_t(w, vec4(0.0, 0.0, pist.x, pist.y), -0.01, u2);
		if (t > en_t) { en_t = t; tip = 5; ust = u2; }
	}
	// masalar (ust tabla + ayak) ve cevresinde uc tabure
	for (int i = 0; i < masa_sayisi; i++) {
		vec4 m = masalar[i];
		bool u2;
		float t = silindir_t(w, vec4(m.xy, m.z, m.w), m.w - 0.07, u2);
		if (t > en_t) { en_t = t; tip = 6; ust = u2; sira = i; }
		t = silindir_t(w, vec4(m.xy, 0.09, m.w), 0.0, u2);
		if (t > en_t) { en_t = t; tip = 6; ust = false; sira = i; }
		for (int k = 0; k < 3; k++) {
			float ac = float(k) * 2.094 + float(i) * 0.9 + 0.4;
			vec2 tp = m.xy + vec2(cos(ac), sin(ac)) * (m.z + 0.32);
			t = silindir_t(w, vec4(tp, 0.19, 0.46), 0.0, u2);
			if (t > en_t) { en_t = t; tip = 7; ust = u2; sira = i; }
		}
	}
	// ficilar
	for (int i = 0; i < fici_sayisi; i++) {
		bool u2;
		float t = silindir_t(w, ficilar[i], 0.0, u2);
		if (t > en_t) { en_t = t; tip = 8; ust = u2; sira = i; }
	}
	// somine ve baca
	{
		int y2;
		float t = kutu_t(w, vec3(-W, SOMINE_V.x, 0.0), vec3(-W + SOMINE_CIKINTI, SOMINE_V.y, SOMINE_BOY), y2);
		if (t > en_t) { en_t = t; tip = 9; yuz = y2; }
		t = kutu_t(w, vec3(-W, SOMINE_V.x + 0.45, SOMINE_BOY), vec3(-W + SOMINE_CIKINTI - 0.25, SOMINE_V.y - 0.45, H), y2);
		if (t > en_t) { en_t = t; tip = 10; yuz = y2; }
	}
	// tezgah
	{
		int y2;
		float t = kutu_t(w, vec3(TEZGAH_U.x, W - TEZGAH_DERIN, 0.0), vec3(TEZGAH_U.y, W, TEZGAH_BOY), y2);
		if (t > en_t) { en_t = t; tip = 11; yuz = y2; }
	}

	vec3 P = vec3(w + dr * en_t, en_t);
	int m = 0;
	float s = 0.5;
	bool isik_yok = false;     // kendi isigi olan (ates, mesale, kor)
	vec3 boya = vec3(1.0);
	float boya_k = 0.0;

	if (tip == 0) {
		// duvarlarin ustu ve arkasi: karanlik tavan kirisleri; on kesigin disi bos (siyah)
		if (w.x < -W || w.y > W) {
			m = TAVAN;
			float kl = fract((pw.x * 0.5 + pw.y) / 46.0);
			s = kl < 0.25 ? 0.55 : 0.18 + 0.1 * n;
		}
	} else if (tip == 1) {
		// tahta doseme: u boyunca uzanan 0,28 m tahtalar, kaydirilmis uc derzleri
		float tv = P.y / 0.28;
		float sira_t = floor(tv);
		float ft = fract(tv);
		float uc = fract((P.x + hash1(vec2(sira_t, 3.1)) * 4.0) / 2.3);
		m = TAHTA;
		s = 0.38 + 0.2 * vn(vec2(P.x * 1.4, sira_t * 3.7)) + 0.12 * hash1(vec2(sira_t, 9.0)) + 0.06 * n;
		if (ft < 0.13 || uc < 0.025) { m = DERZ; s = 0.4; }
	} else if (tip == 2) {
		m = KIRIS;
		s = 0.3 + 0.1 * n;
	} else if (tip == 3 || tip == 4) {
		// duvar: altta ahsap lambri, ustte siva; dikmeler ve yatay kirisler
		float yer = tip == 3 ? P.y : P.x;      // duvar boyunca
		float z = P.z;
		m = DUVAR;
		s = 0.35 + 0.15 * vn(vec2(yer * 2.2, z * 3.0)) + 0.08 * n;
		if (z < 1.0) {
			m = KIRIS;
			s = 0.42 + 0.12 * vn(vec2(yer * 6.0, z)) + 0.05 * n;
			if (fract(yer / 0.32) < 0.12) { s = 0.18; }
			if (z > 0.92) { s = 0.7; }
		}
		if (fract((yer + 0.4) / 1.6) < 0.12 || (z > 2.55 && z < 2.8) || z > H - 0.22) {
			m = KIRIS;
			s = 0.5 + 0.1 * n;
		}
		// raflar ve siseler (sag duvar, tezgahin ustu)
		if (tip == 4 && yer > TEZGAH_U.x + 0.1 && yer < TEZGAH_U.y - 0.1 && z > 1.4 && z < 2.45) {
			float rz = fract((z - 1.4) / 0.52);
			if (rz < 0.14) {
				m = KIRIS;
				s = 0.62;
			} else if (rz < 0.75 && fract(yer / 0.26) < 0.6) {
				m = RAF;
				float renk = hash1(vec2(floor(yer / 0.26), floor((z - 1.4) / 0.52)));
				s = renk < 0.5 ? 0.45 + 0.15 * rz : 0.75 + 0.2 * rz;
			}
		}
		// mesaleler: demir kol ve alev
		for (int i = 0; i < 4; i++) {
			vec4 ms = mesale(i, W);
			if ((tip == 3) != (ms.w < 0.5)) { continue; }
			float dy = yer - (tip == 3 ? ms.y : ms.x);
			float dz = z - ms.z;
			if (abs(dy) < 0.07 && dz > -0.35 && dz < 0.02) { m = DEMIR; s = 0.6; }
			float boy = 0.42 + 0.06 * sin(zaman * 6.0 + float(i) * 1.7) + 0.12 * nabiz;
			float gen = 0.13 * (1.0 - clamp(dz / boy, 0.0, 1.0));
			if (dz >= 0.0 && dz < boy && abs(dy + 0.02 * sin(zaman * 4.0 + dz * 6.0)) < gen) {
				m = MESALE;
				isik_yok = true;
				boya = mesale_rengi(ms.w);
				boya_k = 1.0;
				s = clamp(1.0 - dz / boy * 0.7 + 0.25 * nabiz, 0.0, 1.0);
			}
		}
	} else if (tip == 5) {
		float r = length(P.xy);
		if (ust) {
			// cilali parke: es merkezli halkalar halinde tahtalar; pirinc kakma halka ve gul
			float hr = r / 0.34;
			float hs = floor(hr);
			float ac = atan(P.y, P.x);
			float dilim = fract(ac / 6.2831853 * max(6.0, floor(hs * 2.0 + 6.0)) + hash1(vec2(hs, 1.0)));
			m = PIST;
			s = 0.48 + 0.18 * hash1(vec2(hs, floor(ac * 3.0 + hs))) + 0.06 * n;
			if (fract(hr) < 0.11 || dilim < 0.04) { m = DERZ; s = 0.7; }
			if (r > pist.x - 0.42 && r < pist.x - 0.24) {
				m = PIRINC;
				s = 0.55 + 0.4 * nabiz;
			}
			// gul: merkezde sekiz kollu yildiz
			float yildiz = abs(cos(ac * 4.0)) * 0.9 + 0.25;
			if (r < yildiz) {
				m = PIRINC;
				s = 0.5 + 0.35 * (1.0 - r / yildiz) + 0.3 * nabiz;
			}
			// metronom dalgasi: her vurusta merkezden kenara giden pirinc halka
			float rp = (1.0 - nabiz) * (pist.x - 0.4);
			if (nabiz > 0.05 && abs(r - rp) < 0.11) {
				m = PIRINC;
				s = 0.6 + 0.4 * nabiz;
			}
			// iki ciftin yari pisti: kenar seridinde takim rengi
			if (r > pist.x - 0.24) {
				m = PIRINC;
				s = 0.35;
				boya = takim_rengi(P.x + P.y > 0.0 ? 1.0 : 0.0);
				boya_k = 0.55;
			}
		} else {
			m = KIRIS;
			s = 0.32 + 0.1 * n;
			if (P.z > pist.y - 0.05) { m = PIRINC; s = 0.6; }
		}
	} else if (tip == 6 || tip == 7) {
		m = MASA;
		s = ust ? 0.58 + 0.12 * vn(P.xy * 5.0) : 0.3 + 0.1 * n;
		if (tip == 7) { s *= 0.8; }
		// masada mum: tablanin ortasinda kucuk alev
		if (tip == 6 && ust && length(P.xy - masalar[sira].xy) < 0.09) {
			m = MESALE;
			isik_yok = true;
			boya = vec3(1.0, 0.8, 0.4);
			boya_k = 1.0;
			s = 0.9;
		}
	} else if (tip == 8) {
		vec4 f = ficilar[sira];
		m = FICI;
		float ac = atan(P.y - f.y, P.x - f.x);
		s = 0.42 + 0.12 * step(0.5, fract(ac * 3.0)) + 0.06 * n;
		float zz = P.z / f.w;
		if (abs(zz - 0.2) < 0.05 || abs(zz - 0.8) < 0.05) { m = DEMIR; s = 0.55; }
		if (ust) { m = FICI; s = 0.6 - 0.25 * step(0.6, length(P.xy - f.xy) / f.z); }
	} else if (tip == 9 || tip == 10) {
		// tas somine: duzensiz tas orgu; on yuzde kemerli ocak agzi, icinde ates
		m = TAS;
		vec2 yuzey = yuz == 0 ? vec2(P.y, P.z) : (yuz == 1 ? vec2(P.x, P.z) : P.xy);
		float sira_z = floor(yuzey.y / 0.26);
		float tas_x = fract((yuzey.x + 0.17 * sira_z) / 0.42);
		s = 0.38 + 0.25 * hash1(vec2(floor((yuzey.x + 0.17 * sira_z) / 0.42), sira_z)) + 0.06 * n;
		if (fract(yuzey.y / 0.26) < 0.12 || tas_x < 0.06) { s = 0.12; }
		if (tip == 9 && yuz == 0) {
			float oc = (OCAK_V.y - OCAK_V.x) * 0.5;
			float om = (OCAK_V.x + OCAK_V.y) * 0.5;
			float x = (P.y - om) / oc;
			float kemer = OCAK_BOY - 0.28 + 0.28 * sqrt(max(0.0, 1.0 - x * x));
			if (abs(x) < 1.0 && P.z < kemer && P.z > 0.04) {
				// ocak ici: kor ve yavasca kipirdayan alev dilleri
				m = KOR;
				isik_yok = true;
				s = 0.25 + 0.15 * vn(vec2(P.y * 6.0, P.z * 4.0));
				float dil = 0.25 + 0.5 * vn(vec2(P.y * 4.0, zaman * 1.3)) * (1.0 - x * x);
				if (P.z < dil + 0.18) {
					m = ATES;
					s = clamp(1.0 - (P.z - 0.12) / (dil + 0.06), 0.15, 1.0);
				}
				if (P.z < 0.17) { m = KIRIS; s = 0.35; isik_yok = false; }
			}
			// ocak rafi (kiris)
			if (P.z > 1.24 && P.z < 1.38) { m = KIRIS; s = 0.6; }
		}
		if (tip == 9 && yuz == 2) { m = KIRIS; s = 0.55; }
	} else if (tip == 11) {
		m = MASA;
		if (yuz == 2) {
			s = 0.62 + 0.1 * vn(P.xy * 4.0);
		} else {
			float yer = yuz == 0 ? P.y : P.x;
			s = 0.34 + 0.1 * n;
			if (fract(yer / 0.5) < 0.1 || P.z > TEZGAH_BOY - 0.12 || P.z < 0.12) { s = 0.6; }
		}
	}

	if (m == 0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		// --- isik: ortam + somine + mesaleler + cift havuzlari ---
		float L = 0.56;   // 12 Aralik: taverna cok koyuydu (eski 0,42)
		vec3 ton = SICAK;
		if (!isik_yok) {
			vec3 ocak = vec3(-W + SOMINE_CIKINTI + 0.3, (OCAK_V.x + OCAK_V.y) * 0.5, 0.5);
			float od = length(P - ocak);
			float titre = 0.88 + 0.12 * sin(zaman * 5.3) * sin(zaman * 2.1 + 1.0);
			float og = 1.25 * exp(-od * od / 7.0) * titre;
			L += og;
			ton = mix(ton, ATES_R, clamp(og * 0.5, 0.0, 0.5));
			for (int i = 0; i < 4; i++) {
				vec4 ms = mesale(i, W);
				vec3 mp = vec3(ms.x + (ms.w < 0.5 ? 0.3 : 0.0), ms.y - (ms.w < 0.5 ? 0.0 : 0.3), ms.z + 0.2);
				float md = length(P - mp);
				float mg = (0.75 + 0.35 * nabiz) * exp(-md * md / 5.0);
				L += mg;
				ton = mix(ton, mesale_rengi(ms.w), clamp(mg * 0.45, 0.0, 0.5));
			}
			for (int i = 0; i < 2; i++) {
				vec4 sp = spotlar[i];
				float sd = length(P.xy - sp.xy);
				float sg = sp.w * (1.0 - smoothstep(sp.z * 0.55, sp.z, sd));
				L += sg * 0.75;   // pist ve ciftler daha aydinlik (eski 0,55)
				float tb = i == 0 ? bag.x : bag.y;
				ton = mix(ton, takim_rengi(float(i)) * 1.2, clamp(sg * (0.12 + 0.35 * tb), 0.0, 0.5));
			}
		}
		vec4 meta = texelFetch(rampa, ivec2(16, m), 0);
		float sp = s;
		vec3 c;
		if (isik_yok) {
			c = texelFetch(rampa, ivec2(int(round(clamp(sp, 0.0, 1.0) * 15.0)), m), 0).rgb;
		} else {
			sp = clamp(s * (0.55 + 0.35 * min(L, 1.6)) + 0.18 * (L - 0.9), 0.0, 0.95);
			c = texelFetch(rampa, ivec2(int(round(sp * 15.0)), m), 0).rgb;
			c *= ton * (0.62 + 0.28 * min(L, 1.6));
		}
		if (boya_k > 0.0) {
			c = mix(c, c * boya * 1.25, boya_k);
		}
		vec3 hr = c * 1.3 + vec3(10.0, 8.0, 6.0) / 255.0;
		float mx = max(hr.r, max(hr.g, hr.b));
		if (mx > 1.0) { hr /= mx; }
		vec3 dolgu = min(c * meta.g, hr * (meta.g / 1.3));
		float br = clamp((0.2 + 0.8 * s) * (isik_yok ? 1.0 : (0.35 + 0.55 * min(L, 1.3))), 0.0, 1.0);
		int say = max(1, int(round(meta.r * 16.0)));
		int k = min(say - 1, int(round(clamp(br * 1.1, 0.0, 1.0) * float(say - 1))));
		ivec2 ic2 = ivec2(fract(pw / hucre) * vec2(karo));
		float alfa = texelFetch(atlas, ivec2(k, m) * karo + ic2, 0).a;
		vec3 son = mix(dolgu, hr, alfa);
		if (hat_golge > 0.0) {
			// hucre merkezinin ekran konumu (hucre adimli kenar); dort hatta ayni oran ve en
			vec2 hs = (hv * hucre + hucre * 0.5) - kam_px;
			vec4 dx = abs(vec4(hs.x) - hat_x);
			bvec4 ic = lessThanEqual(dx, vec4(hat_en));
			bool g = false;
			for (int h = 0; h < 4; h++) {
				if (ic[h] && hs.y >= hat_ust && hs.y <= hat_alt[h]) { g = true; }
			}
			if (g) { son *= 1.0 - hat_golge; }
		}
		COLOR = vec4(son, 1.0);
	}
}
