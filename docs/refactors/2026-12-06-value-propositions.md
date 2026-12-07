# Refactor: Value Propositions section (`src/Pages/Home.elm`)

- **Date:** 2026-12-06
- **Scope:** `valueProposition`, `valuePropositions` and the new `ValueProp` / `valuePropositionItems` in `src/Pages/Home.elm`
- **Base commit:** `f225618` (feat: add ARIA labels)

## 1. Review findings

### Bugs

| # | Problem | Impact |
|---|---------|--------|
| 1 | Icon paths were relative (`"icons/delivery.svg"`), but the rest of the file uses absolute paths (`"/icons/..."`). | The icons break when the page is served from a nested route (e.g. `/shop/home` would request `/shop/icons/...`). |
| 2 | The phone card had a fixed width of `px 342`, inside a container with about 49px of horizontal padding. | On a 360px-wide phone only about 311px is available, so the card overflows the viewport. |
| 3 | The section title and card titles were plain paragraphs with no heading semantics. | Screen readers can't navigate by heading. This doesn't fit with the ARIA work in `f225618`. |

### Code quality

| # | Problem |
|---|---------|
| 4 | `valuePropositions` checked `device.class` four separate times (`layoutStyles`, `layoutContainerStyles`, `title`, `layoutContainer`). |
| 5 | `spacing 36` and `centerX` were repeated in every branch, and `Font.color darkPrimary` was set on every paragraph even though elm-ui font color is inherited. |
| 6 | The card content (icon, title, description) was hardcoded inline in the view, mixing data with layout. |
| 7 | `paddings 48 48 48 48` is just `padding 48`. On Tablet, `spacing 22` and `spaceEvenly` were applied together, and both set spacing, so one of them may not have been doing anything. |

## 2. Plan

1. Move the card data into a top-level `valuePropositionItems : List ValueProp` with a `ValueProp` type alias, and fix the icon paths to be absolute.
2. Render the cards with `List.map (valueProposition device) valuePropositionItems`.
3. Merge the four `device.class` checks in `valuePropositions` into one `case` that returns a config record (`outer`, `title`, `container`). This follows the existing `heroConfig` pattern.
4. Move the shared attributes (`spacing 36`, `centerX`, `Font.color darkPrimary`) out of the branches.
5. In `valueProposition`, replace the `el` + `column` nesting with a single `column`, set the font color once, and use `width (fill |> maximum n)` instead of fixed `px n`.
6. Add `Region.heading 2` to the section title and `Region.heading 3` to the card titles.
7. Check that `lamdera make` still succeeds.

## 3. Changes made

- **Added** `type alias ValueProp = { icon : String, title : String, description : String }`.
- **Added** `valuePropositionItems`, holding the four cards with absolute `/icons/...` paths.
- **`valueProposition`**
  - Now has the signature `Device -> ValueProp -> Element msg`.
  - Its `case` now returns `( maxCardWidth : Int, cardPadding )`. The width is applied as `width (fill |> maximum maxCardWidth)`.
  - The `el` wrapper is gone. Background, padding, spacing and font color all sit on a single `column`.
  - The card title has `Region.heading 3`.
- **`valuePropositions`**
  - Uses one `case` that builds a `config` record:
    - `outer`: padding and width for each device
    - `title`: the title paragraph for each device. Phone keeps the forced line break.
    - `container`: a partially applied `column` (Phone) or `wrappedRow` (Tablet and desktop)
  - The shared attributes are added with `spacing 36 :: centerX :: Font.color darkPrimary :: config.outer`.
  - The title is wrapped in `el [ Region.heading 2, clashDisplay, width fill ]`.
  - `spaceEvenly` was removed from the Tablet container.
- **Imports:** added `Element.Region as Region` and `padding`.
- **Size:** 48 lines added, 75 removed.

## 4. Verification

- `lamdera make src/Frontend.elm src/Backend.elm --output=/dev/null` succeeds both before and after the change.
- **Not yet checked in a browser.** Things to look at:
  - **Desktop:** the outer column is `width shrink` and the cards are now `fill |> maximum 305`. If the `wrappedRow` squeezes the cards, switch the Tablet and desktop cards back to `width (px n)` and keep `fill |> maximum 342` for Phone only.
  - **Tablet:** `spaceEvenly` was removed, so the gap between cards is now exactly 22px. Check that the spacing still looks right.
  - **Phone (360px):** the card should no longer overflow.

## 5. Possible follow-ups

- Replace the `html (br [] [])` workaround in the phone title with a `column` of two `text` elements, or a max-width paragraph.
- Apply the same absolute-path and heading changes to other sections as they're added.
