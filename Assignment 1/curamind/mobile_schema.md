# CuraMind Backend Architecture & Schema Details

This document outlines the recent backend configurations, newly implemented features, and the complete Supabase database schema that powers the CuraMind application.

---

## 🚀 Recent Configurations & New Features

### 1. Apify NMC Doctor Verification Integration
We integrated the Apify API (`nmc-doctor-lookup` actor) to verify doctors' registration numbers against the official Indian NMC registry during their onboarding process. This happens entirely behind the scenes via a secure Edge Function.

### 2. Supabase Edge Functions (`verify-doctor`)
We deployed a Deno-based Edge Function directly to your Supabase project. 
- It accepts the doctor's registration number and name from the Flutter app.
- It securely holds the `APIFY_API_TOKEN` so it is never exposed to the client.
- It performs a synchronous check and applies a **fuzzy matching algorithm** to ensure the doctor's entered name matches their official registry name.

### 3. Verification Approval Workflow
We introduced a structured workflow for handling doctors:
- A new `verification_status` column was added to the `doctors` table.
- When a doctor passes the automated Apify check, they are instantly added to the database with a default status of `pending_approval`.
- This ensures a robust, zero-cost automated filter during the MVP phase while giving you the final manual say before granting doctors full dashboard access.

---

## 🗄️ Full Supabase Database Schema

The database is built on PostgreSQL via Supabase, heavily utilizing Row Level Security (RLS) for data protection, and features real-time capabilities across almost all tables.

### 👤 Core Entities

**1. `users`**
The central table syncing with Firebase Auth.
- `id`: UUID (Primary Key)
- `firebase_uid`: TEXT (Unique)
- `email`, `full_name`, `phone`, `avatar_url`, `date_of_birth`, `gender`
- `medical_conditions`, `allergies`: TEXT[]
- `role`: TEXT (Restricted to `'patient'`, `'doctor'`)

**2. `doctors`**
Extended profile data for users with the `doctor` role.
- `id`: UUID (Primary Key)
- `user_id`: UUID (References `users`)
- `specialty`, `license_number`, `clinic_name`: TEXT
- `verification_status`: TEXT (Defaults to `'pending_approval'`, restricted to `'verified'`, `'pending_approval'`, `'rejected'`)

---

### 🏥 Medical & Prescriptions

**3. `prescriptions`**
Records of prescriptions issued by doctors to patients.
- `id`: UUID (Primary Key)
- `doctor_id`: UUID (References `doctors`)
- `patient_id`: UUID (References `users`)
- `diagnosis`, `notes`: TEXT
- `status`: TEXT (Restricted to `'active'`, `'completed'`, `'cancelled'`)
- `prescribed_at`: TIMESTAMPTZ

**4. `prescription_items`**
Individual items (medicines) within a prescription.
- `id`: UUID (Primary Key)
- `prescription_id`: UUID (References `prescriptions`)
- `medication_id`: UUID (References `medications`)
- `name`, `dosage`, `frequency`, `instructions`: TEXT
- `reminder_time`: TIME
- `duration_days`: INTEGER

**5. `medications`**
Tracks active medications for a user.
- `id`: UUID (Primary Key)
- `user_id`: UUID (References `users`)
- `name`, `dosage`, `frequency`, `instructions`, `notes`: TEXT
- `reminder_time`: TIME
- `is_active`, `is_taken`: BOOLEAN
- `color`: BIGINT
- `source`: TEXT (Restricted to `'self'`, `'doctor'`)
- `prescribed_by`: UUID (References `doctors`)
- `prescription_id`: UUID (References `prescriptions`)

**6. `appointments`**
Manages scheduling between users and providers.
- `id`: UUID (Primary Key)
- `user_id`: UUID (References `users`)
- `title`, `description`, `location`, `provider_name`, `notes`: TEXT
- `appointment_date`: TIMESTAMPTZ
- `appointment_type`, `status`: TEXT
- `is_completed`: BOOLEAN

---

### 📊 Health Tracking & Records

**7. `health_goals`**
Tracks user-defined or doctor-assigned health milestones.
- `id`: UUID (Primary Key)
- `user_id`: UUID (References `users`)
- `title`, `description`, `unit`, `category`: TEXT
- `target_value`, `current_value`: DOUBLE PRECISION
- `target_date`: DATE
- `is_completed`: BOOLEAN

**8. `health_metrics`**
Timeseries data for vital tracking (e.g., blood pressure, heart rate).
- `id`: UUID (Primary Key)
- `user_id`: UUID (References `users`)
- `type`, `unit`, `notes`: TEXT
- `value`: JSONB (Allows flexible metric structures)
- `recorded_at`: TIMESTAMPTZ

**9. `health_records`**
Metadata for medical documents uploaded to storage.
- `id`: UUID (Primary Key)
- `user_id`: UUID (References `users`)
- `file_name`, `file_type`, `file_url`, `category`: TEXT
- `file_size`: BIGINT

**10. `emergency_profiles`**
Critical data accessible in emergencies.
- `id`: UUID (Primary Key)
- `user_id`: UUID (References `users`)
- `blood_type`, `notes`: TEXT
- `allergies`, `medical_conditions`: TEXT[]
- `emergency_contacts`: JSONB

---

### 💬 Communication

**11. `notifications`**
System and app alerts.
- `id`: UUID (Primary Key)
- `user_id`: UUID (References `users`)
- `title`, `message`, `type`: TEXT
- `is_read`: BOOLEAN

**12. `conversations` & 13. `messages`**
Chat system (AI assistant or peer-to-peer).
- `conversations`: `id`, `user_id`, `title`, `last_message_at`
- `messages`: `id`, `conversation_id`, `sender` (Restricted to `'user'`, `'assistant'`), `content`

---

## 🔒 Security & Infrastructure

### Row Level Security (RLS)
All 13 tables have RLS enabled. Currently, they are utilizing permissive policies (`anon` and `authenticated` roles have full access for rapid MVP development). As the app matures, these policies should be tightened to restrict users to only seeing their own `user_id` data.

### Storage Buckets
- **`health-records`**: A public bucket configured to accept `pdf`, `jpeg`, `jpg`, and `png` files up to **50MB**.
- RLS is applied to the `storage.objects` table allowing generic access to this bucket.

### Realtime Capabilities
All tables are registered in the `supabase_realtime` publication, allowing the Flutter app to listen to instant inserts, updates, and deletes across the entire medical ecosystem.
