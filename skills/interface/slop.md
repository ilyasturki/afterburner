# Slop tells

Each tell is a default a model reaches for, with a test to run on the code (C) or on a render (R). A hit is a miss unless the content makes it true: numbers on real steps, a dot for a live state, uniform cards for records of one kind. Copy tells belong to the `writing` skill.

## Layout

- **Centred hero stack**: badge, title, sentence and two buttons on one centre axis, often over a glow (R).
- **Feature cards with an icon tile**: three or six equal siblings, each a rounded tinted square holding an icon, a heading and one sentence of near-equal length (R).
- **Stat strip**: three or four big figures in a row, each over a one- or two-word label (R).
- **Numbered parallel items**: `01`, `02`, `03` or `1 / 3` beside items that are not a sequence (C).

## Type

- **Stock faces** in a new identity: Inter, Geist, Roboto, and the substitutes a model takes once those are banned, Space Grotesk, Instrument Serif, Fraunces, Plus Jakarta Sans, Syne (C: font-family, font imports). A face the product already uses stays; system faces in a native app are native.
- **One word styled apart** in a heading: a child span in another family, italic, colour, highlight or gradient, typically one italic serif word in a sans title (C).
- **Tracked caps** on small text: uppercase or letter-spacing above 0.03em on labels, table heads, nav links or tags of 15px or less (C).

## Colour

- **Purple**: `indigo-`, `violet-`, `purple-`, `#6366f1`, `#8b5cf6`, `#667eea`, `#764ba2`, framework 500 shades used as tokens; an accent hue between 265 and 310 in OKLCH; any purple-to-blue or purple-to-pink ramp (C, R).
- **Cream, serif, terracotta**: a warm off-white ground (`#F5F0E8`), a serif display face and a clay accent (`#D97757`); two of the three on an unbriefed build (R).
- **Neon on near-black**: a ground darker than L 15 with one or more saturated accents and glowing edges (R).

## Surfaces and effects

- **Gradient text**: `background-clip: text`, `bg-clip-text`, `text-transparent` (C).
- **Glow and wash**: a coloured shadow at zero offset, a saturated radial gradient fading behind content, blurred blobs, glowing or animated gradient borders (C).
- **Side stripe**: a coloured left or top border of 2px or more on a rounded element, or a `::before` bar, worse when its colour cycles per card; the "Tip" callout with a bar and a bold label is the same tell (C).
- **Ghost card**: a 1px border and a soft wide shadow on the same element, repeated on siblings (C).
- **One big radius**: the same large radius on most boxes, or pill corners on things that are not controls (C).
- **Decorative grid or stripes**: tiled hairlines or repeating stripes on a section that holds no canvas, map or chart (C).

## Imagery and icons

- **Emoji as icons** in navigation, headings, list markers, buttons or cards (C).
- **Icon sets**: icons from two packages, or one default set at its default size and stroke everywhere (C).
- **Assembled illustration**: a large decorative SVG of curves and blobs that is not a chart, map, diagram or logo (R).
- **Drawn product frame**: three traffic-light dots, a drawn address bar, a tilted browser over a glow, a fake dashboard of invented figures. A real capture in a plain device frame is fine (C, R).

## Components

- **Stock button pair**: two equal hero buttons labelled Get started, Learn more, Book a demo or Start free trial (C).
- **Pill tags everywhere**: four or more pastel pills in one view (New, Beta, Pro, Most popular) tied to no data (R).
- **KPI wall**: equal tiles of label, big number, coloured arrow and percentage, often with a sparkline; a donut with a number in its hole, a gauge, a progress ring (R).
- **Default chart chrome**: dashed gridlines, a boxed legend with dots, five or more categorical hues, a Title Case title over a grey subtitle, a "Key insight" box (C).
- **Untouched kit**: components identical to the shadcn registry, its default radius, zinc or slate neutrals and primary, with Lucide and Inter (C).
- **Generic empty state**: an illustration, two generic lines and no action, or a bare "No data" (R).

## Motion

- **Fade-up everywhere**: the same rise-and-fade entrance on three or more sections or cards; text left at opacity 0 when scripts are off (C, R).
