%% Report §2.3 and §2.5 generated against: texts derived at random from the
%% lexical rules of the two sections' blocks, read from the report as it
%% states them, each a literal, an identifier or a type name, so that the
%% lexer is held to the blocks rather than to the texts someone thought to
%% write. Each text is lexed alone and is one token of its rule's kind, but
%% where §2.5's prose refuses it: an escape that names no Unicode scalar, or
%% a float that rounds beyond the largest finite one. The texts together
%% take every alternative of every rule, every optional part taken and
%% left, and every repetition run no times, once and more.
%%
%% What the blocks leave to the prose is drawn here: `character` and
%% `rawchar` (§2.5), less what §2.1 refuses wherever it stands, neither a
%% quote that opened a string around it, and an `ident` is never a reserved
%% word (§2.3, §2.4). A hole's `Expr` is no lexical rule: rules/0 gives the
%% expressions derived for it, and the tokens of each hole are held to
%% those its text has outside a string.
%%
%% The seed is drawn afresh each run and named in a failure, and ERN_SEED
%% runs one again.
-module(ern_lexical_tests).

-include_lib("eunit/include/eunit.hrl").

-define(LANGUAGE, "../report/language.md").

%% The texts derived from each rule the test starts from.
-define(TEXTS, 1000).

%% The rules a text is derived from, and the kind of token each is lexed
%% to.
-define(STARTS, [{int, int}, {float, float}, {char, char}, {string, string}, {bool, bool},
                 {interpolation, interpolation}, {ident, ident}, {typename, typename}]).

%%
%% The test
%%

%% report §2.3, §2.5: every text the lexical blocks derive lexes to one
%% token of its rule's kind, but one the prose refuses, which the lexer
%% refuses, a hole's tokens are those of its text outside a string, and the
%% texts reach every choice of every rule
derived_tokens_test_() ->
    {timeout, 120, fun derived_tokens/0}.

derived_tokens() ->
    Seed = case os:getenv("ERN_SEED") of
               false -> erlang:phash2({erlang:monotonic_time(), self()});
               Given -> list_to_integer(Given)
           end,
    rand:seed(exsss, Seed),
    Rules = rules(),
    Reserved = ern_grammar:reserved(),
    {Texts, Taken} = lists:foldl(fun({Start, Kind}, {Acc, Coverage}) ->
                                     {Text, IsRefused, Covered} =
                                         derived(Start, Rules, Reserved, Coverage),
                                     {[{Start, Kind, Text, IsRefused} | Acc], Covered}
                                 end,
                                 {[], #{}},
                                 [Start || Start <- ?STARTS, _ <- lists:seq(1, ?TEXTS)]),
    Failures = [#{seed => Seed, rule => Start, text => Text, outcome => Outcome}
                || {Start, Kind, Text, IsRefused} <- lists:reverse(Texts),
                   Outcome <- [ern_lexer:tokenize(Text)],
                   not lexed_as(Kind, Text, IsRefused, Outcome)],
    ?assertEqual([], lists:sublist(Failures, 1)),
    Reached = [Start || {Start, _} <- ?STARTS] ++ reached(?STARTS, Rules),
    ?assertEqual([], [Choice || Choice <- choices(Rules, Reached),
                                not is_map_key(Choice, Taken)]).

%% Whether a text derived from a rule of Kind lexed as the prose says: one
%% token of Kind where nothing in it is refused, and an error where it is.
lexed_as(Kind, Text, false, {ok, [Token, {eof, _}]}) ->
    element(1, Token) =:= Kind andalso holes_as_outside(Token, Text);
lexed_as(_Kind, _Text, IsRefused, Outcome) ->
    IsRefused andalso element(1, Outcome) =:= error.

%% Report §2.5: whether each hole of an interpolation of the text Text, one
%% line, holds the tokens that the hole's text has outside a string, before
%% its `}`, and so in a hole of a hole.
holes_as_outside({interpolation, _, Parts, _}, Text) ->
    lists:all(fun({hole, {1, Column, {1, EndColumn}, _}, Tokens}) ->
                      Held = lists:sublist(Text, Column + 2, EndColumn - Column - 3),
                      {ok, Outside} = ern_lexer:tokenize(Held),
                      {'}', _} = lists:last(Tokens),
                      Inside = lists:droplast(Tokens),
                      bare(Inside) =:= bare(lists:droplast(Outside))
                          andalso lists:all(fun(Token) -> holes_as_outside(Token, Text) end,
                                            Inside);
                 (_) ->
                      true
              end, Parts);
holes_as_outside(_Token, _Text) ->
    true.

%% Tokens without their positions and the quotes open around them, those
%% of a hole among them.
bare(Tokens) ->
    [case Token of
         {interpolation, _, Parts, _} ->
             {interpolation, [case Part of
                                  {hole, _, Held} -> {hole, bare(Held)};
                                  _ -> Part
                              end || Part <- Parts]};
         {Kind, _, Value, _} ->
             {Kind, Value};
         _ ->
             setelement(2, Token, none)
     end || Token <- Tokens].

%% Report §2.5: an escape that names a surrogate or a value above U+10FFFF
%% is an error, and so is a float literal whose value rounds beyond the
%% largest finite `Float`, which the host's own reading of the digits
%% refuses as it does; one in a hole refuses the text around it.
is_refused(float, Text) ->
    Digits = [Char || Char <- Text, Char =/= $_],
    Read = case lists:member($., Digits) of
               true -> Digits;
               false -> string:replace(string:replace(Digits, "e", ".0e"), "E", ".0E")
           end,
    try list_to_float(lists:flatten(Read)) of
        _ -> false
    catch
        error:badarg -> true
    end;
is_refused(escape, "\\u{" ++ Rest) ->
    {Hex, "}"} = lists:splitwith(fun(Char) -> Char =/= $} end, Rest),
    Value = list_to_integer(Hex, 16),
    Value >= 16#D800 andalso Value =< 16#DFFF orelse Value > 16#10FFFF;
is_refused(escape, _) ->
    false.

%%
%% The rules
%%

%% The rules of §2.3's block and §2.5's first, each its name and its
%% expression, the blocks recorded as blocks this test checks, which
%% tools/documents.ern's listing reads (ern_helpers:record_checked/3). The
%% `Expr` that §2.5's hole names is §5's and no lexical rule. The rules
%% given for it take from §5 what a hole's end could be lost in: each
%% literal, brackets, and a block, whose braces close none of the hole's.
rules() ->
    [{Identifiers, First} | _] = ern_grammar:blocks("### 2.3 Identifiers", "### 2.4"),
    [{Literals, Second} | _] = ern_grammar:blocks("### 2.5 Literals", "### 2.6"),
    ok = ern_helpers:record_checked(?MODULE, ?LANGUAGE, [Identifiers, Literals]),
    Expr = "Expr = Operand { ' ' Operator ' ' Operand } ."
           "Operand = Name | int | float | char | string | bool | interpolation | '-' Operand"
           "        | Call | List | Block ."
           "Operator = '+' | '/' | '<>' | '::' | '==' | '<' | '>' ."
           "Name = { typename '.' } ident { '.' ident } ."
           "Call = Name '(' [ Expr { ', ' Expr } ] ')' ."
           "List = '[' [ Expr ] ']' ."
           "Block = '{ let ' ident ' = ' Expr '; ' Expr ' }' .",
    maps:from_list(ern_grammar:ebnf(First ++ Second ++ Expr,
                                    fun(Name) -> {nonterminal, list_to_atom(Name)} end)).

%%
%% The derivation
%%

%% How deep an expression is derived in another, past which an operand is a
%% name or a literal, so that a text ends.
-define(DEPTH, 3).

%% A text derived from Start, whether something in it is refused, and the
%% choices taken added to Coverage: each {Rule, Expression, Branch}, the
%% branch an alternative's number, an optional part's `taken` or `left`, or
%% a repetition's `none`, `once` or `more`; beside them `refused`, where
%% the text being derived holds what the prose refuses. The context's
%% `opened` is the quotes that opened the strings around the text being
%% derived, and `depth` how much deeper an expression may stand.
derived(Start, Rules, Reserved, Coverage) ->
    Context = #{rules => Rules, reserved => Reserved, opened => [], depth => ?DEPTH},
    {Text, Covered} = derive({nonterminal, Start}, Start, Context, Coverage),
    {lists:flatten(Text), is_map_key(refused, Covered), maps:remove(refused, Covered)}.

derive({terminal, Text}, _, _, Coverage) ->
    {Text, Coverage};
derive({range, From, To}, _, _, Coverage) ->
    {[From + rand:uniform(To - From + 1) - 1], Coverage};
derive({nonterminal, character}, char, #{opened := Opened}, Coverage) ->
    %% report §2.5: a space and a tab are no character after a `$`
    {[drawn([$\\, $\n, $\r, $\s, $\t | Opened])], Coverage};
derive({nonterminal, character}, _, #{opened := Opened}, Coverage) ->
    {[drawn([$\\, $\n, $\r | Opened])], Coverage};
derive({sequence, [{terminal, [Quote]} | _] = Items}, Rule, #{opened := Opened} = Context,
       Coverage)
  when Quote =:= $"; Quote =:= $' ->
    derive_each(Items, Rule, Context#{opened := [Quote | Opened]}, Coverage);
derive({nonterminal, rawchar}, _, #{opened := []}, Coverage) ->
    {[drawn([$`])], Coverage};
derive({nonterminal, rawchar}, _, #{opened := Opened}, Coverage) ->
    %% report §2.5: in a hole, on the line of the string around it
    {[drawn([$`, $\n, $\r | Opened])], Coverage};
derive({nonterminal, Name}, _, #{rules := Rules} = Context, Coverage)
  when Name =:= float; Name =:= escape ->
    {Text, Covered} = derive(maps:get(Name, Rules), Name, Context, Coverage),
    case is_refused(Name, lists:flatten(Text)) of
        true -> {Text, Covered#{refused => true}};
        false -> {Text, Covered}
    end;
derive({nonterminal, 'Expr'}, _, #{rules := Rules, depth := Depth} = Context, Coverage) ->
    derive(maps:get('Expr', Rules), 'Expr', Context#{depth := Depth - 1}, Coverage);
derive({nonterminal, ident} = Ident, _, #{rules := Rules, reserved := Reserved} = Context,
       Coverage) ->
    {Text, Covered} = derive(maps:get(ident, Rules), ident, Context, Coverage),
    case lists:member(lists:flatten(Text), Reserved) of
        true -> derive(Ident, ident, Context, Covered);
        false -> {Text, Covered}
    end;
derive({nonterminal, Name}, _, #{rules := Rules} = Context, Coverage) ->
    derive(maps:get(Name, Rules), Name, Context, Coverage);
derive({sequence, Items}, Rule, Context, Coverage) ->
    derive_each(Items, Rule, Context, Coverage);
derive({alternatives, Branches} = Expression, Rule, Context, Coverage) ->
    Open = [{Number, Branch} || {Number, Branch} <- lists:enumerate(Branches),
                                is_open(Branch, Context)],
    {Taken, Drawn} = lists:nth(rand:uniform(length(Open)), Open),
    derive(Drawn, Rule, Context, Coverage#{{Rule, Expression, Taken} => true});
derive({optional, Inner} = Expression, Rule, Context, Coverage) ->
    case rand:uniform(2) of
        1 -> derive(Inner, Rule, Context, Coverage#{{Rule, Expression, taken} => true});
        2 -> {[], Coverage#{{Rule, Expression, left} => true}}
    end;
derive({repetition, Inner} = Expression, Rule, Context, Coverage) ->
    Count = repeated(0),
    Branch = case Count of 0 -> none; 1 -> once; _ -> more end,
    lists:mapfoldl(fun(_, Acc) -> derive(Inner, Rule, Context, Acc) end,
                   Coverage#{{Rule, Expression, Branch} => true}, lists:seq(1, Count)).

derive_each(Items, Rule, Context, Coverage) ->
    lists:mapfoldl(fun(Item, Acc) -> derive(Item, Rule, Context, Acc) end, Coverage, Items).

%% Whether an alternative may stand where Context says. Report §2.5: none
%% that opens with a quote that a string around it opened with, so that
%% between both quotes only a raw string is a string, and there is no
%% interpolation.
is_open({sequence, [{terminal, [Quote]} | _]}, #{opened := Opened}) ->
    not lists:member(Quote, Opened);
is_open({nonterminal, interpolation}, #{opened := Opened, depth := Depth}) ->
    length(Opened) < 2 andalso Depth > 0;
is_open({nonterminal, Name}, #{depth := Depth})
  when Name =:= 'Call'; Name =:= 'List'; Name =:= 'Block' ->
    Depth > 0;
is_open(_, _) ->
    true.

%% How many times a repetition runs: once more at even odds, so that a
%% text stays short.
repeated(Count) ->
    case rand:uniform(2) of
        1 -> Count;
        2 -> repeated(Count + 1)
    end.

%% A code point but those of Excluded and those §2.1 refuses wherever they
%% stand: half of them ASCII, a quarter of the Basic Multilingual Plane and
%% a quarter above it.
drawn(Excluded) ->
    Char = case rand:uniform(4) of
               1 -> rand:uniform(16#7F) - 1;
               2 -> rand:uniform(16#7F) - 1;
               3 -> rand:uniform(16#10000) - 1;
               4 -> 16#10000 + rand:uniform(16#100000) - 1
           end,
    case lists:member(Char, Excluded) orelse is_refused_anywhere(Char)
        orelse Char >= 16#D800 andalso Char =< 16#DFFF of
        true -> drawn(Excluded);
        false -> Char
    end.

%% Report §2.1: a control character but the whitespace, a bidirectional
%% control, and a line or a paragraph separator.
is_refused_anywhere(Char) ->
    Char < 16#20 andalso not lists:member(Char, [$\t, $\n, $\r])
        orelse Char >= 16#7F andalso Char =< 16#9F
        orelse lists:member(Char, [16#061C, 16#200E, 16#200F, 16#2028, 16#2029])
        orelse Char >= 16#202A andalso Char =< 16#202E
        orelse Char >= 16#2066 andalso Char =< 16#2069.

%%
%% The choices
%%

%% The rules the starts reach through the nonterminals they name, the
%% starts left out.
reached(Starts, Rules) ->
    Names = ern_grammar:fix(fun(Names) ->
                                lists:usort(Names ++ [Name || Each <- Names,
                                                             Name <- named(maps:get(Each, Rules,
                                                                                    none))])
                            end,
                            [Start || {Start, _} <- Starts]),
    Names -- [Start || {Start, _} <- Starts].

named(none) -> [];
named({nonterminal, Name}) -> [Name];
named({Kind, Items}) when Kind =:= sequence; Kind =:= alternatives ->
    lists:append([named(Item) || Item <- Items]);
named({Kind, Inner}) when Kind =:= optional; Kind =:= repetition -> named(Inner);
named(_) -> [].

%% Every choice of the rules Names, as derive/4 notes one taken.
choices(Rules, Names) ->
    lists:usort([Choice || Name <- Names, is_map_key(Name, Rules),
                           Choice <- choices_of(maps:get(Name, Rules), Name)]).

choices_of({alternatives, Branches} = Expression, Rule) ->
    [{Rule, Expression, Branch} || Branch <- lists:seq(1, length(Branches))]
        ++ lists:append([choices_of(Branch, Rule) || Branch <- Branches]);
choices_of({sequence, Items}, Rule) ->
    lists:append([choices_of(Item, Rule) || Item <- Items]);
choices_of({optional, Inner} = Expression, Rule) ->
    [{Rule, Expression, taken}, {Rule, Expression, left} | choices_of(Inner, Rule)];
choices_of({repetition, Inner} = Expression, Rule) ->
    [{Rule, Expression, Branch} || Branch <- [none, once, more]] ++ choices_of(Inner, Rule);
choices_of(_, _) ->
    [].
