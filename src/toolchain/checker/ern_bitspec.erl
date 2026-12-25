%% Report §5.11: the specifiers of a bitstring segment, read into one map
%% with their defaults, for the checker, which types a segment by it, and
%% the emitter, which builds and matches the segment by it.
-module(ern_bitspec).

-export([spec/1]).

-include_lib("parser/include/ern_ast.hrl").

%% Report §5.11: the specifiers of a segment as one map, kind, size (none,
%% {const, Count}, or {expr, Expr}, Count counted in units), unit, endian
%% and sign, with the defaults, or the error of a conflict, a sign or byte
%% order the kind does not take, or an impossible width, with its error
%% code (§11.5). The unit is what a size counts, 8 bits for `bytes` and 1
%% otherwise; no specifier sets it.
-spec spec([term()]) -> {ok, map()} | {error, ern_error_code:code(), string()}.
spec(Specs) ->
    try
        Spec = lists:foldl(fun spec_fold/2, #{}, Specs),
        Kind = maps:get(kind, Spec, int),
        Unit = case Kind of bytes -> 8; _ -> 1 end,
        Size = case maps:get(size, Spec, none) of
                   none when Kind =:= int -> {const, 8};
                   none when Kind =:= float -> {const, 64};
                   Given -> Given
               end,
        Kind =:= int orelse not is_map_key(sign, Spec)
            orelse throw({'misplaced-specifier',
                          "`" ++ atom_to_list(maps:get(sign, Spec)) ++ "` applies to an `int`"
                          " segment only, not a `" ++ atom_to_list(Kind) ++ "` one"}),
        not lists:member(Kind, [bytes, utf8]) orelse not is_map_key(endian, Spec)
            orelse throw({'misplaced-specifier',
                          "`" ++ atom_to_list(maps:get(endian, Spec)) ++ "` applies to an `int`,"
                          " `float`, `utf16` or `utf32` segment, not a `" ++ atom_to_list(Kind)
                          ++ "` one"}),
        not lists:member(Kind, [utf8, utf16, utf32]) orelse not is_map_key(size, Spec)
            orelse throw({'misplaced-specifier', "a utf segment has no size"}),
        %% a float's unit is a bit
        Kind =/= float orelse lists:member(Size, [{const, 16}, {const, 32}, {const, 64}])
            orelse element(1, Size) =:= expr
            orelse throw({'float-segment-size', "a float segment is 16, 32, or 64 bits"}),
        {ok, Spec#{kind => Kind, size => Size, unit => Unit,
                   endian => maps:get(endian, Spec, big), sign => maps:get(sign, Spec, unsigned)}}
    catch
        throw:{ErrorCode, Message} -> {error, ErrorCode, Message}
    end.

spec_fold({size, #e_literal{kind = int, value = Count}}, Spec) -> once(size, {const, Count}, Spec);
spec_fold({size, Expr}, Spec) -> once(size, {expr, Expr}, Spec);
spec_fold(Kind, Spec) when Kind =:= int; Kind =:= float; Kind =:= bytes; Kind =:= utf8;
                           Kind =:= utf16; Kind =:= utf32 ->
    once(kind, Kind, Spec);
spec_fold(Endian, Spec) when Endian =:= big; Endian =:= little -> once(endian, Endian, Spec);
spec_fold(Sign, Spec) when Sign =:= signed; Sign =:= unsigned -> once(sign, Sign, Spec).

once(Key, Value, Spec) ->
    case Spec of
        #{Key := Other} ->
            throw({'conflicting-specifiers',
                   "conflicting bitstring specifiers " ++ spec_text(Key, Other) ++ " and "
                   ++ spec_text(Key, Value)});
        _ ->
            Spec#{Key => Value}
    end.

spec_text(size, {const, Count}) -> "`size(" ++ integer_to_list(Count) ++ ")`";
spec_text(size, _) -> "`size(...)`";
spec_text(_, Value) -> "`" ++ atom_to_list(Value) ++ "`".
