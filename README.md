# Agenda Edu API

> [!WARNING]
> There's a file documenting all the techinical decisions of this project. Check this out `ARCHITECTURE.md`

## Technology Stack

- **Ruby**: 3.4.4
- **Rails**: 8.0.4
- **Database**: PostgreSQL

## Development Setup

### Local Development

> [!IMPORTANT]
> You need a postgresql running to be able to use the database.

Database configuration uses environment variables with defaults:
- `DATABASE_HOST` (default: localhost)
- `DATABASE_USER` (default: postgres)
- `DATABASE_PASSWORD` (default: postgres)
- `DATABASE_PORT` (default: 5432)

If you're seeking for a quick setup, go for [Docker](#dokcer-development)

```bash
# Initial setup (installs dependencies, creates database, runs migrations)
bin/setup

# Start the server (http://localhost:3000)
bin/rails s

# Rails console
bin/rails c
```

### Docker Development

```bash
# Start all services (PostgreSQL + Rails)

# `docker compose up` in modern versions of docker
docker-compose up # you can use -d to run in detach mode (hide the logs away)

# Run commands in web container
docker-compose exec web bin/rails console
docker-compose exec web bin/rails db:migrate
```

### Testing

```bash
bin/rails test                              # Run all tests
bin/rails test test/models/school_test.rb  # Run specific test file
```

### API Structure

API-first application with controllers namespaced under `Api::V1`. Routes are organized as nested resources:

```
/api/v1/schools/:school_id/announcements
```

### Announcement System

Core domain model for school communications:

- **SchoolAnnouncement**: Main announcement entity with content, status enum (created/approved/read), and Active Storage attachments
- **AnnouncementTarget**: Polymorphic association defining who should receive an announcement (can target: School, Klass, or Student)
- **AnnouncementDelivery**: Tracks delivery to individual parents with read status

When creating announcements through the API:
1. Announcement is created with content and status
2. Targets are built based on params (`target_school`, `target_klass_ids`, `target_student_ids`)
3. Files can be attached via `attachments` param
4. At least one target is required (announcement will be destroyed if no targets are successfully created)

### Key Models

- **School**: Top-level tenant with unique `registration_number`
- **User**: School staff with role enum
- **Klass**: Represents a class/grade (named "Klass" to avoid Ruby keyword conflict)
- **Student**: Students with many-to-many relationship to classes and parents
- **Parent**: Connected to students via join table
- **SchoolAnnouncement**: Announcements with polymorphic targets and deliveries
