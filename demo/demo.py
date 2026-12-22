#!/usr/bin/env python3
"""
TechRace demo launcher.  One command:  ./run_demo.sh

 1. Resets the demo data (clues, teams, volunteer stations, start time).
 2. Starts simulated bot teams that walk real routes around the campus, so the
    monitoring dashboard has live movement.
 3. Gives you a console to freeze teams / get frozen / start the game.

It talks to the real backend over HTTP (same API the apps use) and uses the
Firebase service account (~/.techrace/sa.json, never committed) only for
seeding and reading state.
"""
import argparse, math, os, random, sys, threading, time
from datetime import datetime, timedelta, timezone

import firebase_admin
import requests
from firebase_admin import credentials, db as rtdb, firestore

# --------------------------------------------------------------------------
# SCENARIO  (edit freely)
# --------------------------------------------------------------------------
def dms(d, m, s):
    return d + m / 60 + s / 3600

Q   = (dms(19, 7, 24.2), dms(72, 50, 10.1))   # SPIT Quadrangle
IDE = (dms(19, 7, 22.7), dms(72, 50, 3.8))    # SPIT Idealab
OCU = (dms(19, 7, 24.2), dms(72, 50, 1.9))    # Oculus fest ground
NIG = (dms(19, 7, 29.7), dms(72, 50, 1.6))    # SPJIMR night canteen
RES = (dms(19, 7, 29.8), dms(72, 50, 8.6))    # Bhavans research centre
MES = (dms(19, 7, 23.0), dms(72, 50, 14.6))   # SPJIMR mess
MAN = (dms(19, 7, 27.3), dms(72, 50, 10.2))   # Mandir
LIB = (dms(19, 7, 30.5), dms(72, 50, 10.2))   # Bhavans library
GYM = (dms(19, 7, 28.0), dms(72, 50, 14.7))   # SPIT gymkhana
START = (19.1249022, 72.8379931)              # Vrindavan: where bots begin

# route -> ordered clues (clue number = position, clue id = "<n><route>")
ROUTES = {
    1: [
        ("Open mic, the home of Spark - KK sir's favourite event.", "Think stage + courtyard.", "Surrounded by four buildings.", Q),
        ("Where ideas get built with soldering irons and 3D printers.", "Innovation lab.", "Ground floor of the SPIT main building.", IDE),
        ("Fest time: bands, lights and a lot of noise happen on this field.", "Oculus is held here.", "Big open green space.", OCU),
        ("Midnight snacks for the management crowd.", "Run by SPJIMR.", "Open late.", NIG),
        ("Quiet place where Bhavans researchers work.", "Near the library.", "Research centre.", RES),
    ],
    2: [
        ("Open mic, the home of Spark - KK sir's favourite event.", "Think stage + courtyard.", "Surrounded by four buildings.", Q),
        ("Where the rich people eat.", "SPJIMR campus.", "The mess.", MES),
        ("Seek blessings at the Bhavans entrance.", "A small temple.", "Near the gate.", MAN),
        ("Books, silence, and the best AC on campus.", "Bhavans.", "Library.", LIB),
        ("Where SPIT students unwind after clubs and sports.", "Gymkhana.", "Sports and clubs.", GYM),
    ],
}

# team id -> (name, route, password, role)
YOU = "DEMO"
TEAMS = {
    "DEMO": ("Your Team", 1, "demo123"),
    "BOT1": ("Alpha Racers", 1, "bot123"),
    "BOT2": ("Beta Bolts", 2, "bot123"),
    "BOT3": ("Gamma Gliders", 1, "bot123"),
    "BOT4": ("Delta Drifters", 2, "bot123"),
}
BOT_SPEED_FACTOR = {"BOT1": 1.0, "BOT2": 0.8, "BOT3": 0.6, "BOT4": 1.2}   # relative speed
BOT_START_DELAY = {"BOT1": 0, "BOT2": 5, "BOT3": 10, "BOT4": 3}           # seconds after start

VOLUNTEER_PASSWORD = "vol123"   # station volunteers: id = clue id (11, 21 ... 52)
LAST_CLUE = len(ROUTES[1])
IST = timezone(timedelta(hours=5, minutes=30))
SA_PATH = os.environ.get("TECHRACE_SA", os.path.expanduser("~/.techrace/sa.json"))

# --------------------------------------------------------------------------
def log(msg):
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {msg}", flush=True)


def meters(a, b):
    R = 6371000
    p1, p2 = math.radians(a[0]), math.radians(b[0])
    dp, dl = p2 - p1, math.radians(b[1] - a[1])
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * R * math.asin(math.sqrt(h))


def step_toward(pos, target, step_m):
    d = meters(pos, target)
    if d <= step_m:
        return target
    f = step_m / d
    lat = pos[0] + (target[0] - pos[0]) * f
    lng = pos[1] + (target[1] - pos[1]) * f
    # a little wobble so the path looks like walking, not a ruler
    return (lat + random.uniform(-1, 1) * 1.5e-6 * step_m, lng + random.uniform(-1, 1) * 1.5e-6 * step_m)


def is_frozen(s):
    if not s.get("is_frozen") or not s.get("frozen_until"):
        return False
    try:
        return datetime.fromisoformat(s["frozen_until"].replace("Z", "+00:00")) > datetime.now(timezone.utc)
    except ValueError:
        return False


class Api:
    def __init__(self, base):
        self.base = base.rstrip("/")

    def post(self, path, body, token=None):
        h = {"Authorization": f"Bearer {token}"} if token else {}
        r = requests.post(self.base + path, json=body, headers=h, timeout=30)
        try:
            return r.status_code, r.json()
        except Exception:
            return r.status_code, {"raw": r.text[:200]}


# --------------------------------------------------------------------------
def init_firebase():
    if not os.path.exists(SA_PATH):
        sys.exit(f"Service account not found at {SA_PATH}\n"
                 f"Copy your Firebase service-account JSON there (chmod 600).")
    cred = credentials.Certificate(SA_PATH)
    pid = cred.project_id
    firebase_admin.initialize_app(cred, {"databaseURL": os.environ.get(
        "FIREBASE_DATABASE_URL", f"https://{pid}-default-rtdb.asia-southeast1.firebasedatabase.app")})
    return firestore.client()


def admin_token(api, fs):
    creds = fs.collection("admin_access").document("credentials").get().to_dict() or {}
    pw = creds.get("0")
    if not pw:
        sys.exit("Firestore admin_access/credentials has no field '0' (admin password).")
    code, j = api.post("/admin/login", {"cid": "0", "password": pw})
    if j.get("status") != "1":
        sys.exit(f"Admin login failed: {j}")
    return j["token"]


def seed(api, fs, token, start_in, checkin_me):
    log("Resetting game state ...")
    rtdb.reference("is_game_started").set(False)
    rtdb.reference("real_start_time").delete()
    rtdb.reference("routes").set(len(ROUTES))
    rtdb.reference("last_clue").set(LAST_CLUE)
    start = (datetime.now(IST) + timedelta(minutes=start_in)).replace(tzinfo=None)
    rtdb.reference("start_datetime").set(start.strftime("%Y-%m-%dT%H:%M:%S"))
    log(f"Start time set to {start.strftime('%H:%M:%S')} IST (in {start_in} min)")

    log("Uploading clues ...")
    for route, clues in ROUTES.items():
        for i, (clue, h1, h2, (lat, lng)) in enumerate(clues, 1):
            cid = f"{i}{route}"
            c, j = api.post("/game/add-clue", {"cid": cid, "clue": clue, "clue_type": "text", "lat": lat, "long": lng,
                                               "hint1": h1, "hint1_type": "text", "hint2": h2, "hint2_type": "text"}, token)
            if c != 201:
                sys.exit(f"add-clue {cid} failed: {j}")

    log("Creating volunteer stations ...")
    stations = {f"{i}{r}": VOLUNTEER_PASSWORD for r, cl in ROUTES.items() for i in range(1, len(cl) + 1)}
    fs.collection("admin_access").document("credentials").set(stations, merge=True)

    log("Creating teams ...")
    for tid, (name, route, pw) in TEAMS.items():
        fs.collection("teams").document(tid).delete()
        rtdb.reference(f"teams/{tid}").delete()
        c, j = api.post("/user/add-user", {"tid": tid, "team_name": name, "password": pw, "name1": name + " Lead",
                                           "email": f"{tid.lower()}@example.com", "phone": "9999999999", "name2": ""}, token)
        if c != 201:
            sys.exit(f"add-user {tid} failed: {j}")
        upd = {"route": route, "balance": 99999 if tid == YOU else 500, "has_freeze_card": tid in (YOU, "BOT2")}
        if tid != YOU:
            upd.update(last_lat=START[0], last_lng=START[1])
        rtdb.reference(f"teams/{tid}").update(upd)
        if tid != YOU or checkin_me:
            api.post("/admin/check-in", {"tid": tid}, token)


def start_game(api, token):
    c, j = api.post("/admin/start-game", {}, token)
    log(f"START GAME -> {j.get('message')}")


# --------------------------------------------------------------------------
class Bot(threading.Thread):
    def __init__(self, tid, api, token, args):
        super().__init__(daemon=True)
        self.tid, self.api, self.admin_token, self.args = tid, api, token, args
        self.name_, self.route, self.pw = TEAMS[tid]
        self.pos = START
        self.token = None
        self.stop = False

    def login(self):
        c, j = self.api.post("/auth/login", {"tid": self.tid, "password": self.pw,
                                             "curr_lat": self.pos[0], "curr_lng": self.pos[1]})
        if j.get("status") != "1":
            log(f"  {self.tid} login failed: {j.get('message')}")
            return False
        self.token = j["token"]
        return True

    def state(self):
        return rtdb.reference(f"teams/{self.tid}").get() or {}

    def ping(self):
        self.api.post("/game/meter-reading", {"curr_lat": self.pos[0], "curr_lng": self.pos[1]}, self.token)

    def run(self):
        if not self.login():
            return
        self.ping()
        speed = self.args.speed * BOT_SPEED_FACTOR[self.tid]
        tick = 2.0
        waited_start = False
        while not self.stop:
            time.sleep(tick)
            s = self.state()
            if s.get("state") != "Playing":
                if s.get("state") == "Finished":
                    log(f"  {self.name_} FINISHED the race!")
                    return
                self.ping()
                continue
            if not waited_start:
                time.sleep(BOT_START_DELAY[self.tid])
                waited_start = True
            if is_frozen(s):
                continue                                    # frozen: stand still
            n = s.get("current_clue_no", 1)
            clues = ROUTES[self.route]
            if n > len(clues):
                continue
            target = clues[n - 1][3]
            self.pos = step_toward(self.pos, target, speed * tick)
            self.ping()
            if meters(self.pos, target) < 12:
                time.sleep(random.uniform(4, 8))            # "searching" at the spot
                code, j = self.api.post("/admin/validate-team", {"tid": self.tid, "lat": self.pos[0], "lng": self.pos[1]},
                                        self.admin_token)
                log(f"  {self.name_} reached clue {n}: {j.get('message')} (+{j.get('points', 0)})")


# --------------------------------------------------------------------------
def attack(api, attacker, target, power="freezeTeam"):
    tok = BOTS[attacker].token if attacker in BOTS else None
    if not tok:
        log(f"cannot act as {attacker}")
        return
    c, j = api.post("/game/use-powerup", {"power_id": power, "target_tid": target}, tok)
    log(f"{attacker} -> {power} on {target}: {j.get('message')}")


def unfreeze(tid):
    rtdb.reference(f"teams/{tid}").update({"is_frozen": False, "frozen_until": "", "frozen_by": ""})
    log(f"{tid} unfrozen")


def status():
    teams = rtdb.reference("teams").get() or {}
    print(f"\n{'TEAM':6} {'STATE':20} {'CLUE':>4} {'BAL':>6}  FROZEN")
    for tid in TEAMS:
        t = teams.get(tid, {})
        print(f"{tid:6} {t.get('state','?'):20} {t.get('current_clue_no','-'):>4} {t.get('balance','-'):>6}  {'YES' if is_frozen(t) else ''}")
    print()


HELP = """commands:
  start                 start the game now
  freeze me             BOT2 freezes your team (DEMO)
  freeze <TID>          BOT2 freezes that team (e.g. freeze BOT1)
  unfreeze <TID>        clear a freeze (e.g. unfreeze DEMO)
  status                table of all teams
  help | quit"""

BOTS = {}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--start-in", type=float, default=5, help="minutes until game start (default 5)")
    ap.add_argument("--manual-start", action="store_true", help="don't auto-start; press Start in the volunteer app")
    ap.add_argument("--checkin-me", action="store_true", help="pre check-in your own team (default: you do it in the volunteer app)")
    ap.add_argument("--speed", type=float, default=5, help="bot speed in m/s (default 5, about 4-5 min per race)")
    ap.add_argument("--auto-freeze-me", type=int, default=0, help="seconds after start when BOT2 freezes you (0=off)")
    ap.add_argument("--unfreeze-after", type=int, default=45, help="seconds before a frozen bot is released so it resumes on the dashboard (0=never, default 45)")
    ap.add_argument("--no-seed", action="store_true", help="skip reseeding; just run bots")
    ap.add_argument("--set-base-url", help="write this backend URL into Firebase base_url (e.g. https://x.workers.dev)")
    ap.add_argument("--api", help="override backend base (e.g. http://localhost:5000/api)")
    args = ap.parse_args()

    fs = init_firebase()
    if args.set_base_url:
        rtdb.reference("base_url").set(args.set_base_url.rstrip("/").removesuffix("/api") + "/api")
        log(f"base_url -> {args.set_base_url}")
    base = args.api or rtdb.reference("base_url").get()
    if not base:
        sys.exit("No backend URL: pass --set-base-url once, or --api.")
    api = Api(base)
    log(f"Backend: {base}")
    code, _ = api.post("/admin/login", {"cid": "x", "password": "x"})
    if code >= 500 or code == 0:
        sys.exit("Backend not reachable.")
    token = admin_token(api, fs)

    if not args.no_seed:
        seed(api, fs, token, args.start_in, args.checkin_me)

    log("Starting bot teams ...")
    for tid in TEAMS:
        if tid != YOU:
            b = Bot(tid, api, token, args)
            BOTS[tid] = b
            b.start()
            time.sleep(1.5)

    start_at = time.time() + args.start_in * 60
    started = False
    frozen_at = None
    frozen_seen = {}
    print("\n  Teams:   " + ", ".join(f"{t} ({v[0]})" for t, v in TEAMS.items()))
    print(f"  You:     login {YOU} / {TEAMS[YOU][2]}   (participant app)")
    print(f"  Staff:   admin id 0 (your password) or station ids 11..51 / 12..52 with {VOLUNTEER_PASSWORD}")
    print(HELP + "\n")

    def console():
        for line in sys.stdin:
            w = line.split()
            if not w:
                continue
            if w[0] == "start":
                start_game(api, token)
            elif w[:2] == ["freeze", "me"]:
                attack(api, "BOT2", YOU)
            elif w[0] == "freeze" and len(w) > 1:
                attack(api, "BOT2", w[1].upper())
            elif w[0] == "unfreeze" and len(w) > 1:
                unfreeze(w[1].upper())
            elif w[0] == "status":
                status()
            elif w[0] in ("quit", "exit"):
                os._exit(0)
            else:
                print(HELP)
    threading.Thread(target=console, daemon=True).start()

    try:
        while True:
            time.sleep(1)
            if not started and not args.manual_start and time.time() >= start_at:
                start_game(api, token)
            is_started = rtdb.reference("is_game_started").get()
            if is_started and not started:
                started = True
                frozen_at = time.time() + args.auto_freeze_me if args.auto_freeze_me else None
            if args.unfreeze_after:
                teams = rtdb.reference("teams").get() or {}
                for tid in BOTS:
                    if is_frozen(teams.get(tid, {})):
                        seen = frozen_seen.setdefault(tid, time.time())
                        if time.time() - seen >= args.unfreeze_after:
                            unfreeze(tid)
                            frozen_seen.pop(tid, None)
                    else:
                        frozen_seen.pop(tid, None)
            if frozen_at and time.time() >= frozen_at:
                frozen_at = None
                attack(api, "BOT2", YOU)
    except KeyboardInterrupt:
        log("bye")


if __name__ == "__main__":
    main()
