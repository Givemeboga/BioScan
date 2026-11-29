-- Schema applicatif + search_path par defaut (le backend utilise bioscan.*)
CREATE SCHEMA IF NOT EXISTS bioscan;
DO $$ BEGIN
  EXECUTE format('ALTER DATABASE %I SET search_path TO bioscan, public', current_database());
END $$;