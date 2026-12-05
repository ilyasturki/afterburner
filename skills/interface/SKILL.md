---
name: interface
description: Design, build or review a user interface to the user's taste, on the web, mobile, desktop or in a terminal. Subtraction first, rendered variants before code, checked on the real surface. Use whenever creating, restyling or reviewing a screen, a component, a landing page, a theme or motion.
---

# Interface

A model's first output is the average: a cluttered, generic screen the user spots at a glance as AI-made, with a UX nobody thought through. The job is the opposite: an interface made for this product, holding nothing that doesn't serve its user, reached by iterating on rendered variants and proven on the real surface.

## Method

- **Start from what is settled.** The user's decisions live in the code (tokens, shared components, what the screens already do): follow them, and a new decision becomes a token or a shared component. Change only what they named, and never "restore consistency" against a choice they made on purpose; state its consequence once.
- **Design for this product and its real use**: who uses it, where, on which device, at what moment, down to its least technical user. Research the best products for this kind of screen and take their spirit, never their look. A stock kit look, or another of their apps recoloured, is a miss.
- **A product with no identity yet** gets one before any screen. Say in one sentence the mechanism that makes it work, gather images from its users' world (objects, materials, places, rituals) and render two or three identities that carry that mechanism, side by side, for them to pick like any variant. Every direction shares the pick: one committed palette, a typeface with a point of view, the one object a photograph or an effect shows. An hour after seeing one screen, a visitor should describe a thing, not a mood. A product that has an identity keeps it.
- **Variants before code** for anything with taste in it (a screen, a palette, motion, a logo). Build several directions that differ in concept and layout, not only in colour, rendered side by side in an artifact or a throwaway page, on realistic data, in light and dark, at phone and desktop width, with motion played live. On an existing product they stay within what is settled unless they asked for a redesign. Users often override the recommendation and reverse picks made from labels once they see them built. Build the pick exactly, then delete the throwaway. Skip this when they dictated the spec or approved the direction; when they are away, take the strongest option and list the picks they can still overturn.
- **Iterate.** The first pass is a draft. Ask what a demanding user would call cluttered, generic or confusing, fix that, then remove one more element and keep the cut if nothing is lost. Would someone told "AI made this" believe it at once? Then it isn't done. On a new screen or landing page, a subagent that has seen none of the work then judges the captures against the brief, and what it finds gets fixed.
- **Check it yourself before saying done**: run it on realistic data and look at what is drawn (Claude in Chrome, the device, offscreen shots, VHS for a terminal), at phone and desktop width, in both themes; hover, press, scroll, open and close what you touched, read the console, tick off every item they listed, check again after a rebase. Never take over their screen or play sounds while checking.
- **Fix the class.** When one spot is wrong, fix every spot like it, through the shared component. An app with its own components keeps a live page showing each one in every state.

## Layout

- **One place to start.** Each screen has one thing the eye lands on first, the one the user came for, and a reading order that follows the task. Importance shows through size, weight, colour and position, never by giving every block the same box: a grid of identical cards is a miss. Blur the render or step back from it: what stands out first must be what matters most.
- **Space says what belongs together.** Related things sit close and groups sit visibly further apart; a label is closer to its own field than to the one above. Spacing comes from a few steps of one scale, never one gap everywhere nor one-off values. Start with more space than feels needed, then tighten; a dense tool can be tight, but the gap between groups still beats the gap within them.
- **Few edges.** Elements line up on a small number of vertical lines; text aligns left, numbers align right in columns. Actions sit in the same place on every screen, where the eye ends up (after the last field, at the foot of a dialog).
- **Reading text** stays under about 75 characters per line, even on a wide screen.
- **The layout holds still.** No state change (error, loading, toggle, tab, expand, page change) shifts or flickers it, no control moves under the pointer, and the fix leaves no empty band.

## Look

- **Only the essential.** Every element, line of text, counter, badge and subtitle earns its place or goes, and nothing is said twice. Secondary actions sit in an overflow menu, power features stay out of sight until wanted, and a visual explains better than a paragraph. Essential is not empty: what the task needs stays, legible, and the space goes to content.
- **Colour belongs to the product.** Each one gets its own palette, picked from variants; monochrome is one option, never the default. Quiet chrome lets colour mean something: an accent for the primary action and the active state, colour for status and for the content itself, red only for a real problem, nothing coloured for decoration. Light and dark follow the OS with no toggle, and every pair stays legible in both.
- **Type**: one family, two at most, chosen for the product by seeing it set in place. On a landing page or a redesign, one variant keeps the product's face and another commits to a display face of its own. One size per role; unless the product settled otherwise, a display title carries itself by size and tight tracking at weight 400 to 500, never big and bold; monospace only where it means something.
- **Surfaces read at a glance**: one way to separate them, chosen once (fill, space or a functional line), clear enough that rows, cards and inputs stand out from what they sit on. Space before a line, a line before a container, never a card inside a card. Nothing is drawn for decoration: no stacked rules, glows, blur, glass or gradients.
- **Motion fits the product.** In a tool it is quick and barely there: under 300ms, easing out, the platform's own curves, and none at all on keyboard-driven actions. A landing page, a console-style launcher or a brand moment may carry crafted motion, as long as it reads at once and stays fast. Either way, slides rather than fades, no bounce or jiggle, nothing that loops forever outside a landing hero.
- **Native on each platform, each size designed for itself.** The platform's controls, gestures and behaviour come first, then the project's component library, custom last. Desktop uses desktop idioms and its width: right-click and anchored menus, mouse-sized controls, columns and dense tables, never a stretched phone column. A phone gets sheets, the back gesture, haptics, one-handed reach, 44px targets and nothing that overflows sideways.
- **Slop to strike on sight**: eyebrows and mood labels, time-and-place stamps, section numbers, glowing dots, marquees, background gradients, arrows tacked onto links, values strung together with middots, progress rings and percentages nobody asked for, invented examples, figures or testimonials, oversized hero type; the centred stack of badge, title, sentence and two buttons; equal feature cards with an icon in a tinted tile; a strip of big figures; one word of a heading styled apart; gradient text; a coloured stripe on one side of a card; emoji as icons; a wall of KPI tiles; an untouched component kit; the stock looks (purple accents, cream with a serif and terracotta, neon on near-black) and the stock faces of a new identity (Inter, Geist, Roboto and their usual substitutes). `slop.md` beside this skill gives a detection test for these and lists rarer tells: run it over the render before saying done.

## Landing page

- Its first screen says what the product does in a title, at most one short sentence and one main action into the real product. It can carry more colour than the app.
- It takes one dose of impact, and its variants can try several. These sites set the level, never a look to copy:
  - **Sober**: the real product, shown large, carries it, with almost no effect (cursor.com, dub.co). Never a mock: a product with no app yet is drawn faithfully, on realistic data.
  - **Middle**: one worked background behind a short message, a graded photograph of the product's world or a soft light (mercury.com, superhuman.com).
  - **Strong**: one effect is the hero (raycast.com first, then lovable.dev).
  - **Concept**: a diagram or an animation makes the idea behind the product understood at once, in place of its interface.
- Only the hero of a middle or strong page may use what this skill bans elsewhere: light, glow, a gradient, a large display title. Any loop on a landing hero stops off screen and can be paused.
- A strong effect comes from the product's own world (the light of the place it is used in, the material of its identity), written for it as one shader with no library, never a catalogue effect recoloured. It draws only while on screen, caps its resolution, keeps the text zone calm, holds one still frame under reduced motion, and keeps a CSS ground where WebGL is missing.
- A concept diagram shows how things connect, never a screen: a hub, lanes or a fan-in, a few spokes named in the product's own words. Hairlines, a dark core, the accent only on the pulse and what it reaches; one cycle of 2.5 to 4 s with staggered beats, still on a phone and under reduced motion. The whole idea reads in one still frame.

## Behaviour

- Every control does what it looks like: a toggle toggles in place, a clickable label looks clickable.
- Everything clickable answers on hover and press, and nothing else does. One behaviour per kind of element across the whole app.
- State lives in the URL (tab, filters, search, open item), so reload, a shared link and Back land where the user was, with scroll and focus intact.
- Focus goes where the next action is: a dialog opens on its first field and hands focus back to its trigger on close, a deletion moves it to the next item. Enter submits, Escape closes.
- Never steal focus or interrupt. Background work stays silent; only a failure surfaces, as a small mark a tap explains.
- A disabled control says why: a tooltip on desktop, a tap on touch.
- Changes apply at once and can be undone; only what can't come back asks first.
- A form keeps what was typed through any error, checks a field when it is left rather than on each keystroke, shows the error beside the field, and can't be sent twice.
- Nothing signals loading in the first 300ms or so, and the previous content stays on screen while it reloads.
- Every state is designed (empty, loading, error, very long content), nothing is clipped, and no state is a dead end.
- An opinionated default over a setting. It remembers the last choice (account, view, filter) and fills in what the context already knows instead of asking again.
- Dates, numbers and amounts follow the locale (in French, non-breaking spaces and the decimal comma), plurals read right at 0, 1 and many, and search ignores case and accents.
- On the web: hit targets of 24px or more, inputs of 16px or more on phones, `type`, `autocomplete`, `inputmode` and `enterkeyhint` on every field, `dvh` and safe areas on phones with the virtual keyboard never hiding the field or its action, hover styles only for a fine pointer, visible `:focus-visible` rings, the keyboard working everywhere, `prefers-reduced-motion` honoured, only `transform` and `opacity` animated, `text-wrap: balance` on headings, and tabular figures where numbers compare.

## Text

UI copy goes through the `writing` skill. The design rule is quantity: as little text as the screen can work with.
