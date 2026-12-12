# Implementation Plan: Personal Productivity — Full Google CRUD + Embedded Chat (Portal 1)

**Intent (re-confirmed via interview-me, 2026-12-11 — supersedes the previous read-only digest plan):**
- **Outcome:** Operate Gmail, Calendar, and Drive from one inbox-first portal — browse/search/read/write everything — plus an always-visible embedded chat that answers “what do I have to do today?”, “is there any important mail?”, “draft a reply”, etc.
- **User:** Sajedul Islam Rakib (single-user, local macOS desktop app).
- **Success:** I can live in Portal 1: triage important mail, read/open messages, compose/draft and (only after my tap) send, manage events, and manage Drive files — with chat doing the asking/drafting. No tab-hopping to Gmail/Calendar/Drive for daily work.
- **Hard gate:** **Permission is required before sending any mail — and only before sending.** Calendar creates/edits/deletes and Drive/Gmail non-send actions act immediately once invoked (still behind explicit UI actions, never silent background writes).
- **Constraints:** Secrets stay in 0600 stores, never logged, never `.env`; Keep is dropped (no public API); Notion remains via MCP preset; failures must surface honestly (no fake success).
- **Out of scope:** Google Keep; auto-sending email; team/multi-user sharing; rebuilding separate Gmail/Calendar/Drive tab apps (inbox-first + inline actions instead).

## Verified Starting Point (code-audited, extend — do not rebuild)

**Backend — `src/routes/integrations.routes.ts` (Company repo):**
- Config CRUD (0600, secret never echoed), PKCE start/callback with stored verifier, token refresh (`validAccessToken()`), shared `googleGetJson()` fetch helper (~10s timeouts).
- Read paths already live: `GET /api/integrations/google/digest` (Gmail unread+subjects, Calendar next 3, Drive recent 5), `GET .../google/triage` (rules: starred/client-domain/keywords, parallel metadata fetches, snippet-only).
- Write paths already partially live: `POST .../google/mail/draft` (prompt scaffold), `POST .../google/mail/send` and `POST .../google/calendar/events` (create only), both protected by `requireConfirmed(body, action)` → 403 without `confirmed:true`.
- Scopes today: reads `gmail.readonly`, `calendar.readonly`, `drive.metadata.readonly`; optional writes `gmail.send`, `calendar.events` via `includeWriteScopes` on oauth/start. **Full CRUD needs a scope upgrade (Phase 0).**

**Flutter — `lib/features/productivity/`:**
- `ProductivityController`: probe → `saveCredentialsAndConnect` → loopback `HttpServer` sign-in (`GoogleOAuthService`) → `refreshDigest()` (progressive: digest first, `_attachTriage` after) → `draftReply()` → `sendApprovedReply()` / `createApprovedEvent()`.
- `GoogleWorkspaceRepository` (Dio, `Either<Failure,T>`): `fetchDigest`/`fetchTriage` (30s `interactiveReceiveTimeout` per-request), `draftReplyPrompt`, `sendMail`, `createCalendarEvent`; endpoint constants centralized in `ApiEndpoints` (`googleDigest`, `googleTriage`, `googleMailDraft`, `googleMailSend`, `googleCalendarEvents`).
- `ProductivityScreen._connectedBody`: “Good morning” brief + quick-action chips (`brief`/`prep`/`summarize` → currently dispatch prompts to the **main shell chat**, see gap below) + `_triageSection` + digest sections + Refresh/Disconnect.
- `MailApprovalCard`: editable To/Subject/Body, Confirm fires once, Reject = zero network calls; copy: “Nothing is sent until you tap Confirm & send.”
- MCP hub exists (add-server form, stdio/HTTP/SSE). No Notion code yet — greenfield preset. Live smoke (2026-12-11): digest 200 in ~1.1s, triage 200 in ~1.5s with real account.

## Decisions Locked

1. **Shape:** Inbox-first + inline actions (not separate Mail/Calendar/Drive tabs). Today brief stays the landing surface; every item gains full actions in place.
2. **Chat:** Embed an always-visible Portal 1 chat (own session/context) instead of routing prompts to the main shell chat. Main shell chat remains for coding.
3. **Permission gate:** Only **mail send** requires tap-to-confirm (existing `MailApprovalCard` + backend `confirmed:true` rule, unchanged). Calendar event create/edit/delete and Drive create/rename/delete/trash execute on invocation.
4. **Scopes:** One-time upgrade to full scopes, reusing the existing loopback re-auth: `https://www.googleapis.com/auth/gmail.modify`, `https://www.googleapis.com/auth/calendar`, `https://www.googleapis.com/auth/drive` (supersedes `drive.metadata.readonly`; keep `gmail.readonly`/`calendar.readonly` out once modify/calendar granted). Drive `drive.file` alone is rejected — it only sees app-created files and would break rename/delete of existing files.
5. **Important mail:** Keep deterministic rules first (starred, client domains, keywords — user-editable); chat/model ranks within rules, never replaces them silently.
6. **Notion:** MCP preset in the existing hub (Option A retained). User pastes integration token once and shares the target page/database; “note this” works mid-chat via agent tools.
7. **Data safety:** Snippets/metadata for lists/triage; full message bodies only when the user opens a message. No silent background polling/writes in V1.

## Phases (vertical slices, in order)

### Phase 0 — Scope upgrade + re-consent (blocking prerequisite)
- Backend: extend `GOOGLE_WRITE_SCOPES` (or rename to full scopes) with `gmail.modify`, `calendar`, `drive`; keep `includeWriteScopes` contract; preserve refresh token on re-auth (incremental auth).
- Flutter: `startAuth(includeWriteScopes: true)` already supported — add an in-portal “Upgrade permissions” action shown when a write action is first invoked (explain why in one line), reusing `allocateRedirectUri → signIn → completeAuth`.
- **Acceptance:** one re-consent grants full scopes; existing digest/triage still work post-upgrade; no duplicate consent per action afterwards.
- **Verify:** live re-auth with real account; `/api/integrations` still reports connected; digest/triage smoke green.

### Phase 1 — Gmail CRUD (backend + inline UI)
- Backend (new routes beside existing ones, same `validAccessToken`/`googleGetJson`/`HttpError` patterns): list/search (`GET .../google/mail?q=&label=&maxResults=&pageToken=`), get message full (`GET .../google/mail/:id?format=full` → subject/from/to/date/body text), modify labels (`POST .../google/mail/:id/modify` add/remove labelIds — covers star/unstar, archive=remove INBOX, mark read/unread), trash (`POST .../google/mail/:id/trash`), compose-new shares the existing send path (Phase 3 gate unchanged).
- Flutter: triage/other rows gain actions — open (detail view/expand with full body), star toggle, archive, trash, search box over inbox; “New mail” composer opening the same `MailApprovalCard` in compose mode (To/Subject/Body empty, send still gated).
- **Acceptance:** search returns real results; open shows full body; star/archive/trash persist (verified live); compose→Confirm sends once.
- **Verify:** backend typecheck; widget tests for row actions/search states; manual live round-trip (star+archive one real message, unarchive).

### Phase 2 — Calendar CRUD (backend + inline UI)
- Backend: list range (`GET .../google/calendar/events?timeMin=&timeMax=&q=`), get one (`GET .../google/calendar/events/:id`), create (existing POST — **remove `requireConfirmed` for calendar only** per Decision 3; keep it for mail send), update (`PATCH .../google/calendar/events/:id`), delete (`DELETE .../google/calendar/events/:id`).
- Flutter: upcoming-events digest section becomes actionable — tap event → detail/edit form (summary, start/end, description, attendees); “New event” inline form → create immediately on save; delete from detail. No approval card for calendar.
- **Acceptance:** create/edit/delete round-trip live; edits reflect in next digest fetch; invalid times surface honest errors.
- **Verify:** typecheck; widget tests for event form states; manual: create→edit→delete a test event.

### Phase 3 — Drive CRUD (backend + inline UI)
- Backend: list/search (`GET .../google/drive/files?q=&pageToken=&orderBy=` with name/mimeType/modifiedTime/size/webViewLink), create folder (`POST .../google/drive/files` with `application/vnd.google-apps.folder`), rename (`PATCH .../google/drive/files/:id` name), trash (`DELETE .../google/drive/files/:id` → trashed), upload (`POST .../google/drive/files/upload` multipart `media` + metadata; keep to ≤25MB in V1, honest error above), download link passthrough (return `webViewLink`/export link; no binary proxy in V1).
- Flutter: recent-files section gains search + per-file actions (open in browser, rename inline, trash); “New folder” + “Upload file” (file picker) buttons.
- **Acceptance:** rename/trash/upload round-trip live; app-created and pre-existing files both manageable (proves `drive` scope, not `drive.file`).
- **Verify:** typecheck; widget tests for file-row actions; manual: rename+trash a test file, upload a small txt.

### Phase 4 — Embedded portal chat (always-visible)
- Flutter: add portal chat pane to `_connectedBody` layout (right column on wide windows, below brief on narrow): reuse chat streaming primitives (`ChatController.sendPrompt` pattern) but with a **portal-scoped session** and Google context system prompt (today’s digest + triage summary injected as context). Quick-action chips (`brief`/`prep`/`summarize`) now target this embedded chat instead of the main shell chat.
- Backend: chat context endpoint or prompt-scoped inclusion — extend triage/digest payloads the chat already receives; no new streaming infra (reuse existing SSE chat path with a portal session id).
- **Acceptance:** asking “what do I have to do today?” and “is there any important mail?” answers from live digest/triage; “draft a reply to X” streams a draft into the portal chat and offers the Phase 1 send card; main shell coding chat unaffected.
- **Verify:** widget tests for embedded chat states; live: three canonical questions answered correctly.

### Phase 5 — Chat-driven actions + Notion MCP preset
- Chat intents map to existing actions (no new write paths): “draft a reply” → draft scaffold → approval card (send gated); “create an event tomorrow 10am …” → calendar create (immediate, per Decision 3); “note this: …” → Notion via MCP tools.
- Notion: preset in MCP add-server form (official Notion MCP server), token stored via existing 0600 pattern; target page/database shared by user; Test Connection gates “connected”.
- **Acceptance:** each intent completes end-to-end live; bad Notion token → honest hub error, no fake success; mail send remains the only confirmation-gated action anywhere.
- **Verify:** hub lists Notion connected; manual note round-trip; regression: unconfirmed send still 403s.

### Phase 6 — Triage rules UI + polish
- In-app editor for triage rules (client domains, keywords) writing `google-triage-rules.json`; reason chips already shown per mail.
- **Acceptance:** editing rules changes next triage result without backend restart or file hand-editing.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Full-scope re-consent drops previously granted scopes | Request full set in one auth; verify digest+triage+send smoke after upgrade |
| `drive.file` surprise (existing files invisible) | Use `drive` scope (Decision 4); Phase 3 acceptance explicitly tests a pre-existing file |
| Removing calendar confirm weakens safety | Decision 3 is explicit: gate is send-only; calendar actions still require deliberate UI invocation, never background/chat-silent writes without a visible action result |
| Chat hallucinates inbox state | Answers must cite fetched digest/triage context; empty context → “couldn’t load, refresh” not invented mail |
| Triage mislabels mail | Rules visible/editable, reasons shown, collapsed ≠ deleted |

## Validation (every phase)

- `flutter analyze` → 0 issues; `flutter test` all pass; backend `npm run typecheck`; `scripts/verify.sh` ALL GATES PASSED before declaring a phase done.
- Manual live checks per phase with the user's real account; regression check that unconfirmed `POST .../google/mail/send` still returns 403.

## Open Items for the Implementer

- Triage rules defaults: starred OR client-domain OR money keywords — keep current defaults; Phase 6 UI lets the user tune after week one.
- Notion target: page append (default) vs database row — database needs a user-supplied database ID.
- Drive upload cap: V1 simple `media` upload ≤25MB with honest error above; resumable upload is a later phase.
