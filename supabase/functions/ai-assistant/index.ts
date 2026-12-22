// BudgetAI Edge Function Interface Stub: ai-assistant
//
// STATUS: Interface only — pending UNRESOLVED DECISION 004 (AI Provider &
// Privacy Review under Egyptian PDPL).
//
// Security Contract:
//   1. Caller authenticates with a Supabase user JWT in `Authorization`.
//   2. This function reads ONLY grounded aggregates (e.g. `cash_flow_summary`,
//      `budget_progress`) scoped to the authenticated user — never raw PII
//      (names, national IDs, account numbers) or secrets.
//   3. LLM provider API keys live exclusively in Edge Function secrets
//      (e.g. `AI_PROVIDER_API_KEY`) — NEVER in the Flutter client.
//   4. Generated `ai_insights` and `role = 'assistant'` rows in
//      `ai_chat_messages` are written server-side with the service-role key.
//   5. The AI NEVER writes to `accounts`, `transactions`, `budgets`, or
//      `recurring_bills`.

export interface AiAssistantRequest {
  /** Optional user chat prompt (stored as role = 'user' before calling). */
  prompt?: string;
  /** Mode: generate grounded period insights or answer a chat message. */
  mode: "insights" | "chat";
  /** Inclusive ISO date YYYY-MM-DD for grounded ledger metrics. */
  periodStart?: string;
  /** Inclusive ISO date YYYY-MM-DD for grounded ledger metrics. */
  periodEnd?: string;
  /** Preferred response locale ('ar' or 'en'). */
  locale?: "ar" | "en";
}

export interface AiInsightPayload {
  id: string;
  insightType: string;
  title: string;
  message: string;
  suggestedAction: string | null;
  actionableCategory: string | null;
  sourceMetrics: Record<string, unknown>;
  status: "new" | "accepted" | "dismissed";
  createdAt: string;
}

export interface AiAssistantResponse {
  reply?: {
    id: string;
    role: "assistant";
    text: string;
    insightId: string | null;
    createdAt: string;
  };
  insights?: AiInsightPayload[];
}

export interface AiAssistantError {
  code: "not_implemented" | "unauthorized" | "invalid_request" | "provider_error";
  message: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") {
    return new Response(
      JSON.stringify({
        code: "invalid_request",
        message: "Only POST is supported.",
      } satisfies AiAssistantError),
      { status: 405, headers: { "content-type": "application/json" } },
    );
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return new Response(
      JSON.stringify({
        code: "unauthorized",
        message: "Missing bearer token.",
      } satisfies AiAssistantError),
      { status: 401, headers: { "content-type": "application/json" } },
    );
  }

  // Provider integration intentionally deferred until DECISION 004 is resolved.
  return new Response(
    JSON.stringify({
      code: "not_implemented",
      message: "AI assistant provider is not configured yet (see DECISION 004).",
    } satisfies AiAssistantError),
    { status: 501, headers: { "content-type": "application/json" } },
  );
});
