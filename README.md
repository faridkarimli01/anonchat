# Fənər — anonim fikirlər səması

İnsanlar gecə səmasına anonim "fənər" (maks. 240 simvol) buraxır. Dünyanın hər yerindən kimsə onu tutub cavab verəndə 1-ə-1 gizli söhbət açılır. 24 saatdan sonra fənər də, söhbət də sönür.

## Fayllar
- `index.html` — bütün sayt (tək fayl). Supabase açarı olmasa DEMO rejimdə işləyir.
- `schema.sql` — Supabase cədvəlləri, RLS qaydaları, spam/link qoruması, RPC-lər.

## Canlıya çıxarmaq (≈15 dəq)
1. supabase.com → New project.
2. **SQL Editor** → `schema.sql`-i yapışdır → Run.
3. **Authentication → Sign In / Providers → Anonymous sign-ins** → aktiv et.
4. **Authentication → Attack Protection** → CAPTCHA (Cloudflare Turnstile) aktiv etmək tövsiyə olunur — botlar anonim hesab aça bilməsin.
5. **Project Settings → API** → `Project URL` və `anon public` açarını kopyala.
6. `index.html`-də `CONFIG = { url: "...", anonKey: "..." }` sətrini doldur.
7. Faylı Vercel / Netlify / Cloudflare Pages-ə at (sadəcə sürüklə-burax). Domen qoş.

## Necə işləyir
| Hissə | Haradan |
|---|---|
| Anonim kimlik | Supabase anonymous auth (brauzerdə gizli təsadüfi ID) |
| Şəhər | Brauzerin saat qurşağından (`Asia/Baku` → Baku). GPS yoxdur |
| Canlı səma və mesajlar | Supabase Realtime |
| Müəllif gizliliyi | Müəllif ayrıca `lantern_owners` cədvəlində, yalnız özü görür |
| Spam | 10 dəq-də 3 fənər, dəq-də 20 mesaj; link/telefon/@ bloklanır (serverdə də) |
| Moderasiya | 3 fərqli şikayət → fənər avtomatik gizlənir; söhbəti hər tərəf söndürə bilər |

## Növbəti addımlar (artım üçün)
- **Avtomatik tərcümə**: fənəri öz dilində oxumaq — Fənəri ən fərqli edəcək xüsusiyyət.
- **AI moderasiya**: Supabase Edge Function ilə hər fənəri buraxmadan əvvəl yoxlamaq (təhqir, CSAM, nifrət).
- **"Gecə xəritəsi"**: hazırda gecə olan şəhərləri dünya xəritəsində işıqlandırmaq.
- Paylaşıla bilən fənər kartı (TikTok/Instagram story üçün şəkil) — virallıq üçün.
- Hüquqi: Məxfilik siyasəti, istifadə şərtləri, şikayətlər üçün e-poçt (AB/DSA tələbləri).
