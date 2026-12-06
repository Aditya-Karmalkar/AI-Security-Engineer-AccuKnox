-- CuraMind Supabase schema, reconstructed from mobile_schema.md for this assignment.
-- This is not a dump of the deployed database.
-- Assumption to verify before applying: users.id equals auth.uid().

CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    firebase_uid TEXT UNIQUE,
    email TEXT UNIQUE,
    full_name TEXT,
    phone TEXT,
    avatar_url TEXT,
    date_of_birth DATE,
    gender TEXT,
    medical_conditions TEXT[] NOT NULL DEFAULT '{}',
    allergies TEXT[] NOT NULL DEFAULT '{}',
    role TEXT NOT NULL DEFAULT 'patient'
        CHECK (role IN ('patient', 'doctor', 'admin')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.doctors (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES public.users(id),
    specialty TEXT,
    license_number TEXT,
    clinic_name TEXT,
    verification_status TEXT NOT NULL DEFAULT 'pending_approval'
        CHECK (verification_status IN ('verified', 'pending_approval', 'rejected')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.prescriptions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    doctor_id UUID NOT NULL REFERENCES public.doctors(id),
    patient_id UUID NOT NULL REFERENCES public.users(id),
    diagnosis TEXT,
    notes TEXT,
    status TEXT NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'completed', 'cancelled')),
    prescribed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.medications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id),
    name TEXT NOT NULL,
    dosage TEXT,
    frequency TEXT,
    instructions TEXT,
    notes TEXT,
    reminder_time TIME,
    is_active BOOLEAN NOT NULL DEFAULT true,
    is_taken BOOLEAN NOT NULL DEFAULT false,
    color BIGINT,
    source TEXT NOT NULL DEFAULT 'self' CHECK (source IN ('self', 'doctor')),
    prescribed_by UUID REFERENCES public.doctors(id),
    prescription_id UUID REFERENCES public.prescriptions(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.prescription_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    prescription_id UUID NOT NULL REFERENCES public.prescriptions(id) ON DELETE CASCADE,
    medication_id UUID REFERENCES public.medications(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    dosage TEXT,
    frequency TEXT,
    instructions TEXT,
    reminder_time TIME,
    duration_days INTEGER CHECK (duration_days IS NULL OR duration_days > 0)
);

CREATE TABLE IF NOT EXISTS public.appointments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id),
    title TEXT NOT NULL,
    description TEXT,
    location TEXT,
    provider_name TEXT,
    notes TEXT,
    appointment_date TIMESTAMPTZ NOT NULL,
    appointment_type TEXT,
    status TEXT NOT NULL DEFAULT 'scheduled',
    is_completed BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.health_goals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id),
    title TEXT NOT NULL,
    description TEXT,
    unit TEXT,
    category TEXT,
    target_value DOUBLE PRECISION,
    current_value DOUBLE PRECISION,
    target_date DATE,
    is_completed BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.health_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id),
    type TEXT NOT NULL,
    unit TEXT,
    notes TEXT,
    value JSONB NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.health_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id),
    file_name TEXT NOT NULL,
    file_type TEXT,
    file_url TEXT NOT NULL,
    category TEXT,
    file_size BIGINT CHECK (file_size IS NULL OR file_size >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.emergency_profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES public.users(id),
    blood_type TEXT,
    notes TEXT,
    allergies TEXT[] NOT NULL DEFAULT '{}',
    medical_conditions TEXT[] NOT NULL DEFAULT '{}',
    emergency_contacts JSONB NOT NULL DEFAULT '[]'::jsonb,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id),
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT NOT NULL,
    is_read BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id),
    title TEXT,
    last_message_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
    sender TEXT NOT NULL CHECK (sender IN ('user', 'assistant')),
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS doctors_user_id_idx ON public.doctors(user_id);
CREATE INDEX IF NOT EXISTS prescriptions_patient_id_idx ON public.prescriptions(patient_id);
CREATE INDEX IF NOT EXISTS prescriptions_doctor_id_idx ON public.prescriptions(doctor_id);
CREATE INDEX IF NOT EXISTS medications_user_id_idx ON public.medications(user_id);
CREATE INDEX IF NOT EXISTS appointments_user_date_idx ON public.appointments(user_id, appointment_date);
CREATE INDEX IF NOT EXISTS health_goals_user_id_idx ON public.health_goals(user_id);
CREATE INDEX IF NOT EXISTS health_metrics_user_recorded_idx ON public.health_metrics(user_id, recorded_at DESC);
CREATE INDEX IF NOT EXISTS health_records_user_id_idx ON public.health_records(user_id);
CREATE INDEX IF NOT EXISTS notifications_user_created_idx ON public.notifications(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS conversations_user_id_idx ON public.conversations(user_id);
CREATE INDEX IF NOT EXISTS messages_conversation_created_idx ON public.messages(conversation_id, created_at);

-- RLS is enabled with owner-scoped policies. The source notes describe broader
-- MVP policies; these safer defaults require the auth.uid() mapping above.
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.prescriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.prescription_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.health_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.health_metrics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.health_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emergency_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY users_read_own ON public.users
    FOR SELECT TO authenticated USING (id = (SELECT auth.uid()));
CREATE POLICY users_create_own ON public.users
    FOR INSERT TO authenticated WITH CHECK (
        id = (SELECT auth.uid()) AND role = 'patient'
    );
CREATE POLICY users_update_own ON public.users
    FOR UPDATE TO authenticated
    USING (id = (SELECT auth.uid())) WITH CHECK (id = (SELECT auth.uid()));

-- Keep account role and external identity fields writable only by trusted
-- server-side code. Users can still edit ordinary profile fields.
REVOKE UPDATE ON public.users FROM anon, authenticated;
GRANT UPDATE (
    email, full_name, phone, avatar_url, date_of_birth, gender,
    medical_conditions, allergies, updated_at
) ON public.users TO authenticated;

CREATE POLICY doctors_read_own ON public.doctors
    FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY doctors_create_own ON public.doctors
    FOR INSERT TO authenticated WITH CHECK (
        user_id = (SELECT auth.uid())
        AND verification_status = 'pending_approval'
    );

CREATE POLICY prescriptions_read_participant ON public.prescriptions
    FOR SELECT TO authenticated USING (
        patient_id = (SELECT auth.uid()) OR EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = prescriptions.doctor_id AND d.user_id = (SELECT auth.uid())
        )
    );
CREATE POLICY prescriptions_create_as_doctor ON public.prescriptions
    FOR INSERT TO authenticated WITH CHECK (EXISTS (
        SELECT 1 FROM public.doctors d
        WHERE d.id = prescriptions.doctor_id AND d.user_id = (SELECT auth.uid())
    ));
CREATE POLICY prescriptions_update_as_doctor ON public.prescriptions
    FOR UPDATE TO authenticated
    USING (EXISTS (
        SELECT 1 FROM public.doctors d
        WHERE d.id = prescriptions.doctor_id AND d.user_id = (SELECT auth.uid())
    ))
    WITH CHECK (EXISTS (
        SELECT 1 FROM public.doctors d
        WHERE d.id = prescriptions.doctor_id AND d.user_id = (SELECT auth.uid())
    ));

CREATE POLICY prescription_items_read_participant ON public.prescription_items
    FOR SELECT TO authenticated USING (EXISTS (
        SELECT 1 FROM public.prescriptions p
        WHERE p.id = prescription_items.prescription_id
          AND (p.patient_id = (SELECT auth.uid()) OR EXISTS (
              SELECT 1 FROM public.doctors d
              WHERE d.id = p.doctor_id AND d.user_id = (SELECT auth.uid())
          ))
    ));
CREATE POLICY prescription_items_manage_as_doctor ON public.prescription_items
    FOR ALL TO authenticated
    USING (EXISTS (
        SELECT 1 FROM public.prescriptions p
        JOIN public.doctors d ON d.id = p.doctor_id
        WHERE p.id = prescription_items.prescription_id
          AND d.user_id = (SELECT auth.uid())
    ))
    WITH CHECK (EXISTS (
        SELECT 1 FROM public.prescriptions p
        JOIN public.doctors d ON d.id = p.doctor_id
        WHERE p.id = prescription_items.prescription_id
          AND d.user_id = (SELECT auth.uid())
    ));

CREATE POLICY medications_read_owner_or_prescriber ON public.medications
    FOR SELECT TO authenticated USING (
        user_id = (SELECT auth.uid()) OR EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = medications.prescribed_by AND d.user_id = (SELECT auth.uid())
        )
    );
CREATE POLICY medications_create_owner_or_doctor ON public.medications
    FOR INSERT TO authenticated WITH CHECK (
        (user_id = (SELECT auth.uid()) AND source = 'self' AND prescribed_by IS NULL)
        OR (source = 'doctor' AND EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = medications.prescribed_by
              AND d.user_id = (SELECT auth.uid())
        ))
    );
CREATE POLICY medications_update_owner ON public.medications
    FOR UPDATE TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));

CREATE POLICY appointments_read_participant ON public.appointments
    FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY appointments_create_owner ON public.appointments
    FOR INSERT TO authenticated WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY appointments_update_owner ON public.appointments
    FOR UPDATE TO authenticated
    USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));

CREATE POLICY health_goals_owner ON public.health_goals
    FOR ALL TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY health_metrics_owner ON public.health_metrics
    FOR ALL TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY health_records_owner ON public.health_records
    FOR ALL TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY emergency_profiles_owner ON public.emergency_profiles
    FOR ALL TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY notifications_owner ON public.notifications
    FOR ALL TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY conversations_owner ON public.conversations
    FOR ALL TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY messages_read_conversation ON public.messages
    FOR SELECT TO authenticated USING (EXISTS (
        SELECT 1 FROM public.conversations c
        WHERE c.id = messages.conversation_id AND c.user_id = (SELECT auth.uid())
    ));
CREATE POLICY messages_send_as_user ON public.messages
    FOR INSERT TO authenticated WITH CHECK (
        sender = 'user' AND EXISTS (
        SELECT 1 FROM public.conversations c
        WHERE c.id = messages.conversation_id AND c.user_id = (SELECT auth.uid())
        )
    );

-- Keep medical files private. Store each user's files under a folder named for
-- that user's UUID, for example: <auth.uid()>/reports/lab-results.pdf.
INSERT INTO storage.buckets (id, name, public)
VALUES ('health-records', 'health-records', false)
ON CONFLICT (id) DO UPDATE SET public = false;

CREATE POLICY health_records_files_read_own ON storage.objects
    FOR SELECT TO authenticated USING (
        bucket_id = 'health-records'
        AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    );
CREATE POLICY health_records_files_upload_own ON storage.objects
    FOR INSERT TO authenticated WITH CHECK (
        bucket_id = 'health-records'
        AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    );
CREATE POLICY health_records_files_update_own ON storage.objects
    FOR UPDATE TO authenticated
    USING (
        bucket_id = 'health-records'
        AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    )
    WITH CHECK (
        bucket_id = 'health-records'
        AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    );
CREATE POLICY health_records_files_delete_own ON storage.objects
    FOR DELETE TO authenticated USING (
        bucket_id = 'health-records'
        AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    );
