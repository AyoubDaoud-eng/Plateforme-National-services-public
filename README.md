# Djib Platform

Django signup with email OTP verification, run with Docker Compose
(`web` = Django + Gunicorn, `db` = PostgreSQL 16, `caddy` = reverse proxy).

## Project layout

```
backend/     Python / Django: manage.py, config/ (settings, urls), the apps
             (accounts, dashboard, health, urbanism) with their models, views,
             forms, migrations and tests, locale/ (translations),
             requirements.txt, entrypoint.sh
frontend/    What the browser gets: templates/ (all HTML, one folder per app),
             static/src/app.css (Tailwind source), static/urbanism/*.js,
             tailwind.config.js
Dockerfile, docker-compose.yml, Caddyfile, .env   deployment, at the root
```

The pages are still rendered by Django: views in `backend/` render templates
from `frontend/templates/`. Uploaded files (`media/`, `private_media/`) and
collected static files (`staticfiles/`) stay at the root, outside both folders.

## Run locally

Needs Docker Desktop, running. From this folder, in PowerShell:

```powershell
Copy-Item .env.example .env
docker compose up -d --build
docker compose ps
```

All three services should be listed as running. Open <http://localhost>.

After changing code, run `docker compose up -d --build` again. To stop:
`docker compose down` (add `-v` to also erase the database).

## Where the OTP appears in development

With `DEBUG=True`, emails are printed to the `web` logs instead of being sent:

```powershell
docker compose logs web
```

Look for `Your verification code is 123456`. Password reset links appear in the
same place.

## Create a superuser

```powershell
docker compose exec web python manage.py createsuperuser
```

Then log in at <http://localhost/admin/>.

## Health section

Public pages at <http://localhost/health/>: the hospitals, a short appointment
request form (hospital, service, full name, age, email, preferred date, reason;
no account needed) and emergency contacts. Health articles appear once at least
one is published.

Everything is managed in the admin at <http://localhost/admin/>:

- **Superuser** (platform owner): all hospitals, services, appointments and
  statistics, health articles and categories, and *Hospital administrators*.
- **Hospital administrator**: create a user (Users > Add), then link it to a
  hospital under Health > Hospital administrators. That account then logs in to
  the admin and only sees its own hospital's profile, services, patients,
  appointments and notifications.

The patient is emailed when the request is received and when the hospital
approves it (optionally with a time), declines it or proposes another date.
Hospital administrators are emailed about new requests. Emails use the
`EMAIL_*` settings; failures are listed under Health > Notifications.

## Urbanism section

Citizen pages at <http://localhost/urbanism/> (also the "Urban" card in My space):
construction permit, renovation permission and house ownership certificate
applications, urban problem reports, and **My applications** to follow them,
answer requests for documents and download issued permits and certificates.
Applying needs a verified account, so each citizen only sees their own files.
Every submission gets a reference like `URB-2026-00001`.

**Staff panel** at <http://localhost/urbanism/ayoub/> (not linked anywhere, like
the Health panel). Who sees what:

- **Super admin** (superuser): everything; can move files between departments.
- **Department admin**: every file of their department; assigns staff, approves,
  rejects, issues permits and certificates, closes reports.
- **Staff**: only files assigned to them; starts reviews, requests documents,
  writes messages and internal notes, updates report progress. No final decisions.

To give someone a role: create the user, then add them under Urbanism >
Urbanism staff in the admin, with a department and a role. They log in on the
site, not in the admin.

**Configuration** (admin, superusers only): departments, which department
handles each service and problem category, whether a service is open, whether
the identity number is required, the information shown above each form, and
the list of required documents per service. The starting values are
placeholders taken from the project brief, **not official requirements**:
replace them with what the responsible authority confirms. Applications and
reports are read-only in the admin; decisions are made in the staff panel so
they are all recorded in the history.

**Documents** are stored in `private_media/` (the `private_media` volume),
which Caddy does not serve. They are only returned by `/urbanism/documents/<id>/`
after checking that the visitor owns the file or may handle it. Accepted: PDF,
JPEG, PNG and WebP up to 10 MB; report videos (MP4, MOV, WebM) up to 50 MB. The
file type is checked from the content, not the name.

**Notifications** appear on My applications and in the staff panel, and are
emailed through the same `EMAIL_*` settings as the rest of the site. The admin
shows for each one whether the email server accepted it. No SMS provider is
connected; the integration point is `_deliver()` in `backend/urbanism/services.py`.

## Run the tests

```powershell
docker compose exec web python manage.py test
```

## Translations

English is the source language; French is the default. French and Arabic live in
`backend/locale/<language>/LC_MESSAGES/django.po`. After editing a `.po` file, rebuild its
`.mo` file with `python manage.py compilemessages` (needs GNU gettext) and commit both.
To collect new strings, run `makemessages` from the repository root so it reads both
the Python code and the templates:
`python backend/manage.py makemessages -l fr -l ar --ignore .venv`.

## Moving to production later

No code changes are needed. In `.env` on the server set `DEBUG=False`, a long
random `SECRET_KEY`, a strong `POSTGRES_PASSWORD`, your domain in `SITE_ADDRESS`,
`ALLOWED_HOSTS` and `CSRF_TRUSTED_ORIGINS` (with `https://`), and the `EMAIL_*`
values. `.env.example` lists the Gmail and Amazon SES settings.
