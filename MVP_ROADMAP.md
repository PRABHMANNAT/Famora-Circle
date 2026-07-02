# Circle by Swasth — Fast MVP Plan

## Working name
**Circle by Swasth**

Other possible directions:
- Kin by Swasth
- Swasth Family
- Swasth Together
- Niva by Swasth

Use Circle by Swasth as the working title until a proper trademark/domain check.

## Product in one line
A private family health layer that turns wearable data, symptoms, medications and records into a shared household snapshot, with optional time-limited doctor access.

## Build decision
Build the first mobile app natively in SwiftUI.

Why:
- direct HealthKit support
- easiest Apple Watch path
- best chance of reproducing the polished iPhone UI
- fewer native-module surprises than cross-platform for the first release
- the user already has a Mac

Build the doctor view as a separate Next.js web dashboard.

## Reality of wearable data
- Apple Watch data is accessed through HealthKit on the paired user's Apple device.
- Each adult family member must connect their own account/device.
- One person's iPhone must not be presented as able to silently pull every relative's Apple Watch history.
- Galaxy Watch/Samsung Health should be Phase 2 through an Android app using the current Samsung health APIs.
- Do not promise Samsung Watch support inside the first iPhone build.

## MVP scope

### Must ship
1. Account creation/sign-in
2. Create household
3. Add/link family people
4. Family snapshot
5. Own editable health page
6. Apple Health connection for the current user
7. Seven-day sleep/steps/activity/heart trends
8. Symptoms
9. Medications and adherence
10. Conditions
11. Private medical record upload
12. Explicit household sharing control
13. Doctor invite, scopes and expiry
14. Minimal doctor dashboard
15. Revoke doctor access

### Do not build in v1
- chat AI doctor
- autonomous diagnosis
- emergency detection claims
- live ECG streaming
- continuous raw heart-rate upload
- insurance integrations
- full appointment booking
- FHIR/EHR integrations
- Samsung/Galaxy support
- complex recovery score
- OCR/LLM extraction from every document
- social leaderboards

## Core navigation
Home / Journey / Add / Records / Settings

## Family Home
- avatar rail
- selected person
- sleep, activity, recovery
- natural-language household summary
- updates
- family insights

## Own page
- last Apple Health sync
- metrics
- symptoms
- medications
- conditions
- notes
- sharing
- doctor access

## Doctor dashboard
- monitored people
- last sync
- seven-day trends
- symptoms
- medication adherence
- permitted records
- notes
- grant expiry

## 72-hour implementation order

### Block 1 — Foundation
- Create new Supabase project in an Australian region if available for the project.
- Run supabase_schema.sql.
- Create private storage bucket via migration.
- Create Xcode iOS app.
- Add supabase-swift.
- Set up environment configuration.
- Add HealthKit capability.
- Add required privacy usage strings.

### Block 2 — UI first
- Add mock models.
- Build design system.
- Build Home from mock data.
- Build member switching.
- Build person detail.
- Build five-tab shell.

### Block 3 — Real data
- Auth.
- Create household RPC.
- People.
- Snapshot queries.
- Symptoms/medications/conditions.
- Records upload.

### Block 4 — Apple Health
- Contextual permission screen.
- Seven-day import.
- Daily aggregation.
- Upsert.
- Last sync.
- Partial permission states.

### Block 5 — Doctor
- Access grant UI.
- Next.js dashboard.
- RLS tests.
- Notes.
- Revocation.

## Privacy non-negotiables
- Explicit consent for sensitive data collection and sharing.
- Default-private person profiles.
- No public Storage bucket.
- RLS on every exposed table.
- No service-role key in client apps.
- Scope and expiry on doctor access.
- Account/data deletion.
- Do not use health data for advertising.
- Avoid third-party analytics during MVP.
- Keep an audit trail for doctor access before pilot use.
- Get legal/privacy review before onboarding real patients.

## First demo script
1. Sign in as Adhiraj.
2. Create "Dogra Family."
3. Home opens with mock/seed family members.
4. Select Mum and view her snapshot.
5. Open My Health.
6. Connect Apple Health.
7. Sync previous seven days.
8. Log "Headache, severity 4."
9. Upload a test PDF.
10. Invite a test doctor with metrics/symptoms/medication access.
11. Open doctor dashboard.
12. Revoke access and show immediate loss of access.
