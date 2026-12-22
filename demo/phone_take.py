#!/usr/bin/env python3
"""
Drives both Flutter apps on an Android emulator through the full demo flow and records the screen.

Prereqs: emulator `techrace_phone` running, demo/run_demo.sh running with --manual-start --checkin-me
(its stdin FIFO path is passed as argv[1] so we can type `start`), APKs in argv[2].
Output: <out>/phone_raw.webm, <out>/phone_events.json  (caption timeline)
"""
import json, os, subprocess, sys, time

ADB = os.path.expanduser("~/Android/Sdk/platform-tools/adb")
FIFO, APKS, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
P = "com.example.techrace"
V = "com.example.techrace.volunteer"
EVENTS = []
T0 = None


def adb(*a):
    return subprocess.run([ADB, *a], capture_output=True, text=True).stdout


def tap(x, y):
    adb("shell", "input", "tap", str(x), str(y))


def text(s):
    adb("shell", "input", "text", s.replace(" ", "%s"))


def key(k):
    adb("shell", "input", "keyevent", str(k))


def geo(lat, lng):
    adb("emu", "geo", "fix", str(lng), str(lat))


def shot(name):
    open(os.path.join(OUT, name), "wb").write(subprocess.run([ADB, "exec-out", "screencap", "-p"], capture_output=True).stdout)


def mark(caption, hold=3.0):
    t = time.time() - T0
    EVENTS.append({"t": round(t, 1), "text": caption})
    print(f"[{t:6.1f}s] {caption}", flush=True)
    time.sleep(hold)


def launch(pkg):
    adb("shell", "monkey", "-p", pkg, "-c", "android.intent.category.LAUNCHER", "1")


def walk(a, b, steps=8, delay=1.6):
    for i in range(1, steps + 1):
        f = i / steps
        geo(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)
        time.sleep(delay)


IDEALAB = (19.123137, 72.834366)
QUAD = (19.12339, 72.83614)

# --- fresh install ----------------------------------------------------------
for pkg, apk in ((P, "TechRace-participant.apk"), (V, "TechRace-volunteer-admin.apk")):
    adb("uninstall", pkg)
    print(adb("install", "-r", os.path.join(APKS, apk)).strip())
    for perm in ("ACCESS_FINE_LOCATION", "ACCESS_COARSE_LOCATION"):
        adb("shell", "pm", "grant", pkg, f"android.permission.{perm}")
adb("shell", "pm", "grant", V, "android.permission.CAMERA")
geo(*IDEALAB)
adb("shell", "input", "keyevent", "3")
time.sleep(2)

os.makedirs(OUT, exist_ok=True)
raw = os.path.join(OUT, "phone_raw.webm")
adb("emu", "screenrecord", "start", "--time-limit", "600", raw)
T0 = time.time()

# --- participant: login -----------------------------------------------------
launch(P)
time.sleep(9)
mark("Participant app: Team login", 2)
tap(540, 1370); time.sleep(2); text("DEMO"); time.sleep(1)
key(61); time.sleep(1); text("demo123"); time.sleep(1)
key(4); time.sleep(2)
mark("Logging in as team DEMO", 1)
tap(540, 1985); time.sleep(10)
mark("Waiting room: countdown to game start", 4)

# --- game start ---------------------------------------------------------------
open(FIFO, "w").write("start\n")
time.sleep(8)
mark("Game started: clue 1 and live map with the distance meter", 6)

# --- walk to the clue ---------------------------------------------------------
mark("Walking toward the clue location (mock GPS)", 0.5)
walk(IDEALAB, QUAD)
mark("Reached the clue spot: meter nearly full", 3)

# --- freeze a bot from the app --------------------------------------------------
tap(993, 997); time.sleep(3)
mark("Black Market: power-ups (Freeze, Meter Jam, Invisible, Skip, Reverse Freeze)", 4)
tap(290, 900); time.sleep(3)
mark("Select a target team for Freeze", 4)
tap(865, 1495); time.sleep(4)
mark("Freeze Card used: target frozen (dashboard shows it stuck)", 5)
key(4); time.sleep(2)

# --- volunteer validation ---------------------------------------------------------
launch(V)
time.sleep(8)
tap(540, 1185); time.sleep(2); text("11"); time.sleep(1)
key(61); time.sleep(1); text("vol123"); time.sleep(1)
key(4); time.sleep(2)
mark("Volunteer app: station login", 1)
tap(540, 1800); time.sleep(8)
tap(540, 1227); time.sleep(3)         # camera permission dialog (first run only)
mark("Station screen: QR scanner or manual entry", 3)
tap(540, 2120); time.sleep(3)
tap(540, 1270); time.sleep(2); text("DEMO"); time.sleep(1)
key(4); time.sleep(1)
mark("Volunteer enters the team ID at the clue spot", 3)
tap(540, 1528); time.sleep(6)
mark("Validated: points awarded, team moves to the next clue", 5)

launch(P)
time.sleep(8)
mark("Participant app: next clue and updated balance", 6)

adb("emu", "screenrecord", "stop")
time.sleep(3)
json.dump(EVENTS, open(os.path.join(OUT, "phone_events.json"), "w"), indent=1)
print("done")
