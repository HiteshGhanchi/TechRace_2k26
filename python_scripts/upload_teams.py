import pandas as pd
import requests

BASE_URL = "https://techrace-backend-production-4b2f.up.railway.app/api" 
ADMIN_ID = "0"
ADMIN_PASSWORD = "admin123" 

def get_admin_token():
    try:
        response = requests.post(f"{BASE_URL}/admin/login", json={"cid": ADMIN_ID, "password": ADMIN_PASSWORD})
        if response.status_code == 200:
            print("Admin Login Success!")
            return response.json().get("token")
        else:
            print(f"Login Failed: {response.text}")
            exit()
    except Exception as e:
        print(f"Connection Error: {e}")
        exit()

def upload_teams():
    token = get_admin_token()
    print("\n--- UPLOADING TEAMS ---")
    
    try:
        df = pd.read_csv('teams.csv')
        headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
        
        for index, row in df.iterrows():
            is_registered = str(row.get('Registered', 'FALSE')).strip().lower() == 'true'
            
            if is_registered:
                print(f"⏩ Skipping {row['Team Name']} (Already Registered)")
                continue

            payload = {
                "tid": str(row['Team ID']),
                "team_name": row['Team Name'],
                "password": str(row['Password']),
                "name1": row['Team leader Name (participant 1)'],
                "email": row['Email address'],
                "phone": str(row['Phone No. (Team Leader)']),
                # Handle empty 2nd participant
                "name2": row['Participant 2 Name'] if pd.notna(row['Participant 2 Name']) else ""
            }
            
            resp = requests.post(f"{BASE_URL}/user/add-user", json=payload, headers=headers)
            
            if resp.status_code == 201:
                print(f"Registered: {row['Team Name']}")
            else:
                print(f"Failed {row['Team ID']}: {resp.text}")

    except FileNotFoundError:
        print("Error: 'teams.csv' file not found.")
    except KeyError as e:
        print(f"Error: Your CSV is missing the column: {e}")

if __name__ == "__main__":
    upload_teams()