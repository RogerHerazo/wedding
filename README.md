# Wedding

Bilingual (ES/EN) Rails 8.1 wedding website with RSVP collection and an Administrate-powered admin panel.

## Admin Panel

The admin dashboard is mounted at `/admin` and protected by Rails 8 built-in authentication (`/session/new`).

### Creating an Admin User

Seed an admin user using environment variables (idempotent):

```bash
ADMIN_EMAIL="admin@example.com" ADMIN_PASSWORD="your-strong-password" bin/rails db:seed
```

Or create one directly with `bin/rails runner`:

```bash
bin/rails runner 'User.create!(email_address: "admin@example.com", password: "your-strong-password", password_confirmation: "your-strong-password")'
```

On Fly.io, run this inside the app machine:

```bash
fly ssh console -C "bin/rails runner 'User.create!(email_address: \"admin@example.com\", password: \"your-strong-password\", password_confirmation: \"your-strong-password\")'"
```

## Development & Tests

```bash
bin/dev          # Start Rails + Tailwind CSS watcher
bin/ci           # Run RuboCop, Brakeman, audits, tests, and seed check
```
