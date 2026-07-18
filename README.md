# AnalogData Dive

A Garmin Connect IQ **analog watch face** for the **Fenix 6** family, in the
spirit of the old-school military dive watches — sword-family hands, circular
lume indicators, a dive bezel, and clean, glanceable data.

One install ships **five selectable dive-watch faces**, chosen from Settings (no
re-install to switch), plus toggleable data complications laid out for eye-flow.

> This repository contains the complete, buildable Monkey C source. It is not
> pre-compiled — see **Build & Install** below to produce a `.prg` and sideload
> it, or to run it in the Connect IQ simulator.

---

## The faces

Pick one under **Settings → Watch Face Style**. All share the "circles for
indicators + sword hands" dive DNA; each has its own hand set, palette, and
signature detail.

| # | Style | Hands | Markers | Signature | Inspiration |
|---|-------|-------|---------|-----------|-------------|
| 0 | **MilSub** (default) | Lumed **sword** | Circles + ▲ at 12 | Matte black, red bezel pip & seconds | Rolex "MilSub" 5513/5517 military diver |
| 1 | **Submariner** | **Mercedes** | Round dots | Glossy black, green accent | Rolex Submariner (Connery-era Bond) |
| 2 | **Seamaster** | **Broadsword** (skeleton) | Circles | Deep blue dial, red-tipped seconds, helium valve at 10 | Omega Seamaster Pro 300M (modern Bond) |
| 3 | **Planet Ocean / NTTD** | **Broad-arrow** | Circles | Black + orange accents | Omega Planet Ocean / *No Time To Die* |
| 4 | **Snowflake Diver** | Square **snowflake** | Squares | Amber lume | Tudor Submariner / Pelagos |

## Data complications

Positions are chosen so the eye sweeps a clean cross: **weather up top, HR to the
right, moon to the left, and a switchable zone along the bottom.** Everything is
individually toggleable, and the layout scales to 6 / 6S / 6X automatically.

```
                 ┌─────────────────────────┐
                 │        ☀ 72°  H78 L61    │   Weather (12 o'clock)
                 │   ◐                       │
      Moon  ◐────┤            ▲              ├────♥ 58   Heart rate (3 o'clock)
    (9 o'clock)  │         (hands)          │        BPM
                 │       8,432 steps         │   Steps (inner bottom)
                 │  ☀6:14a          8:52p ☾ │   Sunrise / Sunset (bottom)
                 └─────────────────────────┘
```

- **Weather (top)** — current condition icon, current temperature, today's High / Low.
- **Heart rate (right)** — live BPM with a heart glyph.
- **Moon phase (left)** — a drawn moon disc with an accurate terminator + phase name.
- **Bottom zone** — choose one under **Settings → Bottom Complication**:
  - *Sunrise / Sunset + Steps* (default), or
  - *5-Day Forecast* — five days of weather icon + daily high, or
  - *None*.
- **Date** (optional, off by default) — compact weekday + day just below centre.

Sunrise/sunset are computed on-watch from your weather location (no GPS permission
needed); temperatures follow your watch's unit setting; times follow your 12/24h
setting.

## Settings summary

| Setting | Values | Default |
|---|---|---|
| Watch Face Style | MilSub / Submariner / Seamaster / Planet Ocean / Snowflake | MilSub |
| Accent Color | Theme Default / White / Red / Orange / Blue / Green | Theme Default |
| Bottom Complication | Sun + Steps / 5-Day Forecast / None | Sun + Steps |
| Weather (top) | On / Off | On |
| Heart Rate (right) | On / Off | On |
| Moon Phase (left) | On / Off | On |
| Date | On / Off | Off |
| Show Second Hand | On / Off | On |

> **Tip on avoiding clutter:** the priority four (weather, HR, moon, sun) fit
> comfortably together. If you enable both the 5-Day Forecast *and* the sun row,
> the bottom gets busy — that's why the bottom is a single switchable zone.

---

## Build & Install

You need the free **Garmin Connect IQ SDK** and a developer key.

1. **Install the SDK** via the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/)
   and add its `bin/` to your `PATH` (gives you `monkeyc`, `monkeydo`, `connectiq`).

2. **Generate a developer key** (once):
   ```sh
   openssl genrsa -out developer_key.pem 4096
   openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem \
       -out developer_key.der -nocrypt
   ```

3. **Build a `.prg`** (example targets the base Fenix 6):
   ```sh
   monkeyc -f monkey.jungle -o bin/AnalogDataDive.prg \
       -y developer_key.der -d fenix6
   ```

4. **Run it in the simulator:**
   ```sh
   connectiq          # launch the simulator
   monkeydo bin/AnalogDataDive.prg fenix6
   ```

5. **Sideload to the watch:** connect the Fenix over USB and copy the `.prg`
   into `GARMIN/Apps/` on the device, then select it under
   *Watch Face* on the watch. (Or build a `.iq` with `monkeyc -e … -o AnalogDataDive.iq`
   for Connect IQ Store submission.)

### Supported devices

`manifest.xml` lists `fenix6`, `fenix6pro`, `fenix6s`, `fenix6spro`, and
`fenix6xpro`. The layout is resolution-independent, so adding another round
CIQ 3.2+ device is usually just another `<iq:product>` line plus a rebuild.

## Project layout

```
manifest.xml            App metadata, device targets, min API level
monkey.jungle           Build configuration
resources/
  drawables/            Launcher icon (+ drawables.xml)
  strings/              UI strings
  settings/             settings.xml (Connect app UI) + properties.xml (defaults)
source/
  AnalogDataApp.mc      Application entry point
  AnalogDataView.mc     Main render loop, settings, data gathering
  Theme.mc              Per-face palettes + hand/marker selection
  Draw.mc               Hands, markers, ticks, bezel (vector, resolution-free)
  Complications.mc      Data field rendering
  MoonPhase.mc          Moon phase math + drawn moon
  SunCalc.mc            Sunrise/sunset (Almanac for Computers algorithm)
  WeatherUtil.mc        Condition → icon mapping + drawn weather glyphs
docs/                   Design rationale + preview
```

See [`docs/DESIGN.md`](docs/DESIGN.md) for the design rationale and layout system.
