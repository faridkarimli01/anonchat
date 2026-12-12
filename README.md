# Sky of Lanterns — anonymous thoughts

People release anonymous "lanterns" (max. 240 characters) into the night sky. When someone anywhere in the world catches one and replies, a private one-to-one chat opens. After 24 hours, both the lantern and the chat fade away.

## Files
- `index.html` — the whole site (single file). Runs in DEMO mode if no Supabase key is set.
- `schema.sql` — Supabase tables, RLS policies, spam/link protection, RPCs.

## Going live (≈15 min)
1. supabase.com → New project.
2. **SQL Editor** → paste `schema.sql` → Run.
3. **Authentication → Sign In / Providers → Anonymous sign-ins** → enable.
4. **Authentication → Attack Protection** → enabling CAPTCHA (Cloudflare Turnstile) is recommended, so bots can't create anonymous accounts.
5. **Project Settings → API** → copy the `Project URL` and the `anon public` key.
6. In `index.html`, fill in the line `CONFIG = { url: "...", anonKey: "..." }`.
7. Deploy the file to GitHub Pages / Vercel / Netlify / Cloudflare Pages (just drag and drop). Connect a domain.

## How it works
| Part | Source |
|---|---|
| Anonymous identity | Supabase anonymous auth (hidden random ID in the browser) |
| City | From the browser's time zone (`Asia/Baku` → Baku). No GPS |
| Live sky and messages | Supabase Realtime |
| Author privacy | The author is stored in a separate `lantern_owners` table, visible only to them |
| Spam | 3 lanterns per 10 min, 20 messages per min; links/phone numbers/@ handles blocked (on the server too) |
| Moderation | 3 different reports → lantern hidden automatically; either side can end a chat |

## Next steps (for growth)
- **Auto-translation**: read each lantern in your own language — the feature that would set Sky of Lanterns apart most.
- **AI moderation**: check every lantern with a Supabase Edge Function before it's released (abuse, CSAM, hate).
- **"Night map"**: light up the cities where it's currently night on a world map.
- Shareable lantern card (image for TikTok/Instagram stories) — for virality.
- Legal: privacy policy, terms of use, a contact email for reports (EU/DSA requirements).
