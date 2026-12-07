module Pages.HomeTest exposing (suite)

{-| Tests for `Pages.Home`.

`Home.Msg` is opaque, so the update tests go through the rendered view the
way a user would: find a button by its aria-label, simulate a click, and
pass the resulting message to `Home.update`.

-}

import Element exposing (Device, DeviceClass(..), Orientation(..))
import Expect
import Html.Attributes as Attr
import Json.Encode as Encode
import Pages.Home as Home
import Test exposing (Test, describe, test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector exposing (Selector, attribute, tag, text)



-- HELPERS


device : DeviceClass -> Device
device class =
    { class = class, orientation = Landscape }


initialModel : Home.Model
initialModel =
    Tuple.first Home.init


render : DeviceClass -> Home.Model -> Query.Single Home.Msg
render class model =
    Home.view (device class) model
        |> Query.fromHtml


ariaLabel : String -> Selector
ariaLabel label =
    attribute (Attr.attribute "aria-label" label)


ariaExpanded : Bool -> Selector
ariaExpanded isOpen =
    attribute
        (Attr.attribute "aria-expanded"
            (if isOpen then
                "true"

             else
                "false"
            )
        )


{-| Click the element with the given aria-label and apply the resulting Msg.
-}
clickAndUpdate : DeviceClass -> String -> Home.Model -> Result String Home.Model
clickAndUpdate class label model =
    render class model
        |> Query.find [ ariaLabel label ]
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> Tuple.first (Home.update msg model))


allDeviceClasses : List ( String, DeviceClass )
allDeviceClasses =
    [ ( "Phone", Phone ), ( "Tablet", Tablet ), ( "Desktop", Desktop ), ( "BigDesktop", BigDesktop ) ]


valuePropositionIcons : List String
valuePropositionIcons =
    [ "/icons/delivery.svg", "/icons/checkmark.svg", "/icons/purchase.svg", "/icons/sprout.svg" ]


valuePropositionTitles : List String
valuePropositionTitles =
    [ "Next day as standard", "High quality stuff", "Unbeatable prices", "Recycled packaging" ]



-- SUITE


suite : Test
suite =
    describe "Pages.Home"
        [ initTests
        , mobileMenuTests
        , searchTests
        , headerTests
        , valuePropositionTests
        ]


initTests : Test
initTests =
    test "init starts with everything closed and an empty search" <|
        \_ ->
            initialModel
                |> Expect.equal
                    { headerMenuIsOpened = False
                    , searchMenuOpened = False
                    , searchMenuText = ""
                    }


mobileMenuTests : Test
mobileMenuTests =
    describe "mobile menu"
        [ test "is not rendered initially" <|
            \_ ->
                render Phone initialModel
                    |> Query.findAll [ ariaLabel "Main menu" ]
                    |> Query.count (Expect.equal 0)
        , test "clicking 'Open Menu' opens it" <|
            \_ ->
                clickAndUpdate Phone "Open Menu" initialModel
                    |> Result.map .headerMenuIsOpened
                    |> Expect.equal (Ok True)
        , test "opened menu renders as a dialog with all categories" <|
            \_ ->
                render Phone { initialModel | headerMenuIsOpened = True }
                    |> Query.find [ ariaLabel "Main menu" ]
                    |> Query.has
                        [ attribute (Attr.attribute "role" "dialog")
                        , text "Books"
                        , text "Electronics"
                        , text "Cutlery"
                        , text "Furnitures"
                        , text "Tools"
                        , text "Tumblrs"
                        ]
        , test "clicking 'Close menu' closes it again" <|
            \_ ->
                clickAndUpdate Phone "Open Menu" initialModel
                    |> Result.andThen (clickAndUpdate Phone "Close menu")
                    |> Result.map .headerMenuIsOpened
                    |> Expect.equal (Ok False)
        , test "'Open Menu' reflects state in aria-expanded" <|
            \_ ->
                render Phone { initialModel | headerMenuIsOpened = True }
                    |> Query.find [ ariaLabel "Open Menu" ]
                    |> Query.has [ ariaExpanded True ]
        , test "is never rendered on larger screens, even when opened" <|
            \_ ->
                { initialModel | headerMenuIsOpened = True }
                    |> Expect.all
                        (List.map
                            (\class ->
                                render class
                                    >> Query.findAll [ ariaLabel "Main menu" ]
                                    >> Query.count (Expect.equal 0)
                            )
                            [ Tablet, Desktop, BigDesktop ]
                        )
        ]


searchTests : Test
searchTests =
    describe "search button"
        (allDeviceClasses
            |> List.map
                (\( name, class ) ->
                    describe name
                        [ test "toggles searchMenuOpened" <|
                            \_ ->
                                clickAndUpdate class "Search" initialModel
                                    |> Result.map .searchMenuOpened
                                    |> Expect.equal (Ok True)
                        , test "is hidden while search is open" <|
                            \_ ->
                                render class { initialModel | searchMenuOpened = True }
                                    |> Query.findAll [ ariaLabel "Search" ]
                                    |> Query.count (Expect.equal 0)
                        , test "reports aria-expanded false while closed" <|
                            \_ ->
                                render class initialModel
                                    |> Query.find [ ariaLabel "Search" ]
                                    |> Query.has [ ariaExpanded False ]
                        , test "shows no search input while closed" <|
                            \_ ->
                                render class initialModel
                                    |> Query.findAll [ tag "input" ]
                                    |> Query.count (Expect.equal 0)
                        , test "clicking it shows a labelled search input" <|
                            \_ ->
                                clickAndUpdate class "Search" initialModel
                                    |> Result.map
                                        (render class
                                            >> Query.find [ tag "input" ]
                                            >> Query.has [ ariaLabel "Search items" ]
                                        )
                                    |> expectOk
                        , test "has the id that closing search moves focus to" <|
                            \_ ->
                                render class initialModel
                                    |> Query.find [ ariaLabel "Search" ]
                                    |> Query.has [ attribute (Attr.id "search-button") ]
                        , test "comes back after closing search" <|
                            \_ ->
                                clickAndUpdate class "Search" initialModel
                                    |> Result.andThen (clickAndUpdate class "Close search")
                                    |> Result.map
                                        (render class
                                            >> Query.findAll [ ariaLabel "Search" ]
                                            >> Query.count (Expect.equal 1)
                                        )
                                    |> expectOk
                        , test "shows no close button while closed" <|
                            \_ ->
                                render class initialModel
                                    |> Query.findAll [ ariaLabel "Close search" ]
                                    |> Query.count (Expect.equal 0)
                        , test "the close button hides the input" <|
                            \_ ->
                                clickAndUpdate class "Search" initialModel
                                    |> Result.andThen (clickAndUpdate class "Close search")
                                    |> Result.map
                                        (\model ->
                                            Expect.all
                                                [ \m -> Expect.equal False m.searchMenuOpened
                                                , render class
                                                    >> Query.findAll [ tag "input" ]
                                                    >> Query.count (Expect.equal 0)
                                                ]
                                                model
                                        )
                                    |> expectOk
                        , test "pressing Escape closes search" <|
                            \_ ->
                                let
                                    openModel =
                                        { initialModel | searchMenuOpened = True }
                                in
                                render class openModel
                                    |> Query.find [ attribute (Attr.attribute "role" "search") ]
                                    |> Event.simulate (keydown "Escape")
                                    |> Event.toResult
                                    |> Result.map (\msg -> (Tuple.first (Home.update msg openModel)).searchMenuOpened)
                                    |> Expect.equal (Ok False)
                        , test "other keys do not close search" <|
                            \_ ->
                                render class { initialModel | searchMenuOpened = True }
                                    |> Query.find [ attribute (Attr.attribute "role" "search") ]
                                    |> Event.simulate (keydown "a")
                                    |> Event.toResult
                                    |> Expect.err
                        , test "typing in the input updates searchMenuText" <|
                            \_ ->
                                let
                                    openModel =
                                        { initialModel | searchMenuOpened = True }
                                in
                                render class openModel
                                    |> Query.find [ tag "input" ]
                                    |> Event.simulate (Event.input "lamp")
                                    |> Event.toResult
                                    |> Result.map (\msg -> (Tuple.first (Home.update msg openModel)).searchMenuText)
                                    |> Expect.equal (Ok "lamp")
                        , test "the input shows the current searchMenuText" <|
                            \_ ->
                                render class { initialModel | searchMenuOpened = True, searchMenuText = "lamp" }
                                    |> Query.find [ tag "input" ]
                                    |> Query.has [ attribute (Attr.value "lamp") ]
                        ]
                )
        )


keydown : String -> ( String, Encode.Value )
keydown key =
    Event.custom "keydown" (Encode.object [ ( "key", Encode.string key ) ])


expectOk : Result String Expect.Expectation -> Expect.Expectation
expectOk result =
    case result of
        Ok expectation ->
            expectation

        Err error ->
            Expect.fail error


headerTests : Test
headerTests =
    describe "header"
        [ test "Phone shows the menu button but no cart/account" <|
            \_ ->
                render Phone initialModel
                    |> Expect.all
                        [ Query.findAll [ ariaLabel "Open Menu" ] >> Query.count (Expect.equal 1)
                        , Query.findAll [ ariaLabel "Cart" ] >> Query.count (Expect.equal 0)
                        , Query.findAll [ ariaLabel "Account" ] >> Query.count (Expect.equal 0)
                        ]
        , test "Desktop shows cart, account and the categories navigation" <|
            \_ ->
                render Desktop initialModel
                    |> Expect.all
                        [ Query.findAll [ ariaLabel "Open Menu" ] >> Query.count (Expect.equal 0)
                        , Query.findAll [ ariaLabel "Cart" ] >> Query.count (Expect.equal 1)
                        , Query.findAll [ ariaLabel "Account" ] >> Query.count (Expect.equal 1)
                        , Query.find [ ariaLabel "Categories" ]
                            >> Query.has [ attribute (Attr.attribute "role" "navigation"), text "Books", text "Tumblrs" ]
                        ]
        , describe "Desktop cart button"
            [ test "does not toggle the search menu" <|
                \_ ->
                    render Desktop initialModel
                        |> Query.find [ ariaLabel "Cart" ]
                        |> Event.simulate Event.click
                        |> Event.toResult
                        |> Expect.err
            , test "has no aria-expanded, since it opens nothing" <|
                \_ ->
                    render Desktop { initialModel | searchMenuOpened = True }
                        |> Query.find [ ariaLabel "Cart" ]
                        |> Query.hasNot [ ariaExpanded True ]
            ]
        ]


valuePropositionTests : Test
valuePropositionTests =
    describe "value propositions"
        (allDeviceClasses
            |> List.map
                (\( name, class ) ->
                    describe name
                        [ test "has the section title as an h2" <|
                            \_ ->
                                render class initialModel
                                    |> Query.find [ tag "h2" ]
                                    |> Query.has [ text "What makes our brand" ]
                        , test "renders four cards with h3 titles" <|
                            \_ ->
                                render class initialModel
                                    |> Query.findAll [ tag "h3" ]
                                    |> Query.count (Expect.equal 4)
                        , test "renders every card title" <|
                            \_ ->
                                render class initialModel
                                    |> Query.has (List.map text valuePropositionTitles)
                        , test "uses absolute icon paths" <|
                            \_ ->
                                render class initialModel
                                    |> Expect.all
                                        (List.map
                                            (\src ->
                                                Query.findAll [ tag "img", attribute (Attr.src src) ]
                                                    >> Query.count (Expect.equal 1)
                                            )
                                            valuePropositionIcons
                                        )
                        ]
                )
        )
