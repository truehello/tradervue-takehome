# Service job tracker decisions

Use this plan alongside the [service workflow](service-workflow.md) for the booking and return-visit walkthrough.

## Scope and stack

Build for one home-service company in Victoria, BC, with fictional data for eight active technicians, two active office staff, and one owner. Use Victoria local time for the schedule and for the owner’s “today” counts. The brief requires a current Rails version with Hotwire (Turbo and Stimulus). We chose Tailwind for styling.

The first version covers office scheduling, a technician’s phone view, and an owner-only dashboard. Confirm bookings and changes by phone. Automated customer emails or texts when a job changes status are a stretch goal.

The first runnable slice is a homepage and a Rails liveness endpoint. It uses Ruby 3.4.13, Rails 8.1.4.1, Hotwire via import maps, Tailwind, and Minitest. Development, test, and GitHub Actions all use PostgreSQL 18. The liveness endpoint returns a fixed response with an empty HTML body.

CI builds a fresh PostgreSQL test database and runs Rails eager loading, unit and request tests, Chrome system tests, RuboCop, Brakeman, and Bundler Audit. The workflow’s only repository-token permission is `contents: read`. The user will set production environment variables manually when deploying.

The project will be published in a public GitHub repository.

The app is live at <https://service-job-tracker.onrender.com/> on Render’s free web and PostgreSQL 18 plans. The user chose to stay on the free plans while building. The web service spins down when idle, and the database expires January 14, 2027. Revisit upgrading before reviewers use the app. Deploys are manual, and migrations and seeds run at the end of the build. The services were created separately, and `render.yaml` records their settings without controlling them. See the [Render deployment plan](render-deployment.md).

## Jobs, visits, and booking

- **A job can have multiple visits.** Each visit has one technician, one reserved time window, and its own progress and notes. We considered one visit per job. If Sam needs a part and comes back tomorrow, keeping both visits on the same job preserves the history of one repair.
- **Assign before confirming.** Unassigned work stays in the office queue. Confirm a window with the customer after assigning a technician and successfully saving the visit. The office leaves travel time between visits where needed.
- **Book in half-hour steps.** Booking hours are 7 a.m. to 7 p.m. Victoria time. Visits default to two hours and can be as short as one hour. Reject new bookings or reschedules with a start time in the past. Technicians can still finish recording an existing visit after its scheduled end.
- **Book up to one year ahead.** New visits and reschedules can use dates through the calendar anniversary of today in Victoria, including the anniversary itself. From February 29, the last date is February 28 of the following year. The booking form and server use the same limit.
- **Protect the schedule on save.** Two office staff can see the same opening. Enforce the overlap rule in the database so only one conflicting booking can succeed. Adjacent windows are allowed. Sam can take a noon visit after one that ends at noon.
- **Keep the repair open when work remains.** The technician records the outcome of each visit. If the work carries over to another day, the office books a new visit on the same job. The proposed default lets the technician mark the job complete when the repair is finished.

### Schedule views

The schedule opens on the timeline, which has a row for each technician and shows who is free. A **Timeline / List** switch changes it to one list of the day’s visits from every technician, earliest first, with the customer and address. Both leave out canceled visits and show the Unscheduled list underneath.

The chosen view is part of the page address (`view=list`), so it stays while moving between days and can be bookmarked. It isn’t remembered after leaving the schedule.

Timeline cards show the job title on one line, then the service address in slightly larger, darker text than the customer’s name. The time is in the card’s hover text and accessible name. The title uses the status accent colour, and an icon and label sit in a pill at the bottom left. Narrow cards can show the icon alone. List uses neutral job titles, repeats the status pills, and shows the time for each visit.

Visit status pills use the same colours and icons across the schedule, technician screens, job histories, and dashboard counts. Scheduled uses a blue calendar, in progress uses an amber clock, and completed uses a green check. Canceled visits use a grey cross.

The Scheduled and Completed cards at the top of the owner dashboard show yesterday’s total in smaller text beside today’s, because there isn’t enough data yet for trend charts. **Scheduled** counts every visit booked for the day that wasn’t canceled, including those already started or completed. It used to count only visits that hadn’t started. For example, if yesterday had 10 booked visits and 9 were completed, the old count would show 1, which makes a busy day look quiet. **Completed** counts visits, not finished repairs. Today’s Completed figure builds through the day, while yesterday’s covers the whole day. In progress has no comparison. The status pills above the displayed day’s schedule still count visits by their current status, so Scheduled there means not started.

The owner dashboard puts the technician schedule directly below today’s counts. It opens on today’s timeline and shares the office date picker and Timeline / List switch. Changing the displayed day keeps the dashboard’s top counts on today. Both views show service addresses and link to read-only job histories.

Below the fold, **Job history** shows two lists for the displayed day in Victoria time. **Completed jobs** lists finished repairs by completion time, latest first. **Closed jobs** lists jobs closed without finishing by closure time, latest first, including jobs that never had a visit. Both lists link to read-only job histories, where the owner can read the closure reason. Either date picker changes the schedule and both lists. Using the lower one returns to Job history. Late visits and jobs waiting for a return visit always show the current backlog, whichever day is displayed.

The technician’s **Jobs** page opens on today in Victoria and shows one day of assigned visits at a time. It uses the same date picker as the office schedule, with previous day, **Today**, and next day buttons and a date menu. The next scheduled visit that hasn’t started is highlighted at the top, and other unfinished visits follow in time order. Completed visits go at the bottom, also in time order, on a muted card that keeps its status pill. Returning from a visit opens the day it was scheduled for.

### Adding a job and booking it on one page

The user agreed to a single **Book job** page, so the office can do everything during one phone call. It replaces the separate "Add job" page. The schedule and each customer’s page link to it.

- **Both or neither.** The job and its visit are saved in one database transaction. If the technician is already booked, neither is saved and the form keeps what was typed. [`JobBooking`](../app/models/job_booking.rb) does this and reuses the same booking rules as every other visit.
- **Schedule later** saves the job alone, and it appears in the Unscheduled list.
- **Start and end times** replace start and length on every booking form. Choosing a start suggests an end two hours later. Changing the start afterwards keeps the visit the same length.
- **Only times that can be booked are offered.** For today, the lists leave out starts that have passed in Victoria time. The last start is 6 p.m. and the last end is 7 p.m. End times begin an hour after the chosen start. Once today’s last start has passed, the date field begins at tomorrow. The server still checks the times on saving, since a form can sit open. Choosing a technician also leaves out their days off, hours outside their shift, and existing visits. Rescheduling ignores the visit being moved, so its own time stays available. If availability can’t be loaded, the lists go back to company hours and the server still refuses a taken time.
- **Add customer** opens the customer form, then returns with the new customer chosen. Anything already typed on the Book job page is lost, so the customer is the first question.

### Customer names and addresses

The user asked for more detailed customer records: first name, last name, street, city, and province, plus the phone number. They decided against a postal code. All of these are required. Province is a list that starts on British Columbia.

- **A job keeps its own service address.** Book job fills it in from the customer, and the office can change it, for example when a landlord calls about a rental. If a customer moves, their earlier jobs keep the address where the work was done.
- **Search** looks in the full name, phone number, the customer’s address, and the addresses of their jobs.
- **Demo customers** are 84 invented people with made-up street names in towns around Victoria. The street names weren’t checked against a map. Phone numbers come from the 555-0100 to 555-0199 range reserved for fiction.

### Demo data

The user asked for a busy past two weeks and lighter bookings over the next two, ready for the hosted demo. [`demo_weeks.rb`](../db/seeds/demo_weeks.rb) adds these around the hand-written situations in [`demo_jobs.rb`](../db/seeds/demo_jobs.rb).

- **Past weekdays** have roughly 7 to 10 finished visits, and Saturdays have 3. A few were canceled and rebooked, and some repairs took two visits.
- **Coming weekdays** start at about 8 visits and thin out to 1. Sam is left free tomorrow for the booking demo. Nothing is added on December 25, December 26, or January 1.
- **The demo day is busy.** The user asked for Thursday, December 17 to look busy without being fully booked. [`demo_busy_day.rb`](../db/seeds/demo_busy_day.rb) adds 16 visits, so every technician has two or three and some free time. It loads separately, so the hosted app, which already has the other demo data, gets these visits on its next deploy. It adds them once, leaves existing bookings alone, and does nothing after the demo day.
- **Dates count from the day the data is loaded.** Nobody works through the visits on a hosted demo, so each day that passes leaves more of them listed as late on the owner’s dashboard. The user isn’t worried about data going stale after the demo, so there’s no refresh for the hosted app.
- **Job dates come from the visits.** The hand-written jobs are phoned in five days before the demo day, and a finished repair is completed when its visit ends. Both used to be the moment the seed ran, so the tests failed whenever CI ran after 8 a.m. Victoria time.
- **Loading early.** Setting `DEMO_DATE`, such as `2026-12-17`, dates everything around that day. The app can then be deployed the day before the demo.
- **All or nothing.** The demo data loads in one transaction, so a failed load leaves nothing behind and the next run can try again.

### How the booking rules are enforced

- **Overlaps.** [`visits_no_technician_overlap`](../db/migrate/20261216080100_create_visits.rb) is a PostgreSQL exclusion constraint on each technician's time window. Canceled visits are left out of it. If two people save at the same moment, the database accepts one and the other sees "Sam is already booked during that time." A test races two bookings on separate connections ten times.
- **Old forms.** The booking form remembers which version of the job or visit it was opened with. If a coworker booked or changed it since, the save is refused, so the same job can't be booked twice by accident. The office can still book a second visit on purpose.
- **Old notes.** The technician's visit page works the same way. If Sam saves notes in one tab and then saves or finishes from an older tab, the save is refused. The page shows the saved notes beside what Sam just typed, and saving again goes through. A request that leaves out the notes field is refused too, so it can't clear them. Sam can still clear the notes on purpose.
- **Order of steps.** A visit goes from scheduled to in progress to completed. Only a scheduled visit can be rescheduled or canceled.

### Assumptions made while building

Claude Code chose these while working unattended. Change any that don't fit.

- A technician can start a visit on its scheduled day or later, not before.
- A visit that needs a return must have a note saying what's needed. Technicians can correct notes after finishing, but not the outcome.
- A job completes when its latest completed visit finished the repair and no other visit is arranged. If one is still booked, the job stays open until that visit is done or canceled.
- A completed visit keeps its whole window, even if the work ended early.
- Technicians see the customer's name and address but no phone number. Canceled and reassigned visits disappear from their view.
- The owner sees customer names, visit notes, and service addresses. The office handles customer phone calls and can see phone numbers.
- The app reminds the office to call the customer after each booking or cancellation. It doesn't record whether the call happened.

## Who can do what

| Role | Access and actions |
| --- | --- |
| Office | View schedules and the unassigned queue, manage customer details, and book, assign, reschedule, or cancel visits. Close a job that won’t be finished, with a reason. Confirm changes with customers by phone. |
| Technician | Sign in to see jobs through their own assigned visits. View the information needed to do the work and update the status and notes on their own visits. |
| Owner | Access the company-wide read-only dashboard and its job history views. Use Settings to add employees and edit their details, roles, and weekly hours. |

### Employee settings

- Only the owner can open Settings or submit employee changes. The heading, controls, and employee table share a centered column. The directory includes Office and Service technician accounts. Changing the role changes access on the employee’s next request. Resolve a technician’s scheduled and in-progress visits before moving them to Office. Past visits keep their original assignee.
- **Edit employee** shows the employee’s status beside **Role** and places the deactivate or reactivate action at the bottom left. Deactivation asks for confirmation and explains the effect on sign-in. Settings opens with active employees only. **Show inactive employees** adds the other rows with an **Inactive** badge. Deactivation keeps the employee record and visit history, ends current sessions, and prevents sign-in. For example, if Sam leaves, the office must reassign, cancel, or finish Sam’s open visits first. Sam remains on past visits and is taken out of the booking choices. Reactivating the account lets Sam sign in again.
- The demo seeds include Avery, a former service technician, and Ellis, a former office employee. Both start inactive. Rerunning the seeds preserves their current status.
- Enter one recurring shift per day in Pacific time, from 7 a.m. to 7 p.m. in half-hour steps. Leave both times Off for a day off. New employees start with Monday through Friday. Existing staff use the full booking day each day until the owner saves their hours. Theo’s seeded office account demonstrates a saved weekday schedule.
- On the technician timeline, saved hours appear beside the technician’s name. New bookings and reschedules must fit within those hours. For example, if Sam works 9 a.m. to noon on Monday, a 10 a.m. to noon booking fits. Existing visits remain assigned when hours change, and the office can move them if needed. Office hours are recorded for reference.
- The owner sets an initial password of at least 12 characters and shares it privately. Forgotten passwords still follow the server-side process below.

## Staff sign-in

- **One account per person.** Staff don’t share logins, and there is no public sign-up. The owner adds staff in Settings. `db/seeds.rb` provides fictional demo accounts.
- **No password recovery, because the app sends no email.** We chose not to implement email in this project, and a reset link depends on it. That is the only reason it's left out. Until email exists, someone with access to the server has to reset a forgotten password. Revisit it if we add customer email updates.
- **Passwords are stored as bcrypt hashes.** A wrong password and an unknown email get the same message.
- **Sessions last 12 hours from sign-in,** matching the 7 a.m. to 7 p.m. booking day. The server checks the age on every request. Activity doesn't extend it, so someone can be signed out mid-task. Signing out deletes that browser's session, so a copied cookie stops working.
- **Cookies** are signed, hidden from JavaScript, `SameSite=Lax`, and HTTPS-only in production. Pages are marked `no-store` so Back can't show one after sign-out.
- **Forged requests** are refused by Rails' authenticity token on every form that changes something.
- **Ten sign-in attempts per IP address in three minutes.** Successful sign-ins count too. People in one office may share an address, so they share the limit. An attacker using many addresses isn't stopped by this.
- **Test logins.** The sign-in page has one button each, under "Explore the demo," for a fictional office worker, technician, and owner, so a demo can switch roles without typing. They need no password, so they're on in development and tests only. Production needs `DEMO_LOGINS=true`, and anyone who can open the site could then sign in as any of the three and use that role’s features, including owner Settings.

- **Straight to work after signing in.** The office lands on the schedule, a technician on their visits, and the owner on the dashboard. There is no separate homepage, so `/` sends each person to that same screen. Someone who opened a particular page first still goes to that page. The user asked to hide the health check button for now. `/up` still answers, because Render uses it to check the app.

## Look and feel

The user supplied four screenshots of a design called Fieldwork (sign-in, schedule, booking, and customers) and asked for the app to match. The app now uses that name, logo, and style on every screen, including the technician and owner pages the screenshots didn’t cover. Shared colours and controls are in [`application.css`](../app/assets/tailwind/application.css). Icons and status colours are in [`application_helper.rb`](../app/helpers/application_helper.rb).

The screenshots also show these features, which aren’t built because they change how the app works:

- An "En route" status for visits.

The timeline starts at 7 a.m. and ends at 7 p.m. to match booking hours, where the screenshot shows 8 a.m. to 6 p.m.

## Where permissions live

[`app/policies/access_policy.rb`](../app/policies/access_policy.rb) lists every page each role can open. Rails checks it before each action, and anything not listed is refused. The role comes from the user's database row on every request, so a role sent in a form, address, or cookie is ignored, and a role change applies on the next click. Links are hidden when a role can't use them, but the server check is what protects the page.

Starting a visit checks the signed-in technician against the assignment again while the visit is locked. If the office has reassigned it, the former technician gets the same not-found page as for any visit assigned to a coworker.

## When a visit is canceled

The office cancels a scheduled visit. Keep the original appointment and its canceled status in the job history, free the technician’s reserved window, and remove the visit from the active schedule. Keeping the record shows what was originally booked. When work remains and there’s no other visit scheduled or in progress, the job returns to the office queue. If another visit is already arranged, keep it on the schedule. The office calls the customer to confirm the change when needed.

The cancellation confirmation shows the technician, date, and time window. The server checks the version from the confirmation against the locked visit. If the appointment changed, the office sees the current appointment and must confirm again.

## When a customer abandons a repair

The office closes the job and must give a reason, such as "Customer hired someone else." The user chose this so an abandoned job doesn’t stay in the office queue forever. The job leaves the queue and the owner’s list of jobs waiting for a return. Its visits, notes, and reason are kept, and the office and owner can both read the reason.

Closed is separate from complete, so the history doesn’t suggest the repair was finished. A job with a visit scheduled or in progress can’t be closed until that visit is canceled or finished. The database refuses a closed job with no reason, or one that is both closed and complete. Booking and closing lock the same job row, so if they happen at the same moment only one is saved.

Claude Code made two smaller choices to review. The reason is free text of up to 500 characters, not a fixed list. A closed job can’t be reopened, so if the customer calls back or it was closed by mistake, the office adds a new job.

## How we’ll protect customer details

- **Collect and display what each role needs.** The proposed first version keeps name, phone number, home address, service address, and work notes as needed. Office staff get the contact details they need for calls. Technicians get the service address and work instructions for assigned visits. The owner sees service addresses on the dashboard schedule and in job history. Customer phone numbers are available in the office view.
- **Check access on the server.** Require sign-in and enforce the role and visit assignment on every request that reads or changes a record, including direct links and Turbo requests. Serve the hosted demo over HTTPS. [OWASP authorization guidance](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html#validate-the-permissions-on-every-request) · [Rails security guide](https://guides.rubyonrails.org/security.html#session-hijacking)
- **Keep customer data out of shared materials.** Use fictional customer details in seed data, screenshots, and AI sessions. Filter customer contact fields, addresses, and free-text job notes from request logs. Keep deployment credentials out of the repository. [Rails log filtering](https://guides.rubyonrails.org/security.html#logging) · [OWASP logging guidance](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html#data-to-exclude)

## Choices to revisit

| Topic | Current direction and trade-off |
| --- | --- |
| Closing time | Built with 7 p.m. as the latest scheduled end, so a one-hour visit can start at 6 p.m. A 6:30–7:30 p.m. visit is refused. Revisit if 7 p.m. should be the cutoff for starts instead. |
| Database and hosting | Use PostgreSQL 18 during development and testing. Its exclusion constraint expresses the overlap rule directly for each technician’s time ranges. We considered SQLite, where unique half-hour slots reserved in a transaction can enforce the same rule. On a Render disk, that setup is limited to a single service instance. Render Postgres remains the hosting preference. [PostgreSQL range constraints](https://www.postgresql.org/docs/18/rangetypes.html#RANGETYPES-CONSTRAINT) · [SQLite uniqueness](https://www.sqlite.org/lang_createtable.html#unique_constraints) · [SQLite transactions](https://www.sqlite.org/lang_transaction.html) · [Render disk limits](https://render.com/docs/disks#disk-limitations-and-considerations) |
| Reopening a closed job | Not built. The office adds a new job instead, so the earlier visits stay on the old one. Revisit if customers often come back. |
| Older phones | The app only opens in modern browsers, so an out-of-date phone gets a notice instead. The user isn't concerned about this. |
| Contact details | Revisit technician access to customer phone numbers if field staff need to call directly. |
| Customer updates | Keep phone confirmation in the first version. Revisit automated email or text status updates after the core workflow is working. |

## Five-minute demo

Run `bin/rails demo:reset` first. It sets up everything below, dated from today. The job to finish as Sam is "Leaking kitchen tap."

Prepare fictional records for two unassigned jobs, one visit in progress for Sam, and a visit assigned to a different technician. Open separate signed-in sessions for both office staff, Sam, and the owner. Use the next bookable day for the scheduling example.

| Time | Try this | Expected result |
| --- | --- | --- |
| 0:00–1:20 | Open Sam’s schedule in both office sessions. Book one queued job from 10 a.m. to noon. From the other session’s old view, try booking Sam from 11:30 a.m. to 12:30 p.m. for the other job. | The first job has an assigned visit and can be confirmed. The second save reports an overlap and the other job stays in the queue. |
| 1:20–2:20 | As Sam, finish the in-progress visit with a note that a part is needed. | The visit is completed, the repair stays open, and the job appears in the office queue for a return visit. |
| 2:20–3:40 | As office staff, book the return and then cancel it. | Both visits remain in the same job’s history. The return shows as canceled, its time is available again, and the open job returns to the queue. |
| 3:40–5:00 | As Sam, open the seeded coworker’s visit link and the dashboard link. Then open the dashboard as owner. | Sam sees neither the coworker’s customer details nor the company dashboard. The owner can see today’s counts and the job awaiting a return booking. |
