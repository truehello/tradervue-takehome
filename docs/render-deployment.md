# Render deployment plan

The [Blueprint](../render.yaml) defines a Ruby web service and a managed PostgreSQL 18 database in Oregon. The database's internal URL is linked to the web service, and external database access is disabled. The web service has automatic deploys turned off.

## Cost and plan choice

| Resource | Draft selection | Estimated USD per month |
| --- | --- | ---: |
| Web service | 0.5 CPU, 512 MB RAM | $7.00 |
| PostgreSQL 18 | 0.1 CPU, 256 MB RAM | $6.00 |
| PostgreSQL storage | 1 GB, storage autoscaling off | $0.30 |
| Total | One web instance and one database | **$13.30** |

These are list prices checked December 15, 2026, before tax or usage overages. The paid web plan supports a separate pre-deploy migration step. The 1 GB database is sized for a demo. A free trial setup is an option if cost is the priority. Its web instance spins down when idle, its database expires after 30 days, and its web service lacks the paid pre-deploy step. [Render pricing](https://render.com/pricing) · [Blueprint fields](https://render.com/docs/blueprint-spec) · [Free plan limits](https://render.com/docs/free)

## Build, migrate, and start

1. Render's **build** installs the locked gems and precompiles assets. `SECRET_KEY_BASE_DUMMY=1` is scoped to the asset command.
2. The **pre-deploy** command runs `bin/rails db:migrate` against the provisioned database after a successful build and before the new web process starts. Keep migrations compatible with the previous app version during the rollout. Render stops the deploy if this step fails.
3. **Start** binds Puma to `0.0.0.0` and reads Render's `PORT` environment variable, which defaults to `10000`. Render checks `GET /up` for Rails liveness. That endpoint can respond even if PostgreSQL is unavailable. A process restart starts the existing release with its environment and database. Migrations run in the deploy step. [Deploy steps](https://render.com/docs/deploys#pre-deploy-command) · [Port binding](https://render.com/docs/web-services#port-binding)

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

## Deploy and roll back

1. Commit and push the reviewed files. In Render, choose **New → Blueprint**, select the repository, and review the plan and price before approving it. Set the signing key in the dashboard. Render populates the internal database URL from the Blueprint reference. To keep future resource changes manual, set **Auto Sync** to **No** in the Blueprint settings. [Creating and managing Blueprints](https://render.com/docs/infrastructure-as-code)
2. Watch the build, migration, and start logs. Check the public homepage and `/up` over HTTPS, then verify the database role and extension availability before implementing the booking constraint.
3. For a code regression, open the web service's **Events** page, select a prior successful deploy with an available artifact, and choose **Rollback**. Recheck the homepage and health endpoint, and confirm the rollback's environment settings if any credentials changed. The current database schema and records survive a web rollback. [Render rollbacks](https://render.com/docs/rollbacks)
4. For a schema or data incident, inspect the migration and decide whether to fix forward or recover. Paid Postgres on Hobby has a three-day point-in-time recovery window. A restore creates a separate, billable database. Validate it and account for writes after the restore point before repointing the app. [Render Postgres recovery](https://render.com/docs/postgresql-backups)
