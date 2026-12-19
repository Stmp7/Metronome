# Testing guide: Mac and iPhone

Everything below needs a Mac with Xcode, and most of it an iPhone. The timing engine logic is already covered by automated tests that run anywhere; this guide covers what only real hardware can prove.

**What has and has not been verified so far**

| Area | Status |
|---|---|
| `MetronomeCore` logic (scheduling, practice tools, settings, polyrhythm) | Tested on Linux, automated |
| `MetronomeAudio` (AVAudioEngine playback, click sounds, volume) | Written, **never compiled or run** |
| SwiftUI app (screens, knob gesture, light/dark) | Written, **never compiled or run** |
| Anything on a real device | **Nothing tested yet** |

The app has one small unit-test target (`MetronomeAppTests`, knob angle-to-tempo math): run it with Cmd+U after the first successful build. Expect compile errors on the first build. That is normal; send them to Claude (paste the Xcode error text) and they will be fixed.

Use the results template at the bottom. Mark each item PASS, FAIL or N/A and write a short note for every FAIL.

---

## 0. Setup (15 minutes)

1. `git clone` the repo and check out branch `ccr-c0ca6bce-ph3t02`.
2. Run the engine tests first: `cd ios/MetronomeEngine && swift test`. All tests must pass. If not, stop and report.
3. Install XcodeGen: `brew install xcodegen`.
4. `cd ios/MetronomeApp && xcodegen && open Metronome.xcodeproj`.
5. In the project, set **Signing & Capabilities > Team** to your Apple ID team. Change the bundle ID (`com.example.metronome` in `project.yml`, then re-run `xcodegen`) to something unique.
6. Select the iPhone Simulator, press Run. Fix nothing yourself: copy any build errors to Claude.
7. Once it builds in the Simulator, plug in an iPhone, trust the computer, enable **Developer Mode** (Settings > Privacy & Security), choose it as the run destination and Run.

> The Simulator is fine for layout checks. **It is not reliable for timing, haptics, background audio or Bluetooth.** Do sections 2 to 6 on a real iPhone.

---

## 1. First launch and the core flow (the most important section)

The promise of the app: pick a tempo, press Start.

| ID | Check | Expected |
|---|---|---|
| C1 | Fresh install, launch | Main screen shows 100 BPM, "Andante", 4 beat dots, knob, TAP TEMPO. Nothing else. No popups, no tutorial required. |
| C2 | Hand the phone to someone who has never seen it. Ask them to "start the metronome at 80". Time them. | They do it without help in under 10 seconds. Note where they hesitate. |
| C3 | Tap Start | Click starts within about 0.2 s. Beat dots light in time with the sound (not early, not late). |
| C4 | Tap Start again | Stops immediately. Dots go dark. |
| C5 | Tap the BPM number, type 140, Set | Tempo becomes 140. Name changes to "Allegro". |
| C6 | Type 5 and 999 | Clamps to 20 and 300. |
| C7 | -/+ buttons, tap once, then hold | Tap = 1 BPM. Hold repeats and accelerates. |
| C8 | Drag around the knob ring | Tempo follows the finger smoothly in both directions. No jumps when crossing the bottom gap. Dots light up to match. Light haptic ticks. |
| C9 | Start a drag on the orange centre and move away | Does **not** start or stop playback. |
| C10 | Tap TAP TEMPO about 8 times at a steady pace | Tempo settles near the pace you tapped. Waiting 3 seconds restarts the measurement. |
| C11 | Change tempo while playing | Click changes on the next beat with no glitch or silence. |
| C12 | Quit the app and reopen | Last tempo, signature, sounds and other settings are restored. |

---

## 2. Timing accuracy (real iPhone only)

This is what a metronome is judged on.

| ID | Check | Expected |
|---|---|---|
| T1 | Play at 60, 120, 200, 300 BPM for 5 minutes each by ear | Perfectly even. No stutter, no drift, no skipped beat. |
| T2 | Run with a second device recording, then measure (see "Measuring timing" below) at 120 BPM for 10 minutes | Spacing between clicks varies by less than 2 ms, no drift over 10 minutes. |
| T3 | Scroll or drag the knob like crazy while playing | Clicks stay even. UI work must not disturb timing. |
| T4 | Open other heavy apps in the background (camera, a game) while it plays | No stutter. |
| T5 | Low Power Mode on | No stutter. |
| T6 | Play at 40 BPM and 280 BPM with eighth-note clicks | Subdivision clicks sit exactly halfway between beats. |
| T7 | Beat dots vs sound | Dots flash when the click is heard. Record the screen with sound if unsure; note any visible offset. |

### Measuring timing

Easy method: record the click with a second phone or Mac (Voice Memos or Audacity), zoom into the waveform, and measure the distance between several peaks. At 120 BPM it should be 500 ms every time.

Better: with Audacity use "Analyze > Label Sounds", export labels, and compare the intervals.

---

## 3. Background, lock screen and interruptions

| ID | Check | Expected |
|---|---|---|
| B1 | Start, press the side button to lock | Keeps playing at the same tempo. No stutter at lock. |
| B2 | Start, go to the Home screen, open another app | Keeps playing. |
| B3 | Come back to the app after B2 | Screen state matches (playing, correct tempo, beat dots moving). |
| B4 | Start, receive a phone call or FaceTime | Pauses or stops cleanly. After the call, **report whether it resumes**; the desired behavior is it stays stopped and the Start button shows it. |
| B5 | Start, then play music from another app | Note what happens (mix or interrupt). Report only. |
| B6 | Start, plug in or remove wired headphones | Does not crash. If headphones are removed, playback should pause or continue silently; report what happens. |
| B7 | Connect Bluetooth headphones or speaker and Start | Plays. Note latency: how late is the click compared with the beat dots? (Known limitation; latency compensation is planned.) |
| B8 | Silent switch on | Metronome should still sound (it is a playback app). Report. |
| B9 | Volume buttons | System volume changes the click volume. |
| B10 | Screen stays on while playing; turns off normally after stopping | Yes. |
| B11 | Force-quit while playing, reopen | App opens stopped; no crash; settings intact. |

---

## 4. More screen and practice tools

Default state of everything here must be **off** so beginners are never affected.

| ID | Check | Expected |
|---|---|---|
| M1 | Open More | Sections: Rhythm, Practice, Advanced (collapsed). Closing returns to the unchanged main screen. |
| M2 | Beats per bar 1 to 12 | Beat dots on the main screen match. Accent on beat 1 by default. |
| M3 | Clicks per beat 1/2/3/4 | Eighths, triplets, sixteenths sound correct. Takes effect on the next beat, no glitch. |
| M4 | Tap an accent pad to cycle accent, normal, muted | Accent is louder/higher, muted is silent but its dot still lights. Subdivisions on a muted beat still sound. |
| M5 | Change beats per bar after setting accents | Pattern keeps what fits; new beats are normal. |
| M6 | Each sound: classic, wood block, hi-hat, cowbell | Each is clearly distinct, not harsh, no pop at the start. **Listen on speaker and headphones.** Flag any you dislike. |
| M7 | Volume slider | Changes click level smoothly. 0 = silent. |
| M8 | Count-in 2 bars, then Start | Two bars play first, then the exercise. Beat dots behave. |
| M9 | Speed trainer: +5 BPM every 2 bars, limit 120, start at 100 | Tempo climbs 100, 105, 110, 115, 120 and stops at 120. The big BPM number on the main screen follows along. No glitch at each step. A small trainer status shows on the main screen; no new controls. |
| M10 | Speed trainer with negative step (if offered) | Slows to the limit and stops. |
| M11 | Silent bars: play 3, silent 1 | Fourth bar is silent. Beat dots still run so you can keep time visually. Counting restarts correctly. |
| M12 | Count-in + silent bars + speed trainer all on | Counts start after the count-in. No crash. |
| M13 | Turn every practice tool off | Back to a plain metronome. |
| M14 | Change practice settings while playing | Takes effect at the next bar, not mid-bar. |
| M15 | Quit and relaunch with practice tools on | They are still on and restored. |
| M16 | More > Advanced > Polyrhythm on (3 against 4), Start | Two clearly different sounds: a lower layer of 3 pulses and a higher layer of 4 against it, restarting together every cycle. Count along: "1 2 3" against "1 2 3 4". Beat dots show 3. |
| M17 | Try 2:3, 4:5, 5:7 and equal values (4:4) | Each sounds even and lines up on the shared downbeat. 4:4 sounds like two layers in unison. |
| M18 | Turn polyrhythm on and off while playing | Switches without a gap, double click or crash. Normal beat returns with your settings. |
| M19 | Change tempo while a polyrhythm plays | New tempo starts at the next cycle, no glitch. |
| M20 | While polyrhythm is on, check time signature, subdivisions, accents, count-in, speed trainer | They are paused (the screen says so) and come back when polyrhythm is off. |
| M21 | Polyrhythm with each of the four sounds | The second layer is audibly different from the first in every sound. |

### Presets

| ID | Check | Expected |
|---|---|---|
| P1 | Fresh install: look at the main screen | Top bar shows the quiet METRONOME wordmark. No preset chip, no extra button. |
| P2 | More: the Presets section at the top | One row, "Save current settings as preset". Tap: name box is pre-filled (for example "100 BPM · 4/4"). Save. Two taps in total. |
| P3 | After saving the first preset, close More | The wordmark is replaced by a chip with the preset's name. Time-signature chip and More button are unchanged. |
| P4 | Change tempo after loading | Chip shows a small orange dot (changed). Open the list: "Settings changed since loading" under the active preset. |
| P5 | Save three presets with different tempo, signature, sound, accents, subdivision, practice tools, polyrhythm | Each saves; the summary line under each name describes it correctly. |
| P6 | Tap each preset in the list | Sheet closes; every setting changes to the saved one **except volume**. Chip shows its name. Loading while playing: tempo on the next click, no glitch, no stop. |
| P7 | "..." menu: Rename, Update with current settings, Delete | Rename updates the chip; Update overwrites with current settings (dot disappears); Delete asks to confirm. Deleting the active preset clears the chip name; deleting the last one brings the wordmark back. |
| P8 | Blank name, 100-character name, same name twice | Blank gets the suggested name; long names are cut at 40; duplicates get " 2", " 3". |
| P9 | Save 50 presets | The 51st is refused with a clear message. |
| P10 | Quit and relaunch | Presets and the active preset are still there. |
| P11 | Light and dark mode on the chip and the list | Readable; matches the design prototypes `PresetsDark` and `PresetsLight`. |
| P12 | VoiceOver on the chip and list rows | Chip reads "Preset: name. Opens your presets." Rows read name and summary; "..." says which preset it acts on. |
| P13 | A beginner with no presets, task: "start at 80 BPM" | Never needs or sees presets. (The core flow must be unaffected.) |

### Motion and haptics (judge by feel)

| ID | Check | Expected |
|---|---|---|
| A1 | Launch the app | Dot ring starts unlit and sweeps up to the current tempo in under half a second. Happens once per launch, not when reopening More or presets. |
| A2 | Change tempo with -/+, typing, tap tempo | The BPM digits roll instead of snapping. No flicker; digits never blur or jump width. |
| A3 | Load a preset with a very different tempo | Knob glides to the new position with a tiny settle; dots sweep. No big overshoot. |
| A4 | Drag the knob quickly | Follows the finger exactly. No lag, no springiness, no dropped frames. |
| A5 | Start playing | Orange centre swells and glows slightly on every beat, a bit more on the accent beat, in time with the click. At 300 BPM it stays clean (no sticking in the large state). |
| A6 | Start / Stop | Firm tap haptic on Start, softer on Stop. |
| A7 | More > "Feel the beat" on | A tap on every audible beat, stronger on accents. Muted beats and silent bars give no tap. Off by default. Check it with the phone in a pocket. |
| A8 | Beat haptic and audio together for 5 minutes at 120 BPM | Haptic and click feel simultaneous; clicks stay perfectly even (the haptics must not disturb timing). Report any stutter. |
| A9 | Settings > Accessibility > Motion > Reduce Motion on | Sweep, roll, settle and pulse are all gone; the app still works and looks right. |
| A10 | Battery: play 30 minutes with haptics on vs off | Note the difference. |
| A11 | If any animation misbehaves | In `ios/MetronomeApp/Sources/Motion.swift` set `animationsEnabled = false` and rebuild. Tell Claude which one it was. |

---

## 5. Look, light and dark, accessibility

| ID | Check | Expected |
|---|---|---|
| V1 | Light mode and dark mode (Settings > Display) | App follows the system. Both look like the approved prototypes. Switch while the app is open. |
| V2 | Compare against the design prototypes side by side | Note any difference in shadows, spacing, type size. Screenshots appreciated. |
| V3 | Smallest iPhone you have (SE or mini) and largest (Pro Max) | Nothing clipped or overlapping. Start button reachable by thumb. |
| V4 | iPad (optional) | Usable. Not a priority. |
| V5 | Landscape | Currently portrait only on iPhone; confirm the app stays portrait. |
| V6 | VoiceOver on | Every control is announced sensibly. The knob supports swipe up/down to change tempo. Start and Stop are announced. |
| V7 | Dynamic Type at largest sizes | Text stays readable; the BPM number does not break layout. |
| V8 | Reduce Motion on | Beat-dot and knob animations are minimal. |
| V9 | Bold Text, Increase Contrast | Still readable. |
| V10 | Dim the screen in a dark room, bright sun | Readable in both. Orange lit parts visible. |
| V11 | Scale text/knob feel | Is the knob satisfying to turn? Is the Start button easy to hit without looking? Write down your honest reaction. |

---

## 6. Stability and resources

| ID | Check | Expected |
|---|---|---|
| S1 | Play for 30 minutes screen locked | Still on tempo. Battery drop is modest (note the percentage lost). |
| S2 | Play for 2 hours (leave on charger) | No crash, no drift, phone not hot. |
| S3 | Xcode Instruments > Time Profiler while playing and turning the knob | CPU stays low. No hitches on the main thread. |
| S4 | Instruments > Allocations over 10 minutes | Memory flat. |
| S5 | Rapid Start/Stop 50 times | No crash, no double clicks, no stuck state. |
| S6 | Rapid -/+ and knob while stopping/starting | No crash. |
| S7 | Corrupt settings: delete the app data? (Reinstall without deleting data) | Always opens with valid values. |

---

## 7. Edge cases

| ID | Check | Expected |
|---|---|---|
| E1 | 20 BPM | Plays with long gaps, dots follow. |
| E2 | 300 BPM with sixteenth subdivisions (20 clicks per second) | Clean, no distortion, no dropped clicks. |
| E3 | 32 beats per bar (if reachable) | UI does not overflow. |
| E4 | Tap tempo with only one tap | Nothing happens. |
| E5 | Tap tempo extremely fast or very slow | Clamps to 300 or 20. |
| E6 | Change system time, time zone, language | No effect. |
| E7 | Airplane mode | Fully works. No network is needed. |
| E8 | Fresh install on a phone with a different language | Text fits; note untranslated strings (the app is English only for now). |

---

## 8. Things to judge as a user (not pass/fail)

Write a sentence for each:

1. Does the main screen feel calm and obvious?
2. Is anything on it that you never use?
3. Does More feel like a power-user room you can ignore?
4. Is turning the knob accurate enough for fine changes, or do you reach for -/+?
5. Which click sound would you actually use?
6. What is missing that you reached for?
7. Would you trust it on stage? Why or why not?

---

## Results template

Copy this into a new file `docs/testing/results/YYYY-MM-DD.md` or paste it to Claude.

```
Date:
Device + iOS version:
Build: Simulator / device
Commit:

Section 0 setup:    PASS / FAIL  notes:
Build errors (paste):

C1 ..  C12
T1 ..  T7   (timing numbers: min/max/avg interval at 120 BPM:    )
B1 ..  B11
M1 ..  M15
V1 ..  V11
S1 ..  S7   (battery % per 30 min:    )
E1 ..  E8

Top 3 things that annoyed you:
Top 3 things you liked:
Screenshots/videos attached: yes / no
```

## Severity guide

| Level | Meaning | Example |
|---|---|---|
| Blocker | Cannot ship | Timing drifts, crashes, no sound, stops in background |
| Major | Wrong behavior, workaround exists | Settings not saved, wrong accent |
| Minor | Cosmetic | A shadow too dark, label misaligned |
| Idea | Not a bug | "I want a visual pendulum" |
