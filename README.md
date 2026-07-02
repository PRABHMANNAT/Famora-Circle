# Circle by Swasth MVP Pack

Files:
- `supabase_schema.sql` — database, RLS, Storage policies and household creation RPC
- `01_master_build_prompt.md` — paste into Codex/Cursor first
- `02_healthkit_prompt.md` — use after the app shell and Supabase layer compile
- `03_doctor_dashboard_prompt.md` — use after doctor grants work
- `MVP_ROADMAP.md` — scope and fastest build order

Recommended order:
1. Create a fresh Supabase project.
2. Run `supabase_schema.sql`.
3. Create a new iOS SwiftUI project in Xcode.
4. Put the repository under Git.
5. Open the repository in Codex/Cursor.
6. Paste `01_master_build_prompt.md`.
7. Stop after Milestone 1 and review the UI.
8. Connect Supabase.
9. Paste `02_healthkit_prompt.md`.
10. Build doctor grants.
11. Paste `03_doctor_dashboard_prompt.md`.

Do not use real patient data during development.

## Milestone 1 iOS shell

The SwiftUI mock-data app lives in `ios/Circle`.

Build it with:

```sh
xcodebuild -project ios/Circle/Circle.xcodeproj -scheme Circle -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' build
```

Open `ios/Circle/Circle.xcodeproj` in Xcode to review the Home, family member switching, Person Detail, My Health, Add sheet, Journey, Records and Settings screens. No backend configuration is required for this milestone.
