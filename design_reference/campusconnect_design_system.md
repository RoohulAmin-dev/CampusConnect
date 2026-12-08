---
name: "CampusConnect Design System"
description: "A clean, spacious, modern SaaS design system for CampusConnect, a university community web application built around Midnight Blue, Electric Indigo, Teal, and Cloud."
---

## Overview

CampusConnect is a desktop-first university community SaaS platform with the identity: *One Campus. One Community. Endless Connections.* The interface pairs a structured, authoritative **Corporate / Modern** SaaS layout with crisp **Minimalism**—generous whitespace, clear typographic hierarchy, and restrained color accents so students can scan campus activity, submit complaints, trade in the marketplace, and form project teams without visual noise.

The default polarity is **light mode** over a soft Cloud canvas (`#F4F6FA`) with pure white (`#FFFFFF`) elevated cards, anchored by a visually distinct **Midnight Blue** (`#101827`) fixed left sidebar. **Electric Indigo** (`#536DFE`) drives primary interactive focus and active states, while **Teal** (`#18B6A4`) highlights secondary campus highlights, project collaborations, and positive status indicators.

## Colors

Brand colors are preserved verbatim as top-level tokens, paired with contrast-verified light-mode semantic roles derived from their tonal spreads. Never use excessive gradients, glassmorphism, or decorative color blobs.

- **Midnight Blue (`#101827`):** Anchors the fixed left sidebar navigation and primary headings (`on-surface`), creating clear structural separation from the Cloud workspace.
- **Electric Indigo (`#536DFE`):** Brand accent for active navigation indicators, primary action accents, and focus states. For body-sized text or white-text buttons requiring WCAG AA 4.5:1 contrast, use `primary` (`#314DDF`) paired with `on-primary` (`#FFFFFF`).
- **Teal (`#18B6A4`):** Secondary brand accent for ProjectMates, active status badges, and community highlights. For accessible text and filled controls, use `secondary` (`#006B5F`) paired with `on-secondary` (`#FFFFFF`).
- **Cloud (`#F4F6FA`):** Default application background (`surface`), letting pure white (`#FFFFFF`) cards sit cleanly above the canvas.

```yaml
colors:
  midnight-blue: "#101827"
  electric-indigo: "#536DFE"
  teal: "#18B6A4"
  cloud: "#F4F6FA"
  indigo-tint: "#F0EFFF"
  indigo-ink: "#000F5C"
  teal-tint: "#E6FAF7"
  teal-ink: "#003731"
  sidebar-surface: "#101827"
  on-sidebar-surface: "#F4F6FA"
  sidebar-muted: "#94A3B8"
  sidebar-divider: "#1E293B"
  sidebar-hover: "#1E293B"
  light:
    primary: "#314DDF"
    on-primary: "#FFFFFF"
    primary-container: "#F0EFFF"
    on-primary-container: "#000F5C"
    secondary: "#006B5F"
    on-secondary: "#FFFFFF"
    secondary-container: "#E6FAF7"
    on-secondary-container: "#00201C"
    surface: "#F4F6FA"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#EDF0F7"
    surface-container: "#E4E8F1"
    on-surface: "#101827"
    on-surface-variant: "#3F4758"
    outline: "#6F778A"
    outline-variant: "#DCE1EC"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFEDEA"
    on-error-container: "#410002"
    warning: "#904D00"
    on-warning: "#FFFFFF"
    warning-container: "#FFEDE3"
    on-warning-container: "#2F1500"
```

## Typography

CampusConnect pairs **Mulish** for approachable, geometric display and section headings with **Instrument Sans** for crisp, legible UI labels and body copy, and **Source Code Pro** for course codes, ticket IDs, and tabular data. Every numeric metric, timestamp, and count uses `tabular-nums`.

```yaml
typography:
  display-lg:
    fontFamily: "Mulish"
    fontSize: 36px
    fontWeight: 800
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Mulish"
    fontSize: 28px
    fontWeight: 800
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Mulish"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Mulish"
    fontSize: 22px
    fontWeight: 700
    lineHeight: 28px
    letterSpacing: -0.15px
  title-lg:
    fontFamily: "Mulish"
    fontSize: 18px
    fontWeight: 700
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  title-sm:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0.1px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  label-md:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Instrument Sans"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.3px
  mono-sm:
    fontFamily: "Source Code Pro"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Desktop-first responsive SaaS layout built on an 8px base grid (with 4px micro-steps).

- **Desktop (`>= 1024px`):** Fixed left sidebar (`256px` wide) in Midnight Blue (`#101827`), paired with a fluid main workspace (`surface: #F4F6FA`). Top header bar (`72px` height) spans the workspace width. Below the header, the workspace uses a 12-column responsive grid with `24px` gutters and `32px` page padding, splitting into an 8-column primary content area and a 4-column right context panel.
- **Tablet & Mobile (`< 1024px`):** The fixed sidebar collapses into a slide-over drawer triggered from the top header, and the right context panel stacks cleanly below the main content column in a single-column flow.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 32px
  page-margin: 32px
```

## Elevation & Depth

CampusConnect uses **tonal layering** paired with **subtle, diffused ambient shadows** and **1px hairline borders** (`outline-variant: #DCE1EC`)—never heavy drop shadows or frosted glass effects (`backdrop-blur` is forbidden).

- **Sidebar:** Flat Midnight Blue (`#101827`) with subtle `1px` `sidebar-divider` (`#1E293B`) separators.
- **Cards & Widgets:** Pure white (`#FFFFFF`) over Cloud (`#F4F6FA`), bordered with `1px solid #DCE1EC` and a whisper-soft ambient shadow (`0 1px 3px rgba(16, 24, 39, 0.04), 0 4px 12px rgba(16, 24, 39, 0.03)`).
- **Interactive Hover:** Cards lift subtly via border tint shift toward `electric-indigo` or `outline` rather than dramatic shadow jumps.

## Shapes

Consistent, approachable SaaS geometry anchored by `16px` (`rounded-lg`) card corners. Nested elements step down their radius (`12px` or `8px`) to stay concentric.

```yaml
rounded:
  sm: 6px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  xl: 20px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp, purposeful, and restrained. Interactive controls (buttons, nav links, quick-action cards) respond within `150ms` using `ease-out` on color, border, and subtle `translateY(-1px)` transforms. Nothing loops or animates purely for decoration.

```yaml
motion:
  state-change:
    duration: 150ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Helpful, direct, and campus-native. Clear and respectful without corporate buzzwords or overly casual slang.
- **Capitalisation:** Sentence case for greetings, post previews, and complaint descriptions; Title Case for navigation items, quick action cards, and section headers.
- **Terminology:** Use *Community*, *Complaints*, *Marketplace*, and *ProjectMates* consistently. Use *Northern University* as the institution name and *Ahmed* as the signed-in student.
- **Numbers & Dates:** Use `tabular-nums` for all metrics, counts, and timestamps (`2h ago`, `Dec 8 · 2:00 PM`, `#CMP-204`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
