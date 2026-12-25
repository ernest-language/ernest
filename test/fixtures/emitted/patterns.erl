-module(ern@patterns).

-dialyzer(no_return).

-export(['$3'/0, '$spawned'/2]).

%% Patterns.main
'$3'() ->
    ern@io:'$8'('$4'(-1)),
    ern@io:'$8'('$4'(0)),
    ern@io:'$8'('$4'(7)),
    ern@io:'$8'('$5'({'Some', {'Snapshot', <<"a">>, 2}})),
    ern@io:'$8'('$5'('None')),
    ern@io:'$8'(erlang:integer_to_binary('$7'(3))),
    ern@io:'$8'(erlang:integer_to_binary(erlang:length('$9'([1,
                                                             2,
                                                             3])))),
    ern@io:'$8'(erlang:integer_to_binary('$8'({'Square',
                                               4}))).

%% Patterns.sign
'$4'(Number_1) ->
    case Number_1 of
        -1 -> <<"minus one">>;
        0 -> <<"zero">>;
        _ -> <<"other">>
    end.

%% Patterns.describe
'$5'(Found_2) ->
    case Found_2 of
        {'Some', Snapshot_4 = {'Snapshot', Directory_3, _}} ->
            Count_5 = '$6'(Snapshot_4),
            <<Directory_3/binary, " ",
              (erlang:integer_to_binary(Count_5))/binary>>;
        'None' -> <<"nothing">>
    end.

%% Patterns.seen
'$6'({'Snapshot', _, Count_6}) -> Count_6.

%% Patterns.negate
'$7'(Number_7) -> -Number_7.

%% Patterns.side
'$8'(Shape_8) ->
    case Shape_8 of
        {'Circle', Size_10} -> '$8.body1'(Size_10);
        {'Square', Size_11} -> '$8.body1'(Size_11);
        'Dot' -> 0
    end.

%% Patterns.whole
'$9'(List_12) ->
    case List_12 of
        All_15 = [First_13 | Rest_14] -> All_15;
        [] -> []
    end.

'$spawned'('$3', []) -> '$3'().

%% a body alternatives share in Patterns.side
'$8.body1'(Size_9) -> Size_9.
