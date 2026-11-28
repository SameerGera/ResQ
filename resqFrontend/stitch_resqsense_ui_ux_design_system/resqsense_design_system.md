---
name: "ResQsense — Field Instrument Design System"
description: "Premium industrial minimalism for an offline-first disaster-response human-presence radar and optical assessment handheld instrument."
---

## Overview

ResQsense is an offline-first handheld field instrument for disaster-response teams operating in high-stress, low-connectivity environments. The design language embodies **Premium Industrial Minimalism**: combining Watch Duty's operational clarity and emergency hierarchy, Tide Guide's disciplined environmental instrumentation, and Lumy's visual restraint.

The interface avoids consumer fitness-tracker tropes, decorative glows, and nested card clutter. Every screen presents one dominant visual hierarchy on a deep graphite canvas, using restrained layered slate surfaces, thin hairline dividers, and tabular monospace telemetry so responders can read presence, distance, and optical vitals at a glance without false certainty.

## Colors

The palette is strictly dark-mode for field legibility without screen glare. Deep graphite backgrounds pair with layered slate surfaces and high-contrast off-white typography. Color is never decorative:

- **Primary (Muted Teal / Cyan):** Interactive controls, active navigation, and nominal connection/monitoring states.
- **Caution (Amber):** Transitional states, poor optical signal, stale telemetry, and recovery warnings.
- **Error / Alert (Red):** Reserved exclusively for meaningful human-presence detection alerts and urgent sensor/communication errors.
- **Neutrals:** Deep graphite (`#0F1414`) background, layered slate containers (`#171D1C` to `#262B2B`), off-white primary text (`#DEE3E3`), and desaturated secondary labels (`#A7ACAC`).

```yaml
colors:
  primary: "#69D7D7"
  on-primary: "#003737"
  primary-container: "#184E4E"
  on-primary-container: "#B2F0F0"
  secondary: "#A6CECD"
  on-secondary: "#0C3636"
  secondary-container: "#213636"
  on-secondary-container: "#C2EAE9"
  caution: "#E5A93B"
  on-caution: "#261900"
  caution-container: "#3B2906"
  on-caution-container: "#F7D186"
  error: "#E5484D"
  on-error: "#181818"
  error-container: "#4A1416"
  on-error-container: "#FFD6D7"
  background: "#0F1414"
  on-background: "#DEE3E3"
  surface: "#0F1414"
  surface-container-low: "#151A1A"
  surface-container: "#1B2120"
  surface-container-high: "#232929"
  surface-container-highest: "#2C3333"
  on-surface: "#DEE3E3"
  on-surface-variant: "#A7ACAC"
  outline: "#727B7B"
  outline-variant: "#2C3535"
```

## Typography

Typography pairs **Manrope** for crisp, legible UI hierarchy with **JetBrains Mono** using `tabular-nums` (`tnum`) for all live telemetry, timestamps, distances, and physiological estimates so numbers never jitter during 1 Hz updates.

```yaml
typography:
  display-lg:
    fontFamily: "Manrope"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Manrope"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Manrope"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.2px
  title-lg:
    fontFamily: "Manrope"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: -0.1px
  title-md:
    fontFamily: "Manrope"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Manrope"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Manrope"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Manrope"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Manrope"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Manrope"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.4px
  mono-display:
    fontFamily: "JetBrains Mono"
    fontSize: 44px
    fontWeight: 600
    lineHeight: 48px
    letterSpacing: -0.5px
    fontFeature: "'tnum' 1"
  mono-display-mobile:
    fontFamily: "JetBrains Mono"
    fontSize: 32px
    fontWeight: 600
    lineHeight: 36px
    letterSpacing: -0.5px
    fontFeature: "'tnum' 1"
  mono-lg:
    fontFamily: "JetBrains Mono"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.2px
    fontFeature: "'tnum' 1"
  mono-md:
    fontFamily: "JetBrains Mono"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0px
    fontFeature: "'tnum' 1"
  mono-sm:
    fontFamily: "JetBrains Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.1px
    fontFeature: "'tnum' 1"
```

## Layout & Spacing

Designed for Android portrait viewports (360–412dp wide, 390px canonical). Content sits within 20px horizontal screen margins on a strict 4px/8px spacing rhythm. Interactive touch targets are at least 48px tall for gloved or stressed field operation.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 20px
  touch-target: 48px
```

## Elevation & Depth

Hierarchy is established through **tonal surface stepping** (`surface` → `surface-container-low` → `surface-container` → `surface-container-high`) and **1px hairline dividers** (`outline-variant`). Drop shadows, ambient glows, and backdrop-blur glassmorphism are intentionally excluded to preserve crispness under harsh outdoor light.

## Shapes

Corner radii are restrained between 12px and 20px for primary instrument panels and action controls, with 8px for compact internal chips and full pills only where appropriate for compact status indicators.

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 12px
  lg: 16px
  xl: 20px
  full: 9999px
```

## Motion & Micro-interaction

Motion is restrained, mechanical, and strictly tied to operational state. Nothing loops decoratively. Radar sweep animations run only during active monitoring states; detection alerts use a brief emphasis transition; numerical values update in place without bouncy counting animations. All motion honors `prefers-reduced-motion`.

```yaml
motion:
  state-change:
    duration: 150ms
    delay: 0ms
    timingFunction: ease-out
  radar-sweep:
    duration: 2400ms
    delay: 0ms
    timingFunction: linear
  alert-emphasis:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

Copy is calm, direct, and scientifically accurate. Sentence case is used across headings, labels, and actions.

- **Scientific precision:** Radar reports *Possible presence* (never "Human confirmed" or "Clear"). Optical reports *Estimated SpO2* and *Heart rate* (never clinical diagnosis).
- **Empty & unavailable states:** Clearly distinguish *Disconnected*, *No target*, *Stale telemetry*, and *Unavailable* without repeating "Unavailable" across dozens of nested boxes.
- **Experimental disclaimer:** Concise, persistent, and unobtrusive: `Experimental prototype — not a medical device.`

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Alert** → `@components/alert.html` — `alert-info`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`

## Do's and Don'ts

- **Do** preserve the five bottom navigation destinations: `Overview`, `Live`, `Assess`, `Devices`, `History`.
- **Do** use explicit text and symbols alongside color for every operational state.
- **Do** keep radar visualizations strictly non-directional (concentric distance rings/arcs only — never invent angular coordinates or spatial target dots).
- **Don't** use nested cards, excessive status pills, decorative glows, glassmorphism, or heavy gradients.
- **Don't** fabricate ECG waveforms, pulse trend charts, confidence percentages, Wi-Fi scanning lists, Bluetooth controls, or battery percentages.
- **Don't** imply that a radar detection and an optical assessment belong to the same person.
