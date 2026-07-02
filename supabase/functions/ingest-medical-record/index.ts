import {
  authenticate,
  chunkPages,
  error,
  extractTextWithOpenAI,
  json,
  serviceClient,
  sha256Hex,
  supportedMimeType,
} from "../_shared/records_ai.ts";

const MAX_FILE_BYTES = Number(Deno.env.get("MEDICAL_RECORD_MAX_BYTES") ?? 26_214_400);
const EXTRACTION_VERSION = Deno.env.get("MEDICAL_RECORD_EXTRACTION_VERSION") ?? "v1";
const EMBEDDING_MODEL = Deno.env.get("OPENAI_EMBEDDING_MODEL") ?? "text-embedding-3-small";

Deno.serve(async (req) => {
  const startedAt = Date.now();
  if (req.method !== "POST") return error(405, "method_not_allowed", "Use POST.");

  const auth = await authenticate(req);
  if ("error" in auth) return auth.error;

  let body: { record_id?: string };
  try {
    body = await req.json();
  } catch {
    return error(400, "invalid_json", "Request body is invalid.");
  }

  if (!body.record_id) return error(422, "record_id_required", "record_id is required.");

  const service = serviceClient();
  const recordID = body.record_id;

  const { data: record, error: recordError } = await auth.userClient
    .from("medical_records")
    .select("id, person_id, storage_path, mime_type, file_size_bytes, ingestion_status, checksum_sha256")
    .eq("id", recordID)
    .single();

  if (recordError || !record) return error(404, "record_not_found", "Record not found.");

  const { data: editable, error: editError } = await service
    .rpc("can_edit_person", { p_person_id: record.person_id, p_user_id: auth.user.id });
  if (editError || editable !== true) {
    return error(403, "not_authorised", "You do not have permission to process this record.");
  }

  const claim = await service
    .from("medical_record_ingestion_jobs")
    .update({
      status: "running",
      locked_at: new Date().toISOString(),
      started_at: new Date().toISOString(),
    })
    .eq("record_id", recordID)
    .in("status", ["queued", "failed"])
    .lte("next_attempt_at", new Date().toISOString())
    .select("id, attempt_count, maximum_attempts")
    .maybeSingle();

  if (claim.error) return error(500, "job_claim_failed", "Could not start processing.");
  if (!claim.data) return error(409, "already_processing", "This record is already processing.");

  await service
    .from("medical_record_ingestion_jobs")
    .update({ attempt_count: claim.data.attempt_count + 1 })
    .eq("id", claim.data.id);
  await audit(service, auth.user.id, record.person_id, "ingestion_started", recordID, {
    attempt_count: claim.data.attempt_count + 1,
  });

  try {
    await updateRecord(service, recordID, "extracting", 12);

    if (!supportedMimeType(record.mime_type)) {
      throw permanent("unsupported_type", "This file type is not supported.");
    }
    if ((record.file_size_bytes ?? 0) > MAX_FILE_BYTES) {
      throw permanent("file_too_large", "This file is larger than the upload limit.");
    }

    const download = await service.storage.from("medical-records").download(record.storage_path);
    if (download.error || !download.data) throw new Error("storage_download_failed");

    const bytes = new Uint8Array(await download.data.arrayBuffer());
    if (bytes.length > MAX_FILE_BYTES) throw permanent("file_too_large", "This file is larger than the upload limit.");

    const checksum = await sha256Hex(bytes);
    if (
      record.checksum_sha256 === checksum &&
      record.ingestion_status === "ready"
    ) {
      await completeJob(service, claim.data.id, recordID, startedAt);
      return json({ status: "ready", record_id: recordID, reused_existing_index: true });
    }

    await service.from("medical_record_pages").delete().eq("record_id", recordID);
    await service.from("medical_record_chunks").delete().eq("record_id", recordID);

    const pages = await extractTextWithOpenAI(bytes, record.mime_type ?? "application/octet-stream");
    const readablePages = pages.filter((page) => page.text.trim().length > 0);
    if (readablePages.length === 0) {
      throw permanent("empty_document", "We couldn't reliably read this document. You can still keep the original file, but questions may not work.");
    }

    await updateRecord(service, recordID, "chunking", 45, { checksum_sha256: checksum });

    const pageRows = readablePages.map((page) => ({
      record_id: recordID,
      person_id: record.person_id,
      page_number: page.page_number,
      extracted_text: page.text,
      extraction_confidence: page.confidence,
      extraction_method: page.method,
      metadata: {},
    }));
    const pageInsert = await service.from("medical_record_pages").upsert(pageRows, { onConflict: "record_id,page_number" });
    if (pageInsert.error) throw pageInsert.error;

    const chunks = chunkPages(readablePages.map((page) => ({
      page_number: page.page_number,
      extracted_text: page.text,
    })));

    await updateRecord(service, recordID, "embedding", 68);
    const embeddings = await import("../_shared/records_ai.ts").then((module) =>
      module.embedTexts(chunks.map((chunk) => chunk.content))
    );

    const chunkRows = [];
    for (let index = 0; index < chunks.length; index += 1) {
      const chunk = chunks[index];
      chunkRows.push({
        record_id: recordID,
        person_id: record.person_id,
        page_start: chunk.page_start,
        page_end: chunk.page_end,
        chunk_index: chunk.chunk_index,
        content: chunk.content,
        token_count: chunk.token_count,
        content_hash: await sha256Hex(new TextEncoder().encode(chunk.content_hash_input)),
        metadata: { extraction_version: EXTRACTION_VERSION },
        embedding: embeddings[index],
      });
    }

    if (chunkRows.length > 0) {
      const chunkInsert = await service.from("medical_record_chunks").upsert(chunkRows, { onConflict: "record_id,chunk_index" });
      if (chunkInsert.error) throw chunkInsert.error;
    }

    const extractedChars = readablePages.reduce((sum, page) => sum + page.text.length, 0);
    await service.from("medical_records").update({
      ingestion_status: "ready",
      ingestion_progress: 100,
      ingestion_error_code: null,
      ingestion_error_message: null,
      checksum_sha256: checksum,
      page_count: readablePages.length,
      extracted_character_count: extractedChars,
      extraction_method: "server_openai_extraction",
      extraction_version: EXTRACTION_VERSION,
      embedding_model: EMBEDDING_MODEL,
      indexed_at: new Date().toISOString(),
      processing_completed_at: new Date().toISOString(),
    }).eq("id", recordID);

    await completeJob(service, claim.data.id, recordID, startedAt);
    return json({ status: "ready", record_id: recordID, page_count: readablePages.length, chunk_count: chunkRows.length });
  } catch (caught) {
    const failure = normaliseFailure(caught);
    await service.from("medical_records").update({
      ingestion_status: "failed",
      ingestion_progress: 0,
      ingestion_error_code: failure.code,
      ingestion_error_message: failure.message,
      processing_completed_at: new Date().toISOString(),
    }).eq("id", recordID);
    await service.from("medical_record_ingestion_jobs").update({
      status: "failed",
      completed_at: new Date().toISOString(),
      error_code: failure.code,
    }).eq("id", claim.data.id);
    await audit(service, auth.user.id, record.person_id, "ingestion_failed", recordID, { error_code: failure.code });
    return error(failure.httpStatus, failure.code, failure.message);
  }
});

async function updateRecord(service: any, recordID: string, status: string, progress: number, extra: Record<string, unknown> = {}) {
  await service.from("medical_records").update({
    ingestion_status: status,
    ingestion_progress: progress,
    processing_started_at: new Date().toISOString(),
    ...extra,
  }).eq("id", recordID);
}

async function completeJob(service: any, jobID: string, recordID: string, startedAt: number) {
  await service.from("medical_record_ingestion_jobs").update({
    status: "completed",
    completed_at: new Date().toISOString(),
  }).eq("id", jobID);
  await service.from("audit_events").insert({
    action: "ingestion_completed",
    entity_type: "medical_record",
    entity_id: recordID,
    metadata: { duration_ms: Date.now() - startedAt },
  });
}

async function audit(service: any, actorID: string, personID: string, action: string, recordID: string, metadata: Record<string, unknown>) {
  await service.from("audit_events").insert({
    actor_user_id: actorID,
    person_id: personID,
    action,
    entity_type: "medical_record",
    entity_id: recordID,
    metadata,
  });
}

function permanent(code: string, message: string) {
  return Object.assign(new Error(message), { code, httpStatus: 422 });
}

function normaliseFailure(caught: unknown) {
  const errorObject = caught as { code?: string; httpStatus?: number; message?: string };
  return {
    code: errorObject.code ?? "processing_failed",
    httpStatus: errorObject.httpStatus ?? 500,
    message: errorObject.code ? (errorObject.message ?? "We couldn't process this document.") : "We couldn't process this document. Please try again.",
  };
}
