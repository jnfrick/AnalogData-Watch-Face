# Design rationale — AnalogData Dive

*Notes from the drawing board, written as a watch-face designer would brief a
client. The goal: a tool-diver's face that reads at a glance on the wrist, with
the restraint of a real Swiss dive watch rather than a cluttered "smart" dial.*

## 1. The brief, distilled

- Analog dive watch in the James-Bond / military-Rolex idiom.
- **Sword-family hands** and **circular lume indicators** are the non-negotiable
  DNA (the "old-school military diver" look).
- Several faces in one install, switchable in settings — like the popular
  multi-watch Bond faces on the store.
- Data that matters, placed to flow for the eye. Priority: **weather, moon,
  sunrise/sunset, heart rate**; then temp hi/lo, 5-day forecast, steps.

## 2. Why five faces (and why these)

Each face is a recognizable archetype from the dive-watch canon, so the wearer
can match mood or strap without leaving the analog dive language:

1. **MilSub** — the hero. Fully-lumed sword hands, plain circular markers, a red
   dive-bezel pip and seconds tip. This *is* the "old-school Rolex military
   diver" the brief calls out.
2. **Submariner** — the civilian icon: Mercedes hour hand, round dots, a subtle
   green accent. The Connery-era Bond watch.
3. **Seamaster** — the *actual* modern Bond Omega: deep blue dial, skeletonised
   broadsword hands, a red-tipped seconds hand, and the helium-escape-valve dot
   at 10 o'clock.
4. **Planet Ocean / NTTD** — black dial, orange accents, broad-arrow hour hand;
   the *No Time To Die* energy.
5. **Snowflake Diver** — the military alternative to the Sub: Tudor's square
   "snowflake" hands and square markers, warm amber lume.

An **Accent Color** override sits on top, so any face can be pushed toward white,
red, orange, blue, or green without touching its core identity.

## 3. Layout system — the "clean cross"

Readability on a round MIP display is won by **negative space and predictable
positions**, not by cramming. Complications live in the outer third of the dial,
away from the hub where the hands live, arranged as a cross:

```
            TOP  ── weather (most important, prime real estate)
             │
   LEFT ─────┼───── RIGHT
   moon      │      heart rate
             │
          BOTTOM ── switchable zone (sun + steps  OR  5-day forecast)
```

- **Weather → top.** It's the highest-priority glance and the top of the dial is
  the calmest, most-read zone.
- **Heart rate → right (3 o'clock)**, where a date window traditionally sits — a
  familiar spot for a single live number.
- **Moon → left (9 o'clock)**, balancing HR. Rendered as a real disc with a
  computed terminator, not an emoji, so waxing/waning reads correctly.
- **Bottom is one switchable zone**, never two competing ones. This is the single
  most important anti-clutter decision: *sun times + steps* by default, or the
  *5-day forecast* when planning the week — but not both at once.

Sunrise and sunset use small half-sun glyphs (rising with an up-arrow, setting
with a down-arrow) so the pair reads instantly even before you read the times.

## 4. Typography & hierarchy

- One primary value per complication in a legible system font; secondary detail
  (BPM label, hi/lo, phase name) one size down and dimmed.
- Dim grey for labels and the minute track keeps the lume markers and hands as
  the brightest things on the dial — the eye goes to the time first, data second.
- Temperatures respect the watch's unit setting; times respect 12/24h; nothing
  is hard-coded to a locale.

## 5. Dive-watch furniture

- A thin **dive bezel** ring with a lumed pip at 12 — the diver's zero marker.
- A full **minute track** for legibility of the minute hand.
- An **inverted triangle at 12**, the classic dive-watch orientation cue, ringed
  in the accent color.
- Hands and markers are pure vector geometry defined relative to the dial radius,
  so every element stays crisp and correctly proportioned on the 6S (240px),
  6 (260px) and 6X (280px) alike.

## 6. Battery & always-on behaviour

- The **second hand only sweeps while the watch is awake**; in low-power mode the
  face updates once a minute with just the hour/minute hands, which is both
  battery-friendly and true to a mechanical diver at a glance.
- All data comes from cached system providers (Weather, ActivityMonitor,
  Activity) and on-watch math (moon, sun) — **no permissions, no GPS wake-ups.**

## 7. Deliberate non-goals

- No seconds sub-dial, no chronograph clutter — this is a *diver*, not a pilot's
  chronograph.
- No skeuomorphic textures or drop shadows that muddy a MIP screen; flat, high-
  contrast fills read better in sunlight and underwater.
- No more than four complications visible by default; the wearer opts into more.
