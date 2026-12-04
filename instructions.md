# Plan accordingly — instructions

A week-based planner + Notion-style markdown notes, built as an iPhone Home Screen web app.
Hosted on GitHub Pages from `waltmari-san/plan-accordingly` (branch `main`, root folder).

This file is the source of truth for what the app is, how it is built, and where it is going.
Read it before changing anything, and update it when a decision changes.

---

## 1. Product

### Tabs
| Tab | Status | What it does |
|---|---|---|
| **This week** (default) | v1 | Seven days listed vertically, Mon–Sun. Each day is a mini note. |
| **Notes** | v1 | A repository of markdown notes in folders, browsed through an explorer. |
| **Common** | v1 | Shared projects with friends: profiles, invite links, shared notes. |

### This week
- Each row = one day. The date column sits on the left (weekday + day number; today has a filled blue circle, past days are dimmed).
- **Folded row** shows a preview: the **first two non-empty lines** of the day (to-dos show their checkbox, list items their bullet/number), plus a meta line with **to-dos done / total** and the **number of note links**. Empty days say "Nothing planned".
  - Why first lines and not a generated summary: it's predictable, instant, works offline, and you control it — whatever you write first is what you see. (An AI summary could come later.)
- Preview lines use exactly the same geometry as editor lines (16/24px text, 3px padding, 22px marker), and the placeholder/caret start where the first letter goes, so nothing jumps when a row rolls out.
- **Tap a row** → it rolls out (animated) into a full editor for that day. Only one day is open at a time. The date stays pinned at the top-left while you scroll a long day.
- **Tap the date again** (or "Fold") → it folds back.
- Opening an empty day puts the cursor in it right away.
- "Open to-dos to <next day>" moves every unchecked to-do to the next day (with Undo).
- **Sticky note of the week** beside the title: one short motivational / nerdy line per ISO week (same note all week), taped on, slightly tilted, colour rotating through yellow, mint, peach, lilac and sky. Lines live in `NOTES` (53 of them: physics, maths, evolution, anthropology, palaeontology, LOTR, Dune, Avatar, GoT, some addressed to Mariboy); `weekNote(mon)` picks text, colour and tilt from year + week. Add lines freely — keep them under ~75 characters so they fit in 3–4 lines.
- `‹ ›` under the title switch weeks, "Today" jumps back. The header shows the date range and ISO week number.
- A progress bar under the header shows to-dos done for the visible week.

### Notes
- Explorer on the left edge, same rhythm as the days list: folders (amber icon, chevron, note count) and notes (blue icon, last edit + first line).
- Folders are nested to any depth; tap a folder to open/close it (state is remembered).
- `+` in the header → New note / New folder (top level).
- `•••` on a row → folder: new note here, new folder here, rename, move, delete (with its contents). Note: rename, move, copy as Markdown, delete.
- Search field filters by title and content and shows a snippet.
- A note opens as a full page sliding in from the right: folder path, big title, editor. Back returns to wherever you came from (the week, the notes list, or the previous note).

### Common (shared projects)
- Needs sign-in (same account as sync). The first visit asks for a **profile**: username (3–20 chars, a–z 0–9 _ .; unique) and an optional **picture** (cropped square, resized to 192 px JPEG on the phone, stored as a data URL in `profiles.avatar`). Tap your avatar top-right to edit.
- **Projects** = a flat list of shared notes. Cards show name, people, notes, last edit, and the members' avatars (stacked circles). "New project", "Join with link".
- **Project page**: members row (avatars + usernames, dashed "+" = invite), notes list (last edit + who), `+` new note, `•••` invite / rename (any member) / delete for everyone (owner) / leave (others).
- **Invites**: `https://waltmari-san.github.io/plan-accordingly/#join=<invite_code>` via the iOS share sheet. Opening it signed out remembers the code, asks to sign in / create an account, then joins and asks for a profile. "Join with link" accepts a pasted link or code (useful when the link opened in Safari but you use the Home Screen app).
- **Shared notes** use the normal note page and editor (crumb shows the project, "Edited … by @user"). They sync every ~1 s after an edit, on open/foreground, and every 20 s while Common, a project or a shared note is open. Newer edit wins, like personal sync. Deleting a shared note deletes it for everyone (with Undo).
- **Links**: `[[Project/Note title]]` from days (or notes) opens the shared note; a missing one is created in that project. If no shared note has that title but a **utility sheet** in that project does, the link opens the sheet (shown with a ◎; notes win when both share a title). `[[Project/Sheet/Util name]]` links to **one util** (only utils with a name): the chip shows just the util's name with a dot in its type colour, and tapping it opens the sheet with that util on top (Cancel goes back). The `[[` picker lists sheets ("Project / Sheet", sub label: utility sheet · map) and named utils ("Project / Sheet / Util", sub label: type · side · map). Renaming a sheet or a util rewrites those links (`rewriteCsLinks`) in your own days and notes and in that project's board notes; friends' own notes keep the old text. The `[[` picker lists shared notes as "Project / Title". Renaming a shared note or a project rewrites those links in your own days and notes.

### Counter-Strike projects (`projects.type = 'cs'`)
- Chosen when creating a project ("General" or "Counter-Strike"). The project page gets three buttons — **Board**, **Utility sheet**, **Note** — and lists boards, utility sheets and notes.
- **Search**: a looking glass next to **Boards**, **Utility sheets** and **Notes** opens a field under that title; the section then lists matches instead of its usual content (× closes). Every word must match (short words like t / ct / he only as whole words); matches are highlighted. Boards: name, map, side, strat notes. Utility: finds **single utils only, never whole sheets** — name, type, side, sheet name, map, "How to throw it"; tapping one opens that util directly. Notes: title + text. While you type only the results refresh (the field and keyboard stay through sync). State in `CSQ`, reset when you open another project.
- Maps (asked when creating a board or sheet): Inferno, Mirage, Ancient, Anubis, Dust II, Cache, Nuke, Cobblestone (`MAPS`).
- **Map images**: Valve's overviews are copyrighted, so the app ships none. Per project and map, someone uploads a screenshot once (••• → Set map image); every board and util on that map uses it. Without one, a neutral grid with the map name is shown.
- **Colours**: yellow/amber (`#F2A541`) always means T, blue means CT. Map folders are white; T / CT folders and their "+ New … board" rows use the side colour; a T board's page is themed amber (`.page.side-t` overrides the `--accent*` variables), CT boards keep the app's blue.
- **Board directory**: boards sit in a folder tree like the Notes explorer — one folder per map (all 8, empty ones dimmed, count of T / CT boards), each with a **T side** and **CT side** folder. Each side folder ends in "+ New T/CT board" (asks only for a name). The top **Board** button asks map → side → name and opens the folders. Open/closed state is per device (localStorage `pa.csopen`, keys `pid:map` and `pid:map:side`). Boards from before this (no `side`) show directly under their map as "no side yet"; ••• → Move to T or CT side files them. ••• → Move to CT/T side also moves a board later.
- **Board**: square map (0–1000 coordinates). **Zoom**: pinch with two fingers (zooms into the spot between them, and pans while pinching, in every tool — so you can draw with one finger and move around with two), the mouse wheel / trackpad pinch zooms into the spot under the pointer (fully out, the wheel scrolls the page again), +/− zoom into the middle; up to 4×. Zoomed in, dragging an empty spot of the map pans it (Move tool; middle mouse button in any tool), with a little momentum. A second finger cancels a stroke or drag the first one started. `.bwrap` stays a scroll box with the SVG `100% × --z` wide; code in `bindMapZoom` / `zoomTo`. The util editor's map zooms the same way (its own `UZOOM`). Tools: Move (drag players/utility), T / CT (tap places the next free player 1–5), Draw (freehand, 5 colours), Arrow, Smoke / Flash / Molly / HE stamps, Erase; Undo (session, remembers which part of the round). ••• → map image, rename, move side, clear drawings (current part), delete.
  - **Copy / Paste / Duplicate**: three round buttons above the right side of the map, on the row with the Early · Mid · Late chips. Copy takes the part you're looking at (players, utility, drawings) into a board clipboard on this device (localStorage `pa.boardclip`, so it works across boards and survives a restart). Paste puts it onto the current part of any board (fresh ids; asks first if that part isn't empty or the copy came from another map; Undo in the toast and in the header). Duplicate copies the whole board (all three parts + note) and opens the copy.
  - **Three parts of the round**: Early / Mid / Late. Switch with the two little arrows on the left and right edge of the map (at the screen edges on a phone) or the Early · Mid · Late chips under the title (a teal dot = that part has something on it). A "Mid round" label sits on the map. An empty part offers "Start from early/mid round positions" (copies players + utility, not drawings).
  - **Strat notes** under the board: the normal block editor (same as every note), saved in the board as `md`, synced like the board. A friend's edit replaces the editor only when you're not typing in it.
- **Utility sheet**: list of utils with filter chips (All / Smokes / Flashes / Mollies / HE). **+ Add util** opens the editor: type, side, name, a smaller map where you tap where it **lands** and where it's **thrown from** (dashed trajectory), "How to throw it" text, and two screenshots side by side: **Position** (where you stand, `img2`) and **Lineup** (where you aim, `img`), each resized to 1600 px. Tap one to see it full screen (captioned); the small buttons on it replace / remove it. Save / Cancel (asks before discarding), delete.
- Storage: everything is `project_items` (`board`, `sheet`, `util`, `map`, `img`), same member-only rules and sync as shared notes. Pictures (`img`, JPEG data URL) are cached on the phone in IndexedDB (`pa-images`), not localStorage; pushed one per request.
  - Board shape: `{title, map, side, md, tokens, strokes, marks, mid: {tokens, strokes, marks}, late: {…}}`. Early round stays in the top-level `tokens / strokes / marks`, so older boards and thumbnails just work; `mid` / `late` are created the first time something is put on them (`phaseOf` reads, `phaseW` creates).

### Editor (shared by day notes and notes)
Block-based, Notion-style. Every line is a block. The block you're in shows its raw inline markdown; all other blocks are rendered.

| You type | You get |
|---|---|
| `# ` / `## ` / `### ` | Heading 1 / 2 / 3 |
| `- ` or `* ` | Bullet list |
| `1. ` | Numbered list |
| `[] ` or `- [ ] ` | To-do |
| `> ` | Quote |
| ```` ``` ```` | Code block |
| `---` | Divider |
| `/` on an empty line | Block menu (Text, Headings, To-do, Lists, Quote, Code, Divider, Link to note) |
| `[[` | Note picker → inserts `[[Note title]]` (or creates the note) |
| `**bold**`, `*italic*`, `~~strike~~`, `` `code` ``, `[text](url)`, bare URLs | inline formatting |

- Enter continues a list; Enter on an empty list item outdents, then turns it into text.
- Backspace at the start of a list/heading/quote turns it into text; at the start of text it merges with the line above.
- Tab / Shift-Tab (or the toolbar) indents/outdents list items.
- Keyboard toolbar (above the iOS keyboard): Turn into, To-do, Bullets, Numbered, Heading (cycles H1→H2→H3→text), Link to note, Outdent, Indent, Bold, Italic, Quote, Code, Done.
- Pasting multi-line text is split into blocks (markdown is understood).
- **Editor guide** (cheat sheet of everything above) opens from the `?` on the keyboard toolbar, by typing `/help`, or from settings.

### Links
- `[[Title]]` links to the note with that title (case-insensitive). Tap → opens the note.
- A dashed link means the note doesn't exist yet; tapping it creates it at the top level.
- Renaming a note rewrites every `[[Old title]]` in all days and notes.
- **Direction:** day notes link to notes. Notes never link to days (there is no day picker). Notes may link to other notes.

---

## 2. Design system (same as Muscle Maker, midnight + blue)

Dark only. Inter (400/500/600/700) from Google Fonts, system font fallback. Numbers use tabular figures.

| Token | Value | Use |
|---|---|---|
| `--bg` | `#090C13` | app background, status bar, manifest |
| `--sheet` | `#0F1420` | bottom sheets |
| `--surface` | `#141A27` | cards, fields, chips, icon tiles |
| `--line` / `--line2` | `#1E2636` / `#2A3347` | dividers / borders |
| `--text` / `--muted` / `--faint` | `#EEF2F8` / `#8B95A8` / `#4A556B` | text levels |
| `--accent` | `#5B9BFF` | primary (today, buttons, links, checkbox) |
| `--accent-bg` / `--accent-line` / `--accent-soft` | `#14223D` / `#2B4A80` / `#9CC2FF` | soft accent surfaces, note-link chips |
| `--teal` | `#34D3B0` | secondary (logo dots, "all done", Common icons) |
| `--amber` | `#F2A541` | folders |
| `--danger` | `#FF7A7A` | destructive actions |

Type scale: brand line 15/700 · page title 32/700 (−0.02em) · section label 12/600 uppercase +0.06em · body 15–16 · meta 12–13.
Shapes: radius 999 for pills/round buttons, 16 cards, 14 primary buttons and lists, 12 fields, 9–10 icon tiles.
Layout: 20px side padding, header = brand line + (sub label, H1, right-side control), bottom tab bar with blurred background, bottom sheets with grab handle, toast with Undo above the tab bar.
Icons: 24px grid, 1.8 stroke, round caps/joins, inline SVG.
Logo: seven-row "week" mark — teal dots, blue/white lines (see `icon.svg`).
Text inputs are ≥16px so iOS doesn't zoom.

---

## 3. Architecture

- **One file app**: `index.html` holds HTML, CSS and vanilla JS. No build step, no dependencies. Push and it's live.
- `manifest.webmanifest`, `icon.svg`, `icon-180/192/512.png` → Home Screen app.
- `sw.js` → offline cache (`pa-v3`). The page: the network version if it arrives **complete** (ends with `</html>`) within 3 s, else the saved copy opens at once and the download finishes in the background (so a new version shows up on the next open). A cut-off download is never shown or saved — on bad signal (metro) a half-loaded page used to look like an empty app. Icons/manifest cache-first. Bump `CACHE` in `sw.js` when the file list changes.
- **Wider screens** (≥ 640 px, e.g. a laptop browser): the app fills the window; content sits in a centred 760 px column (`--colw`) and the tab bar, sheets, toasts and `+` button line up with it. Map boards are capped by window height; from 900 px the board page puts the map left and the tools in a 252 px column on the right (`.blay`, page class `wide`, 1200 px column). The desktop CSS block sits at the end of the stylesheet so it wins over the base rules.
- Common cache `pa.common` has a version `v` (now 3). Compare the **stored** copy (`RAW_C.v`), not `C.v`: `blankC()` supplies the current `v`, which hid old caches in v2 so the full re-fetch never ran. A version change re-fetches every project once in full. Settings → Sync now also re-fetches shared projects in full.
- **Pictures sync separately**: the regular pull fetches `img` rows as metadata only (`data->u`, `data->by`); `fetchMissingImgs()` then downloads, by id, 3 per request, every picture referenced by a `map` / `util` / `img` item that this device doesn't have in IndexedDB. It doesn't depend on the cursor, so a picture skipped or not saved earlier is picked up on the next sync (not-yet-uploaded ones are retried after a minute).
- **Only one scrolling `.main` is ever in the page** (the active tab); the other tab panes are kept detached in memory (`PANES`) with their scroll position saved. No `position: sticky`, no visualViewport listeners. This mirrors Muscle Maker and avoids iOS drawing its top "scrolled" blur under the status bar — keep it that way.
- iPhone fitting (copied from Muscle Maker): `#app` is sized from the real window height; when the keyboard is open the app shrinks to the visible viewport (`html.kb`), so the toolbar sits right above the keyboard. Includes the iOS 26 Home Screen short-page workaround.

### Cloud sync (Supabase) — personal data, owner-only
- Project: `https://amhyckdvdenlnwudhwpg.supabase.co`, publishable key in `index.html` (`SB`). The publishable key is meant to be public; the database's row-level security is what protects the data. **Never put the secret / service_role key in the app.**
- Schema + rules: `supabase-setup.sql` (run once in the SQL editor). One table `public.items (user_id, app, kind, id, data jsonb, deleted, updated_at)`; `app` is `'planner'` (Muscle Maker can use the same table with `'musclemaker'`). Only the signed-in owner can select/insert/update/delete their rows. `updated_at` is set by the server.
- Sign-in: **email + password** (`/auth/v1/signup`, `/auth/v1/token?grant_type=password`). Not email codes: since 3 June 2026, new free Supabase projects can't edit email templates without custom SMTP, so `{{ .Token }}` can't be added; and a magic link would open Safari, not the Home Screen app. Session in localStorage `pa.auth`, refreshed automatically. Signed out, the app works exactly as before (device only).
- New accounts confirm their email once via the default Supabase link. "Forgot password?" sends the default reset link. Both links come back to the app's URL with `#access_token=…&type=signup|recovery`, handled by `authFromLink()` (recovery → "Choose a new password" sheet → `PUT /auth/v1/user`).
- Supabase settings needed: Authentication → URL Configuration → **Site URL** = `https://waltmari-san.github.io/plan-accordingly/` (also add it under Redirect URLs). Otherwise the confirm/reset links land on `localhost`.
- If code-based sign-in is ever wanted again: set up custom SMTP (e.g. Gmail app password) to unlock the templates.
- Sync (`sync()`), offline-first: localStorage stays the working copy. On open / back to foreground / ~1.5 s after a change: **pull** rows changed since the last cursor → **merge** → **push** local differences. Each item carries `u` (edit time): changed on one side → that side wins; changed on both → newer `u` wins. Deletions are pushed as `deleted: true` with their time (`trackDeletions()` stamps deletions, Undo and restores with the current time on every save). Folder open/closed state stays per device.
- Sync bookkeeping in localStorage `pa.sync` (`base` = hash of what the server last had per item, `del`, `cursor`). Before the first sync on a device, a copy of local data is kept in `pa.v1.presync`. An untouched welcome state is replaced by the account's data instead of being merged in.
- While you're typing, incoming changes are applied to the data but the screen re-renders only after you stop.
- **Bad signal**: every Supabase request gives up after 20 s (45 s for uploads) and counts as offline, so one hanging request can't block sync until the app restarts; a Wi-Fi login page answering instead of Supabase also counts as offline. Sync is only signed out when Supabase itself says the refresh token is invalid, never on an odd reply. Everything you type is saved on the phone first (localStorage, every keystroke for shared items, 250 ms for days/notes, flushed when the app goes to the background) and pushed whenever the connection allows.
- **Late saves (the metro bug, fixed in 1.5.0)**: on bad signal a save can reach the server late, after a newer one (the phone saw it fail, the server got it anyway). The merge used to take the server's copy whenever nothing changed locally since the last sync, so that older copy replaced the newer note and the last lines vanished. Now edit times are compared always: a server copy older than what's on the phone is never taken, and the phone pushes its version again. Same rule for shared notes and project items. The note page also writes into the note as it is now (`getNote(id)`), not the object it opened with, so a swap by sync can't swallow typing.
- **Recovered text (safety net)**: when sync replaces something you changed on this device because another device's edit is newer (days, notes, shared notes, board notes, util text) — or another device's edit arrives while you're typing in that same day / note (your next keystroke wins, theirs is kept) — the losing version is first kept in localStorage `pa.rescue` (last 40, this device only) and a toast says so. Settings → Recovered text: copy it or save it as a new note. Tested with a fake Supabase on a flaky network (drops, lost replies, 25 s hangs, app killed mid-sync): nothing was lost.
- Not encrypted end-to-end (yet): the project owner can see rows in the Supabase dashboard. Possible later: passphrase-based AES-GCM on the device.

### Common data (Supabase, `supabase-common.sql`)
- `profiles (id = user, username unique, avatar)`, `projects (id, name, owner, invite_code, type)` (`type` added by `supabase-cs.sql`), `project_members (project_id, user_id)`, `project_items (project_id, kind, id, data jsonb, deleted, updated_by, updated_at)` — `kind` is `'note'` now; photos / strats can be new kinds later.
- Rules: projects + items only for members (`is_member()`); joining only via `join_project(code)`; owner deletes, anyone leaves; members can rename (only the `name` column is updatable); profiles visible to yourself and people you share a project with (`shares_project()`).
- Client cache in localStorage `pa.common` (projects, members, people, notes keyed `projectId/noteId`, sync bookkeeping per project). Shared note ids in the page stack (`NAV`) are `'s:' + projectId/noteId`; `getNote()` resolves both kinds.

### Data (localStorage key `pa.v1`)
```js
{
  v: 1,
  days:    { 'YYYY-MM-DD': { md: '…markdown…', u: updatedMs } },   // only non-empty days are stored
  notes:   { [id]: { id, title, folder: folderId|null, md, c: createdMs, u: updatedMs } },
  folders: { [id]: { id, name, parent: folderId|null, open: bool } }
}
```
- Content is stored as **plain markdown**, so it stays portable (export → any markdown tool).
- Saves are debounced (250 ms) and flushed when the app goes to the background.
- Settings (slider icon, top right): export backup (.json, uses the iOS share sheet), import backup (replace, with Undo), erase all (with Undo).
- Storage is per device and per browser context. Safari and the Home Screen app do **not** share data on iOS — use one of them, and export backups.

### Code map (inside `index.html`)
1. helpers, dates, icons, logo
2. state + storage (`load`, `seed`, `saveSoon`)
3. markdown ⇄ blocks (`parseMd`, `toMd`, `inl` — inline renderer that records raw offsets so a tap lands the caret in the right spot)
4. `Editor` class (block editor) + slash menu / note picker popover + keyboard toolbar
5. window fitting
6. sheets / toast / undo snapshots
7. tabs: `renderWeek`, `renderNotes` (+ `renderTree`, note page stack `NAV`), `renderCommon`
8. settings, tab bar, boot, service worker

### Conventions
- Keep it one file and dependency-free unless there's a strong reason.
- Every destructive action has a confirm or an Undo toast (`snapshot()`).
- Any new feature must work one-handed on a 390px-wide phone first.
- When the data shape changes, bump to `pa.v2` and write a migration from v1 in `load()`.

---

## 4. Roadmap

### Next for Common / notes
- **Photos** in notes (personal and shared): resize on the phone (~1600 px JPEG), upload to Supabase Storage (bucket per user / per project with the same member rules), insert as `![](…)` block. Free plan has 1 GB storage — resize keeps that far away.
- **CS, next ideas**: utility sheets into the map folders too, place utils from a sheet onto a board, roles per player (entry, support, lurk, AWP, IGL) and a strat card that ties board + roles + calls + utils together, default CT setups per site, anti-strat notes per opponent, buy / economy rules, nade-practice checklist. Stats like Leetify / scope.gg only if they offer an API; demo parsing would be a separate, much bigger project.
- Mentions: `@username` on a to-do shows it in that person's week.
- Realtime (Supabase Realtime) instead of 20 s polling.

### v1.x (small)
- Swipe left/right on the week to change weeks
- Month overview / jump to date
- Backlinks panel on a note ("mentioned on Tue 2 Dec") — read-only, keeps the one-way linking rule
- Drag to reorder blocks and to move notes between folders
- Pin / favourite notes, recent notes
- Light theme (optional)

### Desktop layout
- ≥ 900px: notes become a split view (explorer left, note right); the week shows all seven days as columns or keeps the list with a wider editor.

### v2 — Common tab (shared projects)
Decided: **Supabase** (free plan: 2 active projects, 0.5 GB database each; a free project pauses after a week without database activity — daily use keeps it awake). Personal sync is already in (see Cloud sync above); shared projects build on the same project and sign-in.
Goal: each friend has their own instance; projects in **Common** are shared and synced, private week + notes stay private.

Suggested approach:
- Keep GitHub Pages for the front end; add a hosted backend with auth + realtime, **Supabase** (Postgres + row-level security + realtime).
- Tables: `users`, `projects`, `project_members (project_id, user_id, role)`, `project_notes (id, project_id, folder, title, md, updated_at, updated_by)`.
- Invite by link (project token → join). Row-level security: members only.
- Sync: last-write-wins per note to start; upgrade to per-block merge (or a CRDT like Yjs) if simultaneous editing becomes common.
- Links: `[[Project/Note]]` from day notes into shared notes; to-dos with `@name` show up in that person's week.
- Private data can optionally sync too (same backend, owner-only rows) to fix the "Safari vs Home Screen" split and enable desktop.

---

## 5. Install on iPhone
1. Open the GitHub Pages URL in Safari.
2. Share → **Add to Home Screen**.
3. Open it from the Home Screen icon (data lives in that app from then on).
