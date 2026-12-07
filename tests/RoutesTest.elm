module RoutesTest exposing (suite)

import Expect
import Routes exposing (Route(..))
import Test exposing (Test, describe, test)
import Url


matchPath : String -> Maybe Route
matchPath path =
    Url.fromString ("http://localhost" ++ path)
        |> Maybe.andThen Routes.match


suite : Test
suite =
    describe "Routes"
        [ describe "match"
            [ test "/ is Home" <|
                \_ -> matchPath "/" |> Expect.equal (Just Home)
            , test "/login is Login" <|
                \_ -> matchPath "/login" |> Expect.equal (Just Login)
            , test "unknown path is Nothing" <|
                \_ -> matchPath "/does-not-exist" |> Expect.equal Nothing
            , test "nested unknown path is Nothing" <|
                \_ -> matchPath "/login/extra" |> Expect.equal Nothing
            ]
        , describe "routeToUrl"
            [ test "round-trips every route through match" <|
                \_ ->
                    [ Home, Login ]
                        |> List.map (Routes.routeToUrl >> matchPath)
                        |> Expect.equal [ Just Home, Just Login ]
            ]
        ]
