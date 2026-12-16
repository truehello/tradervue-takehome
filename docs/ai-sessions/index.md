# AI session index

| Date | Session | Tool | Transcript |
| --- | --- | --- | --- |
| 2026-12-15 | 01 | Codex | [Set up the AI conversation log](2026-12-15-01-codex.md) |
| 2026-12-15 | 02 | Claude Code | [Confirm the shared rules, tests, and commit ownership](2026-12-15-02-claude-code.md) |

## Adding sessions

- Use one Markdown file per chat named `YYYY-MM-DD-NN-tool.md`. Start at `01` each day and increment across tools. Use the chat's start date and a lowercase tool name.
- Append each message in order under its speaker label, preserving the original wording. Replace sensitive details with `[redacted]` and note any gaps without revealing the removed details.
- Add each chat to this index. Use the notes below to record where you got stuck or changed direction when the transcript shows it.

## Session notes

### 2026-12-15 · 01 · Codex

- Change of direction. The user chose to start fresh in this folder after an earlier take-home attempt.
- Planning decision. The user chose Tailwind and asked to walk through a service call before writing application code.
- Change of mind. The user opened with one visit per job, then chose to keep multiple visits on the same job after considering a technician returning with a part. They kept phone confirmation for the first version and marked customer email or text updates as a stretch goal.
- Scheduling and access. The user chose one Victoria company, an owner-only dashboard, technician access by assignment, an unassigned queue, and booking hours and durations. They asked to compare PostgreSQL with SQLite for overlap prevention before settling on a database.
- Booking decision. The user confirmed that the office assigns a technician before confirming a visit window with the customer.
- Review checkpoint. The user asked for a decision file with alternatives, cancellation, customer data protection, and a five-minute demo, then paused to review the plan.
- First implementation. The user asked for a Rails homepage, a request test for a data-free health check, PostgreSQL parity across environments, and proof of startup from a fresh checkout.
- CI decision. The user asked for a clean test database and a read-only GitHub job that checks Rails eager loading, the test suites, Ruby style, Rails security, and gem advisories. Production secrets will be set manually at deployment.
- Hosting rehearsal. The user asked for a Render Blueprint, costs and rollback notes, and local proof of production mode, database permissions, and persistence across a restart.
- Scope and gaps. The transcript starts with the requested opening message. It excludes the earlier attempt, tool calls and output, and system-provided context. Local attachment paths are marked `[redacted]`. Links to files in the project use relative paths.

### 2026-12-15 · 02 · Claude Code

- Tool switch. The user moved from Codex to Claude Code and asked it to confirm the shared rules, planned tests, and who commits before starting work.
- Open question. Session 01 ends with an interview question about testing simultaneous bookings. No answer is recorded there, so Claude Code repeated it.
- Scope and gaps. The transcript excludes tool calls and output, the local `/model` command, and system-provided context. No conversational text needed redaction.
