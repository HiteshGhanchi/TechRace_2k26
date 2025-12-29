# TechRace 2026

A high-tech Treasure Hunt application built with **Flutter** (Mobile App) and **Node.js** (Backend).

## Getting Started

This project is designed to run with your own Firebase instance. Follow these steps to set up the project locally.

### Prerequisites

* [Flutter SDK](https://docs.flutter.dev/get-started/install)
* [Node.js](https://nodejs.org/) (v20+)
* [Firebase CLI](https://firebase.google.com/docs/cli) (`npm install -g firebase-tools`)

---

### 1️⃣ Backend Setup (Node.js)

1. Navigate to the backend folder:

    ```bash
    cd techrace_backend
    ```

2. Install dependencies:

    ```bash
    npm install
    ```

3. **Environment Variables:**
    * Duplicate the `.env.example` file and rename it to `.env`.
    * Update the PORT and other basic configs.

4. **Firebase Admin SDK Setup:**
    * Go to your **Firebase Console** -> **Project Settings** -> **Service Accounts**.
    * Click **"Generate new private key"**.
    * Open the downloaded JSON file.
    * **Copy the values** (Project ID, Client Email, Private Key) and paste them into your `.env` file variables.

5. Run the server:

    ```bash
    npm run dev
    ```

---

### 2️⃣ Mobile App Setup (Flutter)

1. Navigate to the app folder:

    ```bash
    cd ../techrace
    ```

2. **Firebase Configuration:**
    * Log in to Firebase CLI:

        ```bash
        firebase login
        ```

    * Configure the app (select your project when prompted):

        ```bash
        flutterfire configure
        ```

    * *This will generate `lib/firebase_options.dart` and link your Android/iOS apps.*

3. **Install Dependencies:**

    ```bash
    flutter pub get
    ```

4. **Run the App:**
    * **Participant App:**

        ```bash
        flutter run --flavor participant -t lib/main_participant.dart
        ```

    * **Volunteer/Admin App:**

        ```bash
        flutter run --flavor volunteer -t lib/main_volunteer.dart
        ```

---

### 🛠 Architecture

* **App:** Flutter (GetX for State Management, Flavors for Admin/Player apps).
* **Backend:** Node.js (TypeScript).
* **Database:** Firebase Realtime Database.
