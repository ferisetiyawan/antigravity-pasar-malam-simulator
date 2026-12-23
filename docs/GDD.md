# Game Design Document (GDD): *Pasar Malam Simulator*

> [!NOTE]
> **Document Version:** 1.0 (Production Blueprint)  
> **Target Platforms:** Android (Google Play) & iOS (App Store)  
> **Engine Recommendation:** Unity 6 (URP Mobile) or Godot 4.3+ (Forward Mobile)  
> **Target Spec Baseline:** Mid-range SEA Android (Snapdragon 680 / Helio G99, 4 GB RAM, 30–60 FPS) & iPhone 11+

---

## 1. Executive Summary & Core Game Loop

### 1.1 High Concept
**Pasar Malam Simulator** is a stylized 3D physics-based management simulator where players inherit a rusted portable generator and a single squeaky *Odong-Odong* in a muddy Indonesian village field (*Tanah Lapang Desa*) and grow it into a dazzling, chaotic, city-wide *Sekaten* carnival (*Alun-Alun Kota*).

Inspired by the tactile charm and physical slapstick of *Bakso Simulator*, *Warnet Life*, and *Internet Cafe Simulator*, the game splits every in-game day into two contrasting halves: **methodical, physics-driven daytime logistics** and **frantic, hilarious nighttime carnival operations**.

### 1.2 Core Design Pillars
1. **Authentic Indonesian Night Market Vibe:** Warm dusk gradients, glowing neon bulb strings (*lampu hias warna-warni*), diesel *genset* chugging, dangdut koplo ambient acoustics, and instantly recognizable local characters.
2. **Tactile Physics & Slapstick Comedy:** Carrying sloshing fuel jerrycans (*jeriken solar*) over muddy terrain, manually wrenching loose bolts, and watching ragdoll physics turn an overclocked *Kora-Kora* into a viral disaster.
3. **High-Tension Risk vs. Reward:** Push ride throttles into the red zone for faster turnover and bigger *saweran* tips—at the risk of blown fuses, puking crowds, and flying customers.
4. **Zero-to-Festival Tycoon Progression:** Expand from bamboo-fenced village stalls to a multi-zone city festival staffed by hired operators, stunt riders (*Joki Tong Setan*), and reformed *Preman* bouncers.

### 1.3 Camera & Perspective Hybrid
- **First-Person (Default):** Maximizes immersion during tactile physics tasks (pouring diesel, turning wrenches, operating throttle levers, tearing tickets, shining a flashlight in a blackout).
- **Third-Person Toggle (Contextual / Manual):** Automatically engages when riding the promotion motorbike (*motor bebek TOA*) or pushing the heavy cart (*gerobak*), and can be toggled manually during Night Phase to survey crowd chaos or frame ragdoll moments.

### 1.4 Core 24-Hour Game Loop Diagram

```mermaid
flowchart LR
    D1["DAYTIME PREP (08:00 - 16:30)"] --> D2["Fuel, Repairs & Restock"]
    D2 --> D3["Build Rides, Permits & TOA Promo"]
    D3 --> T1["TWILIGHT OPENING (16:30 - 17:00)"]
    T1 --> N1["NIGHTTIME OPS (17:00 - 23:30)"]
    N1 --> N2["Ride Throttles & Power Grid"]
    N2 --> N3["Tickets, Chaos & Viral Events"]
    N3 --> S1["DAILY LEDGER (23:30 - 00:00)"]
    S1 --> M1["Reinvest Cash, Hire Staff & Expand Venue"]
    M1 --> D1
```

---

## 2. Detailed Day Phase vs. Night Phase Mechanics & MC Systems

### 2.1 Time Scale & Session Pacing
A full in-game day is tuned for mobile play sessions of **10 to 13 real-time minutes**, with manual fast-forward (*"Buka Gerbang Sekarang"*) available during Daytime once preparation is done.

| Phase | In-Game Clock | Real-Time Target | Core Gameplay Mood |
| :--- | :--- | :--- | :--- |
| **Daytime Prep** | `08:00 – 16:30` | 4–5 min (skippable when ready) | Methodical, tactile logistics, shopping, building |
| **Twilight Opening** | `16:30 – 17:00` | 30 sec | Fire up *Genset*, flip main breaker, open gate |
| **Nighttime Ops** | `17:00 – 23:30` | 6–7 min | High-tempo multitasking, crisis management, comedy |
| **Closing & Ledger** | `23:30 – 00:00` | ~30 sec | P&L breakdown, viral photo recap, auto-save |

---

### 2.2 DAYTIME PHASE (`08:00 – 16:30`): Preparation & Logistics

During the day, the grounds are quiet, sunlit, and dusty (or muddy after rain). All prep actions rely on physical interaction rather than passive menu clicks until automated by late-game staff.

1. **Fuel Logistics (*Angkut Solar*):**
   - Drive the motorbike (*Motor Bebek*) or push a *Gerobak* to the local *Pom Bensin / Pertamini* outside the field.
   - Load up to 2–6 *Jeriken Solar* onto the rack. Physics weight distribution matters: sharp turns or mud bumps can tip unsecured jerrycans off the bike.
   - Carry each jerrycan to the *Genset*, open the cap, and hold-to-pour (tilt physics with spill penalty if player moves too fast).
2. **Generator & Wiring Maintenance (*Genset & Instalasi Kabel*):**
   - Connect power cables from the *Genset* distribution box to newly placed rides.
   - Replace burnt fuses (*Sekring*) and tape exposed frayed cables using electrical tape (*Isolasi Hitam*). Unrepaired exposed cables become electrocution hazards if it rains at night.
3. **Ride Calibration & Wrench Mechanics (*Servis Wahana*):**
   - Inspect each ride's **Durability (0–100%)**. Approach the motor housing with the **Wrench (*Kunci Inggris*)** equipped.
   - Hold and drag circularly (or tap rhythmically on mobile) to tighten loose bolts and oil chains.
   - **Dry-Run Test:** Spin rides empty during the day to test their **Safe RPM Limit** vs. **Overclock Redline**—giving players visual feedback on wobble thresholds before customers board.
4. **Restocking Prize & F&B Booths:**
   - Purchase physical crates from the *Toko Grosir* truck: plastic rings & bottled snacks (*Lempar Gelang*), magnetic ducks & plushies (*Pancing Bebek*), egg/skewer packs (*Telur Gulung*), sugar/food dye (*Arumanis*), and fresh **Ticket Rolls (*Roll Tiket*)**.
   - Manually carry and dump crates into each booth's storage bin.
5. **Groundskeeping:**
   - Sweep leftover plastic cups, skewers, and dried vomit from the previous night. Uncleaned trash starts the next night with a **-10% Cleanliness Rating** penalty.
6. **Permits & Local Politics (*Izin Keramaian & Negosiasi*):**
   - Visit **Pak RT's house** at the edge of the field to renew weekly permits (*Surat Izin Keramaian*) or pay modest village dues (*Kas RT*).
   - Negotiate early with the **Preman Kampung** leader at the *Pos Ronda*—paying an early discount rate prevents aggressive night extortion.
7. **TOA Speaker Promotion (*Woro-Woro Keliling Kampung*):**
   - Optional 45-second daytime mini-activity: mount the **TOA Horn Speaker** on the motorbike, drive a quick loop through the neighborhood lanes while toggling the jingle button (*"Hadirilah! Pasar Malam Termeriah..."*).
   - Successfully hitting crowd hotspots fills the **Night Hype Meter (+15% to +40% Foot Traffic)**.
8. **Rigging & Construction:**
   - Open the **Tablet / Ledger** to enter **Build Mode** (overhead angled camera). Place, rotate, or relocate rides and stalls on the venue plot. Construction completes with a snappy animated scaffold/dust-cloud drop so daytime pacing stays brisk.

---

### 2.3 NIGHTTIME PHASE (`17:00 – 23:30`): High-Intensity Carnival Ops

At `16:30`, the sky shifts to warm Indonesian twilight (*Magrib*). Flipping the main breaker illuminates hundreds of colorful fairy lights as the crowd floods through the gate.

1. **Operating Rides & Throttle Control:**
   - Walk to a ride's operator console (unless staffed) to load waiting NPCs from the queue and pull the **Throttle Lever**:
     - **0–70% (Green – Safe):** Steady enjoyment, minimal wear, low nausea.
     - **71–100% (Yellow – Thrill Zone):** Maximum excitement, faster cycle completion, higher tips, moderate wear.
     - **101–150% (Red – Overclock Zone):** Extreme wear rate (4x), rapid nausea buildup, motor sparks, and high probability of **physics ragdoll ejection**!
2. **Electrical Load & Power Grid Stress:**
   - A live **Watt Meter** sits in the HUD and on the *Genset* panel.
   - Each active ride draws dynamic wattage (spiking +30% during startup or Overclock).
   - **Load > 90%:** Lights flicker, audio pitches down, fuse durability drains rapidly.
   - **Load > 100% or Fuel = 0%:** Instant **Blackout (*Mati Lampu Total*)**—all rides coast to a stop mid-air, crowds panic in pitch dark, and the player must grab their **Senter** to diagnose the breaker or refuel.
3. **Ticket Sales & Queue Flow:**
   - Manually tear tickets from the **Roll Tiket** at the main gate or individual rides, collect cash (*Rp 5.000 – Rp 25.000*), and tap quick-change buttons (simplified 3-button denomination tray for fast mobile UX).
   - If queues wait too long, NPCs display an angry red icon and leave, lowering **Reputation**.
4. **Live Crisis Triage:**
   - Simultaneously handle crying lost kids, *Bocil* hijacking levers, puking passengers, pickpockets, sudden tropical rain, and *Preman* harassment.

---

### 2.4 Protagonist (MC) Systems

#### Tool Belt & Tactile Interactions
| Tool | Indonesian Name | Primary Gameplay Function | Physics / Mobile Control Feel |
| :--- | :--- | :--- | :--- |
| **Wrench** | *Kunci Inggris* | Repair ride durability, fix jammed gears, replace fuses | Hold + swipe or timed tap gauge with metallic clank haptics |
| **Fuel Jerrycan** | *Jeriken Solar* | Refuel *Genset* (10L capacity per can) | Heavy carry slows walk speed 25%; tilt-to-pour with fluid audio |
| **Broom / Mop** | *Sapu & Pel* | Clean trash piles, scrub vomit puddles, clear mud tracks | Swipe-scrub motion across floor decals; instant sparkle feedback |
| **Ledger / Tablet** | *Buku Catatan -> Tablet Juragan* | View P&L, adjust ticket prices, monitor Watt grid, buy stock/rides, hire staff | Quick-pull overlay (pauses/slows time by 50% in solo mode) |
| **Ticket Roll** | *Roll Tiket* | Issue ride/entry tickets; restock empty ticket booths | Rapid-tap tear animation with crisp paper-rip SFX |
| **Flashlight** | *Senter LED* | Navigate blackouts, spot *Copet* in dark corners, inspect *Rumah Hantu* | Toggleable dynamic cone light; rechargeable battery bar |

#### Stamina, Consumables & Inventory
- **Stamina Bar:** Sprinting, carrying heavy *Jeriken*, and rapid wrenching drain Stamina. Recovers passively when walking/standing, or instantly via **Warung Buffs**:
  - *Kopi Sachet Kapal Api Style* (+50% Stamina Regen for 3 min).
  - *Gorengan Hangat* (+40 Instant Stamina).
  - *Jamu Tolak Angin Style* (Temporary immunity to rain cold/slow debuff).
- **Inventory Slots:**
  - **2 Hand Slots** (for active tool or carried heavy crate/jerrycan).
  - **6–12 Backpack Slots** (upgradeable) for compact spare parts: *Sekring (Fuse)*, *Busi Motor (Spark Plug)*, *Isolasi Listrik (Tape)*, *Roll Tiket Cadangan*, and *Pelumas Rantai (Chain Oil)*.

#### MC Upgrade & Staff Delegation Path
Players transition from doing **100% manual labor** in Tier 1 to becoming a **crisis-resolving carnival boss** in Tier 3:
- **Self Upgrades:** Carry Strength (carry 2 *Jeriken* at once), *Impact Wrench* (2.5x repair speed), *Gerobak -> Motor Pick-up Roda Tiga (Viar/Tossa)*, *Senter Sorot Jarak Jauh*, *Sepatu Boot Anti-Lumpur*.
- **Hireable Assistants:**
  1. **Operator Tiket & Wahana:** Auto-collects tickets and runs rides in the Safe/Thrill zone (still calls MC when a ride breaks or a *Bocil* hijacks it).
  2. **Tukang Sapu (OB):** Automatically patrols for trash and vomit puddles (slower than MC, slips if overwhelmed).
  3. **Teknisi Keliling:** Performs passive daytime repairs and can swap fuses during blackouts (requires stocked spare parts).
  4. **Joki Tong Setan:** Mandatory specialist for the *Tong Setan* attraction; levels up stunt repertoire.
  5. **Pawang Keamanan (Ex-Preman):** Patrols perimeter, intercepts *Copet*, intimidates hostile *Preman*, and gently yeets unruly *Bocil* away from control panels.

---

## 3. Complete NPC Cast & AI Behavior Spec Sheets

### 3.1 Universal NPC AI State Machine

```mermaid
stateDiagram-v2
    [*] --> Arriving
    Arriving --> Browsing : Enters Gate
    Browsing --> Queuing : Picks Ride or Stall
    Queuing --> Riding : Pays Ticket
    Queuing --> AngryLeave : Queue Timeout or Overpriced
    Riding --> PostRide : Ride Completes
    Riding --> RagdollEject : Overclock Accident
    PostRide --> DizzyVomit : High Nausea
    PostRide --> Browsing : Has Budget and Stamina
    PostRide --> Exiting : Budget Empty or Closing
    DizzyVomit --> Exiting : Recovers After Puke
    RagdollEject --> Exiting : Stands Up Shaken
    AngryLeave --> [*]
    Exiting --> [*]
```

### 3.2 Indonesian Archetype Spec Sheets

#### 1. Bocil Kematian (Chaos Gremlins)
- **Visual Silhouette:** Oversized jersey, backwards cap, flip-flops (*sandal jepit*), hyperactive Naruto-run sprint animation.
- **Core Needs & Triggers:** Drawn to shiny levers, *Odong-Odong*, *Pancing Bebek*, and unattended booths. Zero respect for fences.
- **Signature Behaviors:**
  - **Fence Hopping:** Attempts to sneak past the ticket booth without paying.
  - **Lever Sabotage:** If an operator booth is left unguarded for >10 seconds, sprints in and slams the ride Throttle to **150% Overclock**.
  - **Stall Mischief:** Tosses stray rings or steals plastic ducks from *Pancing Bebek*.
- **Player Counterplay:** Blow whistle/shoo them verbally, physically grab by the collar and drop outside the booth, bribe with a cheap *Telur Gulung* to turn them into a temporary hype cheerleader, or assign a *Pawang Keamanan*.
- **Ragdoll Physics State:** Ultra-lightweight, high-elasticity ragdoll (`mass: 30kg`, high bounce). When knocked back or tossed into an *Istana Balon*, bounces comically like a pinball before sprinting off yelling *"AMPUN BANG!"*.

#### 2. Emak-Emak Rempong (Fierce Bargain Bosses)
- **Visual Silhouette:** Floral *daster* or bright batik tunic, hair curlers or headscarf, oversized woven tote bag, wielding a folded umbrella or *sandal*.
- **Core Needs & Triggers:** Maximum value for minimum rupiah; obsessed with safety and cleanliness.
- **Signature Behaviors:**
  - **Aggressive Haggling (*Nawar Sadis*):** At the ticket counter, pauses the queue and demands a 20%–50% discount (*"Masa segitu Bang? Kemarin di sebelah cuma 5 ribu!"*). Player must tap **Accept Discount** (keeps queue moving, lowers margin), **Sweet-Talk/Counter** (quick timing bar), or **Refuse** (risks anger burst).
  - **Safety Inspector:** If she boards or sees a ride with `<50%` durability or steps near vomit, she pulls out her phone to record a rant, causing an AoE **-15% Mood** debuff to nearby guests.
- **Player Counterplay:** Keep Tier-1/2 ride durability `>60%`, use polite counter-offers, or sell her discounted bundle tickets.
- **Ragdoll Physics State:** Heavy-bottomed ragdoll (`mass: 75kg`). If knocked over by a slipping hazard, drops scattering groceries (physics props that other NPCs can trip on). If furious, executes a homing *Sandal Throw* that briefly ragdolls the MC's camera!

#### 3. Pasangan Bucin (Lovestruck Couples)
- **Visual Silhouette:** Matching couple hoodies/varsity jackets, holding hands (linked NavMesh pair), constantly glancing at each other.
- **Core Needs & Triggers:** Shared **Romance Meter (0–100%)**; prioritizes *Bianglala*, *Rumah Hantu*, *Arumanis*, and *Lempar Gelang* (to win a giant teddy bear).
- **Signature Behaviors:**
  - **Peak-Altitude Request:** Wants the *Bianglala* slowed or paused briefly at the top for a romantic view (grants **+Rp 15.000 Tip**).
  - **Photo Request:** Stops the MC and asks *"Bang, fotoin kita dong!"*—triggering a quick 3-second framing camera prompt for bonus Reputation & Hype.
  - **Breakup Drama:** If one partner vomits on the other after *Kora-Kora*, or if the guy fails *Lempar Gelang* 3 times in a row, they split paths dramatically with comical sobbing animations.
- **Ragdoll Physics State:** Paired ragdoll constraint—if ejected from a ride, they initially tumble while still holding hands before snapping apart mid-air.

#### 4. Preman Kampung (Local Extortionists / Potential Muscle)
- **Visual Silhouette:** Leather vest or unbuttoned flannel, tribal arm tattoos, gold-ish chain, toothpick in mouth, swagger walk cycle.
- **Core Needs & Triggers:** Respect, cash (*Uang Keamanan*), and territorial dominance.
- **Signature Behaviors:**
  - **Shakedown (*Palak*):** Approaches MC or ticket booth once per night demanding **Rp 25.000 – Rp 150.000** (scales by venue tier).
  - **Intimidation Aura:** If refused without backup, stands directly in front of the gate flexing and smoking, cutting incoming customer spawn rate by **50%**.
  - **Redemption Arc (Recruitment):** Once MC reaches Reputation Star 2+ and completes a dialogue/brawl challenge, the Preman Boss can be hired as a loyal **Pawang Keamanan** on a daily wage.
- **Player Counterplay:** Pay early during daytime for a 30% discount, call *Pak RT / Hansip* (cooldown ability), out-bluff them, or hire them as security.
- **Ragdoll Physics State:** Heavy brawler ragdoll (`mass: 95kg`). When fighting a *Copet* as your bouncer, performs an exaggerated pro-wrestling clothesline that sends the thief flying 6 meters.

#### 5. Joki Tong Setan (Wall of Death Stunt Riders)
- **Visual Silhouette:** Vintage striped motocross jersey, open-face helmet with goggles, bandana, riding a loud 2-stroke RX-King–inspired motorcycle.
- **Core Needs & Triggers:** **Skill Tier (1–5)**, **Rider Stamina**, and **Bike Durability (0–100%)**.
- **Signature Behaviors:**
  - **Loop Acceleration:** Rides vertically inside the wooden barrel of the *Tong Setan*. Crowd gathers around the top rim waving cash (*Saweran*).
  - **Stunt Execution:** At MC's command (or auto-trigger at high hype), performs *Lepas Tangan* (No Hands), *Berdiri di Jok* (Standing), or *Sambar Duit* (Snatching cash from spectators' hands).
  - **Mechanical Failure Risk:** High-tier stunts multiply bike tire/engine wear. If Bike Durability hits 0% mid-wall, the bike sputters and drops.
- **Player Counterplay:** Repair the stunt bike every morning with spare *Busi* & tires, manage show duration so the Joki doesn't fatigue, and upgrade to higher-skill Jokis.
- **Ragdoll Physics State:** Spectacular centrifugal slide—on a crash, Joki and motorbike separate; the bike sparks down the funnel while the Joki tumbles to the center mat, giving a dizzy thumbs-up (*"Aman Bos!"*) so the vibe stays slapstick rather than dark.

#### 6. "Korban Kora-Kora" (Motion-Sick Thrill Victims)
- **Visual Silhouette:** Pale/greenish facial tint shader blend as Nausea rises, hands clamped over mouth, knees wobbling.
- **Core Needs & Triggers:** Any regular guest whose hidden **Nausea Meter** exceeds **80%** (triggered heavily by *Kora-Kora*, *Ombak Banyu*, or overclocked *Bianglala* / *Komedi Putar*).
- **Signature Behaviors:**
  - **Dizzy Stagger:** Exits the ride using a drunk-like physics-driven inverted pendulum walk cycle.
  - **Projectile Vomit (*Muntah Pelangi/Hijau*):** If they don't reach a Trash Bin (*Tempat Sampah*) within 8 seconds, they unleash a comical particle arc of vomit, spawning a slippery **Vomit Decal** on the ground.
  - **Chain-Slip Hazard:** Any NPC (or MC!) walking over an unmopped vomit decal has a 70% chance to perform a cartoon banana-peel ragdoll slip.
- **Player Counterplay:** Place trash bins directly beside thrill-ride exits, keep ride throttle out of Redline (unless farming viral clips), or mop immediately with *Sapu & Pel*.
- **Ragdoll Physics State:** Noodle-limb weak ragdoll (`jointSpring: low`)—collapses melodramatically onto benches or slides 3 meters across mud on their back.

#### 7. Copet / Pickpockets (Stealth Opportunists)
- **Visual Silhouette:** Low-pulled baseball cap, dark hoodie, shifty head-turn idle animation, subtly crouches when approaching queues.
- **Core Needs & Triggers:** Drawn to **high-density queues**, **unlit dark zones**, and **blackout events**.
- **Signature Behaviors:**
  - **Stealth Approach:** Blends into normal queues (no overhead icon until spotted or caught in the act).
  - **Pickpocket Action:** Stands behind a rich guest for 3 seconds; steals cash, causing the victim to scream *"WOY COPET! DOMPET GUE!"* and trigger a flashing red alert.
  - **Panic Sprint:** Bolts toward the nearest venue exit, weaving around stalls.
- **Player Counterplay:** Sweep dark areas with the **Senter** (bright light reveals and briefly stuns *Copet*), chase and tap **Tackle/Bonk** with Sapu or Wrench, or rely on hired *Pawang Keamanan*. Catching a *Copet* returns stolen cash, awards a **+Rp 50.000 Hero Bonus**, and boosts **Reputation +5%**.
- **Ragdoll Physics State:** High-velocity trip ragdoll—when tackled or bonked mid-sprint, somersaults forward dramatically while cartoon coins/wallets pop out of their pockets.

---

## 4. Wahana & Stalls Data Table (Tiered Progression)

### 4.1 Master Ride, Stall & Generator Data Sheet

| Tier | Asset Name | Category | Build Cost | Power (Watt) | Capacity | Base Price | Wear / Cycle | Throttle & Player Interaction |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **1** | **Genset Portable 2000W** | Power | Starter / Rp 500k | `-2,000W` (Supply) | N/A | Fuel: Rp 15k/can | 8% / night | Pull-cord manual start QTE; loud sputtering audio; refuel via *Jeriken* |
| **1** | **Odong-Odong Mini Train** | Wahana | Starter / Rp 400k | `350W` | 6 Kids | Rp 5.000 | 4% | Simple On/Off + Speed dial; attracts *Bocil*; plays catchy chip-tune nursery song |
| **1** | **Pancing Bebek** | Game Stall | Rp 350k | `150W` | 4 | Rp 5.000 | 2% | Restock magnetic ducks & small prizes; refill water pump if low |
| **1** | **Lempar Gelang** | Game Stall | Rp 450k | `200W` | 3 | Rp 10.000 | 1% | Restock plastic rings & snack/plushie targets; player can secretly adjust ring stiffness (risk vs. complaints!) |
| **1** | **Gerobak Telur Gulung** | F&B Stall | Rp 300k | `100W` | 4 Queue | Rp 5.000 | 1% | Restock eggs/oil/skewers; optional quick-twirl cooking mini-boost for double speed |
| **2** | **Genset Diesel Medium 8000W** | Power | Rp 2.5M | `-8,000W` (Supply) | N/A | Fuel: Rp 15k/can | 5% / night | Key ignition + 3 separate circuit breakers (Left/Mid/Right zones); requires *Sekring* maintenance |
| **2** | **Bianglala (Ferris Wheel)** | Wahana | Rp 3.2M | `1,800W` | 12 (6 Gondolas) | Rp 15.000 | 5% | Smooth Throttle (0–150%); stop at apex for *Pasangan Bucin* bonus; Overclock turns gondolas into wild 360° loops |
| **2** | **Komedi Putar (Carousel)** | Wahana | Rp 2.2M | `1,200W` | 8 | Rp 10.000 | 4% | Rotational Throttle; safe family earner; Overclock flings riders tangentially by centrifugal force |
| **2** | **Rumah Hantu (Haunted Maze)** | Wahana | Rp 3.5M | `1,400W` | 6 (Walkthrough) | Rp 20.000 | 3% | Assign 1–3 Ghost Actors (*Pocong / Kuntilanak*) or jump-scare triggers; needs fog juice restock; high thrill, low nausea |
| **2** | **Stand Arumanis (Cotton Candy)** | F&B Stall | Rp 800k | `400W` | 5 Queue | Rp 10.000 | 2% | Restock colored sugar; hugely popular with *Pasangan Bucin* & kids; increases venue mood |
| **2** | **Gerobak Martabak Manis** | F&B Stall | Rp 1.1M | `500W` | 5 Queue | Rp 20.000 | 2% | High-margin F&B; draws *Emak-Emak* and families; reduces crowd hunger/impatience |
| **3** | **Genset Industri Silent 25000W** | Power | Rp 12.0M | `-25,000W` (Supply) | N/A | Fuel: Bulk Drum | 3% / night | Dual-bus industrial grid with auto-backup capacitor (gives 15s warning before blackout) |
| **3** | **Kora-Kora (Pirate Ship)** | Wahana | Rp 8.5M | `3,500W` | 16 | Rp 25.000 | 8% | Pendulum Momentum Throttle (requires rhythmic pumping or lever hold); #1 Nausea & Viral Clip generator |
| **3** | **Tong Setan (Wall of Death)** | Wahana | Rp 10.0M | `2,000W` | 24 Spectators | Rp 25.000 + *Saweran* | 10% (Bike) | Requires hired **Joki**; trigger stunts mid-show; collect tossed *Saweran* bills; repair stunt bike daily |
| **3** | **Ombak Banyu** | Wahana | Rp 7.0M | `2,800W` | 14 | Rp 20.000 | 7% | Wave-bounce speed lever + manual push-boost option (authentic Indonesian human-powered/hybrid wave ride) |
| **3** | **Istana Balon (Bouncy Castle)** | Wahana | Rp 4.5M | `1,600W` | 12 Kids | Rp 15.000 | 4% | Constant blower Watt draw—if blackout hits, slowly deflates with trapped *Bocil* ragdolling inside! |
| **3** | **Pujasera / Food Court Besar** | F&B Hub | Rp 6.5M | `2,200W` | 20 Seated | Rp 15k–35k | 2% | Multi-menu hub (*Bakso, Sate, Es Teh, Mie Goreng*); acts as a stamina/mood recovery anchor for massive crowds |

### 4.2 Ride Simulation Mechanics & Formulas
Every ride dynamically evaluates four core parameters per cycle:
1. **Speed Throttle ($T \in [0.0, 1.5]$):**
   - **Wear Rate:** Scales gently up to $T = 1.0$, then spikes quadratically above $1.0$: $\text{Wear} = \text{BaseWear} \times (1 + 4 \times \max(0, T - 1.0)^2)$.
   - **Nausea Gain:** $\text{Nausea} = \text{RideNauseaFactor} \times T^{1.8}$.
   - **Ejection Check:** If $T > 1.15$ OR $\text{Durability} < 20\%$, rolls an instability check every 2 seconds. Failing launches 1–3 strapped NPCs with directional impulse matching the ride's tangential velocity.
2. **Ticket Pricing Elasticity:**
   - Each ride has a **Fair Market Price** (scaled by Venue Tier and Reputation).
   - Setting price `-15%` boosts queue speed and *Emak-Emak* happiness; setting price `+25%` increases profit per rider but triggers frequent haggling and walk-offs.

---

## 5. Random Events, Crisis Systems & Viral Physics Humor

### 5.1 Twelve Chaotic Nighttime Events

| # | Event Name | Trigger Condition | Gameplay Chaos & Effect | Player Counterplay & Outcome |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **Mati Lampu Total** (*Blackout*) | Watt Load `>100%` for 5s, empty *Solar*, or blown *Sekring* | Total darkness! Rides halt mid-air, *Istana Balon* deflates, crowds scream *"WOY GELAP!"*, *Copet* spawn rate triples. | Equip **Senter**, sprint to *Genset*, swap *Sekring* or pour *Solar*, flip main breaker. Fast recovery (`<25s`) gives *"Teknisi Kilat"* mood save. |
| **2** | **Hujan Deras & Becek** (*Tropical Downpour*) | Random weather roll (20% chance from Day 3+) | Rain reduces visibility, mud puddles slow movement by 30%, exposed un-taped cables spark and zap NPCs into ragdolls, guests flee unless covered. | Raise protective tarps (*Terpal*) on stalls, avoid un-insulated cables, sell disposable raincoats (*Jas Hujan Kresek*) at the gate for instant bonus cash! |
| **3** | **Bocil Sabotase Tuas** (*Throttle Hijack*) | Unguarded active ride + *Bocil Kematian* nearby | A *Bocil* vaults into the operator booth and jams the lever to **150% Overclock**, cackling maniacally while riders scream. | Sprint over, physically pull the *Bocil* off, yank throttle back to 0%, and hit emergency brake before riders go airborne. |
| **4** | **Anak Hilang Nangis** (*Lost Kid Crisis*) | Crowd size `>25` NPCs | A crying toddler stands near the gate/stage; Reputation slowly ticks down while they cry. | Interact to learn parent's shirt color/name, run to the **TOA Mic** at the gate to broadcast an announcement, then escort the reunited parent for **+10% Reputation**. |
| **5** | **Inspeksi Pak RT & Satpol PP** (*Surprise Audit*) | Weekly (every 5–7 days) | Officials walk through checking Permits, ride durability (`>50%`), and exposed wiring. | Pass inspection to earn a 3-day **"Pasar Malam Resmi" (+25% Visitors)** banner; fail and pay a fine (or nervously offer *Kopi & Martabak* to delay). |
| **6** | **Wabah Muntah Domino** (*Vomit Chain-Slip*) | 2+ uncleaned vomit puddles in high-traffic walkways | One NPC slips into ragdoll, colliding with another holding *Arumanis*, triggering a 5-NPC bowling-pin slip chain. | Grab **Sapu & Pel** to scrub the zone quickly—or snap a **Foto Momen Kocak** first before cleaning! |
| **7** | **Serbuan Rombongan Study Tour / Ibu-Ibu** | High Hype Meter (`>75%`) | A chartered *Angkot / Bus* unloads 20–30 guests simultaneously at the gate. | Massive revenue wave! Immediately check Watt load, stock *Roll Tiket*, and run food stalls at max capacity. |
| **8** | **Keributan Preman Palak** (*Extortion Brawl*) | Ignored daytime negotiation with *Preman* | 2–3 *Preman* block the main entrance, shoving customers and demanding double *Uang Keamanan*. | Pay them off, summon hired *Pawang Keamanan* for a slapstick brawl, or ring the *Pos Ronda* bell for *Hansip*. |
| **9** | **Penumpang Nyelonong** (*Gate Crashers*) | Gate *Roll Tiket* hits 0 or gate is unstaffed | Free-riding youths hop the bamboo fence and jump straight into *Kora-Kora* and *Tong Setan* queues without paying. | Refill *Roll Tiket*, confront freeloaders with a tap-bonk to force them to pay double or flee. |
| **10** | **Ban Motor Tong Setan Pecah** (*Mid-Show Blowout*) | *Tong Setan* Bike Durability `<25%` during stunt | Loud gunshot-like tire pop! Sparks shoot across the wooden wall as the Joki wobbles dangerously. | Hit the **Emergency Cushion/Brake** button to save the Joki's HP, then swap tires before starting the next show. |
| **11** | **TikToker / Food Vlogger Lokal** (*Viral Visit*) | Tier 2+ Venue, random chance | Spawns carrying a glowing selfie stick & ring light, livestreaming rides and food stalls. | Give VIP smooth service for a massive **+50% Next-Day Crowd Surge**—OR accidentally launch them on an overclocked ride for **+500% Viral Clout** (and -1 Star Safety)! |
| **12** | **Hantu Beneran di Rumah Hantu?!** (*Real Ghost*) | Past `22:00` with *Rumah Hantu* active | An eerie fog rolls in; an extra un-hired *Pocong* starts hopping inside the maze. Hired ghost actors run out screaming! | MC can bravely enter with **Senter** to "negotiate/shoo" the spirit (massive thrill bonus while active, +Rp 100k viral story) or shut the ride for the night. |

---

### 5.2 Viral & Physics-Based Humor Hooks (Shareability Engine)

To make *Pasar Malam Simulator* organically explode on YouTube Shorts, TikTok, and Instagram Reels (following the viral blueprint of Indonesian simulator hits), four signature comedy pillars are engineered directly into core gameplay:

1. **Dual-Economy Overclocking (Safety vs. Clout):**
   - Pushing *Bianglala*, *Komedi Putar*, or *Kora-Kora* past 110% turns them into comedic launch catapults. NPCs fly across the field in exaggerated ragdoll arcs (landing harmlessly in mud, *Istana Balon*, or *Pancing Bebek* pools with cartoon boing/splash SFX) or unleash mid-air vomit arcs.
   - **Design Twist:** While accidents reduce **Official Reputation (Stars)**, they fill a separate **Viral Clout (*Keviralan*) Meter**. High Viral Clout attracts daring thrill-seeking teens and content creators who *specifically* want to visit "that crazy dangerous Pasar Malam"!
2. **Tong Setan Betting & Stunt *Saweran*:**
   - During Tier 3 shows, spectators wave Rp 10k–50k bills over the wooden barrel rim. Players can trigger high-risk stunts (*"Lepas Tangan + Berdiri!"*) and place a quick side-bet with the crowd on whether the Joki completes 3 laps without wiping out.
3. **Blackout Audio Comedy:**
   - During *Mati Lampu Total*, the screen drops to moody darkness illuminated only by the player's flashlight beam and glowing eyes of *Bocil* / *Pocong*. Directional 3D voice lines play comical Indonesian panic barks: *"Woy sandal jepit gue sebelah mana?!"*, *"Bang, Kora-Koranya masih nyangkut di atas Bang!!"*, *"Awas copet woy!"*.
4. **"Foto Momen Kocak" (Instant Meme Capture Mode):**
   - Whenever the physics engine detects a **High-Comedy Event** (an NPC ejected `>8m`, a 3+ NPC vomit slip-chain, or a *Preman* getting launched by a *Bouncer*), a non-intrusive **Camera Shutter Icon** pulses on the HUD for 4 seconds.
   - Tapping it freezes the 3D scene (with free orbit/zoom for 10 seconds), lets the player pick a hilarious Indonesian tabloid/meme frame (*"AZAB NAIK KORA-KORA OVERCLOCK"*, *"POV: SALAH TARIK TUAS"*, *"WARGA +62 GAK ADA TAKUTNYA"*), awards an in-game **Rp 10k–30k Viral Bonus**, and offers a one-tap native mobile share sheet (WhatsApp / TikTok / IG / Save to Gallery).

---

## 6. Progression & Meta-Game

### 6.1 Venue Map Expansion (3 Distinct Stages)

| Stage | Location Name | Aesthetic & Atmosphere | Plot Capacity | Unlock Requirements | New Mechanics Unlocked |
| :---: | :--- | :--- | :---: | :--- | :--- |
| **Stage 1** | **Tanah Lapang Desa** *(Village Mud Field)* | Uneven grassy mud, bamboo fences, banana trees, village *Warung* across dirt road, warm tungsten bulbs | 5 Plots (1 Power + 4 Attractions) | Starting Map | Core Day/Night loop, *Gerobak/Motor Bebek*, basic *Genset*, *Pak RT* permits |
| **Stage 2** | **Lapangan Kecamatan** *(Sub-District Square)* | Packed gravel & asphalt edge, decorated neon *Gapura* (entrance arch), concrete *Pos Ronda*, lively street traffic | 11 Plots (2 Power + 9 Attractions) | Cash: **Rp 8.0M** + Reputation **3.0 Stars** | Tier 2 Rides (*Bianglala, Rumah Hantu*), Staff Hiring, *Copet* & *TikToker* events, *Motor Pick-Up Roda Tiga* |
| **Stage 3** | **Alun-Alun Kota / Sekaten** *(Grand City Fair)* | Iconic city square with banyan trees (*Pohon Beringin*), grand mosque/monument skyline, multi-color LED arches, festive banner canopy | 20 Plots (3 Industrial Grids + 17 Attractions) | Cash: **Rp 35.0M** + Reputation **4.5 Stars** | Tier 3 Rides (*Kora-Kora, Tong Setan, Ombak Banyu*), *Pujasera*, Dual-Grid Power Management, Festival Boss Competitions |

### 6.2 Meta-Progression & Retention Systems
- **Daily Financial Ledger (*Laporan Juragan*):** End-of-night receipt showing Ticket Revenue, F&B Sales, *Saweran* Tips, minus Fuel Cost, Staff Wages, Repair Parts, and *Uang Keamanan*—making profitability immediately legible.
- **Carnival Customization & Lighting Themes:** Unlockable decorative packs that boost passive **Atmosfer Bonus (+5%–15% Tip Rate)**:
  - *Tema Pasar Malam 90-an* (Warm yellow bulbs, retro painted wood signs).
  - *Tema Dangdut Neon Koplo* (RGB strobe strips, glowing LED archways, stage speakers).
  - *Tema Festival Sekaten Tradisional* (Janur yellow coconut-leaf arches, red-and-gold lanterns).
- **Skill Tree (*Ilmu Juragan*):** Permanent perks unlocked via Milestone Stars (e.g., *Tangan Dingin* -25% wear rate, *Mulut Manis* auto-wins 50% of *Emak-Emak* haggles, *Hemat Solar* -20% fuel consumption).
- **Daily Missions & *Tantangan Juragan*:** Bite-sized goals per night (e.g., *"Survive a Blackout under 20s"*, *"Catch 2 Copet"*, *"Make 5 Pasangan Bucin happy"*) rewarding bonus cash and cosmetic blueprints.

---

## 7. Mobile Performance & UI/UX Considerations

### 7.1 Touch Controls & Mobile Ergonomics
Designed for **comfortable two-thumb play** in landscape orientation (`16:9` to `21:9` safe-area responsive):

- **Left Thumb Zone:** Floating dynamic virtual joystick (appears wherever left thumb touches; pushing to outer ring auto-triggers **Sprint** without needing a separate button).
- **Right Thumb Zone:** Smooth camera-look swipe area + **Smart Context Action Button** (large, thumb-friendly 76dp button that automatically morphs icon & label based on the reticle target + held tool: *"Tarik Tuas"*, *"Kencangkan Baut"*, *"Tuang Solar"*, *"Sobek Tiket"*).
- **Bottom-Center Compact Tool Hotbar:** 5–6 quick-tap slots (Wrench, Sapu, Ticket, Flashlight, Tablet, Drop Item) to minimize radial menu friction during chaotic nights.
- **Ride Throttle Modal:** When interacting with a ride panel, a crisp vertical slider with haptic clicks appears on the right side—green/yellow/red color-coded so players can smoothly tease the **Overclock Redline** with one thumb while still watching the ride spin!
- **Accessibility & Comfort:** Auto-aim assist on small physics props (bolts, trash, *Jeriken* caps), optional gyro camera fine-tuning, and adjustable FOV/sensitivity sliders.

### 7.2 Stylized Visual & Lighting Direction (Mobile-Optimized)
To achieve rich, glowing Indonesian night market warmth without melting mobile GPUs:
- **Color Palette:** Deep twilight indigo/violet skybox (`#14122B`) contrasted against warm amber incandescent glows (`#FFB347`), vibrant magenta/cyan neon ride accents (`#FF2E93`, `#00E5FF`), and earthy village browns/greens.
- **Fake-Light Carnival Magic (Zero-Cost Glow):**
  - **Never** use real-time dynamic Point Lights for hundreds of string bulbs (*lampu hias*). Instead, use **Unlit Emissive Materials + lightweight additive billboard halos** and a single low-cost **URP Bloom post-process pass** (half-res) or baked lightmap textures on ride booths.
  - Limit real-time shadow-casting lights to **1** (Moonlight directional light during Night, or MC's **Flashlight** spot light during Blackout—swap dynamically!).
- **Art & Polygon Budgets:**
  - **NPCs:** 1,200 – 1,800 triangles each; shared rigged skeleton with GPU-instanced palette textures (swap shirts/hats/hair accessories via UV atlas to create 50+ visual variations in 1–2 draw calls).
  - **Tier 1–2 Rides:** 4,000 – 8,000 triangles; **Tier 3 Centerpiece Rides (*Bianglala, Kora-Kora, Tong Setan*):** 10,000 – 16,000 triangles with 3 LOD levels (`LOD0` <25m, `LOD1` 25–60m, `LOD2` 60m+).

### 7.3 Physics, Crowd & Memory Optimization
- **Ragdoll Pool & Budget Cap:** Cap simultaneous active physics ragdolls to **6–8 NPCs** on Low/Medium devices (12 on High). When the cap is exceeded, the oldest stationary ragdoll smoothly blends back into a stand-up animation and returns to cheap NavMesh/kinematic movement.
- **Object Pooling Everywhere:** Pre-allocate pools for NPCs (max active crowd scaled by graphics preset: Low = 25, Medium = 45, High = 75), vomit decals, trash props, *saweran* bills, and ticket particles to eliminate garbage-collection (GC) frame spikes.
- **Collision Layers:** Separate lightweight capsule colliders for crowd walking vs. detailed ragdoll limbs (enabled *only* on impact/ejection) so the physics solver runs at a fixed `50 Hz` (`0.02s`) with max 2 substeps.
- **Audio Culling:** Limit simultaneous 3D spatial voices to 16; prioritize proximity ride motors, MC tool SFX, and nearby crisis cues (*Copet* yells, crying kid, *Genset* stall) over distant background chatter.

### 7.4 Ethical Mobile F2P / Monetization Blueprint (Optional Studio Reference)
- **Rewarded Video Ads (Opt-In, High Value):**
  - *"Panggil Bantuan Teknisi Gratis"* (Instant emergency fix during a crisis, 1x/night).
  - *"Double Pendapatan Malam Ini"* (2x end-of-night net profit boost).
  - *"Gratis 2 Jeriken Solar"* at the *Pertamini*.
- **Light IAPs (Zero Pay-to-Win):**
  - *Remove Interstitial Ads* bundle.
  - Exclusive cosmetic skin packs (*Motor RX-King Klasik Joki*, *Tema Lampu Sekaten Sultan*, *Kostum Juragan Batik Emas*).
