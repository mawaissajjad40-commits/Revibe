"""Create local Firebase demo users and exercise the actual Firestore rules."""
import base64
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:"
DB = "http://127.0.0.1:8080/v1/projects/demo-revibe/databases/(default)/documents"
PASSWORD = "ReVibeDemo!24"
ROLES = {
    "citizen": ("citizen", "Areeba Malik"),
    "business": ("commercial", "Hassan Ali"),
    "admin": ("admin", "Sara Ahmed"),
    "collector": ("collector", "Bilal Khan"),
    "plant": ("plant", "Noor Fatima"),
}


def call(url, method="GET", data=None, token=None, expected=200):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    body = None if data is None else json.dumps(data).encode()
    request = urllib.request.Request(url, body, headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            status, payload = response.status, json.load(response)
    except urllib.error.HTTPError as error:
        status, payload = error.code, json.load(error)
    if status != expected:
        raise RuntimeError(f"{method} {url.split('?')[0]} returned {status}, expected {expected}: {payload}")
    return payload


def fields(data):
    return {
        key: {kind: str(value) if kind == "integerValue" else value}
        for key, value in data.items()
        for kind in [{
            str: "stringValue", bool: "booleanValue", int: "integerValue", float: "doubleValue"
        }[type(value)]]
    }


def write(path, data, token, expected=200, merge=False):
    query = urllib.parse.urlencode(
        [("updateMask.fieldPaths", name) for name in data] if merge else []
    )
    return call(DB + "/" + path + ("?" + query if query else ""), "PATCH",
                {"fields": fields(data)}, token, expected)


def auth(action, email, expected=200):
    return call(AUTH + action + "?key=demo-api-key", "POST",
                {"email": email, "password": PASSWORD, "returnSecureToken": True},
                expected=expected)


def seed():
    accounts = {}
    for role, (login, name) in ROLES.items():
        email = login + "@revibe.demo"
        try:
            account = auth("signInWithPassword", email)
        except RuntimeError:
            account = auth("signUp", email)
        profile = {"name": name, "email": email, "role": role}
        write("members/" + account["localId"], profile, "owner")
        accounts[role] = (account["localId"], account["idToken"])
    print("Five local Firebase accounts are ready.")
    return accounts


def test(accounts):
    citizen, business, admin, collector, plant = (accounts[role] for role in ROLES)
    photo = base64.b64encode((Path(__file__).parents[1] / "assets/hero.jpg").read_bytes()).decode()
    created = int(time.time() * 1000)
    suffix = uuid.uuid4().hex.upper()[:6]
    new_email = "test-" + suffix.lower() + "@revibe.demo"
    newcomer = auth("signUp", new_email)
    new_uid, new_token = newcomer["localId"], newcomer["idToken"]
    profile = {"name": "Test Citizen", "email": new_email, "role": "admin"}
    write("members/" + new_uid, profile, new_token, 403)
    write("members/" + new_uid, {**profile, "role": "citizen"}, new_token)
    print("PASS: sign-up creates a citizen profile and refuses self-assigned admin access.")

    free = {
        "ticket": "RV-" + suffix, "owner": citizen[0], "title": "Test bottles by the gate",
        "type": "Plastic", "notes": "Three bottles outside the south gate.", "area": "Sector F-9",
        "lat": 33.6949, "lng": 73.0659, "photo": photo, "paid": False,
        "paymentRef": "", "created": created, "stage": "submitted", "verified": False,
    }
    free_path = "reports/free-" + suffix
    path = "reports/paid-" + suffix
    write(free_path, free, citizen[1])
    write(path, {**free, "owner": business[0], "paid": True, "paymentRef": "DEMO-32481",
                 "title": "Test commercial waste pickup"}, business[1])
    call(DB + "/" + path, token=citizen[1], expected=403)
    call(DB + "/" + path, token=business[1])
    print("PASS: free and paid reports save, and a citizen cannot read another owner's report.")

    assignment = {"stage": "assigned", "collector": collector[0], "collectorName": "Bilal Khan",
                  "assignedBy": admin[0], "assignedAt": created + 2}
    write(path, assignment, admin[1], 403, merge=True)
    write(path, {"verified": True, "verifiedBy": admin[0], "verifiedAt": created + 1},
          admin[1], merge=True)
    write(path, assignment, admin[1], merge=True)
    write(free_path, assignment, admin[1], merge=True)
    print("PASS: free pickup assigns directly, and paid pickup requires manual verification.")

    update = {"stage": "collected", "collectedAt": created + 3}
    write(path, update, business[1], 403, merge=True)
    write(path, update, collector[1], merge=True)
    record = {"stage": "recycled", "material": "Paper", "kg": 8.5,
              "destination": "Sent to paper sorting", "processedBy": plant[0], "processedAt": created + 4}
    write(path, {**record, "kg": -1.0}, plant[1], 403, merge=True)
    write(path, record, plant[1], merge=True)
    result = call(DB + "/" + path, token=business[1])["fields"]
    assert result["stage"]["stringValue"] == "recycled"
    assert result["kg"]["doubleValue"] == 8.5
    print("PASS: assigned collector and plant staff complete the job. The owner sees the final result.")


if __name__ == "__main__":
    users = seed()
    if "--test" in sys.argv:
        test(users)
