# ANCO1 test-only activation guard — 2026-12-25

Goal: prevent an unobserved or partially applied activation for the reproduced 9,918-line test voucher. No master/Azure sync, no real activation until the guard is verified.
Approach: keep existing ordered mapping. Add read-only preflight and fail-closed activation; use existing jqGrid dialog instead of a new module/worker. A browser timer alone cannot stop the server; full worker/batching is a separate enhancement.
- Preflight: require test host and existing account/voucher; read ordered actual logs, reject bad metadata, sample at most 3 API requests with bounded timeout, verify writable diagnostic log; issue session-bound one-use token tied to ordered log fingerprint.
- Activation: consume token, obtain SQL session lock, re-read voucher/logs, same fingerprint, strict mapping; each skipped/ambiguous log fails, no writes before all processed. Time limits API 15s, SQL 30s per statement, mapping 30 min; log stage and heartbeat; client sees streamed progress where supported. Save and status in one transaction; distinguish commit uncertainty/cache-refresh failure. No automatic retry.
- UI: preflight before confirm, exact PASS token only, no activation if old/invalid server response, elapsed time + last progress, disable double clicks; on network failure no retry; inspect DB.
- Write failing source/UI regression cases, implement, check JS syntax and behavior, review diff, commit isolated branch test/anco1-activation-guard-20261225. Windows ASP.NET/SQL runtime tests and deployment only through verified test checkout, never master.

## Evidence and test checklist
Run from repository root: `python docs/test-anco1-activation-guard/check.py .`, `node docs/test-anco1-activation-guard/test-ui.cjs .`. These are source and mocked dialog tests, not .NET compilation or real SQL/API execution.
- Install exclusively in verified test checkout. No merge to master, no Azure sync.
- Compile App_Code/handler with actual .NET Framework and EF model; verify test DB and API configuration and App_Data logging ACL before opening voucher.
- Open the 9,918-row voucher, confirm status is unchanged, click Kiểm tra ONLY. Compare actual log count, samples and estimate with the UI. Validate failure/no token with an unavailable API/invalid log, and check rejection of repeated/stale token on a disposable fixture.
- Verify streamed progress through configured IIS/proxy, timeout and rollback with disposable fixtures, and SQL transaction commit/reconciliation. The 30 minute guard is checked between operations and before commit; an in-progress SQL command or commit may take longer. Check SQL and logs before retrying after connection loss.
- Do not activate the original 9,918-row voucher until user approves following test-runtime evidence.
