# Frontend tests

The tests use [`elm-explorations/test`](https://package.elm-lang.org/packages/elm-explorations/test/latest/) and live in `tests/`.

| File | What it covers |
|------|----------------|
| `tests/RoutesTest.elm` | `Routes.match`, plus checking that `Routes.routeToUrl` output matches back to the same route |
| `tests/Pages/HomeTest.elm` | `Pages.Home`: `init`, the mobile menu, search toggling, `aria-expanded` and the search input (shown/hidden, labelled, close button, Escape closes it, typing updates the model), the header on each device, the Desktop Cart button (it must not toggle search), and the value propositions section (h2/h3 headings, all four cards, absolute icon paths) on every `DeviceClass` |

## Running

This is a Lamdera project, so pass the Lamdera compiler to the runner:

```sh
# with Node
npx elm-test --compiler lamdera

# with Bun
bunx elm-test --compiler lamdera
```

## Notes

- `Pages.Home.Msg` is opaque, so the update tests don't build messages directly. They render the view, find a button by its `aria-label`, simulate a click with `Test.Html.Event`, and pass the resulting message to `Home.update`. This also checks that the accessible labels are present.
- `Frontend.update` / `Frontend.init` aren't covered, because `FrontendModel` contains a `Browser.Navigation.Key` and a test can't create one. To test that logic, move it into functions that don't take the key, or use `lamdera/program-test`.
