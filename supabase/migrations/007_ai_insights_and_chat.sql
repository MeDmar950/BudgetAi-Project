-- BudgetAI 007: AI Insights & Chat Messages (Read-Only Advisory Layer)
--
-- Security & Privacy Guardrails (ADR-003, UNRESOLVED DECISION 004):
--   1. The AI is strictly advisory and NEVER writes to accounts, transactions,
--      budgets, or recurring bills. No function mutates ledger rows.
--   2. Clients may READ their own insights and update ONLY the `status` column
--      (`new` | `accepted` | `dismissed`), enforced by column-level GRANT + RLS.
--      Insight creation happens server-side via an Edge Function using a
--      privileged key.
--   3. Clients may READ their own chat messages and INSERT only `role = 'user'`
--      messages. Assistant replies are inserted server-side only.
--   4. Composite FK `(insight_id, owner_id)` prevents cross-tenant references.

-- ---------------------------------------------------------------------------
-- 1. AI Insights
-- ---------------------------------------------------------------------------

CREATE TABLE public.ai_insights (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  period_start date,
  period_end date,
  insight_type text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(insight_type)) > 0),
  title text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(title)) > 0),
  message text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(message)) > 0),
  suggested_action text,
  actionable_category text,
  source_metrics jsonb NOT NULL DEFAULT '{}'::jsonb,
  status text NOT NULL DEFAULT 'new' CHECK (status IN ('new', 'accepted', 'dismissed')),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_ai_insights_id_owner UNIQUE (id, owner_id),
  CONSTRAINT chk_ai_insights_period_order CHECK (
    period_start IS NULL OR period_end IS NULL OR period_end >= period_start
  )
);

CREATE INDEX idx_ai_insights_owner_created
  ON public.ai_insights (owner_id, created_at DESC);

CREATE INDEX idx_ai_insights_owner_status
  ON public.ai_insights (owner_id, status);

CREATE TRIGGER trg_ai_insights_set_updated_at
  BEFORE UPDATE ON public.ai_insights
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_ai_insights_prevent_owner_change
  BEFORE UPDATE ON public.ai_insights
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

REVOKE ALL ON TABLE public.ai_insights FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.ai_insights TO authenticated;
-- Clients may only update `status` on their own insights.
GRANT UPDATE (status) ON TABLE public.ai_insights TO authenticated;

ALTER TABLE public.ai_insights ENABLE ROW LEVEL SECURITY;

CREATE POLICY "ai_insights_select_own"
  ON public.ai_insights
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "ai_insights_update_status_own"
  ON public.ai_insights
  FOR UPDATE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 2. AI Chat Messages
-- ---------------------------------------------------------------------------

CREATE TABLE public.ai_chat_messages (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('user', 'assistant')),
  text text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(text)) > 0),
  insight_id uuid,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT fk_ai_chat_messages_insight_owner
    FOREIGN KEY (insight_id, owner_id)
    REFERENCES public.ai_insights (id, owner_id)
    ON DELETE SET NULL (insight_id)
);

CREATE INDEX idx_ai_chat_messages_owner_created
  ON public.ai_chat_messages (owner_id, created_at ASC);

CREATE INDEX idx_ai_chat_messages_insight_id
  ON public.ai_chat_messages (insight_id, owner_id)
  WHERE insight_id IS NOT NULL;

REVOKE ALL ON TABLE public.ai_chat_messages FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT ON TABLE public.ai_chat_messages TO authenticated;

ALTER TABLE public.ai_chat_messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "ai_chat_messages_select_own"
  ON public.ai_chat_messages
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "ai_chat_messages_insert_user_own"
  ON public.ai_chat_messages
  FOR INSERT
  TO authenticated
  WITH CHECK (
    owner_id = (SELECT auth.uid())
    AND role = 'user'
  );
