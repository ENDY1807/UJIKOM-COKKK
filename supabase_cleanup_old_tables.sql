-- ============================================================
-- BERSIHKAN TABEL BEKAS PROJECT GAME DI SUPABASE (SCHEMA public)
-- Aman: Hanya menghapus tabel game lama, semua tabel Rasantara (tb_*) tetap utuh!
-- ============================================================

DROP TABLE IF EXISTS public.character_appearance CASCADE;
DROP TABLE IF EXISTS public.characters CASCADE;
DROP TABLE IF EXISTS public.currencies CASCADE;
DROP TABLE IF EXISTS public.invitation_attempts CASCADE;
DROP TABLE IF EXISTS public.messages CASCADE;
DROP TABLE IF EXISTS public.player_preferences CASCADE;
DROP TABLE IF EXISTS public.player_settings CASCADE;
DROP TABLE IF EXISTS public.player_status CASCADE;
DROP TABLE IF EXISTS public.profiles CASCADE;
DROP TABLE IF EXISTS public.world_invitations CASCADE;
DROP TABLE IF EXISTS public.world_members CASCADE;
DROP TABLE IF EXISTS public.worlds CASCADE;

-- Cek sisa tabel di schema public (seharusnya hanya menyisakan tabel tb_* Rasantara)
SELECT tablename
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;
