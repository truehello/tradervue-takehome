# Render deployment plan

The [Blueprint](../render.yaml) defines a Ruby web service and a managed PostgreSQL 18 database in Oregon. The database's internal URL is linked to the web service, and external database access is disabled. The web service has automatic deploys turned off.

## Cost and plan choice

The user chose to stay on Render's free plans while building.

| Resource | Now | Paid option, estimated USD per month |
| --- | --- | ---: |
| Web service | Free | $7.00 for 0.5 CPU, 512 MB RAM |
| PostgreSQL 18 | Free, 1 GB fixed storage | $6.30 for 0.1 CPU, 256 MB RAM, and 1 GB storage |
| Total | **$0** | **$13.30** |

Paid prices were checked December 15, 2026, before tax or usage overages. The free plans have these limits:

- The web service spins down after 15 minutes without traffic. Render warns that the next request can be delayed by 50 seconds or more.
- The database expires January 14, 2027. Render then allows 14 days to upgrade it before deleting it and its data. Free databases have no backups.
- Free web services have no pre-deploy step or shell.

Before reviewers use the app, upgrade the web service to avoid the slow first load. Upgrade the database before January 14 if the app must stay available after that. [Render pricing](https://render.com/pricing) · [Blueprint fields](https://render.com/docs/blueprint-spec) · [Free plan limits](https://render.com/docs/free)

## Build, migrate, and start

1. Render's **build** installs the locked gems and precompiles assets. `SECRET_KEY_BASE_DUMMY=1` is scoped to the asset command.
2. The build then runs `bin/rails db:migrate` and `bin/rails db:seed`. If either fails, the build fails and the current version stays live. A migration can finish even if the later deploy fails, so keep each one compatible with the version already running. On a paid web plan, move both commands to `preDeployCommand`.
3. **Start** binds Puma to `0.0.0.0` and reads Render's `PORT` environment variable, which defaults to `10000`. Render checks `GET /up` for Rails liveness. That endpoint can respond even if PostgreSQL is unavailable. A process restart starts the existing release with its environment and database. Migrations and seeds run only during a build. [Deploy steps](https://render.com/docs/deploys#pre-deploy-command) · [Port binding](https://render.com/docs/web-services#port-binding)

Runtime writes to the web service's filesystem are ephemeral. Keep durable records in managed PostgreSQL, whose storage is independent of web restarts and redeploys. This Blueprint uses no web disk. [Render filesystem and disks](https://render.com/docs/disks)

## Host, signing key, and connections

- **Trusted host.** Rails permits the hostname Render supplies in `RENDER_EXTERNAL_HOSTNAME`. A local production run defaults to `localhost`. An unexpected `Host` is rejected with HTTP 403, including on `/up`. Before attaching a custom domain, add it to the Rails allowlist because Render can use a verified custom domain for health probes. [Render environment variables](https://render.com/docs/environment-variables#render_external_hostname) · [Health check host headers](https://render.com/docs/health-checks)
- **Signing key.** Set a stable `SECRET_KEY_BASE` in Render's dashboard. Rails derives keys from it for cookies and signed messages. Keep it stable across normal deploys, restarts, and rollbacks so earlier cookies and messages remain valid. The Blueprint prompts for the value with `sync: false`. This app uses environment variables for secrets. [Rails session security](https://guides.rubyonrails.org/security.html#session-storage) · [Render secret values](https://render.com/docs/blueprint-spec#prompting-for-secret-values)
- **Web TLS.** Render provides the public certificate and redirects HTTP to HTTPS. Puma listens behind that proxy. Rails uses `assume_ssl` to treat proxy requests as HTTPS and `force_ssl` for HSTS and secure cookies. [Render-managed TLS](https://render.com/docs/tls) · [Rails session security](https://guides.rubyonrails.org/security.html#session-hijacking)
- **Database TLS.** The web service uses Render's same-region internal URL with `PGSSLMODE=require`. This requires encryption in transit. Render's internal Postgres certificates are self-signed, so its internal service does not support certificate verification with `verify-full`. [Render internal database connections](https://render.com/docs/postgresql-creating-connecting#ssl-modes-for-internal-connections)

## PostgreSQL permissions and booking conflicts

Render lists `btree_gist` for PostgreSQL 18. It is a trusted extension, so a regular role with `CREATE` on the database can enable it. The migration role also needs permission to create tables in its schema and ownership of the visit table to add its constraint. The planned exclusion constraint combines technician equality with overlap of half-open time ranges. Apply it to visits that reserve time so canceled visits release their slots. [Render extensions](https://render.com/docs/postgresql-extensions) · [PostgreSQL btree_gist](https://www.postgresql.org/docs/18/btree-gist.html) · [PostgreSQL range constraints](https://www.postgresql.org/docs/18/rangetypes.html#RANGETYPES-CONSTRAINT)

After provisioning, verify the actual database role before the first scheduling migration:

```sql
SELECT current_user,
       has_database_privilege(current_user, current_database(), 'CREATE') AS can_create_extension,
       has_schema_privilege(current_user, 'public', 'CREATE') AS can_create_tables;

SELECT name, installed_version
FROM pg_available_extensions
WHERE name = 'btree_gist';
```

## Local production rehearsal

Ran the asset build, migration and seed commands, and Puma in production mode with a temporary signing key and TLS-enabled PostgreSQL 18.7. The current application has no job fixtures, so the rehearsal used a fictional booking in a probe table in the disposable database.

- Trusted requests to `/` and `/up` returned HTTP 200. The homepage sent HSTS and a secure session cookie. The untrusted host returned HTTP 403 on both routes.
- A non-superuser database owner installed `btree_gist` and added the exclusion constraint. Two concurrent overlapping writes for one technician left the first booking intact and rejected the second. Adjacent windows and overlap for different technicians were accepted.
- After restarting both Puma and PostgreSQL, Rails read the same row, `1 | Demo tap repair | technician 1`, and verified a message signed before the restart. Render provisioning and its actual database role remain to be checked.
- On December 16, 2026, all migrations and the full demo seed ran in production mode against a new local PostgreSQL 18.7 database, as a non-superuser database owner. The seed took under 3 seconds, stopped without `DEMO_PASSWORD`, and added nothing on a second run.

## Live deployment check

Checked <https://service-job-tracker.onrender.com/> from outside Render on December 15, 2026 (Victoria time).

- `/` and `/up` returned HTTP 200 over HTTPS, and plain HTTP redirected to HTTPS. The homepage sent HSTS and a secure, HTTP-only session cookie.
- The homepage matched the repository, all nine CSS and JavaScript assets loaded, and an unknown path returned HTTP 404.

Then checked the Render dashboard:

- The web service and PostgreSQL 18.7 database were created separately. The workspace has no Blueprint, so changes to `render.yaml` don't affect them and Auto Sync doesn't apply. The file was updated afterward to match their settings.
- The plans, build and start commands, `/up` health check, Oregon region, seven environment variable names, disabled auto-deploy, and blocked external database access match `render.yaml`. Secret values weren't viewed.
- The deployed commit is `771f7b2`. Its build command ended with `bin/rails db:migrate` and the build succeeded, so Rails connected to the database. There are no application migrations yet.
- The database role and `btree_gist` query above hasn't been run because the free web service has no shell and external database access is blocked. The first scheduling migration will test both.

### December 16, 2026 update

- Commit `58f99fe` is live. Its build ran the `active` column migration and the seeds, and the live Settings page showed Avery and Ellis as inactive.
- The build and start commands, health check path, disabled auto-deploy, and all ten environment variable names match `render.yaml`. `DEMO_DATE` and `DEMO_LOGINS` also match by value. Secret values weren't viewed.
- The visits migration ran on Render, so its database role can install `btree_gist` and add the booking constraint.

## Demo settings and accounts

- **Test logins.** They're off in production unless `DEMO_LOGINS` is `true`, which it is on the live site. Anyone with the address can sign in as any role, so keep it on only while the data is fictional.
- **Demo data.** `bin/rails db:seed` adds the staff accounts, and the fictional jobs if there are no customers yet. Dates count from that day, or from `DEMO_DATE` if it’s set. The live site uses `DEMO_DATE=2026-12-17` for the December 17, 2026 demo. Changing it now does nothing, because the jobs load only once. The busy demo day is the exception. It’s added to the day already loaded, the next time `db:seed` runs. See [Demo data](decisions.md#demo-data) for what happens as days pass.

### Accounts and sign-in

Sign-in makes the whole site private except `/up`. The free plan has no shell, so the build runs the seeds that create the demo accounts. They take their password from the private `DEMO_PASSWORD` set in Render, and the build fails if it's missing. Running the seeds again doesn't change existing passwords.

Known issue: the live logs show Cloudflare's addresses, not each visitor's own. Unrelated visitors can share one sign-in limit, and someone guessing passwords could get more than ten tries. The one-click logins don't use the limit.

## Deploy and roll back

1. Commit and push the reviewed files, then choose **Manual Deploy** on the web service in Render. Make any settings change in the dashboard and in `render.yaml`. Don't create a Blueprint from this file while the current services exist without first checking whether Render would create duplicates.
2. Watch the build, migration, and start logs. Check the public homepage and `/up` over HTTPS.
3. For a code regression, open the web service's **Events** page, select a prior successful deploy with an available artifact, and choose **Rollback**. Recheck the homepage and health endpoint, and confirm the rollback's environment settings if any credentials changed. The current database schema and records survive a web rollback. [Render rollbacks](https://render.com/docs/rollbacks)
4. For a schema or data incident, inspect the migration and decide whether to fix forward or recover. The free database has no backups, so recovery means rerunning migrations and reseeding the fictional data. Paid Postgres on Hobby has a three-day point-in-time recovery window. A restore creates a separate, billable database. Validate it and account for writes after the restore point before repointing the app. [Render Postgres recovery](https://render.com/docs/postgresql-backups)
