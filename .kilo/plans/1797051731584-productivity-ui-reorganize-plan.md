# Personal Productivity UI/UX Reorganization — Implementation Plan

Status: Intent confirmed by user (explicit yes, 2026-12-12). Ready to implement.
Workspace: `wafa_architect_ai/` (Flutter macOS app). Portal 1 screen only + Settings.

## 1. Confirmed intent (user's words, simplified)

- **Outcome:** Open Personal Productivity → see "Good morning" brief + important mail first. Act in 30 seconds. Then one workspace tab at a time. Chat always near.
- **User:** The developer himself, every morning, desktop window wide or narrow.
- **Why now:** Current screen is one very long scroll. Same info shows twice. Too many chips. Hard to scan.
- **Success:** Short scroll. Only one of Mail/Calendar/Drive open at a time. Clean rows. Only Refresh stays on this screen.
- **Constraints:** No backend/API change. Keep calm dark Wafa theme + one sky hero accent. Keep confirm-before-send for mail (double gate). All existing CRUD still works.
- **Out of scope:** Snooze, bulk actions, new filters, new backend features, colorful per-section theme, removing Mail/Calendar/Drive CRUD.

Answers given interactively (all recommended options chosen except noted):

| Decision | Choice |
|---|---|
| Main job | Triage/brief-first (not CRUD-first, not chat-first) |
| Layout | Brief on top + tabs below; chat right |
| Chat | Right side, always visible on wide; collapsible drawer on narrow |
| Duplicate digest lists | Remove plain `_digestSection` lists (top) — details live in tabs |
| Important mail | Hero card at top of brief (sky accent); if empty, compact "All clear" state |
| Look | Calm dark theme, one sky hero accent, stat cards — no bright colors, no hardcoded tokens |
| Quick actions | Removed (Brief me / Prep / Summarize chips deleted — chat prompt chips remain) |
| Connect/Disconnect/Upgrade/Rules | Moved to **Settings > Google Workspace** (new section). Discovered in planning: no such section exists yet; `PortalStrip(onOpenSettings: _noop)` in `productivity_screen.dart:57` is dead — gear does nothing today. Fix both. |
| On Productivity screen | **Only Refresh button stays** (top-right near title; user explicit) |
| Row actions | Clean rows; small icon buttons on right (hover/always-tiny), not 4 text chips per row |
| Calendar form | Date + time pickers replace raw ISO-8601 text fields |
| Loading/offline | Local errors + skeletons per region; no full-page blank/error takeover |
| Disconnected state | Short card + "Open Settings to connect" button → Settings > Google Workspace. No connect form, no fake zero stats |
| Scope | Layout + Settings move only. No backend changes. |

## 2. Current state (verified by code inspection)

Files in `lib/features/productivity/presentation/`:

- `productivity_screen.dart` (610 lines) — everything in one `ListView`: brief text, 5 chips rows, triage box, 3× `_digestSection` plain lists, then `MailWorkspaceSection`, `CalendarWorkspaceSection`, `DriveWorkspaceSection` stacked, then Refresh + Disconnect at bottom. Wide (≥1100px): workspaces left + 420px `PortalChatPane` right. Narrow: chat 420px tall stacked below (costs vertical space, far from brief). States: Disconnected (inline Client ID/Secret form + Connect), Connecting (full spinner), Connected, Error (full page, action = disconnect — wrong recovery).
- `portal_chat_pane.dart` (265 lines) — static `PortalChatPane.sendExternal` callback set in `initState`; `sendWithContext` prepends digest+triage context; own session `workspaceId: portal-productivity`; 3 suggestion chips ("What do I have to do today?" etc.). **Keep this mechanism.**
- `mail_workspace_section.dart` (315 lines) — self-loading list (`initState` post-frame), search, expandable row with body, 4 `WafaChip`s per row (Star/Mark read/Archive/Trash), compose via `MailApprovalCard`. Actions reload list via `_act`.
- `calendar_workspace_section.dart` (375 lines) — self-loading list; create/edit form with raw ISO text fields (`calendar_workspace_section.dart:285-289`); save validates `DateTime.tryParse` + required title.
- `drive_workspace_section.dart` (329 lines) — self-loading list; chips Open/Rename/Trash per row; rename/new-folder via `AlertDialog`; upload via `directoryPickerProvider.pickFile` (dart:io, ≤25MB).
- `mail_approval_card.dart` (180 lines) — confirm-before-send card. **Reuse unchanged.**
- `triage_rules_editor.dart` (247 lines) — `AlertDialog` editor, loads/saves via controller. **Reuse unchanged, relaunch from Settings.**

Controller (`application/productivity_controller.dart`, 376 lines) — single owner of state `ProductivityDisconnected | Connecting | Connected(digest, triage?) | Error`. **No controller API changes needed** except none — all methods used by new UI already exist: `refreshDigest()`, `disconnect()`, `saveCredentialsAndConnect()`, `connectGoogleWorkspace()`, `upgradeToFullAccess()`, `fetchRules()/saveRules()`, `draftReply()`, `sendApprovedReply()`, mail/calendar/drive CRUD. Note `draftReply` on failure sets Error then restores Connected instantly (dead code smell — leave, or clean opportunistically only if touched).

Settings (`lib/features/shell/presentation/settings_screen.dart`) — `SettingsCategory` enum (8 values) + `SettingsGroup` (General/AI/Tools) + `_detailFor` switch; opened via `SettingsScreen(onClose:, initialCategory:)` (default general). Shell opens it from `wafa_shell_screen.dart:362`; coding portal does `Navigator.push(...SettingsScreen(onClose: () {}))` — note: `onClose: () {}` there is a **bug** (close button does nothing; panel's own scrim handles close). Flag, fix only if in passing on the touched path.

Theme rules (hard, AGENTS.md §5): all colors/spacing/radii/motion from `context.wafaColors / wafaMetrics / wafaType`. No hardcoded `Color(...)`/sizes. Radii 6/10/14 (`radiusSmall/Medium/Large`). Motion 120–180ms ease-out; respect `MediaQuery.disableAnimationsOf`. Reuse shared kit: `WafaButton`, `WafaChip`, `WafaSearchField`, `WafaEmptyState`, `WafaSkeletonLine`, `WafaToastStack`, `WafaStatusPill`. Widgets ≤250 lines (leaf ≤150). Semantics labels on icon buttons. Never log secrets; Client Secret field stays obscured, never printed.

## 3. Target design

### 3.1 Connected layout (wide ≥1100px)

```
┌ PortalStrip (gear now opens Settings ▸ Google Workspace) ──────────────┐
│ Good morning                                    [↻ Refresh]            │
│ 3 stat cards: Unread 12 · Important 2 · Next event "Design review 14:00"│
│ ┌ IMPORTANT MAIL — hero card (sky accent border/bg tint) ───────────┐ │
│ │ subject · from · snippet · reason chips · [Draft reply]           │ │
│ │ ... (MailApprovalCard inline when drafting; unchanged flow)       │ │
│ └───────────────────────────────────────────────────────────────────┘ │
│ Tabs: [Mail] [Calendar] [Drive]        (only selected renders)      │
│ ┌ selected workspace (existing section widget, cleaned rows) ─────┐  │
│ │ ...                                                              │  │
│ └───────────────────────────────────────────────────────────────────┘ │
└──────────────────────────────┬──────────────────────────────────────────┘
                               │ 420px fixed
                        PortalChatPane (unchanged)
```

- Brief header: greeting derived from local time (Good morning/afternoon/evening — replace hardcoded "Good morning" only if trivial; otherwise keep text, keep simple). One-line summary sentence stays as secondary text under stats (important count · next event) — keep or drop per space; stats supersede it.
- Stat cards row: 3 equal `Expanded` cards (Unread email = `digest.unreadEmailCount`; Important = `triage?.important.length ?? —` while triage loads; Next event = first `digest.upcomingEvents` or "Nothing scheduled"). Numbers only, no lists. Small icon + label + value. Tap on Unread/Important card → switch to Mail tab; Next event card → Calendar tab (simple, no new nav).
- Hero card: existing `_triageSection` content restyled into the hero (sky accent, slightly larger padding, `radiusMedium`). Empty important → compact one-line "All clear — nothing important right now" with muted icon (not a big empty box). Draft-reply flow (`_draftAndApprove` polling 60s + `MailApprovalCard`) preserved exactly; on timeout toast text says check chat (keep).
- Tabs: segmented control built from `WafaChip`s or a small custom `_WorkspaceTabs` row (selected = sky tone).-local state `int _selectedTab` (0 Mail, 1 Calendar, 2 Drive) in `ProductivityScreen` state. Only selected section built → other sections' `initState` loads don't fire until opened (saves backend calls; note behavior change: previously all three loaded on entry). Preserve scroll position per tab is **out of scope** (sections are stateful; switching away disposes — acceptable, matches tab semantics; mention in PR).
- Removed from screen: 5 quick-action chips (`_quickAction` + prompts deleted — `PortalChatPane.sendExternal` no longer called from screen; pane's own suggestion chips remain, so "brief me" still one tap inside chat), 3 `_digestSection` plain lists, bottom Refresh/Disconnect buttons, Upgrade chip, Rules chip.

### 3.2 Narrow (<1100px)

- Brief + hero + tabs full width (scrollable column).
- Chat: hidden by default. Floating/bottom-right button "Ask assistant" (`WafaButton`, icon `messageCircle`) opens slide-over drawer: `Stack` + scrim + `Align(centerRight)` panel width ~400–420 (`LayoutLimits` if a constant exists, else `metrics` multiples — no magic numbers beyond existing 420 precedent; keep 420). Close button inside pane header area + Esc/scrim tap. Animation 160ms ease-out, disabled when `disableAnimationsOf`.
- Do not keep the old stacked 420px chat block.

### 3.3 Disconnected / Connecting / Error

- **Disconnected:** centered card (maxWidth ~480 as today): icon, "Google Workspace not connected", one-line description, primary button "Open Settings to connect" → opens Settings at new Google Workspace category. **No Client ID/Secret form, no Refresh, no fake stats.** (Error state today uses disconnect as retry — remove that wiring; see below.)
- **Connecting:** brief-area skeleton (`WafaSkeletonLine`s) instead of full-page spinner; chat pane may still render empty state if digest exists — it doesn't before first digest, so: skeleton brief only. Keep simple: centered skeleton block.
- **Error:** inline banner/card at top of brief area with message + "Retry" (= `refreshDigest()`, **not** disconnect) + secondary "Open Settings" link. Tabs/chat hidden until first successful digest; after a successful load, later refresh failures keep last digest visible and show toast (controller already sets Error on refresh failure — implementer: if refresh fails while `Connected` data exists in widget, prefer keeping UI; simplest compliant approach: screen-level switch only for first-load error; if prior connected state existed, controller change is out of scope — keep behavior, note it).

### 3.4 Workspace sections (clean rows, same actions)

Apply consistently to all three sections; keep each section's loading/search/actions logic, only restyle rows + headers:

- Header: icon + title + count badge where data exists; primary action button right (`New mail` / `New event` / `New folder`+`Upload` — keep both Drive buttons, secondary+primary as today).
- Row: single-line title (bold if unread), muted meta line (from / time range formatted / modified), snippet (mail only, max 2 lines). Right side: icon buttons (`WafaButtonVariant.icon`, compact, tooltip+semanticLabel): Mail — star (filled amber when starred), archive, trash, mark-read toggle (open on row tap); Calendar — edit (pencil), delete (trash); Drive — open (external-link, only if `webViewLink`), rename (pencil), trash. **Always-visible tiny icons** (not hover-only — macOS mouse/trackpad hover is fine but keyboard/screen-reader users need reachable targets; hover-reveal optional enhancement, never the only path). Destructive actions stay immediate as today (no new confirm dialogs — out of scope; backend gates only send/create-event).
- Selected/expanded row (open mail body, editing event) keeps sky border highlight as today.
- Search fields unchanged (`WafaSearchField`, same queries). `Load more` pagination unchanged.
- Empty states: one-line muted text as today (or `WafaEmptyState` compact where it fits without growing height).
- Per-section error: existing inline error text + add small Retry button calling section's `_load()` (flag-level change only).

### 3.5 Calendar form pickers

Replace ISO text fields in `calendar_workspace_section.dart` `_eventForm`:
- Title (existing text field), Description (existing, 3 lines) — unchanged.
- Start/End: tap field → `showDatePicker` then `showTimePicker` (Material, themed via app ThemeData — verify `WafaTheme` provides datePickerTheme; if not, default Material styling acceptable, no custom colors). Store as `DateTime` state; display formatted (`yyyy-MM-dd HH:mm`) read-only text in the field. On save: `toIso8601String()` — backend contract unchanged. Defaults: new event = now+1h, +30min (existing `_beginCreate` logic). Validation: end must be after start → toast error (new, trivial). Keep existing required-title toast.
- Edit mode: initialize pickers from `DateTime.tryParse(event.startIso)` (fallback now+1h if parse fails).

### 3.6 Settings > Google Workspace (new)

New file `lib/features/productivity/presentation/google_workspace_settings_section.dart` (ConsumerWidget/Stateful as needed), mirroring other settings sections' shape:

- Connection status line (from `productivityControllerProvider` state: Connected / not connected / connecting) + **Disconnect** button when connected (`disconnect()`), danger styling.
- **Connect form:** Client ID + Client Secret fields (move `_credentialField` + controllers out of `productivity_screen.dart` verbatim) + "Connect Google Workspace" button → `saveCredentialsAndConnect(...)`. Reuse `WafaButton`. Secret obscured; helper text "Stored locally (0600), never logged" (existing copy).
- **Upgrade permissions** button → `upgradeToFullAccess()` with one-line explanation (read+write scopes for create/edit/send).
- **Important-mail rules** button → opens existing `TriageRulesEditor` dialog (unchanged widget).
- Sections separated with settings-style subheads; use theme tokens only.

Wire-up in `settings_screen.dart`:
- Add `SettingsCategory.googleWorkspace('Google Workspace', 'Gmail, Calendar and Drive connection', LucideIcons.mail, SettingsGroup.general)` (Tools group also defensible — implementer pick General to sit near endpoint prefs; note in PR). Extend `_detailFor` switch.
- `ProductivityScreen`: `PortalStrip(onOpenSettings:)` opens `SettingsScreen(initialCategory: SettingsCategory.googleWorkspace)` via `Navigator.push` (same pattern as `coding_portal_screen.dart:21-27`) — fixes dead `_noop`. Scrim-close pattern: follow `settings_screen.dart`'s own scrim (its `onClose` is used by close button; coding portal's `() {}` works only because scrim tap calls `widget.onClose`... actually scrim calls `widget.onClose` too — if `() {}` the pushed route never pops. **Implementer must pass a real pop**: `( ) => Navigator.of(context).pop()` captured correctly, or reuse shell's overlay mechanism if accessible from portal context. Verify how `wafa_shell_screen.dart:362` presents it and mirror that. Do not ship a dead close button.)
- Disconnected card button uses same navigation helper (small local function in `productivity_screen.dart`).

### 3.7 Chat pane

`portal_chat_pane.dart` — **no functional changes**. Optional micro-polish only if free: header row already has title + chip. Keep `sendExternal` static (screen no longer uses it; pane internal chips do). Do not remove the static — out of scope to refactor session plumbing.

## 4. Files

**New:**
- `lib/features/productivity/presentation/google_workspace_settings_section.dart` — Settings section (status, connect form, upgrade, rules launch, disconnect).
- `test/...` productivity widget tests if test dir exists for this feature (check `test/` mirroring; add screen smoke tests — see §6).

**Modified:**
- `lib/features/productivity/presentation/productivity_screen.dart` — brief header + stat cards + hero triage + tabs state + narrow drawer + Refresh-only header action; remove chips/`_quickAction`/digest lists/bottom buttons/inline credential form/dead `_noop`; `_errorBody` retry → refresh + settings link; disconnected → card + settings button. Extract small widgets to new files if screen exceeds ~250 lines after edit (it will shrink; `_triageSection/_triageMailRow/_credentialField` move or die: triage rows → keep in screen or new `important_mail_card.dart`; credential field → settings section file).
- `lib/features/productivity/presentation/mail_workspace_section.dart` — icon-button rows, header count, per-section retry.
- `lib/features/productivity/presentation/calendar_workspace_section.dart` — icon-button rows; date/time picker form.
- `lib/features/productivity/presentation/drive_workspace_section.dart` — icon-button rows (open/rename/trash icons); keep dialogs/upload logic untouched.
- `lib/features/shell/presentation/settings_screen.dart` — new enum value + import + `_detailFor` arm.

**Unchanged (explicitly):** `productivity_controller.dart` (no API change), `google_workspace_repository.dart`, `google_oauth_service.dart`, domain models, `mail_approval_card.dart`, `triage_rules_editor.dart`, `portal_chat_pane.dart` logic, backend.

Note AGENTS.md §9 plan-first rule: this plan file lives in `.kilo/plans/` per current session instructions; if the team wants it archived to `app_documents/…_plan.md` + root `plan.md`, do that at implementation start (copy, don't move).

## 5. Edge cases / failure modes

- Triage null (still loading or failed): Important stat shows `—`/skeleton; hero shows compact loading line, **not** "All clear" (avoid false all-clear). Digest-only state must still render (controller already progressive-renders).
- `upcomingEvents`/`recentEmails` empty: stat cards show "Nothing scheduled"/0; no crash on `.first` (guard as today).
- Draft polling unmounted/timeout: existing toasts preserved.
- Switching tabs disposes section state (search text, open mail) — accepted; document in PR.
- Window resize across 1100px breakpoint: chat pane moves between fixed slot and drawer — pane is stateful (`_sessionId`, static callback); ensure only one instance mounted at a time (LayoutBuilder switch rebuilds; `sendExternal` rebinds in `initState` — existing pattern, safe).
- Settings opened from disconnected card while `Connecting`: status line shows connecting; buttons disabled during connect (guard with state check).
- Secret hygiene: never `print`/log field contents; no analytics (AGENTS.md §3/§4).

## 6. Verification (must all pass, inside `wafa_architect_ai/`)

1. `flutter analyze` — 0 issues.
2. `flutter test` — existing suite green; add/extend widget tests:
   - Connected screen shows stat cards + hero + only selected tab body; tapping Calendar/Drive tab swaps body.
   - Disconnected screen shows card + settings button; no text fields.
   - Settings opens at Google Workspace category from disconnected card and from PortalStrip gear.
   - (If fakes exist for `googleWorkspaceRepositoryProvider`, override in tests; otherwise test at widget level with `ProviderScope` overrides stubbing controller state via subclass — follow existing test patterns in `test/`.)
3. Manual (`flutter run -d macos` or debug build): connected flow (brief → hero draft reply → approval card → send fires only on confirm), tab CRUD smoke (star/archive, event create via pickers, drive rename/upload), Refresh updates stats, narrow window (<1100px) drawer opens/closes (Esc + scrim), Settings connect/disconnect round-trip, offline (kill backend) → inline errors, chat + other tabs still usable.
4. `flutter build macos --debug` if shell/settings navigation touched (it is).

## 7. Risks

- Settings navigation from portal route (dead `onClose` pattern in coding portal) — mirror shell's working presentation; verify close works before merging.
- `WafaButtonVariant.icon` sizing for row icons — check shared widget API before wiring; don't hand-roll IconButtons with hardcoded sizes.
- Date picker theming on macOS desktop — default Material may look off-theme; acceptable for this round, tokens-only if themed.
- No risk to backend/data: presentation-only + one settings section; controller/models untouched.

## 8. Out of scope (explicit)

New backend endpoints/features · snooze/bulk/filters · chat refactor · hover-only actions · tab state preservation · colorful theme · editing freelance/coding portals (except noting shared dead-gear bug) · AGENTS.md `plan.md` archiving unless requested at implementation.
