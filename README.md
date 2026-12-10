# IT Helpdesk

A 2D game about working in IT application support, made with **Godot 4**.
You start as a junior helpdesk agent and solve customer tickets on the computer at your desk.

![Helpdesk app](docs/screenshots/helpdesk.png)

The full vision (roles, review flow, multiplayer, XP rules) is in [docs/DESIGN.md](docs/DESIGN.md).

## How to play the current build

1. Install **Godot 4.3 or newer** (standard version, not .NET) from https://godotengine.org/download
2. Get the code: `git clone https://github.com/RashadHummatov85/it_game.git`
   (or `git pull` if you already have it, and switch to the branch you want to test).
3. Open Godot. In the Project Manager click **Import**, choose the `project.godot` file
   in the `it_game` folder, then **Import & Edit**.
4. Press **F5** (or the ▶ Play button in the top right).

## How to play

A new ticket arrives about every 50 seconds (the first one after 5 seconds). There is no deadline,
but you are rated on speed. A **Rating rules** box explains this when you start (reopen it with
**? Rating rules** in the Helpdesk header).

1. Click a ticket in the **Helpdesk** queue and press **Send auto-reply**. Your hidden solve clock starts now.
2. Do the work:
   - **Account request**: open **Workspace Admin**, fill in first name, last name,
     username `firstname.lastname` and department, then **Create account**.
   - **Chart request**: open **Charts**, type the data tag from the ticket, pick the chart type
     (Bar, Line or Pie) and press **Build chart**.
3. Back in Helpdesk, either:
   - **Ask Mid to review** (safe): your Mid colleague checks it (their comment pops up bottom right
     for 5 seconds). If it's right, they send it and you get the normal star XP. If not, fix it and try again.
   - **Reply to customer** (risky): **1.25x XP** if right. If wrong, the ticket fails and you lose 1.25x XP.

| Ticket | 5 stars | 4 stars | Slower | XP |
|---|---|---|---|---|
| Account request | under 30 s | under 60 s | customer picks 1 to 3 stars | 2 per star, wrong -5 (x1.25 on direct reply) |
| Chart request | under 45 s | under 90 s | customer picks 1 to 3 stars | 3 per star, wrong -6 (x1.25 on direct reply) |

The big XP bar in the taskbar fills up when you earn XP. You also earn **0.5 cent per minute** played.
Spend it in the **Market** app on desk accessories (the first one is a sleeping cat).

Made a mistake before replying? Delete the user in Workspace Admin, or build the chart again.

**Testing shortcut:** press **F2** to get a new ticket right away.

## Project layout

| Path | What it is |
|---|---|
| `scenes/main.tscn` | Main scene (the desk) |
| `scripts/game.gd` | Game state: tickets, accounts, XP. Tuning values at the top |
| `scripts/desk_art.gd` | Desk, monitor, cactus drawn with shapes |
| `scripts/screen_os.gd` | The computer inside the monitor (taskbar, app switching) |
| `scripts/apps/` | The in-game apps: Helpdesk, Workspace Admin, Charts and Market |
| `tests/smoke_test.tscn` | Automatic check: `godot --headless --path . res://tests/smoke_test.tscn` |
