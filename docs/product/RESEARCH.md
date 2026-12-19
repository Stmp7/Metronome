# Research: how people use metronomes

Sources are blog comparisons, teaching sites and app store listings, many written by competing vendors. This is directional evidence, not rigorous user research. Validate with real users in the TestFlight beta.

## The main job

Nearly every guide and review frames the same core task: **pick a tempo, press start, play along.** Everything else is secondary. Tap tempo is the second most common action (matching a song or a feel), and reviewers consistently rate it a favorite.

## What users complain about

| Complaint | Evidence | Our answer |
|---|---|---|
| Ads, including ads that pop up when you pause | The most frequent complaint in store reviews of free apps | No ads, ever. Monetize later without interrupting practice. |
| Paywalled features and subscriptions | Pro Metronome (advanced features behind Pro), Soundbrenner (training tools in paid tier, account ecosystem) | No account. Core features stay free. |
| Too complicated for beginners | A Pro Metronome reviewer (a percussionist told by their teacher to stick to basics) found the advanced features really complicated | One dominant action on the main screen; everything else hidden behind one "More" control. |
| Timing glitches with the screen off | Tap Metronome reviewer: rhythm glitches when screen is off | Audio-clock scheduling and background audio mode (already how the engine works). |
| Tap tempo crashes or is unreliable | Isolated report on an older phone | Tested, pure-logic tap tempo (averaging, reset on long gap). |

## What good practice looks like

- **Start slow.** The commonly cited beginner mistake is picking a tempo that is too fast. Guides suggest finding the fastest tempo with zero mistakes and starting there.
- **Raise gradually.** Common advice is small steps (about 4-8 BPM) after clean repetitions. Some teachers warn ramping can become mindless, so a trainer should be an option, not the default.
- **Practice subdivisions.** Playing only on the clicks is a gap. Subdividing helps most at slow tempos.
- **Keep sessions short.** Some guides suggest 5 minutes at a time for a new skill.
- **Remember where you left off.** Guides suggest logging the tempo you ended at, so the next session starts there. The app should do this automatically.
- **Wean off the click.** A silent-bar mode (click drops out for some bars) is a loved feature in Metronome Beats.

## What competitors do well

- **Metronome Beats:** speed trainer, click-off after N bars. Complaint: ads and in-app purchases.
- **Soundbrenner:** polished, simple, wearable integration. Complaint: subscription for best tools.
- **Pro Metronome:** polyrhythms, playlists. Complaint: complexity and paywall.
- **Metronome EX and similar:** accent/mute per beat, free tap tempo (praised).

## Design principles that follow

1. **One hero action.** A giant start/stop button, always reachable with a thumb.
2. **Tempo is the second thing.** Big BPM number, big +/- buttons, a slider for coarse moves, tap to type an exact value. Tap tempo is a visible, secondary button.
3. **Beginner language.** Show the tempo marking next to the number ("Andante") so numbers mean something.
4. **Resume exactly where you left off.** Tempo, time signature and subdivision persist.
5. **Advanced features one tap away, never in the way.** Time signature and subdivision live under "More"; later features (speed trainer, silent bars, polyrhythm) go there too.
6. **No ads, no accounts, no popups.** Traction first; monetization is a later decision and must not break the above.
7. **Works with the screen off and with a phone in a pocket or on a music stand**: background audio, keep screen on while playing, high contrast, large targets.

## Sources

- [Best Metronome Apps in 2026: The Only Comparison You Need](https://pract.is/blog/best-metronome-apps-for-musicians-6-options-compared)
- [Review of the Best Metronome Apps in 2025](https://theonlinemetronome.com/blogs/best-metronome-apps-2025)
- [Best metronome apps in 2026](https://zoundroom.com/en/blog/best-metronome-apps)
- [The Metronome: Getting Started (Eastman School of Music)](https://www.esm.rochester.edu/community/the-metronome-getting-started/)
- [How to Practice With a Metronome](https://music-theory-practice.com/guides/how-to-practice-with-a-metronome)
- [Mistakes musicians make when practicing with a click](https://geekvibesnation.com/mistakes-musicians-make-when-practicing-with-a-click/)
- [App Store: Metronome - Tap Tempo & Rhythm reviews](https://justuseapp.com/en/app/559798172/metronome-tap-tempo-rhythm/reviews)
- [App Store: Tap Metronome](https://apps.apple.com/us/app/tap-metronome/id415940972)
- [App Store: Pro Metronome](https://apps.apple.com/app/id477960671)
- [App Store: The Metronome by Soundbrenner](https://apps.apple.com/us/app/the-metronome-by-soundbrenner/id1048954353)
