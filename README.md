# Pasar Malam Simulator (Godot 4.3 Android)

A stylized 3D Indonesian Night Market (*Pasar Malam*) management & physics comedy simulator built with **Godot 4.3** (`GL Compatibility` mobile renderer) for Android.

Start from a muddy village field (*Tanah Lapang Desa*) with a portable generator and an *Odong-Odong*, then expand to *Lapangan Kecamatan* and the massive city-wide *Alun-Alun Kota / Sekaten* carnival.

## Features
- **24-Hour Day/Night Loop:**
  - **Daytime (`08:00–16:30`):** Haul diesel fuel (*Jeriken Solar*) from *Pertamini*, repair ride motors, renew *Pak RT* permits, broadcast *Motor TOA* promotions, and build rides via *Tablet Juragan*.
  - **Nighttime (`17:00–23:30`):** Manage ride throttles (`0%–150%` Overclock), balance live Watt load against *Genset* capacity & fuel, recover from *Mati Lampu Total* blackouts with your flashlight (*Senter*), and handle dynamic chaotic events.
- **12 Tier 1–3 Rides & Stalls:** *Odong-Odong Mini*, *Pancing Bebek*, *Lempar Gelang*, *Gerobak Telur Gulung*, *Bianglala Neon*, *Komedi Putar*, *Rumah Hantu Pocong*, *Stand Arumanis*, *Kora-Kora Bajak Laut*, *Tong Setan Motor*, *Ombak Banyu*, and *Istana Balon* (deflates during blackouts).
- **Indonesian NPC Archetypes & Physics Ragdolls:** *Bocil Kematian*, *Emak-Emak Rempong*, *Pasangan Bucin*, *Preman Kampung*, *Joki Tong Setan*, *Korban Kora-Kora* (vomit chain-slips), *Copet* (stun with flashlight & tackle), and *Anak Hilang*.
- **Viral Hooks:** Overclocking rides launches NPCs in slapstick ragdoll arcs and triggers **Foto Momen Kocak** freeze-frame meme captures.
- **Mobile-First Controls:** Floating multi-touch virtual joystick, right-screen camera look swipe, context-sensitive action button, 5-slot tool hotbar, and hybrid 1st/3rd-person camera toggle.
- **Zero External Assets Required:** Procedural low-poly 3D attractions/characters and a pure-GDScript WAV sound synthesizer (`SoundFX`).

## Documentation
- Full Game Design Document: [docs/GDD.md](docs/GDD.md)

## Opening & Exporting for Android
1. Open [project.godot](project.godot) in **Godot 4.3+**.
2. Install **Godot 4.3 Export Templates** and configure your Android SDK & debug keystore in **Editor → Editor Settings → Export → Android**.
3. Export via **Project → Export → Android**, or run headless CLI export:
   ```bash
   godot --headless --path . --export-debug "Android" build/PasarMalamSimulator.apk
   ```
4. Install on a connected Android device:
   ```bash
   adb install -r build/PasarMalamSimulator.apk
   ```
