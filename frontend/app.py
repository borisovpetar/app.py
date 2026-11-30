import logging
import os
from datetime import timedelta
from pathlib import Path
from urllib.parse import urlencode

import msal
import requests
from dotenv import load_dotenv
from flask import Flask, redirect, render_template, request, session, url_for

load_dotenv(Path(__file__).resolve().parent / ".env")
app = Flask(__name__)
logging.basicConfig(level=logging.INFO)

CLIENT_ID = os.getenv("CLIENT_ID")
CLIENT_SECRET = os.getenv("CLIENT_SECRET")
TENANT_ID = os.getenv("TENANT_ID")
REDIRECT_URI = os.getenv("REDIRECT_URI", "http://localhost:5001/getAToken")
FLASK_SECRET_KEY = os.getenv("FLASK_SECRET_KEY")
BACKEND_API_URL = os.getenv("BACKEND_API_URL", "http://127.0.0.1:5000").rstrip("/")
REQUEST_TIMEOUT = float(os.getenv("REQUEST_TIMEOUT", "5"))
ALLOWED_USERS = {
    address.strip().lower()
    for address in os.getenv("ALLOWED_USERS", "").split(",")
    if address.strip()
}

missing = [key for key, value in {
    "CLIENT_ID": CLIENT_ID,
    "CLIENT_SECRET": CLIENT_SECRET,
    "TENANT_ID": TENANT_ID,
    "FLASK_SECRET_KEY": FLASK_SECRET_KEY,
}.items() if not value]
if missing:
    raise RuntimeError("Missing settings in frontend/.env: " + ", ".join(missing))
if not ALLOWED_USERS:
    raise RuntimeError("Set ALLOWED_USERS in frontend/.env to at least one authorised work or school email address.")

AUTHORITY = f"https://login.microsoftonline.com/{TENANT_ID}"
SCOPES = ["openid", "profile", "email"]
app.secret_key = FLASK_SECRET_KEY
app.config.update(
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
    SESSION_COOKIE_SECURE=False,  # Local HTTP development only. Use True with HTTPS.
    PERMANENT_SESSION_LIFETIME=timedelta(minutes=30),
)


def build_msal_app():
    return msal.ConfidentialClientApplication(
        CLIENT_ID,
        authority=AUTHORITY,
        client_credential=CLIENT_SECRET,
    )


def get_backend_health():
    try:
        response = requests.get(f"{BACKEND_API_URL}/health", timeout=REQUEST_TIMEOUT)
        response.raise_for_status()
        return response.json()
    except (requests.RequestException, ValueError) as error:
        app.logger.warning("Backend health check failed: %s", error)
        return None


def get_metrics():
    try:
        response = requests.get(f"{BACKEND_API_URL}/metrics", timeout=REQUEST_TIMEOUT)
        response.raise_for_status()
        data = response.json()
        return data if isinstance(data, list) else []
    except (requests.RequestException, ValueError) as error:
        app.logger.warning("Could not retrieve monitoring metrics: %s", error)
        return None


@app.get("/")
def dashboard():
    user = session.get("user")
    if not user:
        return redirect(url_for("login"))

    health = get_backend_health()
    metrics = get_metrics()
    backend_online = health is not None and health.get("status") == "ok" and metrics is not None
    measurements = metrics or []
    hosts = sorted({item.get("hostname", "Unknown") for item in measurements})
    metric_types = sorted({item.get("metric", "Unknown") for item in measurements})

    return render_template(
        "index.html",
        user=user,
        backend_online=backend_online,
        metrics=measurements[:25],
        total_metrics=len(measurements),
        total_hosts=len(hosts),
        metric_types=metric_types,
    )


@app.get("/login")
def login():
    if session.get("user"):
        return redirect(url_for("dashboard"))
    flow = build_msal_app().initiate_auth_code_flow(
        scopes=SCOPES,
        redirect_uri=REDIRECT_URI,
    )
    if "error" in flow:
        app.logger.error("Could not start Entra ID sign-in: %s", flow.get("error"))
        return render_template(
            "auth_error.html",
            message="Microsoft sign-in could not be started. Check the application configuration.",
        ), 500
    session["auth_flow"] = flow
    return redirect(flow["auth_uri"])


@app.get("/getAToken")
def get_a_token():
    flow = session.get("auth_flow")
    if not flow:
        return render_template(
            "auth_error.html",
            message="The sign-in session is missing or expired. Please try again.",
        ), 400
    try:
        result = build_msal_app().acquire_token_by_auth_code_flow(flow, request.args)
    except ValueError:
        session.clear()
        return render_template(
            "auth_error.html",
            message="The sign-in response could not be verified. Please try again.",
        ), 400
    session.pop("auth_flow", None)

    if "error" in result:
        app.logger.warning("Entra ID sign-in failed: %s", result.get("error"))
        return render_template(
            "auth_error.html",
            message="Microsoft Entra ID could not complete sign-in. Check the account and app registration.",
        ), 401

    claims = result.get("id_token_claims", {})
    email = claims.get("preferred_username") or claims.get("email") or claims.get("upn")
    if not email or email.lower() not in ALLOWED_USERS:
        session.clear()
        return render_template(
            "access_denied.html",
            email=email or "No email address was returned",
        ), 403

    session.clear()
    session["user"] = {"name": claims.get("name") or email, "email": email}
    session.permanent = True
    return redirect(url_for("dashboard"))


@app.get("/logout")
def logout():
    session.clear()
    signed_out_uri = url_for("signed_out", _external=True)
    query = urlencode({"post_logout_redirect_uri": signed_out_uri})
    return redirect(f"{AUTHORITY}/oauth2/v2.0/logout?{query}")


@app.get("/signed-out")
def signed_out():
    return render_template("signed_out.html")


@app.get("/health")
def frontend_health():
    return {"status": "ok"}, 200


if __name__ == "__main__":
    port = int(os.getenv("PORT", "5001"))
    app.run(host="0.0.0.0", port=port, debug=False)
