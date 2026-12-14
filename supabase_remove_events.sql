-- ============================================================
-- HAPUS TABEL & DATA EVENT DARI SUPABASE (SCHEMA public)
-- Jalankan script ini di Supabase SQL Editor.
-- ============================================================

DROP TABLE IF EXISTS public.tb_app_events CASCADE;

-- Verifikasi tabel yang tersisa di schema public
SELECT tablename
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;
