# Fleet Management System — iOS App

A native **SwiftUI** iOS app backed by **Supabase** for managing vehicles, drivers, trips, geofencing, maintenance, and spare-parts inventory across three roles: **Admin**, **Driver**, and **Maintainer**.

> Built during the **iOS Application Development Internship** at **Infosys, Mysore (Jan 2026)** using Agile/Scrum sprints and Jira.

---

## Features

- **Auth** — Email/Password, Google Sign-In, Sign in with Apple, invites, and deep-link password reset
- **Vehicles** — CRUD, status tracking (`available`, `in_use`, `maintenance`, `out_of_service`), and driver assignment
- **Trips & Tracking** — Schedule, start, complete, and cancel trips with live CoreLocation GPS tracking
- **Geofencing** — Route corridor checks with Haversine distance calculations and violation alerts
- **Maintenance & Inventory** — Scheduled/emergency tasks, overdue tracking, cost analytics, and spare-parts stock with automatic deduction on use
- **Notifications** — Real-time updates via Supabase Realtime with unread counts
- **User Management** — Admin-only invite, list, role update, and delete via Supabase Edge Functions
- **Role-Based Access** — PostgreSQL Row Level Security (RLS) across roles

---

## Tech Stack

- **iOS:** Swift 5.9, SwiftUI (MVVM), CoreLocation
- **Backend:** Supabase (PostgreSQL, Auth, Realtime, Edge Functions in Deno/TypeScript)
- **OAuth:** Google Sign-In SDK, Sign in with Apple

---

## Roles

| Role | Access |
|---|---|
| **Admin** | Dashboard stats, vehicles, trips, users, maintenance, violation alerts |
| **Driver** | Assigned trips, GPS tracking, issue reporting |
| **Maintainer** | Maintenance tasks, parts inventory, cost analytics |

---

## Project Structure

```text
fleet-management-ios/
├── Fleet Management/
│   ├── Fleet Management.xcodeproj
│   ├── Fleet-Management-Info.plist
│   └── Fleet Management/
│       ├── Fleet_ManagementApp.swift
│       ├── Secrets.swift              # Local only (gitignored)
│       ├── Models/
│       ├── ViewModels/
│       ├── Views/                     # Auth, Admin, Driver, Maintainer, Shared, Tabs, Profile
│       ├── Services/                  # Geofence & Notification services
│       ├── Managers/                  # LocationManager
│       └── Extensions/
└── supabase/
    ├── supabase.sql                   # Core DB schema, RLS policies, triggers, RPC
    └── functions/                     # check-admin, create-user, list-users, update-user-role, delete-user
```

---

## Getting Started

1. **Clone the repo** and open `Fleet Management/Fleet Management.xcodeproj` in Xcode.
2. **Set up Supabase:**
   - Create a Supabase project and run `supabase/supabase.sql` in the SQL Editor.
   - Make sure the additional tables/RPCs used by the app (`geofences`, `location_updates`, `geofence_violations`, `notifications`, `delete_user`, `clear_must_set_password`) are also configured with appropriate RLS policies.
   - Deploy the Edge Functions in `supabase/functions/`.
3. **Create `Secrets.swift`** at `Fleet Management/Fleet Management/Secrets.swift` (it is gitignored):

   ```swift
   import Foundation

   enum Secrets {
       static let projectURL = URL(string: "https://YOUR_PROJECT_REF.supabase.co")!
       static let apiKey = "YOUR_SUPABASE_ANON_KEY"
   }
   ```

   > Only put your public **anon** key in the iOS app — never the `service_role` key.

4. **Configure OAuth** — set up Google Sign-In (`GIDClientID` and URL scheme in `Fleet-Management-Info.plist`) and enable **Sign in with Apple**.
5. **Run** on an iOS 16+ simulator or device.

---

## Author

**Driksha Thakur** — Infosys, Mysore Internship (Jan 2026)
