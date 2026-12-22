import os
import pandas as pd
import requests

BASE_URL = os.environ.get("BASE_URL", "http://localhost:5000/api")
ADMIN_ID = os.environ.get("ADMIN_ID", "0")
ADMIN_PASSWORD = os.environ["ADMIN_PASSWORD"]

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

def upload_clues():
    token = get_admin_token()
    print("\n--- UPLOADING CLUES ---")
    
    try:
        df = pd.read_csv('clues.csv')
        headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
        
        for index, row in df.iterrows():
            # 1. PREPARE PAYLOAD
            payload = {
                "cid": str(row['cid']),
                "clue": row['clue'],
                "clue_type": row['clue_type'],
                "lat": float(row['lat']),
                "long": float(row['long']),
                
                "hint1": row['hint_1'] if pd.notna(row['hint_1']) else "",
                "hint1_type": row['hint_1_type'] if pd.notna(row['hint_1_type']) else "text",
                
                "hint2": row['hint_2'] if pd.notna(row['hint_2']) else "",
                "hint2_type": row['hint_2_type'] if pd.notna(row['hint_2_type']) else "text"
            }
            
            # 2. SEND TO API
            resp = requests.post(f"{BASE_URL}/game/add-clue", json=payload, headers=headers)
            
            if resp.status_code == 201:
                print(f"Added Clue: {row['cid']}")
            else:
                print(f"Failed Clue {row['cid']}: {resp.text}")

    except FileNotFoundError:
        print("Error: 'clues.csv' file not found.")
    except KeyError as e:
        print(f"Error: Your CSV is missing the column: {e}")

if __name__ == "__main__":
    upload_clues()