import {
  authenticate,
  error,
  json,
  serviceClient,
} from "../_shared/records_ai.ts";

const SIGNED_URL_TTL_SECONDS = Number(Deno.env.get("MEDICAL_RECORD_SIGNED_URL_TTL_SECONDS") ?? 300);

Deno.serve(async (req) => {
  if (req.method !== "POST") return error(405, "method_not_allowed", "Use POST.");

  const auth = await authenticate(req);
  if ("error" in auth) return auth.error;

  let body: {
    action?: "signed_url" | "delete";
    record_id?: string;
    page_number?: number | null;
  };

  try {
    body = await req.json();
  } catch {
    return error(400, "invalid_json", "Request body is invalid.");
  }

  if (!body.record_id) return error(422, "record_id_required", "record_id is required.");
  if (body.action !== "signed_url" && body.action !== "delete") {
    return error(422, "action_required", "A supported action is required.");
  }

  const service = serviceClient();
  const { data: record, error: recordError } = await service
    .from("medical_records")
    .select("id, person_id, storage_path, title, deleted_at")
    .eq("id", body.record_id)
    .maybeSingle();

  if (recordError) return error(500, "record_lookup_failed", "Could not load record.");
  if (!record || record.deleted_at) return error(404, "record_not_found", "This source is no longer available.");

  if (body.action === "signed_url") {
    const access = await service.rpc("can_access_medical_records", {
      p_person_id: record.person_id,
      p_user_id: auth.user.id,
    });
    if (access.error || access.data !== true) {
      return error(403, "not_authorised", "You do not have access to this record.");
    }

    const signed = await service.storage
      .from("medical-records")
      .createSignedUrl(record.storage_path, SIGNED_URL_TTL_SECONDS);
    if (signed.error || !signed.data?.signedUrl) {
      return error(500, "signed_url_failed", "Could not open this record.");
    }

    await audit(service, auth.user.id, record.person_id, "signed_url_issued", record.id, {
      page_number: body.page_number ?? null,
      expires_in_seconds: SIGNED_URL_TTL_SECONDS,
    });

    return json({
      signed_url: signed.data.signedUrl,
      expires_in_seconds: SIGNED_URL_TTL_SECONDS,
      page_number: body.page_number ?? null,
    });
  }

  const editable = await service.rpc("can_edit_person", {
    p_person_id: record.person_id,
    p_user_id: auth.user.id,
  });
  if (editable.error || editable.data !== true) {
    return error(403, "not_authorised", "You do not have permission to delete this record.");
  }

  await service.from("medical_records")
    .update({ ingestion_status: "deleting", deleted_at: new Date().toISOString() })
    .eq("id", record.id);

  const removal = await service.storage.from("medical-records").remove([record.storage_path]);
  if (removal.error) {
    return error(500, "storage_delete_failed", "Could not delete the stored file.");
  }

  await audit(service, auth.user.id, record.person_id, "record_deleted", record.id, {});
  const deleted = await service.from("medical_records").delete().eq("id", record.id);
  if (deleted.error) {
    return error(500, "record_delete_failed", "Could not delete record metadata.");
  }

  return json({ status: "deleted", record_id: record.id });
});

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
