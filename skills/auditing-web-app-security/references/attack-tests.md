# Attack tests (Phase 3)

These tests send requests the way an attacker would, to confirm that holes are really closed.

## Before running anything

1. **Target:** only `localhost` or a staging URL the user names. Never production: these tests create, change and delete data and can slow the server down.
2. **Approval:** list the tests you plan to run and the target, and wait for the user's yes.
3. **Test accounts:** two normal users (A and B) and, if the app has roles, one admin - created for testing, on the test environment. Use test values from the project's seed or example files; never ask for real passwords.
4. **No load testing.** The concurrency test sends a small burst (about 10-20 requests) to check one race condition. It is not a stress test.

## Test matrix

| # | Test | How | Safe response |
|---|---|---|---|
| T1 | Another user's data (IDOR) | As user A, read, change and delete B's records by changing the id | `403` or `404`, B's data unchanged |
| T2 | No login | Call protected routes with no cookie or token | `401` |
| T3 | Forged or expired token | Change the token's payload, use an expired token, use `alg: none` | `401` |
| T4 | Normal user on admin routes | As user A, call admin routes and server actions | `403` |
| T5 | Fields the user should not set | Send `role: "admin"`, `price: 0.01`, `ownerId` of B, `isVerified: true` | Field ignored or `400`; nothing changes |
| T6 | Cross-site request | Send a state-changing request with `Origin: https://evil.example` and `Sec-Fetch-Site: cross-site` | Rejected |
| T7 | Race condition | Redeem one coupon or spend one balance with ~10 parallel requests | Exactly one succeeds |
| T8 | Bad input | Very long strings, wrong types, `null`, nested objects where a string is expected, a body over the size limit | `400` or `413`; no stack trace; server keeps running |
| T9 | Rate limits | Repeat login with a wrong password past the limit | `429` with `Retry-After` |
| T10 | Uploads | A `.php`/`.html`/`.svg` file renamed to `.jpg`; a file name with `../` | Rejected or stored under a random name, never executed |
| T11 | Does this account exist? | Log in, sign up and reset with a registered and an unregistered test address; compare the text, the status code and the time over about 10 tries each | No difference that tells them apart |
| T12 | Impossible order | Order with quantity `-1`, `0` and a huge number; apply the same coupon twice | `400`; the total never drops below what the rules allow |
| T13 | Skip the payment | Create an order, then open the success page or call the "complete" route without paying; reuse one test payment for a second order | Order stays unpaid |
| T14 | Skip or repeat a step | Call the last step of a flow first, then call it twice | Rejected; the effect happens once |
| T15 | One-time codes | Use a code twice, after it expires, after a resend, and after too many wrong tries | Rejected every time |

For payments, use only the provider's test mode and its published test cards.

Skip tests that do not apply and say why.

## Reporting a test

```markdown
### T1 Another user's data - FAILED (Critical)
- **Request:** `GET /api/documents/<B's document id>` as user A
- **Response:** `200 OK` with B's document
- **Cause:** `app/api/documents/[id]/route.ts:18` does not check the owner
- **Fix:** see AC2
```

For passing tests, one line each: test, request, response.
