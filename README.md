# MX & Weather Shift Board

Live site: https://aaronbaker20-web.github.io/mx-wx-board/

A static GitHub Pages dashboard for shift changes: an MX tracker on top and four weather
briefing boxes (Wichita, Oklahoma City, Kansas City, Western/Central Kansas – Great Bend/Hays).
Unofficial supplemental aid, not an official weather briefing.

## Files
- `index.html` – the dashboard (inline CSS/JS, supabase-js from CDN).
- `config.js` – `SUPABASE_URL` / `SUPABASE_ANON_KEY`. Placeholders = MX saves to the browser only (localStorage) with a "local only" note.
- `weather.json` – the current briefing, written by `publish_wx.py`.
- `supabase_setup.sql` – creates the MX table, private passcode table, and passcode-checked RPC functions.

## Connecting the shared MX tracker
1. Create a free Supabase project.
2. SQL Editor → paste `supabase_setup.sql`, change `'CHANGE_ME'` to the crew passcode, Run.
3. Put the Project URL and anon/public key into `config.js`, commit and push.
The anon key cannot read or write MX data directly (RLS, no policies, privileges revoked);
only `get_mx(passcode)` and `set_mx(passcode, ...)` can, and they check the passcode.

### Changing the crew passcode
In the Supabase SQL Editor, run the following, replacing `NEW_PASSCODE` with the new crew passcode.
Only the hash is stored. Do not commit the actual passcode to this repository.

```sql
update public.mx_private_config
set passcode_hash = extensions.crypt('NEW_PASSCODE', extensions.gen_salt('bf')),
    updated_at = now()
where id = 1;
```

## weather.json schema
```json
{
  "issued": "2026-12-29T01:15:00-06:00",
  "window_hours": 12,
  "locations": [
    {
      "id": "wichita",
      "name": "Wichita",
      "where": "KICT · base",
      "valid": "Mon 7:15 PM → Tue 7:15 AM CST",
      "obs": "KICT 6:53 PM: CLR, 10SM, wind 260/06, +2/-3°C",
      "concerns": [
        {"marker": "🟡", "mine": true, "text": "what — where — when (CST)"}
      ],
      "call": "One-line call."
    }
  ]
}
```
- `issued`: ISO 8601 with offset; shown as "Weather updated …". Older than 13 h is marked stale.
- `locations`: exactly the ids `wichita`, `oklahoma_city`, `kansas_city`, `western_central_kansas`.
- `marker`: `🔴` prohibited/below minimums, `🟡` watch, `🟢` clear (or red/yellow/green).
- `mine`: true shows 🔍 (own read, not an NWS product).
- `obs`, `name`, `where`: optional.

## Publishing (from the Pirep box)
```
python3 /workspace/pirep/board_brief.py --draft          # gather 12-h area reads for the 4 places
python3 /workspace/pirep/publish_wx.py briefing.json     # validate, commit, push weather.json
```
