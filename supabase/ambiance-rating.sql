-- ============================================================
-- Guesto — Note « Ambiance » dans les avis clients
-- ------------------------------------------------------------
-- L'écran de notation propose désormais trois notes : Restaurant (globale),
-- Service et Ambiance. La cible `ambiance` s'ajoute à l'enum `rating_target`.
--
-- La moyenne du restaurant (restaurant_summary) ne compte QUE les notes
-- target='restaurant' — l'ambiance ne la dilue pas.
--
-- L'app est défensive : tant que ce patch n'est pas exécuté, la note
-- d'ambiance est simplement ignorée à l'enregistrement (aucune erreur client).
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

alter type rating_target add value if not exists 'ambiance';
