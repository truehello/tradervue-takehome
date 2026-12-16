# AI session index

| Date | Session | Tool | Transcript |
| --- | --- | --- | --- |
| 2026-12-15 | 01 | Codex | [Set up the AI conversation log](2026-12-15-01-codex.md) |
| 2026-12-15 | 02 | Claude Code | [Confirm the shared rules, tests, and commit ownership](2026-12-15-02-claude-code.md) |
| 2026-12-15 | 03 | Codex | [Publish the repository to GitHub](2026-12-15-03-codex.md) |
| 2026-12-15 | 04 | Codex | [Set up the Render deployment](2026-12-15-04-codex.md) |
| 2026-12-15 | 05 | Claude Code | [Check the Render deployment](2026-12-15-05-claude-code.md) |
| 2026-12-15 | 06 | Claude Code | [Build sign-in, roles, and the job tracker](2026-12-15-06-claude-code.md) |
| 2026-12-16 | 01 | Codex | [Review the hosted Fieldwork demo and Rails code](2026-12-16-01-codex.md) |
| 2026-12-16 | 02 | Codex | [Build owner settings for employee management](2026-12-16-02-codex.md) |
| 2026-12-16 | 03 | Claude Code | [Restyle the technician date picker and move completed jobs down](2026-12-16-03-claude-code.md) |
| 2026-12-16 | 04 | Claude Code | [Make the demo day busy](2026-12-16-04-claude-code.md) |
| 2026-12-16 | 05 | Claude Code | [Show completed jobs by day on the owner dashboard](2026-12-16-05-claude-code.md) |
| 2026-12-16 | 06 | Codex | [Manually test the hosted demo on desktop and mobile](2026-12-16-06-codex.md) |
| 2026-12-16 | 07 | Codex | [Limit bookings to one year ahead](2026-12-16-07-codex.md) |
| 2026-12-16 | 08 | Codex | [Deactivate employees and show former staff](2026-12-16-08-codex.md) |
| 2026-12-16 | 09 | Claude Code | [Push and deploy employee deactivation](2026-12-16-09-claude-code.md) |
| 2026-12-16 | 10 | Claude Code | [Adversarial review before submission](2026-12-16-10-claude-code.md) |
| 2026-12-16 | 11 | Claude Code | [Check the brief and shorten the README](2026-12-16-11-claude-code.md) |
| 2026-12-16 | 12 | Claude Code | [Stop technician notes from being lost](2026-12-16-12-claude-code.md) |
| 2026-12-16 | 13 | Claude Code | [Show yesterday's totals on the owner dashboard](2026-12-16-13-claude-code.md) |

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

### 2026-12-15 · 03 · Codex

- Publication decision. The user asked to push the project to a public repository on their GitHub account.
- Authentication. The GitHub connector identified the account. The local Git push required a separate GitHub CLI authorization.
- Handoff. GitHub rejected the entered device code. The user asked for CLI commands to complete the publication.
- Scope and gaps. The transcript excludes screenshots, tool output, and system-provided context. The one-time device code is marked `[redacted]`.

### 2026-12-15 · 04 · Codex

- Change of direction. The user started by asking for a walkthrough, then asked Codex to prepare the deployment in the Render dashboard.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context.

### 2026-12-15 · 05 · Claude Code

- Tool switch. The user moved from Codex to Claude Code to check the Render setup and finish it.
- Sticking point. The Render dashboard needed the user to sign in, so the first checks used only the public site. The user then signed in.
- Finding. The live setup uses free plans and no Blueprint, unlike the written plan. Session 04 doesn't record when or why that changed.
- Hosting decision. The user chose to stay on the free plans. The Blueprint and deployment plan now match them.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context. The Render resource link is marked `[redacted]`.

### 2026-12-15 · 06 · Claude Code

- Sign-in decision. The user asked for individual accounts with no public sign-up, plus password hashing, secure cookies, session expiry, forged-request protection, and attempt limits. Claude Code chose the 12-hour session length.
- Scope decision. The user left out password recovery only because the project doesn't implement email. In that message, "admit it" appears to mean "omit it."
- Sticking point. A real-browser test showed the signed-in page after sign-out when pressing Back. Marking the sign-in page `no-store` as well fixed it.
- Sticking point. Browser tests failed intermittently while Chrome swapped pages. The tests now wait for the new address. One early failure with a blank sign-in form was never explained and didn't recur.
- Roles. The user asked for one obvious place for the permission rules, and for test logins beside the sign-in form so demos don't need typed emails.
- Change of pace. The user went to bed and asked Claude Code to keep building and commit locally without pushing or deploying. This replaced the usual pause after each change, and the user's rule of making all commits, for this stretch. The choices Claude Code made alone are listed in the decision file.
- Sticking point. One check that was meant to prove the permission tests work hadn't actually disabled the rule. Claude Code noticed and redid it.
- Abandoned jobs. Asked whether the office should be able to close an abandoned job with a reason, the user said yes.
- Sticking point. The first race test between booking and closing a job still passed with the safety check removed, because closing always won. Varying the head start fixed the test.
- Usability. The user was happy with the basic functionality and moved on to usability. They asked to hide the health check button and take people straight to their main screen after sign-in.
- Design direction. The user passed on a suggested schedule tidy-up, then supplied four screenshots of a design called Fieldwork to match.
- Booking in one step. The user agreed to a single Book job page with "Schedule later" and end times.
- Sticking point. For a few minutes the browser tests around the sign-in form failed on and off, with typed text or focus lost. The previous commit failed the same way, and it then passed 47 times in a row, including with the machine busy. The cause is unknown.
- Customer details. The user asked for separate name and address fields and more realistic demo customers. They considered a postal code, then left it out.
- Schedule list. The user asked for the list view from the screenshots. The "En route" status is still not built.
- Getting ready to deploy. The user wants the app on Render soon, and first asked for two weeks of past visits and two weeks of lighter future bookings.
- Change of mind. Claude Code suggested a setting that would refresh the demo data on every deploy. The user wasn't worried about stale data and wanted it ready for the next day, so it became a `DEMO_DATE` setting.
- First deployment. The user asked Claude Code to set up Render, push `main`, and start the deploy. The user entered `DEMO_PASSWORD` themselves.
- Known issue. The live logs showed Cloudflare's addresses instead of each visitor's, so the sign-in limit doesn't count visitors separately. Claude Code suggested leaving it until after the demo.
- Open question. The user hasn't answered the interview question about why checking for overlaps first in Rails isn't enough.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context. The user split the chat in two after the demo data was committed. Both parts are here in time order. The four screenshots the user attached aren't included. A few of Claude Code's short progress notes between steps are missing, because the saved chat file doesn't contain them. "Tool loaded." appears as a user message but looks like it came from the tool. A local folder path, Render dashboard links, and a link to the other chat are marked `[redacted]`.

### 2026-12-16 · 01 · Codex

- Review finding. The public Fieldwork sign-in page was live with all three demo roles, superseding the previous homepage check. The deployed revision and signed-in production workflows were outside that public check.
- Verification. The initial test attempt lacked a running database. A temporary PostgreSQL 18 instance let the Rails and Chrome suites run. One seed test failed on visit chronology, and all Chrome system tests passed.
- Scope and gaps. The request started in voice mode and the review finished in text. The transcript includes the available voice handoff and excludes tool calls, tool output, and system-provided context. Local source links are relative.
- Follow-up direction. The user deferred both demo-data findings and chose three separate changes in review order. The owner change also needs the technician schedule directly below the dashboard stats.
- First change. The visit start now checks assignment under the existing lock. The new regression went from failing to passing. The full suite still reports the known seed chronology failure. The conversation pauses for review before stale cancellations.
- Second change. The office now confirms the current version of a visit before canceling. The two-browser test had an initial navigation failure in setup. After using the reschedule link's address directly, the test exposed the stale cancellation and passed with the fix.
- Third change. The owner dashboard now shows the daily schedule below the stats and links to completed and closed jobs. Both regressions failed before their fixes. All Chrome system tests passed, and the Rails suite still reports the known seed chronology failure.
- Calendar design. The user chose compact time ranges, one-line titles, customer and service details, and coloured status icons. The focused Rails and Chrome checks passed, and the browser preview used fictional appointments. A full-suite sign-in failure also occurred on the previous commit with the same test order. The preview path is marked `[redacted]`.
- Calendar refinement. The user chose to hide the time on cards and match title colours to the icon status pills in both Timeline and List. The focused Rails and Chrome checks passed. Both previews use fictional appointments, and their local paths are marked `[redacted]`.
- Change of mind. The user restored neutral List titles and gave owners access to service addresses. The owner’s schedule and job history now show the service address. Focused Rails and Chrome checks passed, and owner previews use fictional appointments.
- Status consistency. The user asked for the same pills throughout the app. The shared renderer now covers the schedule, counts, technician views, and histories. The new checks failed before the change and passed afterward. The technician preview uses fictional appointments, and its path is marked `[redacted]`.

### 2026-12-16 · 02 · Codex

- Scope. The user asked for owner-only employee settings and asked Codex to work locally while they attended a meeting. The work stayed local for review.
- Scheduling decisions. Each employee has one recurring shift per day. New employees start with weekdays. Schedule edits affect new bookings and reschedules. A technician with an active visit must resolve it before moving to Office.
- Sticking point. The local sandbox blocked PostgreSQL shared memory and socket access. An isolated PostgreSQL 18 database let the Rails and Chrome suites run. The full Rails suite still reports the previously recorded seed chronology failure.
- Follow-up. The user asked to apply the migration to development. Rails marked it applied, and the owner Settings page and employee form both loaded in the running local app.
- Sticking point. Add employee still returned an unknown attribute error because the running Rails process had cached the old user columns. A restart fixed it, and the add form and validation worked on localhost.
- Calendar refinement. The user asked for a slightly larger, darker address and a bottom-left pill. The Chrome check failed before the change, then passed. The preview uses fictional appointments, and its path is marked `[redacted]`.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context. Local file links in the recorded messages are marked `[redacted]`.

### 2026-12-16 · 03 · Claude Code

- Tool switch. The user moved from Codex to Claude Code to continue the uncommitted technician Jobs page.
- Design direction. The user supplied a screenshot of the office schedule's date picker and asked for the same style on the technician page, with completed jobs at the bottom of the day's list.
- Sticking point. The first browser test couldn't find the arrow links because Capybara ignores `aria-label` by default. The test now selects them by that label.
- Booking times. The user asked for the booking time lists to show only possible times, leaving out past times and times after closing. An older browser test chose 9:00 a.m. today, which is now hidden later in the day, so it uses tomorrow.
- Technician availability. The user then asked to hide times when the chosen technician is off or already booked. Two older conflict tests picked a taken time, which is no longer offered, so the rival booking now lands after the time is chosen.
- Open questions. The user hasn't answered the interview questions about sorting completed jobs in Ruby or in the database, and about why the server still checks for past times.
- Scope and gaps. The transcript excludes tool calls, tool output, the attached screenshot, and system-provided context.

### 2026-12-16 · 04 · Claude Code

- Demo data. The user asked for a busy Thursday, December 16. That date is a Wednesday, and the hosted data is dated for Thursday, December 17, so Claude Code used the 17th.
- Finding. The hosted app already had demo data, which the existing seed skips. The busy day loads separately so it can be added there.
- Deployment. The user approved committing, pushing to `main`, and deploying. The hosted schedule then showed 21 visits for December 17.
- Sticking point. CI had two failures where Claude Code had predicted one. The seed failure depended on the time of day. The browser failure came from Chrome's warning about a breached test password, which covered the page. Claude Code first guessed the click came too early, and its own test ruled that out.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context.

### 2026-12-16 · 05 · Claude Code

- Dashboard history. The user asked for completed jobs on the chosen day only, with a second date picker above that table, on a separate branch.
- Sticking point. Another session was editing the same folder, so this work moved to its own Git worktree.
- Sticking point. Turbo dropped the `#job-history` anchor when the lower date form was submitted, which sent the owner back to the top. That form now submits without Turbo.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context.

### 2026-12-16 · 06 · Codex

- Findings. The owner can read a closed job at its direct history link, but the dashboard offers no path to find a closed job that never had a visit. Mobile Timeline cards omit visible time windows, and two visits for the same job have identical technician link names. Theo's hosted hours differ from the documented weekday fixture.
- Sticking point. The mobile override initially applied to the second booking tab. Closing that tab and applying the override again let the desktop and mobile sizes be verified in the QA tab.
- First fix. The user approved a Closed jobs list under a shared Job history date picker. The new browser test reached the owner dashboard and failed because the list was missing. It passed after the implementation, along with the full Rails and Chrome suites.
- Scope and gaps. The transcript excludes browser and tool calls, tool output, screenshots, and system-provided context. The assessment records the limits of role, account, and browser coverage.

### 2026-12-16 · 07 · Codex

- Booking decision. The user capped bookings at one year. The booking form and server use the calendar anniversary in Victoria, including that day, for new visits and reschedules.
- Sticking point. The sandbox blocked PostgreSQL shared memory. The tests ran against an isolated local PostgreSQL instance. The request and Chrome tests exposed the missing limit, then passed after the change.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context. Links to test files use relative paths.

### 2026-12-16 · 08 · Codex

- Employee settings. The user asked to keep former employees' records, hide them by default, and show them with a clear inactive label when the switch is on. The owner can restore access from the employee's edit screen.
- Follow-up. The user asked for confirmation before deactivation and two inactive demo accounts. The seed creates one former technician and one former office employee and preserves their status on later runs.
- Local migration. The user asked to apply the migration. Rails marked it applied in development, all 11 existing accounts were active, and the running app loaded the owner Settings and employee edit pages.
- Layout refinement. The user asked for a quiet, link-style action at the bottom left of Edit employee and a status pill in the employee details card.
- Final alignment. The user asked to center the employee table on owner Settings. The heading and table controls share the centered column.
- Sticking point. PostgreSQL needed permission to use shared memory on a disposable local instance. The first full Chrome run also timed out in the dashboard date picker. The same test order passed on retry.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context.

### 2026-12-16 · 09 · Claude Code

- Deployment. The user asked to push three commits and deploy them to Render. The build ran the migration and seeds, and the live Settings page then showed Avery and Ellis as inactive.
- Sticking point. GitHub's CI run failed three times while downloading the PostgreSQL image, during a Docker outage listed on GitHub's status page. No project code ran there. The full `bin/ci` had passed locally on the same commit, so Claude Code deployed without a passing GitHub run.
- Sticking point. The first local runs failed on the Mac's system Ruby, then on a throwaway database with the wrong text encoding. The suite passed with the project's Ruby and a UTF-8 database.
- Sticking point. Once CI could run, a date picker browser test failed, then passed on a rerun. The cause wasn't found, and the user chose not to keep looking.
- Follow-up. The user asked to bring `render.yaml` up to date. It was missing the seed step and three demo variables that Render already had. The deployment notes were corrected to match.
- Open questions. The user hasn't answered the interview questions about why the migration was safe while the old version was still running, and about why `DEMO_PASSWORD` uses `sync: false`.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context.

### 2026-12-16 · 10 · Claude Code

- Review. The user asked for an adversarial review before submitting. It ran before session 09 and was added to this index later.
- Findings. The README lacked assumptions, next steps, and AI use. Employees couldn't be deactivated and bookings had no upper limit. Both were fixed in sessions 07 and 08. An empty notes request clearing a technician's notes and the block on older phones were still open. Session 12 covers both.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context. Some short progress notes may be missing, because saved chat files don't always contain them.

### 2026-12-16 · 11 · Claude Code

- Final check. The user asked for a check against the brief and the shortest README that still has everything required. The README was missing assumptions, next steps, AI use, and the live link.
- Sticking point. macOS blocked the brief PDF, even after the user granted folder access. The first check used the summary in session 01. The user then pasted the text, which says the AI transcripts are required.
- Transcripts. Claude Code compared its earlier logs with the saved chats, added the missing messages and session 10, and restored the shortened summaries. The Codex transcripts weren't compared, because the user chose to leave that for now. Session 04 ends before the Render setup was finished.
- Scope and gaps. The transcript excludes tool calls, tool output, system-provided context, and the text of the brief. "Tool loaded." appeared as a user message but came from the tool, so it's left out. Local paths are marked `[redacted]`. It stops before the assistant's last short reply.

### 2026-12-16 · 12 · Claude Code

- Notes fix. The user asked to address the lost technician notes found in session 10. The new tests failed first, and confirmed both the empty request and the older tab. Finishing a visit had the same two problems, so the fix covers both buttons.
- Scope decision. The user isn't concerned about the app not opening on older phones, so that stays as it is.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context. It stops before the assistant's final summary.

### 2026-12-16 · 13 · Claude Code

- Dashboard comparison. The user wanted a better overview for the owner without trend charts, because there isn't enough data for them. Yesterday's totals now sit beside today's on the Scheduled and Completed cards.
- Change of meaning. The Scheduled card counted only visits that hadn't started, so yesterday's figure would usually be close to 0. The user chose to count every visit booked that day, for both days.
- Scope and gaps. The transcript excludes tool calls, tool output, and system-provided context. The user answered the question about the Scheduled card by choosing an option, and its small card previews are left out. It stops before the assistant's final summary.
