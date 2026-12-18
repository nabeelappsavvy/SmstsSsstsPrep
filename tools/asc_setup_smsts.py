#!/usr/bin/env python3
"""ASC API completion for SMSTS+SSSTS Test Prep UK (AppSavvy, app 6849043185).
Part 1: appInfo (subtitle + privacy URL), category EDUCATION, age rating
(Advertising=YES), version 1.0.0 en-GB localization from LISTING.md,
free price schedule, availability 175 territories. Idempotent.
Record created via ASC website (ChromeAS) — API app CREATE is 403.
Modelled on jft-basic/tools/asc_setup_jft.py.
"""
import json, re, sys, time
sys.path.insert(0, "/home/hatch/workspace/apps/hsk-30/submit-2026-12-13")
from asc_client import req as _req

def req(method, path, body=None, tries=10):
    for i in range(tries):
        try:
            s, j = _req(method, path, body)
            if s < 500:
                return s, j
            print(f"  retry {i+1} {method} {path[:60]} -> {s}", flush=True)
        except Exception as e:
            print(f"  retry {i+1} {method} {path[:60]} {type(e).__name__}", flush=True)
        time.sleep(min(20, 3 * (i + 1)))
    return _req(method, path, body)

def note(x): print(x, flush=True)

APP = "6849043185"
TERRS = "AFG,AGO,AIA,ALB,ARE,ARG,ARM,ATG,AUS,AUT,AZE,BEL,BEN,BFA,BGR,BHR,BHS,BIH,BLR,BLZ,BMU,BOL,BRA,BRB,BRN,BTN,BWA,CAN,CHE,CHL,CHN,CIV,CMR,COD,COG,COL,CPV,CRI,CYM,CYP,CZE,DEU,DMA,DNK,DOM,DZA,ECU,EGY,ESP,EST,FIN,FJI,FRA,FSM,GAB,GBR,GEO,GHA,GMB,GNB,GRC,GRD,GTM,GUY,HKG,HND,HRV,HUN,IDN,IND,IRL,IRQ,ISL,ISR,ITA,JAM,JOR,JPN,KAZ,KEN,KGZ,KHM,KNA,KOR,KWT,LAO,LBN,LBR,LBY,LCA,LKA,LTU,LUX,LVA,MAC,MAR,MDA,MDG,MDV,MEX,MKD,MLI,MLT,MMR,MNE,MNG,MOZ,MRT,MSR,MUS,MWI,MYS,NAM,NER,NGA,NIC,NLD,NOR,NPL,NRU,NZL,OMN,PAK,PAN,PER,PHL,PLW,PNG,POL,PRT,PRY,QAT,ROU,RUS,RWA,SAU,SEN,SGP,SLB,SLE,SLV,SRB,STP,SUR,SVK,SVN,SWE,SWZ,SYC,TCA,TCD,THA,TJK,TKM,TON,TTO,TUN,TUR,TWN,TZA,UGA,UKR,URY,USA,UZB,VCT,VEN,VGB,VNM,VUT,XKS,YEM,ZAF,ZMB,ZWE".split(",")
assert len(TERRS) == 175, len(TERRS)

listing = open("/home/hatch/workspace/apps/smsts-sssts/LISTING.md").read()
DESC = listing.split("## Description draft")[1].split("## Screenshots")[0].strip()
DESC += "\n\nOfficial source: CITB — Site Safety Plus (SMSTS/SSSTS): https://www.citb.co.uk/"
KEYWORDS = "refresher,mock,exam,flashcards,construction,site,safety,cdm,rams,coshh,height,scaffold,fire,law,quiz"
assert len(KEYWORDS) == 100, len(KEYWORDS)
assert "https://www.citb.co.uk/" in DESC and "Not affiliated with or endorsed by CITB" in DESC
SUBTITLE = "Supervisor & Manager Practice"
PROMO = "SMSTS, SSSTS & refresher practice in one app — format-true timed mocks, flashcards and explained answers. Free to start."
PRIV = "https://www.appsavvy.ca/privacy.html"
SUP = "https://appsavvy.ca/"

# 0. resolve appInfo + localization + version ids
s, j = req("GET", f"/v1/apps/{APP}/appInfos?limit=5")
INFO = j["data"][0]["id"]
s, j = req("GET", f"/v1/appInfos/{INFO}/appInfoLocalizations?limit=10")
AILOC = [d for d in j["data"] if d["attributes"]["locale"] == "en-GB"][0]["id"]
s, j = req("GET", f"/v1/apps/{APP}/appStoreVersions?filter[platform]=IOS&limit=5")
VER = j["data"][0]["id"]
note(f"INFO={INFO} AILOC={AILOC} VER={VER} versionString={j['data'][0]['attributes'].get('versionString')} state={j['data'][0]['attributes'].get('appStoreState')}")

# 1. appInfo localization: subtitle + privacy URL (name already set by website create)
s, d = req("PATCH", f"/v1/appInfoLocalizations/{AILOC}", {"data": {"type": "appInfoLocalizations", "id": AILOC, "attributes": {"subtitle": SUBTITLE, "privacyPolicyUrl": PRIV}}})
note(f"appInfoLoc PATCH -> {s} {json.dumps(d)[:200]}")
s, j = req("GET", f"/v1/appInfoLocalizations/{AILOC}")
a = j["data"]["attributes"]
note(f"appInfoLoc readback name={a.get('name')!r} subtitle={a.get('subtitle')!r} privacyPolicyUrl={a.get('privacyPolicyUrl')!r}")

# 2. Primary category EDUCATION
s, d = req("PATCH", f"/v1/appInfos/{INFO}/relationships/primaryCategory", {"data": {"type": "appCategories", "id": "EDUCATION"}})
note(f"category PATCH -> {s} {json.dumps(d)[:200]}")
s, j = req("GET", f"/v1/appInfos/{INFO}?include=primaryCategory")
rel = j["data"]["relationships"]["primaryCategory"]["data"]
note(f"category readback = {rel['id'] if rel else None}")

# 3. Age rating (fleet-proven attribute set, advertising=true)
attrs = {'advertising': True, 'ageRatingOverride': 'NONE',
 'alcoholTobaccoOrDrugUseOrReferences': 'NONE', 'contests': 'NONE', 'gambling': False,
 'gamblingSimulated': 'NONE', 'horrorOrFearThemes': 'NONE', 'lootBox': False,
 'matureOrSuggestiveThemes': 'NONE', 'medicalOrTreatmentInformation': 'NONE',
 'profanityOrCrudeHumor': 'NONE', 'sexualContentGraphicAndNudity': 'NONE',
 'sexualContentOrNudity': 'NONE', 'unrestrictedWebAccess': False, 'userGeneratedContent': False,
 'violenceCartoonOrFantasy': 'NONE', 'violenceRealistic': 'NONE',
 'violenceRealisticProlongedGraphicOrSadistic': 'NONE', 'datingAndRelationships': False,
 'messagingAndChat': False, 'parentalControls': False, 'healthOrWellnessTopics': False,
 'socialMedia': False, 'ageAssurance': False, 'gunsOrOtherWeapons': 'NONE'}
s, j = req("GET", f"/v1/appInfos/{INFO}/ageRatingDeclaration")
decl = j["data"]["id"]
for attempt in range(5):
    s, d = req("PATCH", f"/v1/ageRatingDeclarations/{decl}", {"data": {"type": "ageRatingDeclarations", "id": decl, "attributes": attrs}})
    note(f"ageRating PATCH try{attempt} -> {s} {json.dumps(d)[:220]}")
    if s == 200:
        break
    m = re.search(r"attribute '(\w+)'", json.dumps(d))
    if m and m.group(1) in attrs:
        note(f"  dropping attribute {m.group(1)}")
        attrs.pop(m.group(1))
    else:
        break
s, j = req("GET", f"/v1/appInfos/{INFO}/ageRatingDeclaration")
note(f"ageRating readback advertising={j['data']['attributes'].get('advertising')}")

# 4. Version string -> 1.0.0
s, j = req("GET", f"/v1/appStoreVersions/{VER}?fields[appStoreVersions]=versionString")
if j["data"]["attributes"].get("versionString") != "1.0.0":
    s, d = req("PATCH", f"/v1/appStoreVersions/{VER}", {"data": {"type": "appStoreVersions", "id": VER, "attributes": {"versionString": "1.0.0"}}})
    note(f"versionString PATCH -> {s} {json.dumps(d)[:200]}")
    s, j = req("GET", f"/v1/appStoreVersions/{VER}?fields[appStoreVersions]=versionString")
note(f"versionString readback = {j['data']['attributes'].get('versionString')}")

# 5. Version localization en-GB
s, j = req("GET", f"/v1/appStoreVersions/{VER}/appStoreVersionLocalizations?limit=10")
locs = {d["attributes"]["locale"]: d for d in j.get("data", [])}
note(f"version locs existing = {list(locs)}")
vattrs = {"description": DESC, "keywords": KEYWORDS, "supportUrl": SUP, "marketingUrl": SUP, "promotionalText": PROMO}
if "en-GB" in locs:
    lid = locs["en-GB"]["id"]
    s, d = req("PATCH", f"/v1/appStoreVersionLocalizations/{lid}", {"data": {"type": "appStoreVersionLocalizations", "id": lid, "attributes": vattrs}})
    note(f"versionLoc PATCH -> {s} {json.dumps(d)[:200]}")
else:
    vattrs["locale"] = "en-GB"
    s, d = req("POST", "/v1/appStoreVersionLocalizations", {"data": {"type": "appStoreVersionLocalizations", "attributes": vattrs, "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": VER}}}}})
    note(f"versionLoc POST -> {s} {json.dumps(d)[:250]}")
    lid = d.get("data", {}).get("id")
s, j = req("GET", f"/v1/appStoreVersions/{VER}/appStoreVersionLocalizations?limit=10")
for d in j.get("data", []):
    a = d["attributes"]
    if a["locale"] == "en-GB":
        note(f"versionLoc readback kwlen={len(a.get('keywords') or '')} citb={'citb.co.uk' in (a.get('description') or '')} desclen={len(a.get('description') or '')} support={a.get('supportUrl')} promo={(a.get('promotionalText') or '')[:40]!r}")
        open("/home/hatch/workspace/apps/smsts-sssts/asc-description-enGB.txt", "w").write(a.get("description") or "")

# 6. Free pricing
s, j = req("GET", f"/v1/apps/{APP}/appPricePoints?filter[territory]=USA&fields[appPricePoints]=customerPrice&limit=10")
free = [d for d in j.get("data", []) if d["attributes"].get("customerPrice") in ("0.0", "0.00", "0")]
s, j2 = req("GET", f"/v1/apps/{APP}/appPriceSchedule")
if free and s != 200:
    pp = free[0]["id"]
    s, d = req("POST", "/v1/appPriceSchedules", {
        "data": {"type": "appPriceSchedules", "relationships": {
            "app": {"data": {"type": "apps", "id": APP}},
            "baseTerritory": {"data": {"type": "territories", "id": "USA"}},
            "manualPrices": {"data": [{"type": "appPrices", "id": "${price1}"}]}}},
        "included": [{"type": "appPrices", "id": "${price1}", "attributes": {},
                      "relationships": {"appPricePoint": {"data": {"type": "appPricePoints", "id": pp}}}}]})
    note(f"priceSchedule POST -> {s} {json.dumps(d)[:300]}")
s, j = req("GET", f"/v1/apps/{APP}/appPriceSchedule?include=manualPrices")
note(f"priceSchedule readback -> {s} {json.dumps(j)[:200]}")

# 7. Availability 175 via /v2
s, j = req("GET", f"/v1/apps/{APP}/appAvailabilityV2")
note(f"availability existing -> {s}")
if s != 200:
    inc = [{"type": "territoryAvailabilities", "id": f"${{t{i}}}", "attributes": {"available": True},
            "relationships": {"territory": {"data": {"type": "territories", "id": t}}}} for i, t in enumerate(TERRS)]
    s, d = req("POST", "/v2/appAvailabilities", {
        "data": {"type": "appAvailabilities", "attributes": {"availableInNewTerritories": True},
                 "relationships": {"app": {"data": {"type": "apps", "id": APP}},
                                   "territoryAvailabilities": {"data": [{"type": "territoryAvailabilities", "id": x["id"]} for x in inc]}}},
        "included": inc}, tries=6)
    note(f"availability POST -> {s} {json.dumps(d)[:250]}")
    s, j = req("GET", f"/v1/apps/{APP}/appAvailabilityV2")
    note(f"availability readback -> {s}")

print("SMSTS_SETUP_PART1_DONE", json.dumps({"INFO": INFO, "AILOC": AILOC, "VER": VER}), flush=True)
