# IT Helpdesk: design draft

A 2D game about working in IT application support. You sit at a desk (first-person view of a
monitor, a keyboard and a small cactus) and solve customer tickets on the computer inside the monitor.
Target: Steam, built with Godot 4 (GodotSteam later for multiplayer and achievements).

Items marked **(guess)** are my assumptions, not decided yet.

## Core loop (built in the playable)

1. A customer ticket arrives in the **Helpdesk** app about every 50 seconds. The spawn timer is hidden.
2. There is no deadline. The player opens a ticket and sends the standard **auto-reply**
   ("we will solve your problem and get back to you"). That starts a hidden solve clock.
3. The player does the work in another in-game app.
4. The player then either **replies to the customer** (rated) or **asks a Mid to review** (safe, 0 XP).

### Rating (each ticket type has its own numbers, in `SCORING` in `scripts/game.gd`)

| Ticket | 5 stars | 4 stars | Slower | XP |
|---|---|---|---|---|
| Account request | under 30 s | under 60 s | random 1 to 3 stars **(guess)** | 2 per star **(guess)**, wrong -5 |
| Chart request | under 45 s **(guess)** | under 90 s **(guess)** | random 1 to 3 stars | 3 per star **(guess)**, wrong -6 |

A direct reply (no Mid review) multiplies the XP won or lost by 1.25.

An info box explains these rules when the Helpdesk opens. XP never goes below 0.
Ranks shown in the taskbar: Junior (0), Mid (100), Senior (300). For now the rank is only a label.

### Mid review vs. direct reply
- **Ask Mid to review** (safe): the Mid's comment appears as a chat bubble in the bottom-right corner
  for 5 seconds, and in the ticket conversation. If the work is right, the Mid sends the reply and you
  get the normal star XP. If not, nothing is lost: the Mid says what's wrong and the ticket stays open.
- **Reply to customer** directly (risky): right = **1.25x XP**, wrong = ticket fails and **1.25x the XP loss** **(guess: the loss is also 1.25x)**.
- A direct reply after a review gets no bonus (1x) **(guess)**.

### XP bar, wallet and Market
- Big XP bar in the taskbar shows rank and progress to the next rank; it animates filling up, and a
  floating "+13 XP" rises from it.
- Playing earns **0.5 cent per in-game minute** (only while the game runs).
- **Market** app: desk accessories bought with that money appear on the desk. First item: a sleeping cat, 0.5 cent.

### Ticket type: account request
"I just joined the Finance team, please create my company account." Solve in **Workspace Admin**
(Google-Workspace-style console, original brand "Nimbus"): first name, last name, username
`firstname.lastname` (login `firstname.lastname@nimbus-corp.com`), department.
Bookmarks were dropped for now (may come back later).

### Ticket type: chart request
"Please make a pie chart from data tag DEVICE_SHARE." Solve in **Charts**: type the data tag, choose
Bar, Line or Pie, press Build chart. The chart is drawn from the company data.
Wrong tag = "data tag not found". Wrong type = the customer complains on reply.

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
- More Market items (plants, lamp, posters, a cat that wakes up when you level up) **(guess)**.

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
