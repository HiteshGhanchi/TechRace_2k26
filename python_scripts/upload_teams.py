import pandas as pd
import requests
import smtplib
import random
import string
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart

BASE_URL = "https://techrace-backend-production-4b2f.up.railway.app/api"
ADMIN_ID = "0"
ADMIN_PASSWORD = "admin123"

# --- EMAIL CONFIGURATION ---
SMTP_SERVER = "smtp.gmail.com"
SMTP_PORT = 587
SENDER_EMAIL = "your-email@gmail.com"      # <--- CHANGE THIS
SENDER_PASSWORD = "abcd efgh ijkl mnop"    # <--- PASTE APP PASSWORD HERE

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
    """Generates a random alphanumeric password"""
    chars = string.ascii_letters + string.digits
    return ''.join(random.choice(chars) for _ in range(length))

def send_email(recipient_email, team_name, tid, password):
    """Sends credential email using Gmail"""
    try:
        subject = f"Welcome to TechRace 2026 - Team {team_name}"
        
        body = f"""
        <html>
        <body>
            <h2>🚀 Welcome to TechRace!</h2>
            <p>Hello Team <b>{team_name}</b>,</p>
            <p>You have been successfully registered. Here are your login credentials:</p>
            
            <div style="background-color: #f4f4f4; padding: 15px; border-radius: 5px; width: fit-content;">
                <p><b>🆔 Team ID:</b> {tid}</p>
                <p><b>🔑 Password:</b> {password}</p>
            </div>

            <p>Please download the app and login before the event starts.</p>
            <p>Good luck!</p>
            <p><i>- The TechRace Team</i></p>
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
    token = get_admin_token()
    print("✅ Admin Login Success!")
    
    try:
        # Load CSV
        csv_file = 'teams.csv'
        df = pd.read_csv(csv_file)
        
        # Ensure columns exist if they weren't there
        if 'Password' not in df.columns:
            df['Password'] = ""
        if 'Registered' not in df.columns:
            df['Registered'] = "FALSE"

        print(f"\n--- PROCESSING {len(df)} TEAMS ---")

        for index, row in df.iterrows():
            # Skip if already registered
            if str(row.get('Registered', 'FALSE')).strip().upper() == 'TRUE':
                continue

            # 1. Generate Password
            generated_pass = generate_password()
            tid = str(row['Team ID'])
            team_name = row['Team Name']
            email = row['Email address']

            # 2. Register on Backend
            headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
            payload = {
                "tid": tid,
                "team_name": team_name,
                "password": generated_pass, # Use the generated one
                "name1": row['Team leader Name (participant 1)'],
                "email": email,
                "phone": str(row['Phone No. (Team Leader)']),
                "name2": row['Participant 2 Name'] if pd.notna(row['Participant 2 Name']) else ""
            }

            resp = requests.post(f"{BASE_URL}/user/add-user", json=payload, headers=headers)

            if resp.status_code == 201:
                print(f"✅ Registered: {team_name} ({tid})")
                
                # 3. Send Email
                email_sent = send_email(email, team_name, tid, generated_pass)
                
                if email_sent:
                    print(f"   📧 Email sent to {email}")
                
                # 4. Update DataFrame (Memory)
                df.at[index, 'Registered'] = "TRUE"
                df.at[index, 'Password'] = generated_pass
                
                # 5. Save to CSV immediately (Data safety)
                df.to_csv(csv_file, index=False)
                
            else:
                print(f"❌ Failed to Register {tid}: {resp.text}")

        print("\n🎉 All Done! 'teams.csv' has been updated with passwords.")

    except FileNotFoundError:
        print("❌ Error: 'teams.csv' not found.")
    except Exception as e:
        print(f"❌ Critical Error: {e}")

if __name__ == "__main__":
    process_teams()