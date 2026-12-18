#!/usr/bin/env python3
"""RevenueCat setup for SMSTS+SSSTS Test Prep UK in projc51ffe9f (AppSavvy).
play_store + app_store apps (com.rs.smsts), products premium_monthly_smsts
(subscription; Play base plan p1m) + premium_lifetime_smsts (non_consumable,
both stores) per platform, attach to shared 'premium' entitlement,
offering 'smsts premium' (the offering ID the code reads) with $rc_monthly +
$rc_lifetime packages, audience, legacy targeting rule, ACTIVATE rule, SDK
probes. Public SDK keys written into lib/config.dart; only prefix +
sha256[:12] printed. Idempotent. STAGE ONLY — creates RC records, submits
nothing. Modelled on jft-basic/tools/rc_setup_jft.py + 18th-edition lifetime
handling (rc_setup_wiring18.py).
"""
import hashlib, json, sys, urllib.request, urllib.parse, urllib.error
sys.path.insert(0, "/opt/muse/skills/custom-connector-setup/bin")
from dynamic_credentials import add_surrogate_to_request, read_json_response

PROJ = "projc51ffe9f"
APP_NAME = "SMSTS SSSTS Test Prep UK"
PKG_NAME = "com.rs.smsts"
OFFERING_LK = "smsts premium"
OFFERING_DN = "SMSTS Premium"
CONFIG = "/home/hatch/workspace/apps/smsts-sssts/lib/config.dart"
# (store_id, play_base_plan_or_None, rc_type, package_lk, package_dn, position)
PLANS = [
    ("premium_monthly_smsts", "p1m", "subscription", "$rc_monthly", "Monthly", 1),
    ("premium_lifetime_smsts", None, "non_consumable", "$rc_lifetime", "Lifetime", 2),
]


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        raise RuntimeError("redirect refused, verify the endpoint")


def call(method, path, body=None, params=None):
    url = "https://api.revenuecat.com" + path
    if params:
        url += "?" + urllib.parse.urlencode(params)
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    if data:
        req.add_header("Content-Type", "application/json")
    add_surrogate_to_request(req, "custom.revenuecat",
                             allowed_hosts=["api.revenuecat.com"])
    try:
        with urllib.request.build_opener(NoRedirect()).open(req, timeout=30) as r:
            return r.status, read_json_response(r)
    except urllib.error.HTTPError as e:
        raw = e.read().decode()
        try:
            return e.code, json.loads(raw or "{}")
        except Exception:
            return e.code, {"raw": raw[:500]}


def must(status, want, label, data):
    ok = status in want
    print(("OK  " if ok else "FAIL"), label, "->", status)
    if not ok:
        print(json.dumps(data)[:800])
        sys.exit(1)
    return data


def find(items, **kw):
    for it in items:
        if all(it.get(k) == v for k, v in kw.items()):
            return it
    return None


def list_all(path):
    items, start = [], None
    for _ in range(10):
        p = {"limit": 100}
        if start:
            p["starting_after"] = start
        s, d = call("GET", path, params=p)
        must(s, (200,), f"list {path}", d)
        items += d.get("items", [])
        nxt = d.get("next_page")
        if not nxt:
            break
        import re
        m = re.search(r"starting_after=([^&]+)", str(nxt))
        start = urllib.parse.unquote(m.group(1)) if m else items[-1]["id"]
    return items


ent = find(list_all(f"/v2/projects/{PROJ}/entitlements"), lookup_key="premium")
if not ent:
    print("premium entitlement not found")
    sys.exit(1)
ENT = ent["id"]
print("entitlement premium:", ENT)

apps = list_all(f"/v2/projects/{PROJ}/apps")


def get_or_create_app(app_type, extra):
    for a in apps:
        if a.get("type") == app_type:
            cfg = a.get(app_type) or {}
            if cfg.get("package_name") == PKG_NAME or cfg.get("bundle_id") == PKG_NAME:
                print("app exists", app_type, a["id"], a.get("name"))
                return a
    s, d = call("POST", f"/v2/projects/{PROJ}/apps",
                {"name": APP_NAME, "type": app_type, app_type: extra})
    must(s, (200, 201), f"create app {app_type}", d)
    return d


android_app = get_or_create_app("play_store", {"package_name": PKG_NAME})
ios_app = get_or_create_app("app_store", {"bundle_id": PKG_NAME})
print("android app:", android_app["id"], " ios app:", ios_app["id"])


def public_key(app_id):
    s, d = call("GET", f"/v2/projects/{PROJ}/apps/{app_id}/public_api_keys")
    if s == 200 and d.get("items"):
        return d["items"][0].get("key")
    return None


android_key = public_key(android_app["id"])
ios_key = public_key(ios_app["id"])
for tag, k in (("ios", ios_key), ("android", android_key)):
    assert k and (k.startswith("appl_") if tag == "ios" else k.startswith("goog_")), (tag, k)
    print(f"{tag} public key prefix:", k[:8], "len:", len(k),
          "hash:", hashlib.sha256(k.encode()).hexdigest()[:12])

with open(CONFIG) as f:
    src = f.read()
src = src.replace("'REPLACE_RC_IOS_KEY'", f"'{ios_key}'")
src = src.replace("'REPLACE_RC_ANDROID_KEY'", f"'{android_key}'")
assert "REPLACE_RC" not in src
with open(CONFIG, "w") as f:
    f.write(src)
print("config.dart RC keys written")


def get_or_create_product(app, sid, ptype):
    s, d = call("POST", f"/v2/projects/{PROJ}/products", {
        "app_id": app["id"], "store_identifier": sid, "type": ptype})
    if s in (200, 201):
        return d
    lst = list_all(f"/v2/projects/{PROJ}/products")
    p = find([x for x in lst if x.get("app_id") == app["id"]],
             store_identifier=sid)
    if not p:
        must(s, (200, 201), f"create product {sid} for {app['id']}", d)
    return p


products = {}
for sid, base_plan, ptype, _pkg, _dn, _pos in PLANS:
    pa = get_or_create_product(
        android_app, f"{sid}:{base_plan}" if base_plan else sid, ptype)
    pi = get_or_create_product(ios_app, sid, ptype)
    products[sid] = (pa, pi)
    print(f"products {sid} android:", pa["id"], pa.get("state"),
          " ios:", pi["id"], pi.get("state"))

all_ids = [p["id"] for pair in products.values() for p in pair]
s, d = call("POST",
            f"/v2/projects/{PROJ}/entitlements/{ENT}/actions/attach_products",
            {"product_ids": all_ids})
must(s, (200, 201), "attach products to premium", d)

s, d = call("POST", f"/v2/projects/{PROJ}/offerings", {
    "lookup_key": OFFERING_LK, "display_name": OFFERING_DN})
if s not in (200, 201):
    d = find(list_all(f"/v2/projects/{PROJ}/offerings"),
             lookup_key=OFFERING_LK) or d
ofr_id = d["id"]
print("offering:", ofr_id)

pkg_ids = {}
for sid, _bp, _pt, pkg_lk, pkg_dn, pos in PLANS:
    s, d = call("POST", f"/v2/projects/{PROJ}/offerings/{ofr_id}/packages", {
        "lookup_key": pkg_lk, "display_name": pkg_dn, "position": pos})
    if s not in (200, 201):
        s2, lst = call("GET", f"/v2/projects/{PROJ}/offerings/{ofr_id}/packages",
                       params={"limit": 50})
        d = find(lst.get("items", []), lookup_key=pkg_lk) or d
    pkg_ids[pkg_lk] = d["id"]
    print(f"package {pkg_lk}:", d["id"])
    pa, pi = products[sid]
    s, d2 = call("POST",
                 f"/v2/projects/{PROJ}/packages/{d['id']}/actions/attach_products",
                 {"products": [
                     {"product_id": p["id"], "eligibility_criteria": "all"}
                     for p in (pa, pi)]})
    must(s, (200, 201), f"attach products to {pkg_lk}", d2)

s, d = call("POST", f"/v2/projects/{PROJ}/audiences", {
    "name": APP_NAME,
    "rules": {"groups": [{"conditions": [
        {"field": "appConfigName", "operator": "is", "value": APP_NAME}]}]}})
if s not in (200, 201):
    d = find(list_all(f"/v2/projects/{PROJ}/audiences"), name=APP_NAME) or d
aud_id = d["id"]
print("audience:", aud_id)

rule = None
for r in list_all(f"/v2/projects/{PROJ}/targeting_rules"):
    if r.get("audience_id") == aud_id and r.get("offering_id") == ofr_id:
        rule = r
        break
if rule is None:
    s, d = call("POST", f"/v2/projects/{PROJ}/targeting_rules", {
        "audience_id": aud_id,
        "display_name": f"{APP_NAME} - {OFFERING_LK}",
        "offering_id": ofr_id,
        "placements": {"fallback_offering_id": ofr_id,
                       "placement_offerings": []},
        "rule_type": "legacy"})
    must(s, (200, 201), "create targeting rule", d)
    rule = d
rule_id = rule["id"]
print("rule:", rule_id, "state:", rule.get("state"))
s, d = call("POST", f"/v2/projects/{PROJ}/targeting_rules/{rule_id}",
            {"state": "active"})
must(s, (200,), "activate rule", d)
print("rule state now:", d.get("state"))

ent_items = list_all(f"/v2/projects/{PROJ}/entitlements/{ENT}/products")
ent_ids = [it["product"]["id"] if isinstance(it, dict) and it.get("product")
           else it.get("product_id") for it in ent_items]
print("READBACK entitlement has all 4 SMSTS products:",
      all(pid in ent_ids for pid in all_ids))


def probe(key, platform, tag):
    req = urllib.request.Request(
        f"https://api.revenuecat.com/v1/subscribers/smsts-probe-20261218-{platform}/offerings",
        headers={"Authorization": f"Bearer {key}",
                 "X-Platform": platform, "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        p = json.loads(r.read().decode())
    cur = p.get("current_offering_id")
    print(f"PROBE[{tag}] current_offering_id:", cur)
    for o in p.get("offerings", []):
        if o.get("identifier") == cur:
            for pk in o.get("packages", []):
                print(f"PROBE[{tag}] package", pk.get("identifier"),
                      "-> product", pk.get("platform_product_identifier"),
                      "plan", pk.get("platform_product_plan_identifier"))
    return cur


cur_a = probe(android_key, "android", "android")
cur_i = probe(ios_key, "ios", "ios")
print("RESULT", json.dumps({
    "android_app_id": android_app["id"], "ios_app_id": ios_app["id"],
    "appl_prefix": ios_key[:8],
    "appl_hash": hashlib.sha256(ios_key.encode()).hexdigest()[:12],
    "goog_prefix": android_key[:8],
    "goog_hash": hashlib.sha256(android_key.encode()).hexdigest()[:12],
    "products": {sid: {"android": pa["id"], "ios": pi["id"]}
                 for sid, (pa, pi) in products.items()},
    "entitlement_id": ENT,
    "offering_id": ofr_id,
    "package_ids": pkg_ids,
    "audience_id": aud_id, "rule_id": rule_id,
    "probe_android": cur_a, "probe_ios": cur_i}, ensure_ascii=False))
