# IT Helpdesk

A 2D game about working in IT application support, made with **Godot 4**.
You start as a junior helpdesk agent and solve customer tickets on the computer at your desk.

![Desktop](docs/screenshots/desktop.png)
![Flow Studio](docs/screenshots/flow.png)
![Select and copy](docs/screenshots/copy.png)

The full vision (roles, review flow, multiplayer, XP rules) is in [docs/DESIGN.md](docs/DESIGN.md).

## How to play

The game opens on the **main menu**: Continue (your saved XP, money and accessories),
New game, Settings (music volume and play, fullscreen, window size, controls), Credits and Quit.
Progress autosaves every 30 seconds and when you leave through the pause menu.

In the game you start on the in-game **desktop**. Click an icon to open an app. Switching apps
(Alt+Tab would leave the game, so the game has its own keys):

| Key | Does |
|---|---|
| F1 / F2 / F3 / F4 / F5 | Helpdesk / Workspace Admin / Charts / Flow Studio / Market |
| Ctrl+Tab (Ctrl+Shift+Tab) | Next (previous) open app, with a small switcher popup |
| Esc | Back to the desktop; on the desktop it opens the **pause menu** |

The **^** button at the right of the taskbar shows hidden icons: the music player (once you own an album) and fullscreen.
Ticket clocks stop while a help note is on screen.
You can also click the apps in the taskbar, or the – and × buttons on each window.
Drag a taskbar button left or right to move it; the other buttons slide aside like on Windows (Ctrl+Tab follows the order, and it is remembered).
The **II Menu** button in the taskbar also opens the pause menu (Resume, Settings, Save and go to main menu,
Save and quit). Everything, including ticket timers, stops while paused; the music keeps playing.

The first time you play, a yellow arrow points at the Helpdesk icon, and the first time you open each
kind of ticket, yellow help notes with arrows walk you through it step by step (you can skip them).

A new ticket arrives every minute (the first one after 5 seconds). There is no deadline,
but you are rated on speed. A **Rating rules** box explains this when you start (reopen it with
**? Rating rules** in the Helpdesk header).

1. When a ticket arrives, an orange **Auto-reply** button appears next to it in the queue.
   Press it within **30 seconds**, or the XP you earn from that ticket is halved.
2. Click the ticket to open it. Your hidden solve clock starts now.
3. Do the work:
   - **Account request**: open **Workspace Admin**, fill in first name, last name,
     username `firstname.lastname` and department, then **Create account**.
   - **Chart request**: open **Charts** and type the tag as `source/TAG`
     (customer says "Source: petrolink, Data tag: HBO14OIL_IMPORT", you type `petrolink/HBO14OIL_IMPORT`).
     Pick the chart type (10 kinds) and the period (8 periods, or **Default** when the customer
     didn't mention one), then press **Build chart**.
   - **Data flow request**: the ticket lists a small pipeline (Source, one or two Transforms, Output).
     Open **Flow Studio** and drag (or click) blocks onto the canvas: **Sources** (Database, REST API,
     CSV Import; pick the client), **Transform** (Filter Rows, Map Fields, Mask PII, Aggregate, Deduplicate)
     and **Outputs** (Data Warehouse, Dashboard, Email Report; pick the department). A new block is
     connected after the selected one automatically, or drag from a block's right dot to the next block.
     Wrong wire? Click it, then its red ×. Press **Deploy flow**; it must match the ticket exactly,
     including the order of the transforms.
   - **Copying text**: like a real app, drag over text in a ticket with the mouse to select it, then press
     **Ctrl+C** (or right-click > Copy), and paste with **Ctrl+V** in Workspace Admin or Charts.
4. Back in Helpdesk, either:
   - **Ask Mid to review** (safe): Farid checks it (his message pops up at the top of the monitor for
     5 seconds). If it's right, he sends it and you get the normal star XP. If not, fix it and try again.
   - **Reply to customer** (risky): **1.25x XP** if right. If wrong, the ticket fails and you lose 1.25x XP.

| Ticket | 5 stars | 4 stars | Slower | XP |
|---|---|---|---|---|
| Account request | under 60 s | under 100 s | customer picks 2 or 3 stars | 2 per star, wrong -5 (x1.25 on direct reply) |
| Chart request | under 75 s | under 120 s | customer picks 2 or 3 stars | 3 per star, wrong -6 (x1.25 on direct reply) |
| Data flow request | under 120 s | under 180 s | customer picks 2 or 3 stars | 4 per star, wrong -8 (x1.25 on direct reply) |

The big XP bar in the taskbar fills up when you earn XP. You also earn money: **1 cent per star** on every solved ticket, plus **0.5 cent per minute** played.
Spend it in the **Market** app on desk accessories (sleeping cat, rubber duck, headphones, poster, wall clock, book shelf). Click an
accessory on the desk to put it away; place it again from the Market.

**Music:** off at the start. Buy an album in the Market (Slow 15¢, Generic 25¢, Rock 40¢, 5 songs each) and a music
player appears under **^** in the taskbar: cover, song, progress bar (click to jump), back / play-pause / next, volume,
and a button per album you own. A green ♪ shows on the taskbar while music plays.
To add tracks, see [audio/music/LICENSES.md](audio/music/LICENSES.md) (CC0 / public domain only).

**Testing shortcut:** press **F9** to get a new ticket right away.

## Project layout

| Path | What it is |
|---|---|
| `scenes/menu.tscn` | Main menu (the game starts here) |
| `scenes/main.tscn` | The game (the desk) |
| `scripts/ui/` | Main menu, pause menu, settings and credits |
| `scripts/game.gd` | Game state: tickets, accounts, XP. Tuning values at the top |
| `scripts/desk_art.gd` | Desk, monitor, cactus drawn with shapes |
| `scripts/screen_os.gd` | The computer inside the monitor (taskbar, app switching) |
| `scripts/apps/` | The in-game apps: Helpdesk, Workspace Admin, Charts, Flow Studio and Market |
| `scripts/accessories/` | Desk accessories (drawn in code) |
| `audio/music/` | Background music and its licenses |
| `tools/make_music.py`, `tools/make_albums.py` | Scripts that generated the music |
| `tests/smoke_test.tscn` | Automatic check: `godot --headless --path . res://tests/smoke_test.tscn` |
