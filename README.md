<p align="center">
  <img src="https://img.shields.io/badge/Platform-iOS%2016%2B-blue?style=for-the-badge&logo=apple" />
  <img src="https://img.shields.io/badge/Swift-5.9-orange?style=for-the-badge&logo=swift" />
  <img src="https://img.shields.io/badge/Backend-Supabase-3ECF8E?style=for-the-badge&logo=supabase" />
  <img src="https://img.shields.io/badge/Architecture-MVVM-purple?style=for-the-badge" />
</p>

# 🚛 Fleet Management System — iOS Application

A production-ready **iOS fleet management application** built natively with **SwiftUI** and powered by a **Supabase** backend. The app enables organisations to manage their entire vehicle fleet lifecycle — from vehicle registration and driver assignment to real-time trip tracking, geofencing, maintenance scheduling, and spare-parts inventory — all through a role-based mobile interface.

> **Internship Project** — Built as part of the **iOS Application Development — One-Month Internship at Infosys, Mysore (Jan 2026)**. Throughout the internship, I gained hands-on experience with the **Software Development Life Cycle (SDLC)**, agile project management using **Jira**, and sprint-based delivery. The project was planned and executed across multiple **sprints**, with each sprint delivering incremental features — from authentication scaffolding in Sprint 1 to geofencing, notifications, and analytics polish in the final sprint.

---

## ✨ Features

- **Multi-Provider Auth** — Email/Password, Google OAuth, Sign in with Apple, invite flows, deep-link password reset
- **Vehicle Management** — Full CRUD with status tracking (Available / In Use / Maintenance / Out of Service), driver assignment with constraint enforcement
- **Trip Lifecycle** — Schedule, start, complete, and cancel trips; real-time GPS tracking via CoreLocation
- **Geofencing** — Dynamic route corridors with Haversine-based violation detection and automatic admin alerts
- **Maintenance Scheduling** — Routine, repair, inspection, and emergency tasks with overdue detection and cost tracking
- **Parts Inventory** — Categorised catalog with stock levels, reorder alerts, and automatic deduction on usage
- **Real-Time Notifications** — Supabase Realtime subscriptions, violation alerts, unread badges, mark-all-as-read
- **Admin Dashboard** — Live fleet statistics via PostgreSQL RPC functions
- **User Management** — Admin-only invite, role assignment (Admin / Driver / Maintainer), Supabase Edge Functions for secure CRUD
- **Row Level Security** — Every table enforces role-aware RLS policies at the database layer

---

## 🛠 Tech Stack

| Layer | Technology |
|---|---|
| **Language** | Swift 5.9 |
| **UI** | SwiftUI · MVVM |
| **Backend** | Supabase (PostgreSQL, Auth, Realtime, Edge Functions) |
| **Auth** | Supabase Auth, Google Sign-In SDK, Sign in with Apple |
| **Location** | CoreLocation |
| **Edge Functions** | Deno / TypeScript |
| **Project Mgmt** | Jira (Agile / Scrum) |
| **Version Control** | Git & GitHub |

---

## 🏛 Architecture

```
┌──────────────────────────────────────────────────┐
│                     Views                         │
│   SwiftUI — Admin / Driver / Maintainer / Auth    │
└─────────────────────┬────────────────────────────┘
                      │  @StateObject / @ObservedObject
┌─────────────────────▼────────────────────────────┐
│                  ViewModels                       │
│  AuthVM · AdminVM · VehicleVM · TripVM            │
│  MaintenanceVM · InventoryVM · GeofenceVM         │
│  NotificationVM · EdgeFunctionClient              │
└─────────────────────┬────────────────────────────┘
                      │  Supabase Swift SDK
┌─────────────────────▼────────────────────────────┐
│               Supabase Backend                    │
│  PostgreSQL · RLS · Triggers · RPC · Realtime     │
│  Edge Functions · Auth                            │
└──────────────────────────────────────────────────┘
```

---

## 📁 Project Structure

```
fms/
├── Fleet Management/
│   └── Fleet Management/
│       ├── Fleet_ManagementApp.swift          # App entry point
│       ├── Secrets.swift                      # Supabase keys (gitignored)
│       ├── Models/                            # Data models (User, Geofence, etc.)
│       ├── ViewModels/                        # MVVM view models (Auth, Vehicle, Trip, etc.)
│       ├── Views/
│       │   ├── Auth/                          # Login, SignUp, ResetPassword
│       │   ├── Admin/                         # Dashboard, tracking, users, vehicles
│       │   ├── Driver/                        # Home, trips, issue reporting
│       │   ├── Maintainer/                    # Maintenance, inventory, analytics
│       │   ├── Shared/                        # Design system, reusable components
│       │   ├── Tabs/                          # Role-specific tab bars
│       │   └── Profile/                       # User profile
│       ├── Services/                          # Geofence & Notification services
│       ├── Managers/                          # CoreLocation wrapper
│       └── Extensions/                        # Swift extensions
│
├── supabase/
│   ├── supabase.sql                           # Full DB schema (tables, RLS, triggers, RPCs)
│   └── functions/                             # Edge Functions (check-admin, create/delete/list/update-user)
│
└── README.md
```

---

## 🔑 Role-Based Access

| Role | Capabilities |
|---|---|
| **Admin** | Full fleet dashboard, manage vehicles / trips / users / maintenance, receive violation alerts |
| **Driver** | View assigned trips, start/complete trips, report vehicle issues, GPS tracking |
| **Maintainer** | Manage maintenance tasks, parts inventory, cost analytics |

---

## 🚀 Getting Started

1. **Clone** the repo and open the Xcode project
2. **Set up Supabase** — create a project and run `supabase/supabase.sql` in the SQL Editor
3. **Deploy Edge Functions** from `supabase/functions/`
4. **Add Secrets** — create `Secrets.swift` with your Supabase URL and anon key
5. **Configure OAuth** — set up Google Sign-In (`GIDClientID`) and Sign in with Apple capability
6. **Build & Run** on iOS 16+ simulator or device

---

## 🏃 Sprint Breakdown

| Sprint | Focus | Key Deliverables |
|---|---|---|
| **1** | Foundation | Project setup, Supabase integration, multi-provider auth, MVVM scaffolding |
| **2** | Core CRUD | Vehicle & user management, admin dashboard, Edge Functions |
| **3** | Trips & Maintenance | Trip lifecycle, GPS tracking, maintenance scheduling, driver/maintainer views |
| **4** | Advanced & Polish | Geofencing, real-time notifications, inventory, analytics, UI polish |

---

## 📚 Key Learnings

- **iOS Development** — SwiftUI, MVVM, CoreLocation, deep linking, Combine
- **Backend** — Supabase PostgreSQL, RLS, Realtime subscriptions, Edge Functions
- **Auth** — Multi-provider OAuth, invite flows, deep-link password reset
- **SDLC & Agile** — Full software development life cycle, Scrum ceremonies, sprint-based delivery
- **Jira** — Backlog grooming, sprint boards, story points, burndown charts
- **Database Design** — Relational schemas, ENUMs, triggers, RPC functions, indexing

---

## 👩‍💻 Author

**Driksha Thakur**

Built during the **iOS Application Development Internship** at **Infosys, Mysore** (January 2026).
