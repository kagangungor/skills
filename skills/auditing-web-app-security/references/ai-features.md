# AI features (AI1-AI4)

Applies when the app sends user content to an LLM or lets an LLM act. Based on the OWASP Top 10 for LLM Applications 2025.

## AI1 Prompt injection and tool permissions

Any text the model reads (user messages, web pages, uploaded files, emails, database rows) can contain instructions. Prompts cannot fully prevent this, so the defense is limiting what the model can do.

- Trusted instructions and untrusted text stay apart: user text, files and web pages go in a separate message or a clearly marked data block, never pasted into the system prompt. This lowers the risk but stops nothing by itself, so the points below still have to hold.
- The model's tools act with the **current user's** permissions, checked on the server, never with an admin or service-role key.
- Actions that send, pay, delete or publish need the user's confirmation outside the model.
- The model cannot reach internal URLs or other users' data through a tool (see AC2, AC5).

## AI2 Model output handling

Treat model output like user input:
- Render it as text or sanitized Markdown, never as raw HTML (IN3).
- Never pass it into SQL, shell commands, `eval`, file paths or redirects without the same checks as user input.
- Validate structured output (JSON) with a schema before using it.

## AI3 Secrets in prompts

- No API keys, internal URLs or other users' data in the system prompt: assume users can make the model reveal it.
- Retrieval (RAG) returns only documents the current user is allowed to see; filter by user or tenant in the query, not in the prompt.

## AI4 Unbounded cost

- A maximum input length and `max_tokens` on every call.
- Per-user rate limits and a daily cap (OP1, OP2).
- Anonymous users cannot trigger expensive calls without a limit (or a CAPTCHA).
- The API key is server-only (SC1), and the provider account has a spending limit.
