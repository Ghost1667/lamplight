-- 1. Allow 'tertiary' in subject bands
ALTER TABLE public.subjects DROP CONSTRAINT IF EXISTS subjects_bands_valid;
ALTER TABLE public.subjects
  ADD CONSTRAINT subjects_bands_valid
  CHECK (bands <@ array['primary','jss','sss','tertiary']::text[]);

-- 2. Allow 'tertiary' in topic bands
ALTER TABLE public.topics DROP CONSTRAINT IF EXISTS topics_class_valid;
ALTER TABLE public.topics
  ADD CONSTRAINT topics_class_valid CHECK (
    class IS NULL
    OR (band = 'primary' AND class IN ('Primary 1','Primary 2','Primary 3','Primary 4','Primary 5','Primary 6'))
    OR (band = 'jss'     AND class IN ('JSS 1','JSS 2','JSS 3'))
    OR (band = 'sss'     AND class IN ('SS 1','SS 2','SS 3'))
    OR (band = 'tertiary')
  );

-- 3. Flash cards table
CREATE TABLE IF NOT EXISTS public.flash_cards (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  topic_id    TEXT NOT NULL REFERENCES public.topics (id) ON DELETE CASCADE,
  front       TEXT NOT NULL,
  back        TEXT NOT NULL,
  sort        INT NOT NULL DEFAULT 99,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS flash_cards_topic_idx ON public.flash_cards (topic_id);

-- 4. RLS + policies for flash_cards
ALTER TABLE public.flash_cards ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "library readable" ON public.flash_cards;
CREATE POLICY "library readable" ON public.flash_cards
  FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "admins edit flash cards" ON public.flash_cards;
CREATE POLICY "admins edit flash cards" ON public.flash_cards
  FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

-- 5. Grants
GRANT SELECT ON public.flash_cards TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.flash_cards TO authenticated;