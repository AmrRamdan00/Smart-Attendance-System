# Smart Attendance Backend (FastAPI + Postgres)

## Run (Docker)

From repo root:

- `docker compose up -d --build`

Backend:

- API: `http://localhost:8000`
- Docs: `http://localhost:8000/docs`

Postgres:

- `localhost:5432` (see `docker-compose.yml`)

The backend auto-creates tables on startup.

## Removing old seeded data (if you ran earlier versions)

If you previously ran a version of the backend that seeded demo users/sessions,
Postgres may still contain that data because it lives in the persisted Docker volume.

To start with a completely empty database, stop the stack and remove volumes:

- `docker compose down -v`

Then start again:

- `docker compose up -d --build`

## CORS

- Configure with `CORS_ALLOW_ORIGINS` (comma-separated) or `*`.

## Create initial data (no auto-seeding)

The backend does **not** seed demo users/courses anymore. To use the app you must create at least:

- 1 instructor
- 1 course
- assign the instructor to the course
- 1 student

For local/dev only, the backend exposes token-protected admin bootstrap routes. They are **disabled** unless
`ADMIN_BOOTSTRAP_TOKEN` is set on the backend.

All admin requests must include:

- Header: `X-Admin-Token: <ADMIN_BOOTSTRAP_TOKEN>`

Routes:

- `POST /admin/instructors`
- `POST /admin/courses`
- `POST /admin/instructor-courses`
- `POST /admin/students`

Example (PowerShell):

```powershell
$base = "http://localhost:8000"
$adminHeaders = @{"X-Admin-Token" = "dev-bootstrap-token"}

Invoke-RestMethod -Method Post -Uri "$base/admin/instructors" -Headers $adminHeaders -ContentType "application/json" -Body '{"id":"I001","name":"Dr. Smith","email":"smith@example.com","password":"pass123"}'
Invoke-RestMethod -Method Post -Uri "$base/admin/courses" -Headers $adminHeaders -ContentType "application/json" -Body '{"id":"CS101","title":"Intro to CS"}'
Invoke-RestMethod -Method Post -Uri "$base/admin/instructor-courses" -Headers $adminHeaders -ContentType "application/json" -Body '{"instructorId":"I001","courseId":"CS101"}'
Invoke-RestMethod -Method Post -Uri "$base/admin/students" -Headers $adminHeaders -ContentType "application/json" -Body '{"id":"S001","name":"Alice","email":"alice@example.com","department":"CS","level":2,"password":"pass123"}'
```

## Endpoints (matching Flutter models)

Auth:

- `POST /auth/student/login`
- `POST /auth/instructor/login`

Attendance:

- `GET /students/{studentId}/attendance`
- `POST /attendance/scan`

QR:

- `POST /qr/validate`

Instructor:

- `GET /instructors/{instructorId}/courses`
- `GET /instructors/{instructorId}/dashboard-stats`
- `GET /instructors/{instructorId}/recent-attendance`
- `POST /instructors/{instructorId}/sessions`

## Quick manual test (PowerShell)

```powershell
$base = "http://localhost:8000"

# Note: you must have real users/courses in the database first.
# (Seeding has been removed to keep backend free of mock/demo data.)
```
