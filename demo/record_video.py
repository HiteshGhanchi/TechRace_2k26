#!/usr/bin/env python3
"""
Records the monitoring dashboard while the demo plays out, with a caption box in the
bottom-left corner saying what is happening (so a phone screen-recording can be edited around it).

  demo/.venv/bin/python demo/record_video.py     ->  demo/video/dashboard_demo.mp4

Needs: dashboard served on 127.0.0.1:4173 (npm run preview in techrace_monitoring_dashboard),
       ~/.techrace/sa.json, google-chrome, ffmpeg.
"""
import os, subprocess, sys, threading, time
from types import SimpleNamespace

sys.path.insert(0, os.path.dirname(__file__))
import demo as D
import requests
from firebase_admin import db as rtdb
from playwright.sync_api import sync_playwright

OUT = os.path.join(os.path.dirname(__file__), "video")
os.makedirs(OUT, exist_ok=True)
DASH = "http://127.0.0.1:4173/"

CAPTION_JS = """
((text) => {
  let b = document.getElementById('cc-box');
  if (!b) {
    b = document.createElement('div'); b.id = 'cc-box';
    b.style.cssText = 'position:fixed;left:18px;bottom:18px;z-index:99999;max-width:430px;padding:14px 18px;' +
      'background:rgba(8,12,28,.92);border:1px solid #22d3ee;border-left:6px solid #22d3ee;border-radius:10px;' +
      'color:#fff;font:600 19px/1.35 Inter,system-ui,sans-serif;box-shadow:0 8px 30px rgba(0,0,0,.6);';
    document.body.appendChild(b);
  }
  b.textContent = text;
})
"""


def main():
    fs = D.init_firebase()
    base = rtdb.reference("base_url").get()
    api = D.Api(base)
    token = D.admin_token(api, fs)

    D.BOT_SPEED_FACTOR["DEMO"] = 1.3
    D.BOT_START_DELAY["DEMO"] = 0
    D.log("Seeding ...")
    D.seed(api, fs, token, start_in=30, checkin_me=True)

    creds = fs.collection("admin_access").document("monitoring_creds").get().to_dict()
    j = requests.post(base + "/admin/login/das", json={"cid": "admin", "password": creds["admin"]}).json()
    dash_token, dash_role = j["token"], j["role"]

    args = SimpleNamespace(speed=9)
    for tid in D.TEAMS:                      # DEMO plays too, as the "participant"
        b = D.Bot(tid, api, token, args)
        D.BOTS[tid] = b
        b.start()
        time.sleep(1.2)

    with sync_playwright() as p:
        br = p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])
        ctx = br.new_context(viewport={"width": 1440, "height": 900},
                             record_video_dir=OUT, record_video_size={"width": 1440, "height": 900})
        ctx.add_init_script(f"localStorage.setItem('admin_token','{dash_token}');localStorage.setItem('admin_role','{dash_role}');")
        pg = ctx.new_page()
        pg.goto(DASH)
        pg.wait_for_timeout(6000)

        def cap(text, secs):
            D.log("CAPTION: " + text)
            pg.evaluate(CAPTION_JS, text)
            pg.wait_for_timeout(int(secs * 1000))

        def focus(team_name):
            try:
                row = pg.get_by_text(team_name, exact=True).first.locator(
                    "xpath=ancestor::div[.//button[normalize-space()='Focus']][1]")
                row.get_by_role("button", name="Focus").first.click(timeout=4000)
            except Exception as e:
                D.log(f"focus({team_name}) skipped: {e}")

        def click_text(label):
            try:
                pg.get_by_role("button", name=label).first.click(timeout=4000)
                return True
            except Exception as e:
                D.log(f"click({label}) skipped: {e}")
                return False

        cap("Techrace 2026 - live monitoring dashboard (admin view)", 5)
        cap("5 teams checked in and waiting at the start point", 5)

        D.start_game(api, token)
        cap("Desk presses START: all 5 teams switch to PLAYING", 5)

        focus("Your Team")
        cap("Focus on 'Your Team' (DEMO): map follows its live GPS", 9)
        click_text("Switch to 3D")
        cap("3D map view of the campus with live team markers", 9)
        click_text("Switch to 2D")
        cap("Back to 2D. Leaderboard ranks teams by balance and clue", 6)

        focus("Alpha Racers")
        cap("Following Alpha Racers (BOT1) along route 1", 8)

        # --- Your team freezes BOT1 ---------------------------------------------------
        cap("Your Team uses a Freeze Card on Alpha Racers (BOT1)", 2)
        D.attack(api, "DEMO", "BOT1")
        cap("BOT1 is FROZEN: its marker stops moving", 10)
        cap("Other teams keep racing while BOT1 is stuck", 8)
        D.unfreeze("BOT1")
        cap("Freeze over: BOT1 is moving again", 8)

        # --- BOT2 freezes you ---------------------------------------------------------
        focus("Your Team")
        cap("Now Beta Bolts (BOT2) freezes Your Team", 2)
        D.attack(api, "BOT2", "DEMO")
        cap("Your Team is FROZEN: marker stops, no progress", 10)
        D.unfreeze("DEMO")
        cap("Your Team released and racing again", 8)

        # --- let the race play out ----------------------------------------------------
        cap("Teams reach clues and get validated: balances rise", 14)
        deadline = time.time() + 150
        while time.time() < deadline:
            teams = rtdb.reference("teams").get() or {}
            if all(teams.get(t, {}).get("state") == "Finished" for t in D.TEAMS):
                break
            pg.wait_for_timeout(2000)
        cap("Race finished: final leaderboard", 8)

        vid = pg.video.path()
        ctx.close()
        br.close()

    out = os.path.join(OUT, "dashboard_demo.mp4")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", vid, "-c:v", "libx264", "-pix_fmt", "yuv420p",
                    "-crf", "22", "-preset", "medium", out], check=True)
    os.remove(vid)
    D.log(f"VIDEO READY: {out}")
    os._exit(0)


if __name__ == "__main__":
    main()
