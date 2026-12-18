#!/usr/bin/env python3
"""SMSTS+SSSTS Test Prep UK — ASC subscriptions + lifetime IAP (AppSavvy app 6849043185).
Group "Premium"; monthly premium_monthly_smsts ONE_MONTH, GBR base GBP7.99,
availability 175, GBR price + equalizations, en-GB localizations.
Lifetime premium_lifetime_smsts NON_CONSUMABLE IAP, GBR base GBP19.99,
en-GB localization, availability 175, price schedule.
Win-back attempt on monthly (fleet formula: USA point nearest 1/3 of the
USA monthly price; Apple approval-gated — a refusal is recorded, not fatal).
Review screenshots NOT uploaded: no real paywall capture exists yet (owed
with the real-UI screenshot step). Idempotent. Stage only, no submit.
Modelled on jft-basic/tools/asc_subs_jft.py + 18th-edition wiring18 subs/IAP.
"""
import datetime, json, sys, time
sys.path.insert(0, "/home/hatch/workspace/apps/hsk-30/submit-2026-12-13")
from asc_client import req as _req

def req(method, path, body=None, tries=8):
    for i in range(tries):
        try:
            s, j = _req(method, path, body)
            if s < 500:
                return s, j
        except Exception as e:
            print(f"  retry {i+1} {method} {path[:60]} {type(e).__name__}", flush=True)
        time.sleep(min(20, 3 * (i + 1)))
    return _req(method, path, body)

def note(x): print(x, flush=True)

APP = "6849043185"
TERRS = "AFG,AGO,AIA,ALB,ARE,ARG,ARM,ATG,AUS,AUT,AZE,BEL,BEN,BFA,BGR,BHR,BHS,BIH,BLR,BLZ,BMU,BOL,BRA,BRB,BRN,BTN,BWA,CAN,CHE,CHL,CHN,CIV,CMR,COD,COG,COL,CPV,CRI,CYM,CYP,CZE,DEU,DMA,DNK,DOM,DZA,ECU,EGY,ESP,EST,FIN,FJI,FRA,FSM,GAB,GBR,GEO,GHA,GMB,GNB,GRC,GRD,GTM,GUY,HKG,HND,HRV,HUN,IDN,IND,IRL,IRQ,ISL,ISR,ITA,JAM,JOR,JPN,KAZ,KEN,KGZ,KHM,KNA,KOR,KWT,LAO,LBN,LBR,LBY,LCA,LKA,LTU,LUX,LVA,MAC,MAR,MDA,MDG,MDV,MEX,MKD,MLI,MLT,MMR,MNE,MNG,MOZ,MRT,MSR,MUS,MWI,MYS,NAM,NER,NGA,NIC,NLD,NOR,NPL,NRU,NZL,OMN,PAK,PAN,PER,PHL,PLW,PNG,POL,PRT,PRY,QAT,ROU,RUS,RWA,SAU,SEN,SGP,SLB,SLE,SLV,SRB,STP,SUR,SVK,SVN,SWE,SWZ,SYC,TCA,TCD,THA,TJK,TKM,TON,TTO,TUN,TUR,TWN,TZA,UGA,UKR,URY,USA,UZB,VCT,VEN,VGB,VNM,VUT,XKS,YEM,ZAF,ZMB,ZWE".split(",")
assert len(TERRS) == 175

def paged(path):
    out, inc = [], []
    nxt = path
    while nxt:
        s, r = req("GET", nxt)
        assert s == 200, (s, json.dumps(r)[:300])
        out += r.get("data") or []
        inc += r.get("included") or []
        nxt = (r.get("links") or {}).get("next")
        if nxt:
            nxt = nxt.split("api.appstoreconnect.apple.com")[-1]
    return out, inc

def find_point(sub_id, territory, price):
    pts, _ = paged(f"/v1/subscriptions/{sub_id}/pricePoints?filter[territory]={territory}&fields[subscriptionPricePoints]=customerPrice&limit=200")
    for p in pts:
        if p["attributes"]["customerPrice"] == price:
            return p["id"]
    return None

# --- group ---
GROUP = None
s, j = req("GET", f"/v1/apps/{APP}/subscriptionGroups?limit=20")
for d in j.get("data", []):
    if d["attributes"].get("referenceName") == "Premium":
        GROUP = d["id"]
if not GROUP:
    s, d = req("POST", "/v1/subscriptionGroups", {"data": {"type": "subscriptionGroups", "attributes": {"referenceName": "Premium"}, "relationships": {"app": {"data": {"type": "apps", "id": APP}}}}})
    note(f"group POST -> {s} {json.dumps(d)[:200]}")
    if s in (200, 201):
        GROUP = d["data"]["id"]
note(f"group id {GROUP}")
s, j = req("GET", f"/v1/subscriptionGroups/{GROUP}/subscriptionGroupLocalizations?limit=10")
if not j.get("data"):
    s, d = req("POST", "/v1/subscriptionGroupLocalizations", {"data": {"type": "subscriptionGroupLocalizations", "attributes": {"locale": "en-GB", "name": "Premium"}, "relationships": {"subscriptionGroup": {"data": {"type": "subscriptionGroups", "id": GROUP}}}}})
    note(f"groupLoc POST -> {s}")
s, j = req("GET", f"/v1/subscriptionGroups/{GROUP}/subscriptionGroupLocalizations?limit=10")
note(f"groupLoc readback = {[(x['attributes']['locale'], x['attributes']['name']) for x in j.get('data', [])]}")

# --- monthly subscription, GBR base 7.99 ---
PID = "premium_monthly_smsts"
s, j = req("GET", f"/v1/subscriptionGroups/{GROUP}/subscriptions?limit=50")
subs = {x["attributes"]["productId"]: x["id"] for x in j.get("data", [])}
if PID in subs:
    SUB = subs[PID]
    note(f"{PID} exists {SUB}")
else:
    s, d = req("POST", "/v1/subscriptions", {"data": {"type": "subscriptions", "attributes": {"name": "Premium Monthly", "productId": PID, "subscriptionPeriod": "ONE_MONTH", "groupLevel": 1, "familySharable": False}, "relationships": {"group": {"data": {"type": "subscriptionGroups", "id": GROUP}}}}})
    note(f"{PID} POST -> {s} {json.dumps(d)[:250]}")
    assert s in (200, 201), (s, json.dumps(d)[:400])
    SUB = d["data"]["id"]

s, d = req("GET", f"/v1/subscriptions/{SUB}/subscriptionAvailability")
if s != 200:
    s, d = req("POST", "/v1/subscriptionAvailabilities", {"data": {"type": "subscriptionAvailabilities", "attributes": {"availableInNewTerritories": True}, "relationships": {"subscription": {"data": {"type": "subscriptions", "id": SUB}}, "availableTerritories": {"data": [{"type": "territories", "id": t} for t in TERRS]}}}})
    note(f" {PID} availability POST -> {s} {'' if s in (200,201) else json.dumps(d)[:250]}")

prices, inc = paged(f"/v1/subscriptions/{SUB}/prices?include=subscriptionPricePoint,territory&limit=200")
priced = {x["id"] for x in inc if x["type"] == "territories"}
gbr_point = find_point(SUB, "GBR", "7.99")
assert gbr_point, "GBR 7.99 point not found"
if "GBR" not in priced:
    s, d = req("POST", "/v1/subscriptionPrices", {"data": {"type": "subscriptionPrices", "attributes": {"preserveCurrentPrice": False}, "relationships": {"subscription": {"data": {"type": "subscriptions", "id": SUB}}, "subscriptionPricePoint": {"data": {"type": "subscriptionPricePoints", "id": gbr_point}}}}})
    note(f" {PID} GBR price 7.99 POST -> {s}")
    priced.add("GBR")
if len(priced) < len(TERRS):
    eq, _ = paged(f"/v1/subscriptionPricePoints/{gbr_point}/equalizations?limit=200&include=territory")
    terr_of = {}
    for p in eq:
        rel = (p.get("relationships", {}).get("territory", {}).get("data") or {})
        if rel.get("id"):
            terr_of[p["id"]] = rel["id"]
    done, failed = 0, []
    for p in eq:
        terr = terr_of.get(p["id"])
        if not terr or terr in priced:
            continue
        s, d = req("POST", "/v1/subscriptionPrices", {"data": {"type": "subscriptionPrices", "attributes": {"preserveCurrentPrice": False}, "relationships": {"subscription": {"data": {"type": "subscriptions", "id": SUB}}, "subscriptionPricePoint": {"data": {"type": "subscriptionPricePoints", "id": p["id"]}}}}}, tries=4)
        if s in (200, 201):
            done += 1; priced.add(terr)
        else:
            failed.append((terr, s))
    note(f" {PID} equalizations done={done} failed={failed[:5]} priced_total={len(priced)}/{len(TERRS)}")

s, j = req("GET", f"/v1/subscriptions/{SUB}/subscriptionLocalizations?limit=10")
if not j.get("data"):
    s, d = req("POST", "/v1/subscriptionLocalizations", {"data": {"type": "subscriptionLocalizations", "attributes": {"locale": "en-GB", "name": "Premium Monthly", "description": "Full access, monthly. Auto-renews; cancel anytime."}, "relationships": {"subscription": {"data": {"type": "subscriptions", "id": SUB}}}}})
    note(f" {PID} loc POST -> {s}")
s, d = req("GET", f"/v1/subscriptions/{SUB}?fields[subscriptions]=productId,state,name,groupLevel,subscriptionPeriod")
note(f" READBACK {PID} = {json.dumps(d.get('data', {}).get('attributes'))}")

# --- win-back on MONTHLY (fleet formula; approval-gated by Apple) ---
s, j = req("GET", f"/v1/subscriptions/{SUB}/winBackOffers?limit=50")
existing = [o for o in j.get("data", []) if o["attributes"].get("offerId") == "winback_monthly_smsts"]
if existing:
    note(f"win-back exists: {existing[0]['id']}")
else:
    usa = find_point(SUB, "USA", None)  # placeholder, replaced below
    pts, _ = paged(f"/v1/subscriptions/{SUB}/prices?include=subscriptionPricePoint,territory&limit=200")
    usa_price = None
    inc_map = {x["id"]: x for x in _}
    for pr in pts:
        rel_t = (pr.get("relationships", {}).get("territory", {}).get("data") or {}).get("id")
        if rel_t == "USA":
            pp_id = (pr.get("relationships", {}).get("subscriptionPricePoint", {}).get("data") or {}).get("id")
            pp = inc_map.get(pp_id) or {}
            usa_price = (pp.get("attributes") or {}).get("customerPrice")
    note(f"win-back: USA monthly price = {usa_price}")
    if usa_price:
        target_price = float(usa_price) / 3.0
        allpts, _ = paged(f"/v1/subscriptions/{SUB}/pricePoints?filter[territory]=USA&fields[subscriptionPricePoints]=customerPrice&limit=200")
        best = min(allpts, key=lambda d: abs(float(d["attributes"]["customerPrice"]) - target_price))
        point = best["id"]; wprice = best["attributes"]["customerPrice"]
        eq, _ = paged(f"/v1/subscriptionPricePoints/{point}/equalizations?limit=200&include=territory")
        points = [point] + [p["id"] for p in eq]
        start = datetime.date.today() + datetime.timedelta(days=2)
        end = start + datetime.timedelta(days=364)
        included = [{"type": "winBackOfferPrices", "id": f"${{price-{i}}}", "relationships": {"subscriptionPricePoint": {"data": {"type": "subscriptionPricePoints", "id": p}}}} for i, p in enumerate(points)]
        body = {"data": {"type": "winBackOffers", "attributes": {
            "referenceName": f"Win-back premium_monthly_smsts USD{wprice}", "offerId": "winback_monthly_smsts",
            "startDate": start.isoformat(), "endDate": end.isoformat(), "priority": "HIGH",
            "promotionIntent": "NOT_PROMOTED",
            "customerEligibilityPaidSubscriptionDurationInMonths": 1,
            "customerEligibilityTimeSinceLastSubscribedInMonths": {"minimum": 1, "maximum": 24},
            "customerEligibilityWaitBetweenOffersInMonths": 24,
            "duration": "ONE_MONTH", "offerMode": "PAY_AS_YOU_GO", "periodCount": 1},
            "relationships": {"subscription": {"data": {"type": "subscriptions", "id": SUB}},
                              "prices": {"data": [{"type": "winBackOfferPrices", "id": x["id"]} for x in included]}}},
            "included": included}
        s, d = req("POST", "/v1/winBackOffers", body, tries=3)
        note(f"win-back POST -> {s} {json.dumps(d)[:400]}")

# --- lifetime non-consumable IAP (v2, GBR base 19.99) ---
IAP = None
s, j = req("GET", f"/v1/apps/{APP}/inAppPurchasesV2?fields[inAppPurchases]=name,productId&limit=20")
for d in j.get("data", []):
    if d["attributes"].get("productId") == "premium_lifetime_smsts":
        IAP = d["id"]
if not IAP:
    s, d = req("POST", "/v2/inAppPurchases", {"data": {"type": "inAppPurchases", "attributes": {
        "name": "Premium Lifetime", "productId": "premium_lifetime_smsts", "inAppPurchaseType": "NON_CONSUMABLE",
        "familySharable": False,
        "reviewNote": "Premium Lifetime: one-time purchase that removes all ads and unlocks unlimited mocks on all three tracks. Buy it from the in-app Premium screen; no login required."},
        "relationships": {"app": {"data": {"type": "apps", "id": APP}}}}})
    note(f"iap POST -> {s} {json.dumps(d)[:300]}")
    if s in (200, 201):
        IAP = d["data"]["id"]
note(f"iap id {IAP}")
if IAP:
    s, j = req("GET", f"/v1/inAppPurchasesV2/{IAP}/inAppPurchaseLocalizations?limit=10")
    if not j.get("data"):
        s, d = req("POST", "/v1/inAppPurchaseLocalizations", {"data": {"type": "inAppPurchaseLocalizations", "attributes": {"locale": "en-GB", "name": "Premium Lifetime", "description": "Remove ads and unlock unlimited mocks, forever."}, "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": IAP}}}}})
        note(f"iapLoc POST -> {s} {json.dumps(d)[:250]}")
    s, j = req("GET", f"/v1/inAppPurchasesV2/{IAP}/inAppPurchaseAvailability")
    note(f"iapAvailability existing -> {s}")
    if s != 200:
        s, d = req("POST", "/v1/inAppPurchaseAvailabilities", {"data": {"type": "inAppPurchaseAvailabilities", "attributes": {"availableInNewTerritories": True}, "relationships": {"inAppPurchase": {"data": {"type": "inAppPurchases", "id": IAP}}, "availableTerritories": {"data": [{"type": "territories", "id": t} for t in TERRS]}}}})
        note(f"iapAvailability POST -> {s} {json.dumps(d)[:250]}")
    target = None; cursor = None; pages = 0
    while pages < 12 and not target:
        p = f"/v1/inAppPurchasesV2/{IAP}/inAppPurchasePricePoints?filter[territory]=GBR&fields[inAppPurchasePricePoints]=customerPrice&limit=200" + (f"&cursor={cursor}" if cursor else "")
        s, j = req("GET", p)
        pages += 1
        for d in j.get("data", []):
            if d["attributes"].get("customerPrice") == "19.99":
                target = d["id"]
        cursor = j.get("links", {}).get("next", "").split("cursor=")[-1] if j.get("links", {}).get("next") else None
        if not cursor:
            break
    note(f"iap GBR 19.99 pricePoint found={bool(target)} pages={pages}")
    if target:
        s, j = req("GET", f"/v1/inAppPurchasesV2/{IAP}/inAppPurchasePriceSchedule")
        if s != 200:
            s, d = req("POST", "/v1/inAppPurchasePriceSchedules", {
                "data": {"type": "inAppPurchasePriceSchedules", "relationships": {
                    "inAppPurchaseV2": {"data": {"type": "inAppPurchasesV2", "id": IAP}},
                    "baseTerritory": {"data": {"type": "territories", "id": "GBR"}},
                    "manualPrices": {"data": [{"type": "inAppPurchasePrices", "id": "${ip1}"}]}}},
                "included": [{"type": "inAppPurchasePrices", "id": "${ip1}", "attributes": {},
                              "relationships": {"inAppPurchasePricePoint": {"data": {"type": "inAppPurchasePricePoints", "id": target}}}}]})
            note(f"iapPrice POST -> {s} {json.dumps(d)[:300]}")
    s, j = req("GET", f"/v1/inAppPurchasesV2/{IAP}?fields[inAppPurchases]=productId,state,inAppPurchaseType")
    note(f"iap readback = {j['data']['attributes']}")

print("SMSTS_SUBS_DONE", json.dumps({"GROUP": GROUP, "SUB": SUB, "IAP": IAP}), flush=True)
