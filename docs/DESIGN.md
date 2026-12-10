# IT Helpdesk: design draft

A 2D game about working in IT application support. You sit at a desk (first-person view of a
monitor, a keyboard and a small cactus) and solve customer tickets on the computer inside the monitor.
Target: Steam, built with Godot 4 (GodotSteam later for multiplayer and achievements).

Items marked **(guess)** are my assumptions, not decided yet.

## Core loop (built in the first playable)

1. A customer ticket arrives in the **Helpdesk** app every 1 to 2 minutes.
2. Each ticket has a timer: it must be solved within 2 to 3 minutes.
3. The player does the work in another in-game app, then presses **Resolve ticket**.
4. The game checks the work. Correct = XP gained. Wrong or too late = XP lost.

### First ticket type: account access

> "I just joined the Finance team, please create my account so I can access the apps we use.
> I need these bookmarks: Nimbus Mail, Payroll Portal."

The player opens **Workspace Admin** (a Google-Workspace-style admin console, with an original
made-up brand "Nimbus") and creates the user:

- first name, last name
- username `firstname.lastname` (login becomes `firstname.lastname@nimbus-corp.com`) **(guess: naming rule)**
- department
- exactly the requested bookmarks (missing or extra bookmarks are both mistakes) **(guess)**

The customer replies in the ticket: "thanks, it works" or a list of what is wrong.

### Scoring in the prototype (all guesses, easy to tune in `scripts/game.gd`)

| Event | XP |
|---|---|
| Ticket solved correctly | +10 |
| Ticket resolved but wrong | -5 (ticket closes as Failed, no retry) |
| Ticket ran out of time | -5 |

XP never goes below 0. Ranks shown in the taskbar: Junior (0), Mid (100), Senior (300).
For now the rank is only a label; all gameplay is the Junior helpdesk role.

## Future scope (not built yet)

### Roles and career
- **Junior**: handles incoming tickets (helpdesk).
- **Mid**: reviews Junior work, handles harder tickets.
- **Senior**: reviews, handles escalations and the hardest tickets.
- Rank goes up and down with XP.

### Review flow
- By default a solved ticket goes to **review** (usually by a Mid, sometimes Senior) before it is closed.
- Reviewer approves (ticket done) or rejects (Junior loses XP/rank progress).

### Risky direct reply
- If you are confident, you can **skip review and reply to the customer directly**.
- Correct: **double XP**. Wrong: **double XP is deducted**.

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
