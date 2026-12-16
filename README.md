# Service Job Tracker

A Rails app for the Victoria service company. So far it has staff sign-in, a homepage, and a liveness endpoint. [Project decisions](docs/decisions.md) · [AI conversation index](docs/ai-sessions/index.md)

## Run from a fresh clone

Use Ruby 3.4.13 (see `.ruby-version`), Bundler 2.6.9, and PostgreSQL 18. Rails is locked to 8.1.4.1. Start PostgreSQL and use a local role that can create the development and test databases. The default connection uses the local PostgreSQL socket and your OS username. Set `PGHOST`, `PGPORT`, `PGUSER`, and `PGPASSWORD` when your PostgreSQL setup needs them.

```sh
bin/setup --skip-server
bin/rails server
```

`bin/setup` installs locked gems, prepares the database, and builds the Tailwind stylesheet. Open <http://127.0.0.1:3000/> and sign in as `sam@example.com` with the local demo password in `db/seeds.rb`. If your database existed before sign-in was added, run `bin/rails db:seed` to create the accounts. Check liveness with `curl -i http://127.0.0.1:3000/up`. Rails serves HTTP 200 with a static HTML page whose `<body>` is empty. The endpoint checks whether Rails is running and carries no customer or job details.

## Tests and CI

```sh
bin/rails test
bin/rails test:system
# Or run the same setup and checks used in CI
bin/ci
```

Minitest's request tests cover `GET /up` and sign-in, including expiry, forged requests, and repeated attempts. The system tests use Capybara and Selenium to sign in and out in headless Chrome. Install Chrome for those tests and let Selenium find a matching ChromeDriver, or put a matching driver on your PATH. Capybara is pinned to an [upstream commit](https://github.com/teamcapybara/capybara/pull/2868) that fixes session cleanup with Chrome 158 and later. GitHub Actions runs `bin/ci` against a disposable PostgreSQL 18 service, matching the local database engine and major version.

`bin/ci` prepares the test database, checks that Zeitwerk can eager-load the Rails application, and runs the unit/request suite and browser suite. It also runs RuboCop with the Rails Omakase style rules, Brakeman for Rails security warnings, and Bundler Audit against the current Ruby advisory database for vulnerable locked gems.

The GitHub Actions job creates a fresh test database in a disposable PostgreSQL service published on the runner’s loopback address. Its repository token has only `contents: read`, and checkout discards its credentials after fetching the code. [GitHub token permissions](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#permissions) · [Checkout configuration](https://github.com/actions/checkout)

## Production configuration

Keep production values out of Git and Actions CI. The [Render deployment plan](docs/render-deployment.md) covers pricing, the Blueprint, and deploy and rollback steps. `DATABASE_URL` and `SECRET_KEY_BASE` are set in Render’s dashboard. Git ignores `.env*`, the Rails master key, and Rails credential files. The CI job uses a disposable test database and requires no project secrets.

## Rails folders

| Folder | What lives there |
| --- | --- |
| `app/` | Controllers handle requests, views render HTML, and models will represent stored records. `app/javascript/` holds Hotwire code and `app/assets/` holds styles and other assets. |
| `bin/` | Project commands such as `bin/rails`, `bin/setup`, and `bin/ci`. |
| `config/` | Routes, database and environment settings, and the import map. The import map tells the browser where JavaScript modules such as Turbo and Stimulus live, so this app can load them without a JavaScript bundler. |
| `db/` | Database migrations and schema as tables are added, plus `seeds.rb` for demo data. |
| `test/` | Minitest request and real-browser system tests. Rails also reserves folders for model tests and fixtures. |
| `lib/`, `script/`, `vendor/` | Places for custom tasks and supporting code, project scripts, and third-party files. |
| `public/` | Static files Rails can serve directly, such as the standard error pages. |
| `log/`, `tmp/` | Runtime logs and temporary files such as PID files and failure screenshots. |

`log/development.log` is where Rails records local requests, controller actions, timings, and database activity. Use it to trace what happened after a request. Tests write to `log/test.log`. Git ignores the generated logs and temporary files.

Git tracks files. Empty directories such as `log/`, `tmp/pids/`, and `test/fixtures/files/` therefore need a placeholder to appear in a fresh clone. Rails puts a zero-byte `.keep` file in each of those directories. It’s an ordinary file that gives Git a path to track.
