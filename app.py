import os
import re
from flask import Flask, render_template, request, redirect, url_for, session, flash
from dotenv import load_dotenv
from psycopg2.errors import CheckViolation, UniqueViolation
from werkzeug.security import generate_password_hash, check_password_hash
import db

load_dotenv()

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "dev-key")

STATUSES = ["Considering Application", "Applied", "Interviewing", "Offer", "Rejected"]
INTERVIEW_TYPES = ["Virtual", "Phone", "On-site"]
INTERVIEW_STAGES = ["Recruiter Screen", "Technical", "Behavioral", "Hiring Manager", "Final", "Other"]

# fixed sort options so user input never goes into the SQL
SORTS = {
    "deadline": ("Deadline", "p.application_deadline NULLS LAST, lower(c.name)"),
    "applied": ("Date applied (newest)", "a.application_date DESC NULLS LAST, lower(c.name)"),
    "company": ("Company", "lower(c.name), lower(p.job_title)"),
}

EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def current_student():
    return session.get("student_id")


def blank(value):
    # empty form fields become NULL
    value = (value or "").strip()
    return value or None


def is_hashed(password):
    return password.startswith(("scrypt:", "pbkdf2:"))


@app.template_filter("when")
def format_when(dt):
    # hide the time when it was left blank (saved as midnight)
    if dt.hour or dt.minute:
        return dt.strftime("%Y-%m-%d %I:%M %p")
    return dt.strftime("%Y-%m-%d")


@app.before_request
def require_login():
    open_pages = ("login", "signup", "static")
    if request.endpoint not in open_pages and not current_student():
        return redirect(url_for("login"))


# ---------- helpers for companies, positions, contacts ----------

def company_id_for(name):
    # reuse a company with the same name, otherwise create it
    found = db.rows("SELECT company_id FROM company WHERE lower(name) = lower(%s) LIMIT 1", (name,))
    if found:
        return found[0]["company_id"]
    return db.run("INSERT INTO company (name) VALUES (%s) RETURNING company_id", (name,))[0]["company_id"]


def position_fields():
    # read the typed-in position from the form
    f = request.form
    return (f["job_title"].strip(), blank(f.get("location")), blank(f.get("description")),
            f.get("deadline") or None, company_id_for(f["company"].strip()))


def position_for(title, location, description, deadline, company_id):
    # reuse one of my own matching positions so duplicate applications get caught
    found = db.rows(
        """SELECT p.position_id, p.job_description FROM position p
           JOIN application a ON a.position_id = p.position_id
           WHERE a.student_id = %s AND p.company_id = %s
             AND lower(p.job_title) = lower(%s)
             AND lower(coalesce(p.location, '')) = lower(coalesce(%s, ''))
           LIMIT 1""",
        (current_student(), company_id, title, location),
    )
    if found:
        p = found[0]
        if description and not p["job_description"]:
            db.run("UPDATE position SET job_description = %s WHERE position_id = %s",
                   (description, p["position_id"]))
        return p["position_id"]
    return db.run(
        """INSERT INTO position (job_title, location, job_description,
                                 application_deadline, company_id)
           VALUES (%s, %s, %s, %s, %s) RETURNING position_id""",
        (title, location, description, deadline, company_id),
    )[0]["position_id"]


def drop_unused():
    # remove positions and companies nothing points to anymore
    db.run("""DELETE FROM position p
              WHERE NOT EXISTS (SELECT 1 FROM application a WHERE a.position_id = p.position_id)""")
    db.run("""DELETE FROM company c
              WHERE NOT EXISTS (SELECT 1 FROM position p WHERE p.company_id = c.company_id)
                AND NOT EXISTS (SELECT 1 FROM contact ct WHERE ct.company_id = c.company_id)""")


def contact_fields(prefix=""):
    # returns (fields, error); fields is None when the contact was left empty
    f = request.form
    c = {k: blank(f.get(prefix + k)) for k in ("name", "job_title", "email", "phone")}
    if not any(c.values()):
        return None, None
    if not c["name"]:
        return None, "A contact needs a name."
    if not (c["email"] or c["phone"]):
        return None, "A contact needs a phone number or an email."
    if c["email"] and not EMAIL_RE.match(c["email"]):
        return None, "The contact email does not look valid."
    return c, None


def insert_contact(c, company_id):
    return db.run(
        """INSERT INTO contact (name, job_title, email, phone, company_id, student_id)
           VALUES (%s, %s, %s, %s, %s, %s) RETURNING contact_id""",
        (c["name"], c["job_title"], c["email"], c["phone"], company_id, current_student()),
    )[0]["contact_id"]


def my_application(application_id):
    found = db.rows(
        """SELECT a.application_id, a.position_id, a.contact_id, p.company_id
           FROM application a JOIN position p ON p.position_id = a.position_id
           WHERE a.application_id = %s AND a.student_id = %s""",
        (application_id, current_student()),
    )
    return found[0] if found else None


def back_to():
    # only follow local links after an interview edit or delete
    nxt = request.form.get("next", "")
    return nxt if nxt.startswith("/") and not nxt.startswith("//") else url_for("applications")


def interview_when():
    # time is optional, default to midnight
    return f"{request.form['date']} {request.form.get('time') or '00:00'}"


# ---------- login / sign up / account ----------

@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        email, password = request.form["email"].strip(), request.form["password"]
        found = db.rows("SELECT student_id, name, password FROM student WHERE email = %s", (email,))
        if found:
            s = found[0]
            if is_hashed(s["password"]):
                ok = check_password_hash(s["password"], password)
            else:
                # old plain-text password from the seed data: check it, then hash it
                ok = s["password"] == password
                if ok:
                    db.run("UPDATE student SET password = %s WHERE student_id = %s",
                           (generate_password_hash(password), s["student_id"]))
            if ok:
                session["student_id"] = s["student_id"]
                session["student_name"] = s["name"]
                return redirect(url_for("applications"))
        flash("Wrong email or password.")
    return render_template("login.html")


@app.route("/signup", methods=["GET", "POST"])
def signup():
    if request.method == "POST":
        name = request.form["name"].strip()
        email = request.form["email"].strip()
        password = request.form["password"]
        if not name:
            flash("Please enter your name.")
        elif not EMAIL_RE.match(email):
            flash("That email does not look valid.")
        elif len(password) < 8:
            flash("Password must be at least 8 characters.")
        elif password != request.form["confirm"]:
            flash("Passwords do not match.")
        else:
            try:
                new = db.run(
                    """INSERT INTO student (name, email, password) VALUES (%s, %s, %s)
                       RETURNING student_id""",
                    (name, email, generate_password_hash(password)),
                )
                session["student_id"] = new[0]["student_id"]
                session["student_name"] = name
                flash("Account created.")
                return redirect(url_for("applications"))
            except UniqueViolation:
                flash("An account with that email already exists.")
            except CheckViolation:
                flash("That email does not look valid.")
    return render_template("signup.html")


@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("login"))


@app.route("/account", methods=["GET", "POST"])
def account():
    me = db.rows("SELECT name, email, password FROM student WHERE student_id = %s",
                 (current_student(),))[0]
    if request.method == "POST":
        password = request.form["password"]
        ok = (check_password_hash(me["password"], password) if is_hashed(me["password"])
              else me["password"] == password)
        if not ok:
            flash("Wrong password. Your account was not deleted.")
        else:
            # cascades remove applications, interviews and contacts
            db.run("DELETE FROM student WHERE student_id = %s", (current_student(),))
            drop_unused()
            session.clear()
            flash("Your account and all of its data were deleted.")
            return redirect(url_for("login"))
    return render_template("account.html", me=me)


# ---------- SELECT: my applications ----------

@app.route("/")
def applications():
    title = request.args.get("title", "").strip()
    company = request.args.get("company", "").strip()
    status = request.args.get("status", "")
    sort = request.args.get("sort", "deadline")
    if sort not in SORTS:
        sort = "deadline"

    sql = f"""
        SELECT a.application_id, a.status, a.application_date, a.notes,
               c.company_id, c.name AS company, p.job_title, p.location,
               p.job_description, p.application_deadline,
               p.application_deadline - CURRENT_DATE AS days_left,
               ct.contact_id, ct.name AS contact_name, ct.job_title AS contact_title,
               ct.email AS contact_email, ct.phone AS contact_phone
        FROM application a
        JOIN position p ON p.position_id = a.position_id
        JOIN company  c ON c.company_id  = p.company_id
        LEFT JOIN contact ct ON ct.contact_id = a.contact_id
        WHERE a.student_id = %s
          AND (%s = '' OR p.job_title ILIKE %s)
          AND (%s = '' OR c.name ILIKE %s)
          AND (%s = '' OR a.status = %s)
        ORDER BY {SORTS[sort][1]}
    """
    data = db.rows(sql, (current_student(), title, f"%{title}%",
                         company, f"%{company}%", status, status))

    # interviews grouped by application
    interviews = {}
    for i in db.rows(
        """SELECT i.* FROM interview i
           JOIN application a ON a.application_id = i.application_id
           WHERE a.student_id = %s ORDER BY i.date_time""",
        (current_student(),),
    ):
        interviews.setdefault(i["application_id"], []).append(i)

    # my saved contacts grouped by company, for "attach existing"
    contacts = {}
    for c in db.rows("SELECT contact_id, name, company_id FROM contact WHERE student_id = %s ORDER BY name",
                     (current_student(),)):
        contacts.setdefault(c["company_id"], []).append(c)

    return render_template("applications.html", apps=data, statuses=STATUSES,
                           interviews=interviews, contacts=contacts,
                           types=INTERVIEW_TYPES, stages=INTERVIEW_STAGES,
                           sorts=SORTS,
                           title=title, company=company, status=status, sort=sort)


# ---------- INSERT: add an application ----------

@app.route("/add", methods=["GET", "POST"])
def add():
    if request.method == "POST":
        contact, error = contact_fields("contact_")
        if error:
            flash(error)
        else:
            title, location, description, deadline, company_id = position_fields()
            position_id = position_for(title, location, description, deadline, company_id)
            try:
                application_id = db.run(
                    """INSERT INTO application (student_id, position_id, status, notes, application_date)
                       VALUES (%s, %s, %s, %s, coalesce(%s::date, CURRENT_DATE))
                       RETURNING application_id""",
                    (current_student(), position_id, request.form["status"],
                     blank(request.form.get("notes")), request.form.get("application_date") or None),
                )[0]["application_id"]
                if contact:
                    contact_id = insert_contact(contact, company_id)
                    db.run("UPDATE application SET contact_id = %s WHERE application_id = %s",
                           (contact_id, application_id))
                flash("Application saved.")
                return redirect(url_for("applications"))
            except UniqueViolation:
                flash(f"You already have an application for {title} at {request.form['company'].strip()}.")
            except CheckViolation:
                flash("That status is not allowed.")

    # suggest only companies and titles I have used before
    companies = db.rows(
        """SELECT DISTINCT c.name FROM application a
           JOIN position p ON p.position_id = a.position_id
           JOIN company c ON c.company_id = p.company_id
           WHERE a.student_id = %s ORDER BY c.name""",
        (current_student(),),
    )
    titles = db.rows(
        """SELECT DISTINCT p.job_title FROM application a
           JOIN position p ON p.position_id = a.position_id
           WHERE a.student_id = %s ORDER BY p.job_title""",
        (current_student(),),
    )
    return render_template("add.html", companies=companies, titles=titles,
                           statuses=STATUSES, form=request.form)


# ---------- UPDATE: edit the position details ----------

@app.route("/edit/<int:application_id>", methods=["POST"])
def edit(application_id):
    mine = my_application(application_id)
    if not mine:
        return redirect(url_for("applications"))
    position_id = mine["position_id"]
    title, location, description, deadline, company_id = position_fields()

    shared = db.rows(
        "SELECT 1 FROM application WHERE position_id = %s AND application_id <> %s LIMIT 1",
        (position_id, application_id),
    )
    if shared:
        # other students use this position, so give this application its own copy
        new_id = db.run(
            """INSERT INTO position (job_title, location, job_description,
                                     application_deadline, company_id)
               VALUES (%s, %s, %s, %s, %s) RETURNING position_id""",
            (title, location, description, deadline, company_id),
        )[0]["position_id"]
        db.run("UPDATE application SET position_id = %s WHERE application_id = %s",
               (new_id, application_id))
    else:
        db.run(
            """UPDATE position SET job_title = %s, location = %s, job_description = %s,
                      application_deadline = %s, company_id = %s
               WHERE position_id = %s""",
            (title, location, description, deadline, company_id, position_id),
        )
    drop_unused()
    flash("Position updated.")
    return redirect(url_for("applications"))


# ---------- UPDATE: status, notes, date ----------

@app.route("/update/<int:application_id>", methods=["POST"])
def update(application_id):
    try:
        db.run(
            """UPDATE application
               SET status = %s, notes = %s,
                   application_date = coalesce(%s::date, application_date)
               WHERE application_id = %s AND student_id = %s""",
            (request.form["status"], blank(request.form.get("notes")),
             request.form.get("application_date") or None,
             application_id, current_student()),
        )
        flash("Application updated.")
    except CheckViolation:
        flash("That status is not allowed.")
    return redirect(url_for("applications"))


# ---------- DELETE: remove application (cascades to interview) ----------

@app.route("/delete/<int:application_id>", methods=["POST"])
def delete(application_id):
    gone = db.run(
        """DELETE FROM application
           WHERE application_id = %s AND student_id = %s
           RETURNING position_id""",
        (application_id, current_student()),
    )
    if gone:
        drop_unused()
        flash("Application withdrawn. Its interviews were deleted by the cascade.")
    return redirect(url_for("applications"))


# ---------- interviews ----------

@app.route("/interview/<int:application_id>", methods=["POST"])
def add_interview(application_id):
    if request.form.get("type") not in INTERVIEW_TYPES:
        flash("Pick an interview type.")
        return redirect(url_for("applications"))
    try:
        added = db.run(
            """INSERT INTO interview (application_id, date_time, type, stage, notes)
               SELECT application_id, %s, %s, %s, %s FROM application
               WHERE application_id = %s AND student_id = %s
               RETURNING interview_id""",
            (interview_when(), request.form["type"], blank(request.form.get("stage")),
             blank(request.form.get("notes")), application_id, current_student()),
        )
        if added:
            flash("Interview added.")
    except CheckViolation:
        flash("That interview type is not allowed.")
    return redirect(url_for("applications"))


@app.route("/interview/<int:interview_id>/edit", methods=["POST"])
def edit_interview(interview_id):
    if request.form.get("type") not in INTERVIEW_TYPES:
        flash("Pick an interview type.")
        return redirect(back_to())
    try:
        changed = db.run(
            """UPDATE interview i SET date_time = %s, type = %s, stage = %s, notes = %s
               FROM application a
               WHERE i.interview_id = %s AND a.application_id = i.application_id
                 AND a.student_id = %s
               RETURNING i.interview_id""",
            (interview_when(), request.form["type"], blank(request.form.get("stage")),
             blank(request.form.get("notes")), interview_id, current_student()),
        )
        if changed:
            flash("Interview updated.")
    except CheckViolation:
        flash("That interview type is not allowed.")
    return redirect(back_to())


@app.route("/interview/<int:interview_id>/delete", methods=["POST"])
def delete_interview(interview_id):
    gone = db.run(
        """DELETE FROM interview i USING application a
           WHERE i.interview_id = %s AND a.application_id = i.application_id
             AND a.student_id = %s
           RETURNING i.interview_id""",
        (interview_id, current_student()),
    )
    if gone:
        flash("Interview deleted.")
    return redirect(back_to())


# ---------- SELECT Query 1: upcoming interviews ----------

@app.route("/interviews")
def upcoming_interviews():
    data = db.rows(
        """SELECT i.interview_id, i.date_time, i.type, i.stage, i.notes,
                  c.name AS company, p.job_title
           FROM interview i
           JOIN application a ON a.application_id = i.application_id
           JOIN position p ON p.position_id = a.position_id
           JOIN company c ON c.company_id = p.company_id
           WHERE a.student_id = %s AND i.date_time >= CURRENT_DATE
           ORDER BY i.date_time""",
        (current_student(),),
    )
    return render_template("interviews.html", interviews=data)


# ---------- contacts ----------

@app.route("/contact/<int:application_id>", methods=["POST"])
def save_contact(application_id):
    mine = my_application(application_id)
    if not mine:
        return redirect(url_for("applications"))

    existing = request.form.get("existing_id")
    if existing:
        # attach one of my saved contacts
        ok = db.rows("SELECT 1 FROM contact WHERE contact_id = %s AND student_id = %s",
                     (existing, current_student()))
        if ok:
            db.run("UPDATE application SET contact_id = %s WHERE application_id = %s",
                   (existing, application_id))
            flash("Contact attached.")
        return redirect(url_for("applications"))

    c, error = contact_fields()
    if error or not c:
        flash(error or "Enter a contact or pick a saved one.")
        return redirect(url_for("applications"))

    if mine["contact_id"]:
        db.run(
            """UPDATE contact SET name = %s, job_title = %s, email = %s, phone = %s
               WHERE contact_id = %s AND student_id = %s""",
            (c["name"], c["job_title"], c["email"], c["phone"],
             mine["contact_id"], current_student()),
        )
        flash("Contact updated.")
    else:
        contact_id = insert_contact(c, mine["company_id"])
        db.run("UPDATE application SET contact_id = %s WHERE application_id = %s",
               (contact_id, application_id))
        flash("Contact added.")
    return redirect(url_for("applications"))


@app.route("/contact/<int:application_id>/remove", methods=["POST"])
def remove_contact(application_id):
    mine = my_application(application_id)
    if mine and mine["contact_id"]:
        db.run("UPDATE application SET contact_id = NULL WHERE application_id = %s",
               (application_id,))
        # delete the contact if no other application uses it
        db.run(
            """DELETE FROM contact ct WHERE ct.contact_id = %s AND ct.student_id = %s
               AND NOT EXISTS (SELECT 1 FROM application a WHERE a.contact_id = ct.contact_id)""",
            (mine["contact_id"], current_student()),
        )
        drop_unused()
        flash("Contact removed.")
    return redirect(url_for("applications"))


# ---------- SELECT Query 2: upcoming deadlines ----------

@app.route("/deadlines")
def deadlines():
    data = db.rows(
        """SELECT c.name AS company, p.job_title, p.location,
                  p.application_deadline, a.status,
                  p.application_deadline - CURRENT_DATE AS days_left
           FROM application a
           JOIN position p ON p.position_id = a.position_id
           JOIN company c ON c.company_id = p.company_id
           WHERE a.student_id = %s AND p.application_deadline >= CURRENT_DATE
           ORDER BY p.application_deadline""",
        (current_student(),),
    )
    return render_template("deadlines.html", positions=data)


if __name__ == "__main__":
    app.run(debug=True, port=5000)
