-- ============================================================
-- MIGRASI SUPABASE: EVENT TEMA, DISKON EVENT & IN-APP UPDATE
-- Jalankan script ini di Supabase SQL Editor tanpa menghapus data lama.
-- ============================================================

-- 1. Tabel Event & Tema Dinamis (Dikelola Admin & Owner)
CREATE TABLE IF NOT EXISTS tb_app_events (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    theme_key VARCHAR(40) NOT NULL DEFAULT 'default',
    primary_color_hex VARCHAR(16) NOT NULL DEFAULT '#EA580C',
    accent_color_hex VARCHAR(16) NOT NULL DEFAULT '#C2410C',
    banner_title VARCHAR(150) NOT NULL DEFAULT '',
    banner_subtitle VARCHAR(300) NOT NULL DEFAULT '',
    logo_data TEXT DEFAULT NULL,
    discount_type VARCHAR(20) NOT NULL DEFAULT 'percent', -- 'percent' | 'fixed'
    discount_value INT NOT NULL DEFAULT 0 CHECK (discount_value >= 0),
    min_order INT NOT NULL DEFAULT 0 CHECK (min_order >= 0),
    start_date TIMESTAMP WITH TIME ZONE DEFAULT NULL,
    end_date TIMESTAMP WITH TIME ZONE DEFAULT NULL,
    is_active BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Seed preset event awal (Natal, Ramadhan, Tahun Baru, Kemerdekaan, Default)
INSERT INTO tb_app_events (id, name, theme_key, primary_color_hex, accent_color_hex, banner_title, banner_subtitle, discount_type, discount_value, min_order, is_active) VALUES
('default', 'Normal (Default Rasantara)', 'default', '#EA580C', '#C2410C', 'Rasantara Restoran', 'Cita rasa Nusantara terbaik setiap hari', 'percent', 0, 0, FALSE),
('natal', 'Natal & Akhir Tahun', 'natal', '#B91C1C', '#15803D', 'Selamat Natal & Tahun Baru', 'Rayakan kehangatan Natal bersama hidangan spesial Rasantara', 'percent', 15, 50000, FALSE),
('ramadhan', 'Ramadhan Berkah', 'ramadhan', '#15803D', '#D97706', 'Marhaban Ya Ramadhan', 'Promo spesial berbuka puasa & sahur bersama keluarga', 'percent', 15, 50000, FALSE),
('tahun_baru', 'Tahun Baru', 'tahun_baru', '#1D4ED8', '#D97706', 'Selamat Tahun Baru', 'Awali tahun baru dengan sajian spesial & promo meriah', 'percent', 10, 0, FALSE),
('kemerdekaan', 'HUT Kemerdekaan RI', 'kemerdekaan', '#DC2626', '#991B1B', 'Dirgahayu Republik Indonesia', 'Semarak kemerdekaan dengan diskon kuliner Nusantara', 'percent', 17, 45000, FALSE)
ON CONFLICT (id) DO NOTHING;

-- 2. Tabel Rilis Aplikasi Mobile (In-App APK Updater)
CREATE TABLE IF NOT EXISTS tb_app_releases (
    id SERIAL PRIMARY KEY,
    version_name VARCHAR(30) NOT NULL,
    version_code INT NOT NULL CHECK (version_code > 0),
    apk_url TEXT NOT NULL,
    release_notes TEXT DEFAULT '',
    is_mandatory BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- RLS & Grants
ALTER TABLE tb_app_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE tb_app_releases ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow all tb_app_events" ON tb_app_events;
CREATE POLICY "Allow all tb_app_events" ON tb_app_events FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow all tb_app_releases" ON tb_app_releases;
CREATE POLICY "Allow all tb_app_releases" ON tb_app_releases FOR ALL USING (true) WITH CHECK (true);

GRANT ALL ON tb_app_events TO anon, authenticated, service_role;
GRANT ALL ON tb_app_releases TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
