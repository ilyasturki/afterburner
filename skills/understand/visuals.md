# Pictures

Read the Artifact server's `diagrams` guide before drawing; this file adds to it.

## The page

- It stands alone: each figure's title is its claim in one sentence, labels sit on the parts, and words are few and well spaced, only what the figures cannot say. Nothing is said twice.
- It reads on a phone: no figure needs a desktop width.
- A large subject shows one step at a time and lets them move between steps; each step adds a figure or extends the last one.
- A check sits on the page with its answer in a closed `<details>`.
- The terminal then holds the link, where to look on the figure, and the next step, in the page's own terms.

## Which picture

| Content | Picture |
|---|---|
| What it looks like | A real screenshot from the vendor's docs, the repo or the live app through the browser, cropped to the region that matters, marks drawn on it. Never a drawn imitation. |
| Actors exchanging messages | A sequence diagram: one column per actor under the user's name for it, time running down, numbered arrows labelled with what is sent, the carried item in one colour throughout, a panel of who holds what. At most 5 actors and 8 messages. |
| Steps through fixed parts | One diagram with numbered arrows. When each step changes the scene, one small frame per step. |
| Structure, what sits inside what | Boxes, nesting, proximity. No arrows; lines only for real connections. |
| A causal chain | Arrows, each labelled with a verb. |
| A cycle | A circle, first stage at 12 o'clock, read clockwise. For its behaviour over time, a stepper that advances one tick per click. |
| A comparison, a before and after | The same layout twice, the difference highlighted, the link between the two sides drawn, or drawn crossed out when it does not exist. |
| Independent gates | The gates in series on one path, one request passing the first and stopped at the second. |
| A hierarchy | A top-down tree only with a single root and no cross-links; otherwise a network. |
| Amounts | Position on a common scale: bars for categories, lines only for a continuous axis. Load `dataviz`. |
| A relation between quantities, a behaviour over time, more cases than a page can draw | A widget. |

Words alone when a picture adds nothing.

## Building a figure

1. Its title is its claim, as a sentence.
2. The parts are named first, in the user's names with a role of a few words, before any arrow.
3. Position carries meaning: time runs rightward or downward, actors are columns, containment is a box, rank is vertical, unrelated things sit apart.
4. One meaning per kind of mark within a figure; a second relation gets a visibly different style.
5. What does not happen is drawn: a missing link, a sync that never runs, a refusal, as a crossed-out or dashed arrow with its label.
6. The point to retain has its own figure and the page's only highlight.
7. At most about 12 elements, each one needed by the claim, drawn schematically.
8. Labels sit on the parts, never in a legend or in the terminal.
9. With three or more moving parts, a series in which each figure redraws the previous one and adds one part.
10. A process is a sequence of still frames, never an animation.
11. Each representation has its own job; the same steps are never drawn twice in two forms.
12. Before publishing, check every label and arrow against the source; after, look at the rendered page and fix overlaps and clipped text.

## Widgets

- Only for the last row of the table.
- The default state shows the message; nothing essential behind hover or a click.
- It asks for a prediction before they move the control, and shows whether the prediction held.
- One to three controls, immediate feedback, an obvious first move, a reset. The variable that matters is the most visible thing on screen.
- Test the extreme values before publishing.
