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

## How to solve a ticket

1. Wait about 5 seconds for the first ticket (then a new one every 1 to 2 minutes).
2. Read it in **Helpdesk**: who the person is, their department, and which bookmarks they need.
3. Click **Open Workspace Admin**, fill in the new user (username = `firstname.lastname`),
   choose the department, tick exactly the requested bookmarks, and click **Create account**.
4. Go back to **Helpdesk** and click **Resolve ticket** before the timer runs out.

Correct: +10 XP. Wrong: -5 XP. Too late: -5 XP. Made a mistake? Delete the user in
Workspace Admin and create it again before you resolve.

**Testing shortcut:** press **F2** to get a new ticket right away.

## Project layout

| Path | What it is |
|---|---|
| `scenes/main.tscn` | Main scene (the desk) |
| `scripts/game.gd` | Game state: tickets, accounts, XP. Tuning values at the top |
| `scripts/desk_art.gd` | Desk, monitor, cactus drawn with shapes |
| `scripts/screen_os.gd` | The computer inside the monitor (taskbar, app switching) |
| `scripts/apps/` | The in-game apps: Helpdesk and Workspace Admin |
| `tests/smoke_test.tscn` | Automatic check: `godot --headless --path . res://tests/smoke_test.tscn` |
