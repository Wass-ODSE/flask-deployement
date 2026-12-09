"""flask_app_login - Flask-applicatie met login (poort 5051)."""
import os
import re
import sqlite3
from datetime import datetime
from functools import wraps

from flask import Flask, flash, jsonify, redirect, render_template, request, session, url_for
from werkzeug.security import check_password_hash, generate_password_hash

APP_VERSION = os.environ.get("APP_VERSION", "3.0")
PORT = int(os.environ.get("PORT", 5051))

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "verander-deze-sleutel-in-productie")

# SQLite-database met gebruikers. Wachtwoorden worden NOOIT leesbaar opgeslagen,
# alleen als hash (scrypt met salt, via werkzeug). In Docker staat de database in
# /data, een map op de server die aan de container gekoppeld is (blijft bewaard).
DB_PATH = os.environ.get("DB_PATH", os.path.join(os.path.dirname(os.path.abspath(__file__)), "users.db"))
USERNAME_RE = re.compile(r"^[A-Za-z0-9_.-]{3,32}$")


def db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    os.makedirs(os.path.dirname(DB_PATH) or ".", exist_ok=True)
    with db() as conn:
        conn.execute("""CREATE TABLE IF NOT EXISTS users (
                            id INTEGER PRIMARY KEY AUTOINCREMENT,
                            username TEXT UNIQUE NOT NULL,
                            password_hash TEXT NOT NULL,
                            created_at TEXT NOT NULL)""")
        # Demo-gebruiker voor de tests (student / cisco123)
        demo = os.environ.get("APP_USER", "student")
        if not conn.execute("SELECT 1 FROM users WHERE username = ?", (demo,)).fetchone():
            add_user(conn, demo, os.environ.get("APP_PASSWORD", "cisco123"))


def add_user(conn, username, password):
    conn.execute("INSERT INTO users (username, password_hash, created_at) VALUES (?, ?, ?)",
                 (username, generate_password_hash(password), datetime.now().strftime("%Y-%m-%d %H:%M:%S")))


def check_user(username, password):
    with db() as conn:
        row = conn.execute("SELECT password_hash FROM users WHERE username = ?", (username,)).fetchone()
    return row is not None and check_password_hash(row["password_hash"], password)


init_db()


def login_required(view):
    @wraps(view)
    def wrapped(*args, **kwargs):
        if "user" not in session:
            return redirect(url_for("login"))
        return view(*args, **kwargs)
    return wrapped


@app.route("/")
def index():
    return redirect(url_for("dashboard") if "user" in session else url_for("login"))


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        username = request.form.get("username", "")
        password = request.form.get("password", "")
        if check_user(username, password):
            session["user"] = username
            return redirect(url_for("dashboard"))
        flash("Ongeldige gebruikersnaam of wachtwoord")
    return render_template("login.html", version=APP_VERSION)


@app.route("/register", methods=["GET", "POST"])
def register():
    if request.method == "POST":
        username = request.form.get("username", "").strip()
        password = request.form.get("password", "")
        password2 = request.form.get("password2", "")
        if not USERNAME_RE.match(username):
            flash("Gebruikersnaam: 3-32 tekens (letters, cijfers, _ . -)")
        elif len(password) < 6:
            flash("Wachtwoord moet minstens 6 tekens lang zijn")
        elif password != password2:
            flash("De twee wachtwoorden zijn niet gelijk")
        else:
            try:
                with db() as conn:
                    add_user(conn, username, password)
            except sqlite3.IntegrityError:
                flash("Deze gebruikersnaam bestaat al")
            else:
                flash("Account aangemaakt, je kan nu inloggen", "ok")
                return redirect(url_for("login"))
    return render_template("register.html", version=APP_VERSION)


@app.route("/dashboard")
@login_required
def dashboard():
    return render_template("dashboard.html", user=session["user"], version=APP_VERSION)


@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("login"))


@app.route("/health")
def health():
    return jsonify(status="ok", app="flask_app_login", version=APP_VERSION)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=PORT)
