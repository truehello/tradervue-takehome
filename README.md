# Fieldwork Service Tracker

A Rails app for a home-service company in Victoria, BC. The office books visits, technicians update them from their phones, and the owner sees what needs attention. Built with Rails 8.1, Hotwire, Tailwind, and PostgreSQL.

**Live demo:** <https://service-job-tracker.onrender.com/> (free hosting, so the first load can take about a minute)

The sign-in page has a one-click login for each role. All the data is fictional.

| Login | What to try |
| --- | --- |
| Office | Book, reschedule, or cancel a visit |
| Technician | Start a visit, add notes, and finish it or ask for a return visit |
| Owner | Check late visits and jobs waiting for a return, or manage employees |

## Setup

You need Ruby 3.4.13 and PostgreSQL 18, with a database role that can create databases. Rails connects through the local socket as your OS user. Set `PGHOST`, `PGPORT`, `PGUSER`, or `PGPASSWORD` if yours differs.

```sh
git clone https://github.com/truehello/tradervue-takehome.git
cd tradervue-takehome
bin/setup
```

This installs the gems, loads the demo data, and starts the app at <http://127.0.0.1:3000>. Run `bin/rails demo:reset` to replace the jobs with a fresh set dated from today.

`bin/ci` runs the tests, linter, and security checks. The browser tests need Chrome.

## Assumptions

- Visits run between 7 a.m. and 7 p.m. Victoria time, in half-hour steps, for at least an hour. They can be booked up to a year ahead.
- A technician can't have overlapping visits. The database enforces this, even if two people book at the same moment.
- A job can have several visits, so a return visit stays with the original repair.
- The office confirms times with customers by phone and allows for travel between visits.
- Technicians see only their own visits, without customer phone numbers. The owner sees everyone's visits but can only edit employees.

[Project decisions](docs/decisions.md) has the reasons and trade-offs.

## Next steps

- Email or text customers when a visit changes. Email would also allow password resets.
- Fix the sign-in limit on the live site, where visitors can share one limit because of the hosting proxy.
- Let technicians call customers from the app.
- Let the office reopen a closed job.
- More historical data and tables to provide the owner with a better overview of how the business is going.

## How I used AI

I used Codex and Claude Code to write the code and tests. I decided the scope, the booking rules, and what each role can do.

- **Ground rules:** [AGENTS.md](AGENTS.md) asks both tools for small changes that start with a failing test.
- **Unattended work:** Claude Code built much of the app overnight. The choices it made alone are [listed for review](docs/decisions.md#assumptions-made-while-building).
- **Cross-checking:** I had Codex review that work. It found that a technician could still start a visit after it was reassigned, which is now fixed and tested.

The [AI session index](docs/ai-sessions/index.md) links the transcripts and notes where I got stuck or changed my mind.
