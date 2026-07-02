# Secrets And API Keys

Do not put server secrets in the iPhone app.

## iOS app

The iOS app may use only:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

For local Xcode runs, set these in one of two ways:

1. Xcode: `Product > Scheme > Edit Scheme > Run > Arguments > Environment Variables`
2. Copy `ios/Circle/Config/Supabase.xcconfig.example` to `ios/Circle/Config/Supabase.xcconfig` and keep it local

The current Swift loader reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` from the runtime process environment.

## Supabase Edge Functions

These belong only in Supabase function secrets or a local uncommitted env file:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `OPENAI_API_KEY`

Optional:

- `OPENAI_EMBEDDING_MODEL`
- `OPENAI_OCR_MODEL`
- `OPENAI_RAG_MODEL`
- `MEDICAL_RECORD_MAX_BYTES`
- `MEDICAL_RECORD_EXTRACTION_VERSION`
- `MEDICAL_RAG_MAX_QUESTION_LENGTH`
- `MEDICAL_RAG_MATCH_COUNT`
- `MEDICAL_RAG_MIN_SIMILARITY`
- `MEDICAL_RECORD_SIGNED_URL_TTL_SECONDS`

Use:

```sh
cp .env.example .env.local
```

Then fill in `.env.local`. It is ignored by git.

Deploy secrets with:

```sh
supabase secrets set --env-file .env.local
```

Serve functions locally with:

```sh
supabase functions serve --env-file .env.local
```

## Never Commit

Never commit:

- `.env`
- `.env.local`
- real `*.xcconfig` files
- Supabase service-role key
- OpenAI API key
