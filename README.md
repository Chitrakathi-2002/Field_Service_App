# `Field_Service_App` — FIELD SERVICE Frontend

**`Field_Service_App`** is the cross-platform Flutter client for the **FIELD SERVICE** (Field Sales & Field Service Management) application, supporting Android, iOS, Web (Chrome), and Windows Desktop.

It serves strictly as the **UI & presentation layer**, communicating exclusively with the **`Field_Service_API`** backend over REST.

---

## 1. Repository Role & Interconnection

The **FIELD SERVICE** platform consists of two interconnected repositories:

```text
┌─────────────────────────────┐
│      Field_Service_App      │  ◀── THIS REPOSITORY (Flutter / Riverpod / GoRouter)
│  (Presentation Layer Only)  │  • Stores only JWT tokens securely & non-sensitive API URL
└──────────────┬──────────────┘
               │  REST API (/api/v1/*) via Dio + AuthInterceptor
               ▼
┌─────────────────────────────┐
│      Field_Service_API      │  FastAPI Backend + Supabase PostgreSQL
│  (Auth, RBAC, Logic & DB)   │  • Handles business logic, RBAC & team isolation
└─────────────────────────────┘
```

- **Connected Backend Repository:** [`Field_Service_API`](https://github.com/Chitrakathi-2002/Field_Service_API)
- **Security Principle:** `Field_Service_App` contains **no database credentials, no private API keys, and no authorization decision logic**. The backend enforces all permissions and data scoping.

---

## 2. Supported Roles & Screens

- **Sales Administrator:** Organization Overview dashboard, User Management (create/activate/deactivate users), Team Management (create teams & assign supervisors), Customers, Visits, Leads, Invoices, Payments, Expense Approvals, Complaints, and Profile.
- **Sales Supervisor:** Team-scoped dashboard, My Team view, Team Customers/Visits/Leads/Invoices/Payments, Expense Claim Approvals (for their team), Complaints, and Profile.
- **Field Sales Executive:** Personal Workspace dashboard, My Team view, Assigned Customers, Visit Plan & Log Visit, Lead Pipeline, Invoices & Payments, Submit Expense Claims, Complaints, and Profile.

---

## 3. Tech Stack

- **Framework:** Flutter (Dart 3, Material 3) with logo-matched Deep Navy, Ocean Teal & Emerald theme
- **State Management:** `flutter_riverpod`
- **Routing:** `go_router` with auth & role-aware redirects
- **Networking & Security:** `dio` (with automatic JWT Bearer injection & 401 refresh interceptor) + `flutter_secure_storage`

---

## 4. Project Documentation

- **[RUN_GUIDE.md](RUN_GUIDE.md)** — How to run on **Android Emulator**, **Chrome**, **Windows Desktop**, and **USB-connected Android Phone**, plus expected outputs and troubleshooting.
- **[FOLDER_STRUCTURE.md](FOLDER_STRUCTURE.md)** — Feature-first architecture, layer dependency rules, and reusable module blueprint.
