-- ============================================================
-- MIGRASI SUPABASE: IN-APP APK UPDATER (tb_app_releases)
-- ============================================================

CREATE TABLE IF NOT EXISTS tb_app_releases (
    id SERIAL PRIMARY KEY,
    version_name VARCHAR(30) NOT NULL,
    version_code INT NOT NULL CHECK (version_code > 0),
    apk_url TEXT NOT NULL,
    release_notes TEXT DEFAULT '',
    is_mandatory BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE tb_app_releases ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow all tb_app_releases" ON tb_app_releases;
CREATE POLICY "Allow all tb_app_releases" ON tb_app_releases FOR ALL USING (true) WITH CHECK (true);

GRANT ALL ON tb_app_releases TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
