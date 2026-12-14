# IT Helpdesk: design draft

A 2D game about working in IT application support. You sit at a desk (first-person view of a
monitor, a keyboard and a small cactus) and solve customer tickets on the computer inside the monitor.
Target: Steam, built with Godot 4 (GodotSteam later for multiplayer and achievements).

Items marked **(guess)** are my assumptions, not decided yet.

## Game shell
- **Main menu**: Continue (shown when a save exists), New game (asks once before erasing a save),
  Settings, Credits, Quit.
- **Pause menu**: Esc on the desktop (Esc inside an app goes to the desktop first) or "II Menu" in the
  taskbar. Resume, Settings, Save and go to main menu, Save and quit. The game and all ticket timers
  stop while paused; music keeps playing.
- **Settings** (saved in user://settings.cfg): music volume, last album and song, fullscreen, window size
  (1280×720, 1600×900, 1920×1080), list of controls.
- **Save** (user://save.json): XP, wallet, accessories. Autosave every 30 s. Tickets, accounts, charts and
  flows are part of a shift and start fresh **(guess)**.
- **Credits**: Godot (MIT), music (CC0, made for the game), all art drawn in code.

## The in-game computer
- The game starts on a **desktop** with app icons (Helpdesk, Workspace Admin, Charts, Flow Studio, Market).
  Apps open as windows with – (minimize) and × (close); open apps show in the taskbar.
  Taskbar buttons can be dragged to change their order; the others slide aside live like Windows (saved in settings; Ctrl+Tab follows it).
- Ticket text can be selected with the mouse and copied (Ctrl+C or right-click), then pasted with Ctrl+V, like a real app.
- Alt+Tab would leave the game, so switching uses **F1-F5** (one key per app), **Ctrl+Tab** (cycle open
  apps with a small switcher popup) and **Esc** (desktop). **(guess: chosen to avoid typing conflicts in text fields)**

## Core loop (built in the playable)

1. A customer ticket arrives in the **Helpdesk** app every minute. The spawn timer is hidden.
2. There is no deadline. An **Auto-reply** button appears next to each new ticket in the queue; it must be
   pressed within 30 seconds of the ticket arriving, or the XP from that ticket is halved
   **(guess: only XP earned is halved, a wrong-reply penalty is not changed)**.
   Opening the ticket starts a hidden solve clock.
3. The player does the work in another in-game app.
4. The player then either **replies to the customer** (rated) or **asks a Mid to review** (safe, 0 XP).

### Rating (each ticket type has its own numbers, in `SCORING` in `scripts/game.gd`)

| Ticket | 5 stars | 4 stars | Slower | XP |
|---|---|---|---|---|
| Account request | under 60 s | under 100 s | random 2 or 3 stars | 2 per star **(guess)**, wrong -5 |
| Chart request | under 75 s | under 120 s | random 2 or 3 stars | 3 per star **(guess)**, wrong -6 |

A direct reply (no Mid review) multiplies the XP won or lost by 1.25.

An info box explains these rules when the Helpdesk opens. XP never goes below 0.
Ranks shown in the taskbar: Junior (0), Mid (100), Senior (300). For now the rank is only a label.

### Mid review vs. direct reply
- **Ask Mid to review** (safe): the Mid's comment appears as a chat bubble at the top middle of the monitor
  for 5 seconds, and in the ticket conversation. If the work is right, the Mid sends the reply and you
  get the normal star XP. If not, nothing is lost: the Mid says what's wrong and the ticket stays open.
- **Reply to customer** directly (risky): right = **1.25x XP**, wrong = ticket fails and **1.25x the XP loss** **(guess: the loss is also 1.25x)**.
- A direct reply after a review gets no bonus (1x) **(guess)**.

### XP bar, wallet and Market
- Big XP bar in the taskbar shows rank and progress to the next rank; it animates filling up, and a
  floating "+13 XP" rises from it.
- Money: **1 cent per star** on each solved ticket, plus **0.5 cent per in-game minute** (only while the game runs).
- **Market** app: desk accessories bought with that money appear on the desk. Items: sleeping cat 5¢, rubber duck 10¢, headphones 15¢, poster 20¢, wall clock (real time) 30¢, book shelf 45¢. Music albums: Slow 15¢, Generic 25¢, Rock 40¢. The whole shop takes about an hour of play.
  The Market shows the same drawing as the desk. Click an accessory on the desk to put it away (still owned).

### Ticket type: account request
"I just joined the Finance team, please create my company account." Solve in **Workspace Admin**
(Google-Workspace-style console, original brand "Nimbus"): first name, last name, username
`firstname.lastname` (login `firstname.lastname@nimbus-corp.com`), department.
Bookmarks were dropped for now (may come back later).

### Ticket type: chart request
The customer gives a **source**, a **data tag**, a **chart type** and usually a **period**, e.g.
"Source: petrolink, Data tag: HBO14OIL_IMPORT, Chart type: Donut, Period: last 1 month".
In **Charts** the player types `petrolink/HBO14OIL_IMPORT`, picks the type and period, and builds it.
- 10 chart types: Bar, Horizontal bar, Line, Area, Step line, Scatter, Lollipop, Pie, Donut, Radar.
- 8 periods: 1 hour, 1 day, 1 week, 1 month, 3 months, 6 months, 1 year, 5 years.
  When the customer doesn't mention one (about 1 in 3 tickets), the answer is **Default** (each tag has its own default period).
- 6 made-up sources with realistic tags (HBO14OIL_IMPORT, CRM22LEADS_NEW, FIN11CASH_FLOW...).
  Source names are invented, not real companies, to stay safe for a Steam release.
- The chart is drawn from generated data that is always the same for the same tag and period.

### Onboarding
- First start: after the rules, a pulsing yellow box and arrow point at the Helpdesk icon until it's opened.
- The first time each ticket type is opened, yellow help notes with arrows walk through it step by step,
  switching to the right app for each step. Shown once per save (New game shows them again). Can be skipped.

### Ticket type: data flow request
The customer says why they need it and lists the pipeline, e.g.
"Source: REST API (Tellora Telecom) / Transform 1: Filter Rows / Transform 2: Deduplicate / Output: Email Report (Engineering)".
The player builds it in **Flow Studio** (original node editor, inspired by tools like Node-RED): drag blocks
onto a canvas, connect them with wires, pick names from lists, then **Deploy**.
- 11 blocks in 3 groups (middle ground between the first 18-block version and a too-basic 5-block one):
  **Sources** Database, REST API, CSV Import (pick a made-up client company);
  **Transform** Filter Rows, Map Fields, Mask PII, Aggregate, Deduplicate (each block shows what it does);
  **Outputs** Data Warehouse, Dashboard, Email Report (pick a department).
- 10 scenarios: most have one transform, some have two in a set order.
- Adding a block while another is selected connects them automatically. A wrong wire is removed by clicking
  it and then its red ×, or the Delete key.
- The flow must match exactly what the customer asked (no extra blocks or wires).
  Scoring: 5 stars under 120 s, 4 under 180 s, 4 XP per star, wrong -8.
- Round 9: times were raised because normal play mostly gave 2 stars; clocks also stop while help notes show.

### Music
- Off at the start. Three albums to buy in the Market: Lo-Fi and Chill (Holizna), Happy Electronic (Holizna), Server Room Rock (various), 5 real CC0 songs each from OpenGameArt.org (see audio/music/LICENSES.md). The first album unlocks a music player in the taskbar tray (^): cover drawn in code, song and band, seek bar, back / play-pause / next, volume (15% by default), album buttons. Albums play through and loop.
- Extra tracks must be CC0 / public domain, listed in `audio/music/LICENSES.md`.

## Future scope (not built yet)

### Roles and career
- **Junior**: handles incoming tickets (helpdesk).
- **Mid**: reviews Junior work, handles harder tickets.
- **Senior**: reviews, handles escalations and the hardest tickets.
- Rank goes up and down with XP.

### Review flow
- By default a solved ticket goes to **review** (usually by a Mid, sometimes Senior) before it is closed.
- Reviewer approves (ticket done) or rejects (Junior loses XP/rank progress).

### More desk accessories
- More Market items (lamp, plants, a cat that wakes up when you level up) **(guess)**.

### Multiplayer
- Play solo, or with friends sharing roles (for example one Junior and one Mid reviewing).
- Likely co-op over Steam using GodotSteam lobbies **(guess)**.

### More ticket types (ideas)
- Password reset / unlock account
- Remove access when someone leaves the company
- Add a missing bookmark or group permission
- "The app is slow / not loading" triage

### Other ideas
- Shift structure (a workday with a start and end, summary screen) **(guess)**
- Sounds: notification ping for new tickets, keyboard clicks
- Desk customisation (cactus grows as you rank up?) **(guess)**

## Tech notes
- Godot 4.3+, GDScript, Compatibility renderer (runs on more PCs).
- All art is drawn in code for now (`scripts/desk_art.gd`), so it can be replaced with real art later.
- Game state lives in the `Game` autoload (`scripts/game.gd`); tuning values are constants at the top.
