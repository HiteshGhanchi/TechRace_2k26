# TechRace Mobile Apps (Flutter)

TechRace provides two Flutter applications: Participant and Volunteer/Admin. Both share core services and differ by flavor entry points.

## Overview

- Flavors
  - Participant: main entry [main_participant.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/main_participant.dart)
  - Volunteer/Admin: main entry [main_volunteer.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/main_volunteer.dart)
- Core Services
  - Config: [app_config.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/core/config/app_config.dart)
  - Storage: [storage_service.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/core/services/storage_service.dart)
  - Location: [location_handler.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/core/services/location_handler.dart)
  - Map styling: [map_style.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/core/utils/map_style.dart)
- Firebase
  - Firebase config: generated via flutterfire; see [firebase.json](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/firebase.json)
  - RTDB is used for base_url discovery, teams state, and lightweight reads.

## App Structure

- Splash
  - View: [splash_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/splash/splash_view.dart)
  - First-run checks, navigation to auth or home based on stored session.
- Auth (Participant)
  - Controller: [login_controller.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/auth/controllers/login_controller.dart)
  - View: [login_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/auth/views/login_view.dart)
- Game
  - Waiting state controller: [waiting_controller.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/game/controllers/waiting_controller.dart)
  - Waiting state view: [waiting_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/game/views/waiting_view.dart)
  - Victory view: [victory_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/game/views/victory_view.dart)
  - Mini-game: [connect_four_game.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/game/widgets/connect_four_game.dart)
- Home (Participant)
  - Controller: [home_controller.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/controllers/home_controller.dart)
  - Views:
    - [home_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/views/home_view.dart): main map + sheets
    - [leaderboard_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/views/leaderboard_view.dart): ranks from RTDB/Backend
    - [power_up_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/views/power_up_view.dart): power-ups UI
    - [qr_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/views/qr_view.dart): QR scanning when required
    - [timers_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/views/timers_view.dart): countdown / freeze visibility
    - [contact_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/views/contact_view.dart): event contact info
    - [team_selection_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/views/team_selection_view.dart): team switcher if needed
  - Widgets:
    - [map_widget.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/widgets/map_widget.dart): map rendering
    - [location_meter.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/widgets/location_meter.dart): distance meter UI
    - [game_sheet.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/widgets/game_sheet.dart): clue and hints panel
    - [current_rank_box.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/widgets/current_rank_box.dart): rank pill
    - [notification_pill.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/widgets/notification_pill.dart): event notifications
    - [side_bar.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/widgets/side_bar.dart): app menu
    - [logout_button.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/widgets/logout_button.dart)
    - [recenter_button.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/home/widgets/recenter_button.dart)
- Volunteer/Admin
  - Controllers:
    - [volunteer_auth_controller.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/volunteer/controllers/volunteer_auth_controller.dart): admin/volunteer login
    - [desk_controller.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/volunteer/controllers/desk_controller.dart): leaderboard desk
    - [clue_validator_controller.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/volunteer/controllers/clue_validator_controller.dart): validator proximity checks
  - Views:
    - [volunteer_login_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/volunteer/views/volunteer_login_view.dart)
    - [desk_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/volunteer/views/desk_view.dart)
    - [desk_leaderboard_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/volunteer/views/desk_leaderboard_view.dart)
    - [clue_validator_view.dart](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace/lib/features/volunteer/views/clue_validator_view.dart)

## API Usage (Backend)

- Base URL
  - Fetched from RTDB key `base_url` during Volunteer/Admin login; participant may also fetch as fallback.
- Authentication
  - Participant login: POST `/api/auth/login` (returns team JWT)
  - Participant logout: POST `/api/auth/logout` (recommended to require team JWT)
  - Admin/Volunteer login: POST `/api/admin/login` (returns role JWT)
- Game Data
  - Sync Time: GET `/api/game/sync-time` (start time and remaining seconds)
  - Next Clue: GET `/api/game/next-clue` (clue content and hint unlocks)
  - Meter Reading: POST `/api/game/meter-reading` (distance to target)
  - Buy Hint: POST `/api/game/buy-hint` (unlock hint 1 or 2 with cost)
  - Use PowerUp: POST `/api/game/use-powerup` (freeze/invisibility/etc.)
- Admin Actions
  - Check-in Team: POST `/api/admin/check-in`
  - Start Game: POST `/api/admin/start-game`
  - Validate Team: POST `/api/admin/validate-team`

See backend routes for details: [adminRoutes.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/routes/adminRoutes.ts), [gameRoutes.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/routes/gameRoutes.ts), [authRoutes.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/routes/authRoutes.ts), [userRoutes.ts](file:///c:/Users/Hitesh/OneDrive/Desktop/Projects/TechRace_2k26/techrace_backend/src/routes/userRoutes.ts).

## Setup & Run

- Install
  - `flutter pub get`
  - `firebase login` and `flutterfire configure` to generate firebase options
- Run
  - Participant: `flutter run --flavor participant -t lib/main_participant.dart`
  - Volunteer/Admin: `flutter run --flavor volunteer -t lib/main_volunteer.dart`
- Build APK
  - Participant: `flutter build apk --flavor participant -t lib/main_participant.dart`
  - Volunteer: `flutter build apk --flavor volunteer -t lib/main_volunteer.dart`

## Notes

- The apps rely on backend JWT auth and RTDB data for fast reads; ensure base_url is set and protected.
- Participants should not read RTDB `clues/*` directly; content is served via backend APIs.
