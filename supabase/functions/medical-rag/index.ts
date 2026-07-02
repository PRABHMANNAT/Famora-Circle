import {
  answerWithOpenAI,
  authenticate,
  embedTexts,
  error,
  json,
  MedicalRAGResponse,
  serviceClient,
} from "../_shared/records_ai.ts";

const MAX_QUESTION_LENGTH = Number(Deno.env.get("MEDICAL_RAG_MAX_QUESTION_LENGTH") ?? 900);
const DEFAULT_MATCH_COUNT = Number(Deno.env.get("MEDICAL_RAG_MATCH_COUNT") ?? 12);
const MIN_SIMILARITY = Number(Deno.env.get("MEDICAL_RAG_MIN_SIMILARITY") ?? 0.20);

Deno.serve(async (req) => {
  if (req.method !== "POST") return error(405, "method_not_allowed", "Use POST.");

  const auth = await authenticate(req);
  if ("error" in auth) return auth.error;

  let body: {
    person_id?: string;
    question?: string;
    record_ids?: string[];
    thread_id?: string;
    scope?: "all_records" | "selected_records" | "latest_record";
    timezone?: string;
  };

  try {
    body = await req.json();
  } catch {
    return error(400, "invalid_json", "Request body is invalid.");
  }

  const question = body.question?.trim() ?? "";
  if (!body.person_id) return error(422, "person_id_required", "person_id is required.");
  if (!question) return error(422, "question_required", "Enter a question about your records.");
  if (question.length > MAX_QUESTION_LENGTH) return error(413, "question_too_long", "Please ask a shorter question.");

  const service = serviceClient();

  const access = await service.rpc("can_access_medical_records", {
    p_person_id: body.person_id,
    p_user_id: auth.user.id,
  });
  if (access.error || access.data !== true) {
    return error(403, "not_authorised", "You do not have access to these records.");
  }

  const recordIDs = body.record_ids?.length ? body.record_ids : null;
  if (recordIDs) {
    const { data: records, error: recordsError } = await service
      .from("medical_records")
      .select("id")
      .eq("person_id", body.person_id)
      .is("deleted_at", null)
      .in("id", recordIDs);
    if (recordsError) return error(500, "record_check_failed", "Could not verify record access.");
    if ((records ?? []).length !== recordIDs.length) {
      return error(403, "record_not_authorised", "One or more selected records are not available.");
    }
  }

  const [embedding] = await embedTexts([question]);
  const { data: chunks, error: matchError } = await service.rpc("match_medical_record_chunks", {
    p_person_id: body.person_id,
    p_query_embedding: embedding,
    p_query_text: question,
    p_record_ids: recordIDs,
    p_match_count: DEFAULT_MATCH_COUNT,
    p_min_similarity: MIN_SIMILARITY,
  });

  if (matchError) {
    return error(matchError.code === "42501" ? 403 : 500, "retrieval_failed", "Could not search records.");
  }

  const deduped = dedupeChunks(chunks ?? []).slice(0, 8);
  if (deduped.length === 0) {
    const response: MedicalRAGResponse = {
      answer: "I couldn't find that in the uploaded records.",
      answer_status: "not_found",
      citations: [],
      limitations: ["No sufficiently relevant indexed record excerpts were found."],
      follow_up_questions: ["Try asking about a specific report title or date."],
      suggested_actions: [{ type: "none", label: "No source found", record_id: null, page_number: null }],
    };
    await audit(service, auth.user.id, body.person_id, "rag_query_performed", null, {
      chunks_retrieved: 0,
      result_status: "not_found",
    });
    return json(response);
  }

  const sources = deduped.map((chunk: any, index: number) => ({
    source_id: chunk.source_id ?? `S${index + 1}`,
    record_id: chunk.record_id,
    record_title: chunk.record_title,
    document_date: chunk.document_date,
    document_type: chunk.document_type,
    page_start: chunk.page_start,
    page_end: chunk.page_end,
    content: chunk.content,
  }));

  try {
    const response = await answerWithOpenAI(question, sources);
    await audit(service, auth.user.id, body.person_id, "rag_query_performed", null, {
      chunks_retrieved: sources.length,
      result_status: response.answer_status,
      scope: body.scope ?? "all_records",
    });
    return json(response);
  } catch {
    return error(500, "answer_generation_failed", "Could not answer from records right now.");
  }
});

function dedupeChunks(chunks: any[]) {
  const seen = new Set<string>();
  const output = [];
  for (const chunk of chunks) {
    const key = `${chunk.record_id}:${String(chunk.content).slice(0, 160)}`;
    if (seen.has(key)) continue;
    seen.add(key);
    output.push(chunk);
  }
  return output;
}

async function audit(service: any, actorID: string, personID: string, action: string, recordID: string | null, metadata: Record<string, unknown>) {
  await service.from("audit_events").insert({
    actor_user_id: actorID,
    person_id: personID,
    action,
    entity_type: recordID ? "medical_record" : "medical_record_query",
    entity_id: recordID,
    metadata,
  });
}
