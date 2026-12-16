# Service workflow

## First version

- Use demo data for one company in Victoria, BC, with eight technicians, two office staff, and one owner. Show and book visits in Victoria local time.
- The office books, reschedules, and cancels visits. Each visit reserves one technician for a time window. The office leaves room for travel when choosing times.
- Unassigned work stays in the office queue. The office confirms the time window by phone only after assigning a technician and saving the booking successfully.
- Offer booking hours from 7 a.m. to 7 p.m. in half-hour steps. Default to two hours with a minimum of one hour. Offer only times that haven’t passed and when the chosen technician is free. Reject new bookings and reschedules with a start time in the past.
- New bookings and reschedules can use dates through the calendar anniversary of today in Victoria.
- A technician’s visit windows can’t overlap. If two office workers try to book the same technician for overlapping times, the first successful booking keeps the slot and the second receives a conflict.
- Signed-in technicians see jobs through their assigned visits and can record progress, outcomes, and notes for those visits. Only the owner can access the company-wide read-only dashboard.

I’m treating 7 p.m. as the latest scheduled end, with both starts and durations on the half-hour grid. With a one-hour minimum, the last available start would be 6 p.m.

## When a job needs a second visit

| Event | Visit | Job |
| --- | --- | --- |
| The office books Sam to fix a leaking tap. | The first visit is scheduled. | Open |
| Sam arrives and starts the work. | The first visit is in progress. | Open |
| Sam needs a part and finishes the visit. | The first visit is completed with a note about the part. | Open and needs a return visit |
| The office books a return after the part arrives. | A second visit is scheduled on the same job. | Open with a return visit booked |
| Sam installs the part and fixes the leak. | The second visit is completed with a repair note. | Complete |

For the first version, let the technician indicate whether they finished the repair or the job needs another visit. The office schedules the return. If the customer cancels the return visit, free the time slot and put the open job back in the follow-up queue. If the customer abandons the repair, the office closes the job with a reason.

Technicians can still record progress and outcomes after a visit’s scheduled end. If the technician leaves with work remaining for another day, keep the original visit and book a new visit on the same job.

## Screens for the walkthrough

| Who | What they need on screen |
| --- | --- |
| Office | A day schedule across the eight technicians, a queue of unassigned work (including jobs needing a return visit), and a booking form that shows a conflict if the chosen slot is taken. |
| Technician | The Jobs page opens on today’s assigned visits on a phone, with the next scheduled visit at the top and completed visits at the bottom. The technician can pick another day. The visit detail shows the customer address and problem, earlier visit notes, and actions to start or finish the visit. |
| Owner | Today’s scheduled, in-progress, and completed visit counts, followed by the read-only technician schedule with service addresses. Links to overdue visits, jobs awaiting a return, and completed and closed jobs. Opening a job shows its service address, visit history, and how the job ended. |

## Database and hosting under consideration

- The current preference is Render Postgres. A range exclusion constraint can reject overlapping windows per technician on booking and rescheduling. Model adjacent windows so a visit starting at noon can follow one ending at noon. Render supports the `btree_gist` extension needed to combine technician equality with time-range overlap. [PostgreSQL range constraints](https://www.postgresql.org/docs/18/rangetypes.html#RANGETYPES-CONSTRAINT) · [Render Postgres extensions](https://render.com/docs/postgresql-extensions)
- SQLite on one Render instance can enforce the half-hour schedule with a unique technician and slot-start pair. Reserve or replace all slots for a visit in one transaction and roll back the whole change on a conflict. Render’s persistent disk keeps the database across deploys and limits the service to a single instance. [SQLite uniqueness](https://www.sqlite.org/lang_createtable.html#unique_constraints) · [SQLite transactions](https://www.sqlite.org/lang_transaction.html) · [Render disk limits](https://render.com/docs/disks#disk-limitations-and-considerations)

## Stretch goal

- Send customers an email or text when their job status changes.
