# TechRace Backend (Node.js + TypeScript)

Express-based API service for TechRace. Provides authentication, game logic, admin tooling, and integrates with Firebase (Firestore + Realtime DB).

## Overview

- Tech
  - Node.js/Express, TypeScript
  - Firebase Admin SDK
  - JWT-based auth with roles (participant/admin/volunteer)
- Environment
  - Dev: docker-compose with hot reload and `.env` ([docker-compose.yml](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/docker-compose.yml))
  - Prod: multi-stage Dockerfile, Railway env vars ([Dockerfile](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/Dockerfile))
  - Env template: [.env.example](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/.env.example)
- Entry
  - App: [src/app.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/app.ts)
  - Firebase Admin init: [src/config/firebase.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/config/firebase.ts)

## Data Model

- Firestore
  - `teams/{tid}`: team profile, password, names, is_logged_in, subcollection `activity_logs`
  - `clues/{cid}`: clue content and hints, location {lat,long}
  - `admin_access/credentials`: map of admin/volunteer IDs to passwords
- Realtime DB
  - `teams/{tid}`: state, balance, last_lat/last_lng, hint unlock flags, route/cid
  - `clues/{cid}`: {lat,long} only for fast meter reading
  - `base_url`: backend base URL string for clients
  - `start_datetime`, `last_clue`, `routes`: configuration keys

### ⚠️ Critical Configuration (Manual Setup)

**You MUST create these entries in Firebase Console manually before running any scripts.**

#### 1. Firestore (Admin Access)

*Required for Python scripts to authenticate.*

- **Collection:** `admin_access`
- **Document ID:** `0` (Root Admin)
- **Fields:**
  - `password`: `"admin123"` (String)
  - `role`: `"admin"` (String)

#### 2. Realtime Database (Game Rules)

*Required for App logic.*

- **Root Node Keys:**
  - `last_clue`: `12` (Number)
  - `start_datetime`: `"2026-02-15T09:00:00.000Z"` (String ISO)
  - `is_game_started`: `false` (Boolean)
  - `base_url`: `https://your-production-url.up.railway.app` (String)

## API Reference

- Auth
  - POST `/api/auth/login`
    - Body: `{ tid, password, curr_lat, curr_lng }`
    - Returns: `{ status, token (24h), team_name, p1, p2, current_clue_no }`
    - Logic: credential check in Firestore, anti-cheat movement check in RTDB
  - POST `/api/auth/logout`
    - Body: `{ tid, curr_lat?, curr_lng? }`
    - Returns: `{ status, message }`
    - Notes: marks is_logged_in=false in Firestore and optionally persists last lat/lng in RTDB
  - Routes: [authRoutes.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/routes/authRoutes.ts), controller [authController.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/controllers/authController.ts)

- User (Admin-only)
  - POST `/api/user/add-user` (protected: admin)
    - Body: `{ tid, team_name, password, name1, email, phone, name2? }`
    - Creates Firestore team doc and initializes RTDB state
  - Routes: [userRoutes.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/routes/userRoutes.ts), controller [userController.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/controllers/userController.ts#L96-L131)

- Game
  - POST `/api/game/add-clue` (protected: admin)
    - Body: `{ cid, clue, clue_type, hint1?, hint1_type?, hint2?, hint2_type?, lat, long }`
    - Writes content to Firestore and coordinates to RTDB
  - GET `/api/game/sync-time` (protected)
    - Returns `{ server_time_ist, target_time_iso, remaining_seconds }`
  - GET `/api/game/next-clue` (protected)
    - Returns current clue content; respects hint unlock flags
  - POST `/api/game/meter-reading` (protected)
    - Body: `{ curr_lat, curr_lng }`
    - Returns `{ distance }` computed via RTDB `clues/{cid}`
  - POST `/api/game/buy-hint` (protected)
    - Body: `{ hint_no: 1|2 }`
    - Deducts points and returns hint content if timers permit
  - POST `/api/game/use-powerup` (protected)
    - Body: `{ power_id, target_tid? }`
    - Executes power-up logic (freeze, invisibility, reverse-freeze, etc.)
  - Routes: [gameRoutes.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/routes/gameRoutes.ts), controller [gameController.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/controllers/gameController.ts)

- Admin
  - POST `/api/admin/login`
    - Body: `{ cid, password }`
    - Returns role JWT (admin for cid "0", otherwise volunteer)
    - Note: rotates password on each login; adjust per operations policy
  - POST `/api/admin/check-in` (protected: admin|volunteer)
    - Body: `{ tid }`
    - Transitions team to WaitingForGameStart if in WaitingForReg
  - POST `/api/admin/start-game` (protected: admin)
    - Batch transitions checked-in teams to Playing with randomized routes
  - POST `/api/admin/validate-team` (protected: admin|volunteer)
    - Body: `{ tid, lat, lng }` validator’s GPS
    - Validates proximity to target, awards points, advances clue
  - Routes: [adminRoutes.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/routes/adminRoutes.ts), controller [adminController.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/controllers/adminController.ts)

## Security & Middleware

- Middleware
  - Protect: verifies JWT and attaches user to request ([authMiddleware.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/middleware/authMiddleware.ts))
  - Authorize: enforces role-level access to endpoints
- Anti-Cheat
  - Login checks suspicious movement jumps; prefer speed-based threshold enhancement
- Firebase Rules (recommended policy)
  - Backend-only read/write for Firestore clues
  - RTDB `clues/*` readable only by service/admin; clients use backend
  - Limit participant reads to `teams/{tid}` essentials; admin-only writes to `base_url`, `routes`, `last_clue`, `start_datetime`

## Development

- Install
  - `npm install`
  - Copy `.env.example` to `.env` and fill Firebase credentials and JWT secret
- Run (Docker)
  - `docker compose up --build` for dev hot reload
- Build (Prod)
  - `npm run build` and run with `node dist/app.js` or Docker

## Deployment

- Railway
  - Use multi-stage Dockerfile; set Railway variables for Firebase and JWT
- GitHub Actions
  - Backend deploy workflow: [deploy_backend.yml](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/.github/workflows/deploy_backend.yml)

## Operations

- Bulk Upload Scripts
  - Ensure Critical Configuration (Step 1 & 2) is done first.
  - Teams uploader posts to `/api/user/add-user`: [upload_teams.py](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/python_scripts/upload_teams.py)
  - Clues uploader posts to `/api/game/add-clue`: [upload_clues.py](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/python_scripts/upload_clues.py)
  - Prefer reading BASE_URL and credentials from environment for stability during rotation
  - Commands:
    - `python python_scripts/upload_teams.py`
    - `python python_scripts/upload_clues.py`
