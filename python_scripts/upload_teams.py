import os
import pandas as pd
import requests
import smtplib
import random
import string
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart

# 1. Load Secrets from .env file (SAFETY FIRST!)

BASE_URL = os.environ.get("BASE_URL", "http://localhost:5000/api")
ADMIN_ID = os.environ.get("ADMIN_ID", "0")
ADMIN_PASSWORD = os.environ["ADMIN_PASSWORD"]

# Email Config
SMTP_SERVER = "smtp.gmail.com"
SMTP_PORT = 587
SENDER_EMAIL = "hiteshghanchi87@gmail.com"
SENDER_PASSWORD = ""

def get_admin_token():
    try:
        response = requests.post(f"{BASE_URL}/admin/login", json={"cid": ADMIN_ID, "password": ADMIN_PASSWORD})
        if response.status_code == 200:
            return response.json().get("token")
        else:
            print(f"❌ Admin Login Failed: {response.text}")
            exit()
    except Exception as e:
        print(f"❌ Connection Error: {e}")
        exit()

def generate_password(length=8):
    """Generates random password"""
    chars = string.ascii_letters + string.digits
    return ''.join(random.choice(chars) for _ in range(length))

def generate_unique_tid(existing_ids):
    """Generates a unique Team ID like TR-1234"""
    while True:
        tid = f"TR-{random.randint(1000, 9999)}"
        if tid not in existing_ids:
            return tid

def send_email(recipient_email, team_name, tid, password):
    """Sends email via Gmail"""
    if not SENDER_EMAIL or not SENDER_PASSWORD:
        print("   ⚠️ Skipping Email: Missing credentials in .env")
        return False
        
    try:
        subject = f"TechRace 2026 Credentials - Team {team_name}"
        body = f"""
        <html>
        <body style="font-family: Arial, sans-serif;">
            <div style="max-width: 600px; margin: auto; border: 1px solid #ddd; padding: 20px; border-radius: 10px;">
                <h2 style="color: #007bff;">🚀 Welcome to TechRace!</h2>
                <p>Hello <b>{team_name}</b>,</p>
                <p>You are officially registered. Here are your login details:</p>
                
                <div style="background-color: #f8f9fa; padding: 15px; border-radius: 5px; border-left: 5px solid #007bff;">
                    <p style="margin: 5px 0;"><b>🆔 Team ID:</b> <span style="font-size: 1.2em;">{tid}</span></p>
                    <p style="margin: 5px 0;"><b>🔑 Password:</b> <span style="font-size: 1.2em;">{password}</span></p>
                </div>

                <p>Please download the app and login.</p>
                <p>Good luck!<br><i>- The TechRace Team</i></p>
            </div>
        </body>
        </html>
        """

        msg = MIMEMultipart()
        msg['From'] = SENDER_EMAIL
        msg['To'] = recipient_email
        msg['Subject'] = subject
        msg.attach(MIMEText(body, 'html'))

        server = smtplib.SMTP(SMTP_SERVER, SMTP_PORT)
        server.starttls()
        server.login(SENDER_EMAIL, SENDER_PASSWORD)
        server.send_message(msg)
        server.quit()
        return True
    except Exception as e:
        print(f"   ⚠️ Email Failed: {e}")
        return False

def process_teams():
    print("🔄 Connecting to Admin...")
    token = get_admin_token()
    print("✅ Admin Login Success!")
    
    try:
        csv_file = 'teams.csv'
        df = pd.read_csv(csv_file, dtype=str)
        df = df.fillna("")
        
        # 1. Add missing columns if they don't exist
        if 'Team ID' not in df.columns:
            df['Team ID'] = ""
        if 'Password' not in df.columns:
            df['Password'] = ""
        if 'Registered' not in df.columns:
            df['Registered'] = ""

        # Track existing IDs to ensure uniqueness
        # We look at what's currently in the dataframe (ignoring empty/NaN)
        existing_ids = set(df['Team ID'].dropna().astype(str).unique())
        # Remove empty strings from set
        existing_ids.discard('')
        existing_ids.discard('nan')

        print(f"\n--- PROCESSING {len(df)} TEAMS ---")

        for index, row in df.iterrows():
            # Skip if already registered
            if str(row.get('Registered', '')).strip().upper() == 'TRUE':
                continue

            team_name = str(row['Team Name'])
            email = str(row['Email address']).strip()
            
            # --- GENERATION LOGIC ---
            
            # 1. Generate TID (if missing)
            current_tid = str(row['Team ID']).strip()
            if not current_tid or current_tid == 'nan':
                tid = generate_unique_tid(existing_ids)
                existing_ids.add(tid) # Add to set so next team doesn't get it
            else:
                tid = current_tid

            # 2. Generate Password (if missing)
            current_pass = str(row['Password']).strip()
            password = current_pass if (current_pass and current_pass != 'nan') else generate_password()

            # --- API CALL ---
            headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
            
            # Handle Participant 2 (check if empty/nan)
            p2_name = row['Participant 2 Name']
            if pd.isna(p2_name): p2_name = ""

            payload = {
                "tid": tid,
                "team_name": team_name,
                "password": password,
                "name1": row['Team leader Name (participant 1)'],
                "email": email,
                "phone": str(row['Phone No. (Team Leader)']),
                "name2": p2_name
            }

            resp = requests.post(f"{BASE_URL}/user/add-user", json=payload, headers=headers)

            if resp.status_code == 201 or "already exists" in resp.text:
                status_icon = "✅" if resp.status_code == 201 else "⚠️ (Exists)"
                print(f"{status_icon} Processed: {team_name} -> ID: {tid}")
                
                # --- SEND EMAIL ---
                # Only send if we just registered them or if you want to resend
                if resp.status_code == 201:
                    email_sent = send_email(email, team_name, tid, password)
                    if email_sent:
                        print(f"   📧 Email sent to {email}")
                
                # --- SAVE DATA ---
                df.at[index, 'Team ID'] = tid
                df.at[index, 'Password'] = password
                df.at[index, 'Registered'] = "TRUE"
                
                # Save immediately after every success (Prevents data loss on crash)
                df.to_csv(csv_file, index=False)
                
            else:
                print(f"❌ Failed {team_name}: {resp.text}")

        print("\n🎉 All Done! 'teams.csv' updated.")

    except FileNotFoundError:
        print("❌ Error: 'teams.csv' not found.")
    except Exception as e:
        print(f"❌ Critical Error: {e}")

if __name__ == "__main__":
    process_teams()