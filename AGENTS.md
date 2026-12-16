# Project instructions

This take-home is a job tracker for one home-service company in Victoria, BC. Use a current version of Rails with Hotwire (Turbo and Stimulus) and Tailwind for styling.

## Project context

- Read [decisions](docs/decisions.md) at the start of each project session. Use it for agreed scope, permissions, privacy, and demo scenarios. Treat the choices marked open or proposed as provisional.
- Read the [glossary](CONTEXT.md) when naming or changing jobs and visits. Use the [service workflow](docs/service-workflow.md) for booking, cancellations, return visits, and role-specific screens.

## Working together

- Check Git status and inspect relevant staged and unstaged changes before editing. Preserve unrelated work.
- Make one small, reviewable change at a time. Keep a planning request at the design level until the user asks for implementation.
- Explain decisions with concrete examples so the user can explain and change what they submit. Ask one question at a time when working through open choices.
- The user handles Git commits, deployments, spending, and anything sent to other people. Keep work and drafts local for review.
- After each change, report what changed, what you checked and the results, and what’s still uncertain. Suggest a commit message when helpful. Ask one interview question about the change and wait for the user’s answer before moving on.

## Test-first Rails work

- Start each behavior change with a focused failing test. Show the test and its failure before editing application code, and explain why it fails. Make the smallest change that passes it, then rerun the test and relevant checks.
- Enforce role and record permissions on the server. Test business rules, permission denials, and database conflicts. Exercise concurrent overlapping bookings through separate database connections and verify the rejected save leaves the winning booking intact.
- Run Rails system tests in a real browser for the main workflows. Cover success and failure paths, including invalid times, booking conflicts, and denied access. Check keyboard navigation, visible focus, form labels, and clear error messages.
- Follow Rails conventions and reuse existing dependencies where practical. Explain any new syntax or dependency you introduce and why it’s needed. Populate the app with fictional demo data through Rails seeds.

## Decisions and AI session log

- Update the decision file as choices and assumptions change. Treat past chats as history. Use the current request and decision file for active choices.
- Follow the [AI session index](docs/ai-sessions/index.md) for the per-chat file naming and speaker labels.
- Keep the user’s and assistant’s actual words in order. Mark private details with `[redacted]` and flag gaps in the index alongside sticking points and changes of mind. Use fictional details in test data, screenshots, and shared examples.
