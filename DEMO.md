# Demo runbook

## One command
```bash
cd demo && ./run_demo.sh --manual-start
```
Resets everything (clues, teams, stations, start time) and launches 4 simulated bot teams.
Needs the Firebase service-account key at `~/.techrace/sa.json` (never committed).

Useful flags: `--start-in 5` (minutes to start), `--manual-start` (you press Start in the volunteer app),
`--checkin-me` (pre check-in your team), `--speed 5` (bot m/s), `--unfreeze-after 45` (seconds until a frozen bot is released), `--auto-freeze-me 90` (a bot freezes you 90 s after start).

## Logins
| Who | App | ID | Password |
|---|---|---|---|
| Your team | TechRace (participant) | `DEMO` | `demo123` |
| Desk / admin | TechAdmin (volunteer) | `0` | the Firestore `admin_access/credentials` field `0` |
| Station volunteer | TechAdmin | clue id: `11`..`51` (route 1), `12`..`52` (route 2) | `vol123` |
| Dashboard | https://techrace-dashboard.pages.dev | `admin` | Firestore `admin_access/monitoring_creds` |

Routes: route 1 = Quadrangle → Idealab → Oculus ground → SPJIMR night canteen → Research centre.
Route 2 = Quadrangle → SPJIMR mess → Mandir → Library → Gymkhana. Your team is on route 1.

## Story (about 4 minutes)
1. **Dashboard** open on the laptop: bots appear on the map, waiting at Vrindavan.
2. **Desk (TechAdmin, ID 0)**: tap CHECK-IN, type `DEMO` -> your team is ready. Open ALL TEAMS for the leaderboard.
3. **Participant app**: log in as `DEMO`; waiting-area countdown shows.
4. **Desk**: press START (or run `start` in the script console). Bots start moving on the dashboard, clue 1 appears on your phone.
5. **Meter**: set a mock GPS location (Idealab mock = 19.123137, 72.834366); distance to the target changes as you "walk".
6. **Station volunteer (TechAdmin, ID 11)**: at the clue spot, enter `DEMO` and VALIDATE -> points, next clue.
   (Station volunteers must be within 50 m of the clue; the desk/admin ID 0 skips that check.)
7. **Power-ups**: in the script console type `freeze me` -> BOT2 freezes your team (10 min); `unfreeze DEMO` clears it.
   From your phone, freeze a bot (you have a Freeze Card); the bot stops on the dashboard until it expires or `unfreeze BOT1`.
8. Finish: bots reach `Finished`; the leaderboard ranks everyone.

## Console commands (while the script runs)
`start`, `freeze me`, `freeze <TID>`, `unfreeze <TID>`, `status`, `quit`

## Before every demo
- Open the dashboard and log in; open the participant app and check the clue screen loads.
- Backend URL is permanent: https://techrace-api.hiteshghanchi87.workers.dev (Cloudflare Worker -> EC2). If the EC2 IP changes, update `edge_proxy/worker.js` and run `npx wrangler@3 deploy` in `edge_proxy`.
