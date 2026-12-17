#!/usr/bin/env python3
"""Generate original SMSTS/SSSTS practice bank. Public syllabus topics only;
no CITB questions copied. Deterministic, auditable.

2026-12-17 rebalance (QA P1): correct option was the longest in 195/216
(90.3%, avg 91 vs 42 chars) so a longest-picker passed with no knowledge.
Distractors now carry plausible bad-practice tails length-balanced to a
quota rank per question (correct longest ~25% = chance), correct text
unchanged in substance, stems/explanations rotated. `focus` flags the
CITB seven focus areas for SMSTS two-mark mock questions.
"""
import json, random, pathlib
# topic: (key regulation/guidance, core control, common failure, manager duty, supervisor duty, numeric/fact)
T = {
 "Health & safety law": ("Health and Safety at Work etc. Act 1974","provide safe systems of work, training and supervision so far as reasonably practicable","relying on workers to 'use common sense' with no system","set policy, resources and monitoring arrangements","brief the team, check understanding and stop unsafe work","employers with 5 or more employees must have a written health and safety policy"),
 "Risk assessment": ("Management of Health and Safety at Work Regulations 1999","identify hazards, decide who may be harmed, evaluate risk and record significant findings","copying a generic assessment that does not match the actual task","review assessments after change, incidents or new information","check controls are in place before work starts and report changes","assessments must be reviewed if there is reason to suspect they are no longer valid"),
 "CDM 2015": ("Construction (Design and Management) Regulations 2015","plan, manage and monitor construction work so it is carried out without risks to health or safety","starting work before the construction phase plan is ready","ensure suitable welfare, inductions and coordination between contractors","deliver site inductions and coordinate daily activities","a project is notifiable to HSE if it lasts longer than 30 working days with more than 20 workers simultaneously, or exceeds 500 person-days"),
 "Working at height": ("Work at Height Regulations 2005","avoid work at height where reasonably practicable, then prevent falls with collective protection","using a ladder for long-duration work that needs a platform","select equipment by hierarchy: avoid, prevent, minimise distance and consequences","inspect access equipment and ensure edge protection is complete","ladders should be used only for low-risk, short-duration work where other equipment is not justified"),
 "Excavations": ("CDM 2015 and HSG185 guidance","support or batter back excavation sides and inspect before each shift and after any event affecting stability","entering an unsupported trench to retrieve a tool","appoint a competent person to inspect excavations","keep spoil and plant back from the edge and fence open excavations","excavations must be inspected at the start of every shift and after collapse, fall of material or heavy rain"),
 "Plant & machinery": ("Provision and Use of Work Equipment Regulations 1998 (PUWER)","ensure equipment is suitable, maintained and used only by trained, authorised operators","removing a guard to clear a blockage while power is connected","verify operator competence cards and maintenance records","segregate pedestrians from moving plant with barriers and banksmen where needed","guards must not be defeated; isolation and lock-off are required before clearing blockages"),
 "Electricity": ("Electricity at Work Regulations 1989","isolate, lock off and prove dead before work on electrical systems","assuming a cable is dead because a switch is off","arrange service location drawings and permit-to-work for high-risk work","check 110V or battery tools are used and cables are routed safely","reduced low voltage 110V centre-tapped to earth is the usual site supply for portable tools"),
 "Fire safety": ("Regulatory Reform (Fire Safety) Order 2005","assess fire risk, provide escape routes, alarms and suitable extinguishers","storing LPG and flammables beside an escape route","appoint fire marshals and plan drills and assembly points","keep escape routes clear and report damaged extinguishers","hot work needs a permit, fire watch and a check after work finishes, typically at least 30-60 minutes"),
 "COSHH & hazardous substances": ("Control of Substances Hazardous to Health Regulations 2002","assess exposure, substitute safer products and control dust at source with extraction or water suppression","dry sweeping silica dust instead of using extraction","obtain safety data sheets and arrange health surveillance where needed","ensure RPE is face-fit tested and worn correctly","respirable crystalline silica from cutting concrete and stone can cause silicosis"),
 "Manual handling": ("Manual Handling Operations Regulations 1992","avoid hazardous manual handling where reasonably practicable and use mechanical aids","team lifting a load with no coordinator or planned route","assess tasks using TILE: Task, Individual, Load, Environment","brief the lift, check the route and stop if the load shifts","there is no single safe weight limit in law; risk depends on task, posture and frequency"),
 "PPE": ("Personal Protective Equipment at Work Regulations 1992","use PPE as a last resort after collective and engineering controls","issuing PPE without training, fitting or maintenance","provide PPE free of charge and replace damaged items","check PPE is worn, stored cleanly and defects are reported","PPE must be suitable, maintained, and users trained; it does not remove the hazard"),
 "Welfare facilities": ("CDM 2015 Schedule 2","provide toilets, washing facilities, drinking water, rest areas and changing facilities","expecting workers to use a distant public toilet","plan welfare before work starts and maintain it throughout","report dirty or broken welfare facilities the same day","welfare must be provided from day one, including hot and cold or warm washing water"),
 "Environment & waste": ("Environmental Protection Act 1990 duty of care","segregate waste, use licensed carriers and keep waste transfer notes","burning waste on site to save skip costs","plan waste streams and spill response before work starts","use drip trays under fuel storage and report spills immediately","waste transfer notes must be kept for at least two years"),
 "Leadership & culture": ("HSE leadership guidance (INDG417)","visible leadership, worker involvement and consistent enforcement of standards","praising speed while ignoring unsafe shortcuts","set measurable objectives and review performance with the workforce","challenge unsafe behaviour positively and recognise good practice","a positive safety culture needs leadership, worker involvement and trust, not blame alone"),
 "Accident investigation": ("RIDDOR 2013","report specified injuries, diseases and dangerous occurrences to HSE","moving evidence before recording the scene, except to make it safe","investigate root causes and share lessons across sites","secure the scene, preserve evidence and take witness details","over-7-day incapacitation injuries must be reported under RIDDOR within 15 days"),
 "Permits to work": ("HSE permit-to-work guidance (HSG250)","use permits for high-risk work such as hot work, confined spaces and live electrical work","extending a permit verbally with no revalidation","define permit issuers, acceptors and handback arrangements","check permit conditions at the workface before starting","a permit authorises specific work, at a specific place, for a specific time only"),
 "Scaffolding": ("Work at Height Regulations 2005 and TG20 guidance","erect, alter and dismantle scaffolds only by competent scaffolders to a recognised design","using an incomplete scaffold because boards are in place","ensure scaffold inspections every 7 days and after alteration or bad weather","check the scaffold tag and never remove ties or guardrails","scaffolds must be inspected before first use, every 7 days, and after any event likely to affect stability"),
 "Lifting operations": ("Lifting Operations and Lifting Equipment Regulations 1998 (LOLER)","plan every lift, use competent appointed persons and thoroughly examined equipment","lifting over occupied areas to save time","appoint an Appointed Person and approve lift plans","keep exclusion zones clear and use a trained slinger/signaller","lifting equipment for lifting people needs thorough examination every 6 months; other lifting equipment every 12 months"),
 "Confined spaces": ("Confined Spaces Regulations 1997","avoid entry where possible; if unavoidable use a safe system with testing, ventilation and rescue arrangements","entering to rescue a colleague without breathing apparatus or a rescue plan","ensure rescue arrangements are in place before entry begins","test the atmosphere before and during entry and maintain communications","most confined-space deaths involve would-be rescuers; never enter without a planned rescue"),
 "Noise & vibration": ("Control of Noise at Work Regulations 2005; Control of Vibration at Work Regulations 2005","reduce exposure at source, rotate tasks and provide hearing protection and health surveillance","issuing ear defenders while ignoring a noisy process that can be enclosed","measure exposure and act at lower and upper exposure action values","check tools are maintained and trigger times are managed","the upper exposure action value for noise is 85 dB(A) daily or weekly personal exposure"),
 "Asbestos": ("Control of Asbestos Regulations 2012","survey before work, presume asbestos where unsure and use licensed contractors for high-risk work","drilling into unknown board material to check what it is","commission refurbishment/demolition surveys before intrusive work","stop work and report suspect material immediately","asbestos was banned in the UK in 1999 but remains in many older buildings"),
 "First aid": ("Health and Safety (First-Aid) Regulations 1981","assess needs and provide trained first aiders, equipment and facilities","assuming the nearest hospital removes the need for first aid on site","review first-aid provision as site size and risks change","know first aiders, kit locations and emergency procedures","provision is based on a needs assessment: numbers, hazards, remoteness and shift patterns"),
 "Temporary works": ("BS 5975 temporary works guidance","design, check and inspect temporary works with a named Temporary Works Coordinator","loading formwork before concrete has reached required strength","appoint TWC and ensure design briefs and checks are documented","follow the permit to load/strike and report damage or movement","temporary works need design, independent check where required, and inspection before loading"),
 "Behaviour & communication": ("HSE worker involvement guidance","consult workers, give clear briefings and confirm understanding, including language needs","giving a toolbox talk nobody can hear or understand","consult safety representatives and act on feedback","deliver toolbox talks, check understanding and record attendance","employers must consult employees on health and safety matters that affect them"),
}

# CITB seven focus areas (SMSTS two-mark questions) mapped to our topics:
# working at height, vehicles & pedestrians, manual handling, asbestos,
# dust, noise, vibration. Dust sits under COSHH; vehicles under Plant.
FOCUS_TOPICS = {"Working at height", "Plant & machinery", "Manual handling",
                "Asbestos", "COSHH & hazardous substances",
                "Noise & vibration"}

# Distractor tails: plausible-sounding bad practice appended to a wrong
# option so its length can match/exceed the correct option. Every tail
# keeps the option wrong (it removes briefing, records, review, worker
# involvement or a reasonably-practicable safer method).
TAILS = [
 "with no briefing, record or review needed afterwards",
 "even if the risk assessment identifies a higher standard",
 "and paperwork can be sorted out once the job is finished",
 "provided the programme is not delayed by doing so",
 "without involving the workers who actually do the task",
 "so long as nobody has been hurt doing it that way before",
 "and supervision only needs to check at the end of the week",
 "even where a safer method is reasonably practicable",
 "with training treated as optional for experienced staff",
 "and any concerns raised can wait until the next site meeting",
 "because experienced gangs are trusted to sort it themselves",
 "while the written system stays in the cabin unopened",
]
# Good-practice tails for pattern 2, whose distractors are correct
# behaviours (the question asks for the failure): padding must keep them
# clearly good, never turn them into a second defensible answer.
GOOD_TAILS = [
 "and closing out every action with an owner and a date",
 "with attendance recorded and understanding checked afterwards",
 "and updating the method statement the same day it changes",
 "so the whole gang hears the same message at the same time",
 "and feeding the findings back into the next toolbox talk",
 "with defects reported up the line until they are closed",
 "and re-briefing anyone who missed the original session",
 "so new starters get the same standard as everyone else",
]
# Noun-phrase tails for the legal-basis / record patterns.
NOUN_TAILS = [
 "as applied through site custom and practice rather than statute",
 "which the client can waive whenever the programme is tight",
 "covering paperwork only, with no duties on anyone on site",
 "as a voluntary code that carries no enforcement powers at all",
 "which applies to designers and clients but never to contractors",
 "with no requirement to brief, train or supervise anybody",
]

# Each pattern: (stem variants, correct fn, distractor bases fn, tail pool)
PATTERNS = [
 (["A {track} is asked what the key legal basis is for {topic}. Which is most accurate?",
   "Which legislation or guidance mainly governs {topic} on a UK construction site?",
   "For {topic}, which is the principal legal reference a {track} should work to?"],
  lambda d: d[0],
  lambda d: ["The Highway Code", "Building Regulations Part P only",
             "A client's house rules"],
  NOUN_TAILS),
 (["On site, which control best reflects good practice for {topic}?",
   "Which approach to {topic} would an inspector expect to see in place?",
   "What is the soundest way to manage {topic} risks day to day?"],
  lambda d: d[1].capitalize(),
  lambda d: ["Rely on experienced workers to look after themselves",
             "Put up a warning sign and take no further action",
             "Wait for an incident before reviewing controls"],
  TAILS),
 (["Which of these is a common failure a {track} must prevent in {topic}?",
   "Which {topic} shortcut most often leads to enforcement or harm?",
   "In {topic}, which practice should a {track} challenge on sight?"],
  lambda d: d[2].capitalize(),
  lambda d: ["Recording inspections and acting on defects found",
             "Briefing the team properly before work starts",
             "Reviewing the risk assessment after a change"],
  GOOD_TAILS),
 (["What is the manager-level responsibility for {topic}?",
   "At management level, what must be in place for {topic}?",
   "Which duty sits with management, not the workface, for {topic}?"],
  lambda d: d[3].capitalize(),
  lambda d: ["Leave it entirely to subcontractors with no monitoring",
             "Only act after HSE has visited the site",
             "Keep plans private so workers cannot question them"],
  TAILS),
 (["What should a supervisor do day-to-day for {topic}?",
   "On the workface, what is the supervisor's job for {topic}?",
   "Which daily check best covers the supervisor role in {topic}?"],
  lambda d: d[4].capitalize(),
  lambda d: ["Sign the paperwork without checking the workface",
             "Discourage workers from raising safety concerns",
             "Prioritise programme over every safety control"],
  TAILS),
 (["Which statement about {topic} is correct?",
   "Which of these {topic} facts should every {track} know?",
   "Pick the true statement about {topic}."],
  lambda d: d[5].capitalize(),
  lambda d: ["It only matters on large sites with over 100 workers",
             "Verbal instructions always replace written assessments",
             "Agency and self-employed workers are excluded from protection"],
  TAILS),
 (["A new starter asks why {topic} controls matter. Best answer?",
   "How should a {track} explain the point of {topic} controls?",
   "A worker says {topic} controls slow the job down. Best response?"],
  lambda d: f"Because the law requires it: {d[1]}",
  lambda d: ["Only to pass an audit; once the auditor leaves, controls can be skipped when busy",
             "Only managers need to understand them; the gang just needs to get the work done",
             "They only matter after somebody has been hurt; before that they are paperwork"],
  TAILS),
 (["During an inspection of {topic}, you find controls missing. First action?",
   "You walk the job and find {topic} controls not in place. What first?",
   "An audit flags missing {topic} controls mid-shift. First move?"],
  lambda d: f"Make safe, then restore controls: {d[1]}",
  lambda d: ["Photograph it for the file and let work continue until the next planned inspection",
             "Blame the newest worker, tell everyone to be careful, and carry on as planned",
             "Cover it up until the client leaves, then deal with it quietly at the end of the week"],
  TAILS),
 (["Which document or record most helps prove {topic} is managed?",
   "What evidence best shows {topic} is under control?",
   "Which record would you show an inspector for {topic}?"],
  lambda d: f"A current task-specific record: {d[1]}",
  lambda d: ["An undated generic poster pinned up in the cabin where the gang takes breaks",
             "A verbal promise from a subcontractor's supervisor that all is under control",
             "Last year's assessment, written for a different site doing broadly similar work"],
  TAILS),
]

EXPLANATIONS = [
 "{reg}. Good practice: {ctl}. Note: {fact}.",
 "Key reference: {reg}. In practice: {ctl}. Remember: {fact}.",
 "{reg} applies here. The control that matters: {ctl}. Also: {fact}.",
]

def _pad(base, target, tails, rng, used):
    """Append ONE tail (never repeated within a question) landing closest
    to target length. Single tail only: stacked tails read as padding."""
    cands = [t for t in tails if t not in used]
    if not cands or len(base) >= target:
        return base
    t = min(cands, key=lambda t: abs(len(base) + 2 + len(t) - target)
            + rng.random() * 6)
    used.add(t)
    return f"{base}, {t}"

def _balance(correct, wrongs, tails, rank, rng):
    """Length-balance options so the correct answer is not reliably the
    longest (QA P1: was 195/216 = 90.3%). `rank` = how many distractors
    should end up longer than the correct option (0..3, quota-balanced
    across the bank, so longest-picker scores ~25%, i.e. chance)."""
    clen = len(correct)
    order = list(range(3)); rng.shuffle(order)
    longer = set(order[:rank])
    used, out = set(), []
    for i, w in enumerate(wrongs):
        if i in longer:
            out.append(_pad(w, clen + rng.randint(4, 22), tails, rng, used))
        else:
            # Aim shorter than correct, but not stubby: pad towards a
            # target below clen only if the base is well under it, and
            # keep the result strictly shorter than the correct option.
            target = clen - rng.randint(4, 26)
            if len(w) < target - 18:
                cand = _pad(w, target, tails, rng, used)
                out.append(cand if len(cand) < clen else w)
            else:
                out.append(w)
    return out

def build():
    rng = random.Random(20261217); out = []; n = 0
    topics = list(T.items())
    # Rank quota: correct answer longest in ~25% (chance), 2nd/3rd/
    # shortest split evenly. Shuffled so rank is not learnable by topic.
    ranks = [0, 1, 2, 3] * 54
    rng.shuffle(ranks)
    for ti, (topic, d) in enumerate(topics):
        for pi, (stems, correct, wrong, tails) in enumerate(PATTERNS):
            n += 1
            track = "site manager" if pi % 3 == 1 else (
                "site supervisor" if pi % 3 == 2 else "manager or supervisor")
            tracks = ["smsts", "sssts", "refresher"] if pi % 3 == 0 else (
                ["smsts", "refresher"] if pi % 3 == 1 else ["sssts", "refresher"])
            corr = correct(d)
            wrongs = _balance(corr, wrong(d), tails, ranks[n - 1], rng)
            opts = [corr] + wrongs
            order = list(range(4)); rng.shuffle(order)
            shuffled = [opts[i] for i in order]
            out.append({"id": f"q{n:03d}", "topic": topic, "tracks": tracks,
              "focus": topic in FOCUS_TOPICS,
              "question": stems[(ti + pi) % len(stems)].format(
                  topic=topic.lower(), track=track),
              "options": shuffled, "answer": shuffled.index(corr),
              "explanation": EXPLANATIONS[(ti + pi) % 3].format(
                  reg=d[0], ctl=d[1], fact=d[5])})
    return out

def audit(qs):
    from collections import Counter
    longest = sum(1 for q in qs
                  if len(q["options"][q["answer"]]) ==
                  max(len(o) for o in q["options"]))
    strict = sum(1 for q in qs
                 if len(q["options"][q["answer"]]) >
                 max(len(o) for i, o in enumerate(q["options"])
                     if i != q["answer"]))
    ca = sum(len(q["options"][q["answer"]]) for q in qs) / len(qs)
    da = sum(len(o) for q in qs for i, o in enumerate(q["options"])
             if i != q["answer"]) / (3 * len(qs))
    print(f"{len(qs)} Qs, tracks {Counter(t for q in qs for t in q['tracks'])}, "
          f"topics {len(set(q['topic'] for q in qs))}, "
          f"focus {sum(q['focus'] for q in qs)}")
    print(f"longest-answer bias: {longest}/{len(qs)} = {longest/len(qs):.1%} "
          f"(strict {strict}); correct avg {ca:.1f} chars, "
          f"distractor avg {da:.1f} chars")
    for t in ("smsts", "sssts", "refresher"):
        sub = [q for q in qs if t in q["tracks"]]
        lo = sum(1 for q in sub if len(q["options"][q["answer"]]) ==
                 max(len(o) for o in q["options"]))
        print(f"  {t}: {lo}/{len(sub)} = {lo/len(sub):.1%}")
    assert longest / len(qs) <= 0.40, "longest-answer bias gate (QA P01)"

if __name__ == "__main__":
    qs = build()
    p = pathlib.Path(__file__).resolve().parent.parent / "assets" / "questions.json"
    p.write_text(json.dumps({"version": 2, "count": len(qs),
                             "questions": qs}, indent=1) + "\n")
    audit(qs)
