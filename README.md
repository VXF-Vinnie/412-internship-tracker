# Internship Application Tracker

CSE 412 Phase 3, Group 6.

The Internship Application Tracker is a web application that lets students keep track of their internship applications from the time they save a posting to the final offer or rejection. It runs on the PostgreSQL database we designed in Phase 2, and every page reads from or writes to that database.

## Team

| Name | Role |
| --- | --- |
| Nia Verma | Overview, references, formatting, submission; video narration |
| Payge Sakurai | Database design, ER diagram, feature list, authentication; video narration |
| Vincent Farfan | Technology stack, setup instructions, repository and database dump; video narration |
| Zyad Elkemary | Screenshots, video script, recording and upload; video narration |

## Requirements

- Python 3.10 or newer
- PostgreSQL 14 or newer, running locally
- Git

On Windows, add PostgreSQL's `bin` folder (for example `C:\Program Files\PostgreSQL\18\bin`) to your PATH so `createdb` and `psql` work.

## Setup

1. Clone the repository.

   ```bash
   git clone https://github.com/VXF-Vinnie/412-internship-tracker.git
   cd 412-internship-tracker
   ```

2. Install the Python packages.

   ```bash
   pip install -r requirements.txt
   ```

3. Create the database and load the tables and sample data.

   ```bash
   createdb internship_tracker
   psql -d internship_tracker -f db/schema.sql
   psql -d internship_tracker -f db/seed_data.sql
   ```

   If you set up the database from an earlier version of this project and want to keep your data, run the migration instead:

   ```bash
   psql -d internship_tracker -f db/migration.sql
   ```

4. Copy `.env.example` to `.env` and fill in your PostgreSQL user and password.

   ```bash
   cp .env.example .env
   ```

5. Start the application.

   ```bash
   python app.py
   ```

   Open http://localhost:5000 in a browser. The login page should appear.

## Test logins

| Email | Password |
| --- | --- |
| maya.patel@asu.edu | hashed_password_1 |
| jordan.lee@asu.edu | hashed_password_2 |

You can also create your own account from the "Create an account" link on the login page.

## Features

- Sign up, log in, log out, and delete your account
- Add an application by typing in the company and job title
- Filter applications by job title, company, and status, and sort by deadline, date applied, or company
- Update an application's status, notes, and date applied
- Add, edit, and delete interviews
- Attach an optional point of contact to an application
- Withdraw an application, which also deletes its interviews through ON DELETE CASCADE
- Upcoming Interviews page, soonest first
- Upcoming Deadlines page, earliest first

## Project layout

| Path | What it holds |
| --- | --- |
| `app.py` | Flask routes and all SQL queries |
| `db.py` | Database connection and two query helpers |
| `templates/` | HTML pages (Jinja2) |
| `static/style.css` | Page styling |
| `db/schema.sql` | Table definitions, keys, and constraints |
| `db/seed_data.sql` | Sample data |
| `db/migration.sql` | Upgrades a Phase 2 database to the Phase 3 schema |
| `db/dump.sql` | Full dump of the schema and sample data |
| `docs/er_diagram.png` | ER diagram |

## Troubleshooting

- **Password authentication failed:** the user or password in `.env` is wrong.
- **Connection refused:** the PostgreSQL server is not running.
- **`createdb` or `psql` not recognized:** PostgreSQL's `bin` folder is not on your PATH.
