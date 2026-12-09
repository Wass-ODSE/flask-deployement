"""flask_app_login - Flask-applicatie met login (poort 5051)."""
import os
from functools import wraps

from flask import Flask, flash, jsonify, redirect, render_template, request, session, url_for
from werkzeug.security import check_password_hash, generate_password_hash

APP_VERSION = os.environ.get("APP_VERSION", "2.0")
PORT = int(os.environ.get("PORT", 5051))

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "verander-deze-sleutel-in-productie")

# Demo-gebruiker; in productie komt dit uit een database
USERS = {
    os.environ.get("APP_USER", "student"): generate_password_hash(os.environ.get("APP_PASSWORD", "cisco123")),
}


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
        if username in USERS and check_password_hash(USERS[username], password):
            session["user"] = username
            return redirect(url_for("dashboard"))
        flash("Ongeldige gebruikersnaam of wachtwoord")
    return render_template("login.html", version=APP_VERSION)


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
