"""Black-box checks for a fresh, disposable Midan service. No third-party modules."""
import http.client
import json
import os
import re
import sys
import time
import uuid
from pathlib import Path

if not __debug__ or len(sys.argv) != 2 or sys.argv[1] not in ("create", "verify"):
    raise SystemExit("Expected create or verify, with assertions enabled")
state = Path(".midan-test.json")
cookie = ""
def api(route, payload=None):
    global cookie
    c = http.client.HTTPConnection("127.0.0.1", 8341, timeout=18)
    try:
        c.request("POST" if payload else "GET", "/api/v1/" + route,
                  json.dumps(payload).encode() if payload else None,
                  {"Origin": "http://127.0.0.1:8341", "Content-Type": "application/json",
                   "Idempotency-Key": str(uuid.uuid4()), "Cookie": cookie, "Connection": "close"})
        res = c.getresponse()
        data = res.read()
        if res.status != 200:
            raise RuntimeError("Unexpected HTTP status %s for %s" % (res.status, route.split("/")[0]))
        if res.getheader("set-cookie"):
            cookie = res.getheader("set-cookie").split(";")[0]
        return json.loads(data)
    finally:
        c.close()

for i in range(60):
    try:
        me = api("me")
        break
    except (OSError, http.client.HTTPException):
        if i == 59:
            raise
        time.sleep(1)
assert me["version"] == "0.1.1" and me["dev"] is False
trial = me["license"]
assert trial["state"] == "ACTIVE" and trial["plan"] == "trial"
assert trial["remaining"] == 30 and trial["expiresAt"] - trial["activatedAt"] == 30*86400000
assert re.fullmatch(r'TRIAL-[A-F0-9]{32}', trial["trialCode"])
if sys.argv[1] == "create":
    assert me["setup"] is False and not state.exists(), "Needs a clean temporary system"
    login = {"username": "test_manager", "password": str(uuid.uuid4())}
    api("setup", dict(login, companyName="Installer test", name="Test manager", backupPassword=str(uuid.uuid4())))
    assert api("me")["license"] == trial
    sample = dict(name="مشروع اختبار التثبيت", description="Installer lifecycle", address="Tripoli", client="Demo",
                  phone="0910000000", status="IN_PROGRESS", budgetMills="1250000000", startDate="2026-12-25",
                  expectedEndDate="2027-06-09", mode="PERCENT", rateBps=1500, laborBearer="CLIENT")
    ref = api("projects", sample)
    saved = api("projects/" + ref["id"])
    assert all(saved[k] == sample[k] for k in ("name", "budgetMills", "rateBps"))
    with os.fdopen(os.open(state, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as handle:
        json.dump(dict(project=saved, trial=trial, login=login), handle)
    print("PASS: automatic 30-day trial, company setup and Arabic project saved")
else:
    prior = json.loads(state.read_text())
    assert me["setup"] is True and trial == prior["trial"]
    api("session", prior["login"])
    assert api("projects/" + prior["project"]["id"]) == prior["project"]
    assert len(api("projects")) == 1
    print("PASS: same trial, expiry, identity, login and saved project")
