#!/usr/bin/env python3
"""Generate original SMSTS/SSSTS practice bank. Public syllabus topics only;
no CITB questions copied. Deterministic, auditable."""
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
PATTERNS = [
 ("A {track} is asked what the key legal basis is for {topic}. Which is most accurate?",
  lambda d: d[0], lambda d: ["The Highway Code","Building Regulations Part P only","A client's house rules with no legal status"]),
 ("On site, which control best reflects good practice for {topic}?",
  lambda d: d[1].capitalize(), lambda d: ["Rely on experienced workers to look after themselves","Put up a warning sign and take no further action","Wait for an incident before reviewing controls"]),
 ("Which of these is a common failure a {track} must prevent in {topic}?",
  lambda d: d[2].capitalize(), lambda d: ["Recording inspections and acting on defects","Briefing the team before work starts","Reviewing the risk assessment after a change"]),
 ("What is the manager-level responsibility for {topic}?",
  lambda d: d[3].capitalize(), lambda d: ["Leave it entirely to subcontractors with no monitoring","Only act after HSE visits site","Keep plans private so workers cannot question them"]),
 ("What should a supervisor do day-to-day for {topic}?",
  lambda d: d[4].capitalize(), lambda d: ["Sign paperwork without checking the workface","Discourage workers from raising concerns","Prioritise programme over every safety control"]),
 ("Which statement about {topic} is correct?",
  lambda d: d[5].capitalize(), lambda d: ["It only matters on large sites over 100 workers","Verbal instructions always replace written assessments","Agency workers are excluded from protection"]),
 ("A new starter asks why {topic} controls matter. Best answer?",
  lambda d: f"Because the law requires it and the controls prevent foreseeable harm: {d[1]}",
  lambda d: ["Only to pass an audit; they can be skipped when busy","Only managers need to understand them","They matter only after someone is hurt"]),
 ("During an inspection of {topic}, you find controls missing. First action?",
  lambda d: f"Stop or make the work safe, then restore controls: {d[1]}",
  lambda d: ["Photograph it and let work continue unchanged","Blame the newest worker and carry on","Hide it until the client leaves"]),
 ("Which document or record most helps prove {topic} is managed?",
  lambda d: f"A current, task-specific record showing: {d[1]}",
  lambda d: ["An undated generic poster in the cabin","A verbal promise from a subcontractor","Last year's assessment for a different site"]),
]
def build():
    rng = random.Random(20261215); out=[]; n=0
    topics=list(T.items())
    for ti,(topic,d) in enumerate(topics):
        for pi,(stem,correct,wrong) in enumerate(PATTERNS):
            n+=1
            track = "site manager" if pi%3==1 else ("site supervisor" if pi%3==2 else "manager or supervisor")
            # tracks: both / smsts / sssts / refresher rotation
            tracks = ["smsts","sssts","refresher"] if pi%3==0 else (["smsts","refresher"] if pi%3==1 else ["sssts","refresher"])
            opts=[correct(d)]+wrong(d); order=list(range(4)); rng.shuffle(order)
            shuffled=[opts[i] for i in order]; ans=shuffled.index(opts[0])
            out.append({"id":f"q{n:03d}","topic":topic,"tracks":tracks,
              "question":stem.format(topic=topic.lower(),track=track),
              "options":shuffled,"answer":ans,
              "explanation":f"{d[0]}. Good practice: {d[1]}. Note: {d[5]}."})
    return out
if __name__=="__main__":
    qs=build(); p=pathlib.Path(__file__).resolve().parent.parent/"assets"/"questions.json"
    p.write_text(json.dumps({"version":1,"count":len(qs),"questions":qs},indent=1)+"\n")
    from collections import Counter
    print(len(qs), Counter(t for q in qs for t in q["tracks"]), len(set(q["topic"] for q in qs)))
