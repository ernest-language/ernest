%% The lexer: each token of report §2, its spellings and the errors it
%% refuses a text with, each at its line and column.
-module(ern_lexer_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").

%% Token list without positions, without the quotes open around a string
%% or a character, and without the trailing eof.
tokens(Text) ->
    {ok, Tokens} = ern_lexer:tokenize(Text),
    [without_position(Token) || Token <- Tokens, element(1, Token) =/= eof].

without_position({Kind, _Position, DocLines}) when Kind =:= doc; Kind =:= module_doc ->
    {Kind, ern_lexer:doc_text(DocLines)};
without_position({Kind, _Position, Value, _Opened}) -> {Kind, Value};
without_position({Kind, _Position, Value}) -> {Kind, Value};
without_position({Symbol, _Position}) -> Symbol.

%% Where the lexer refuses a text, and what it says.
refusal(Text) ->
    {error, #diagnostic{span = {Line, Column, _}, message = Message}} = ern_lexer:tokenize(Text),
    {Line, Column, Message}.

%% report §2.1: a control character but tab, line feed and carriage return
%% is an error wherever it stands, a doc block and a comment among them. A
%% regression test: a doc block carried one to every terminal that showed
%% it, and a string and a comment were taken as they were. Report §11.5:
%% the help line writes its escape
control_character_test() ->
    Refused = "control character U+001B",
    ?assertEqual({1, 7, Refused}, refusal("/// a \e[2J doc\nlet x = 1\n")),
    ?assertEqual({2, 6, Refused}, refusal("\n// a \e comment\n")),
    ?assertEqual({1, 11, Refused}, refusal("let s = \"a\eb\"")),
    ?assertMatch({error, #diagnostic{help = "a string or a character literal writes it `\\u{1B}`"}},
                 ern_lexer:tokenize("let s = \"a\eb\"")),
    ?assertEqual({1, 10, "control character U+009B"}, refusal("let s = \"\x{9B}\"")),
    ?assertMatch([_ | _], tokens("let s = \"tab\there\"\r\n")).

%% report §2.1, §11.5: each of the fourteen characters §2.1 refuses beside
%% the control characters is refused at its column in every place the test
%% puts it, the six kinds of text and the space between two tokens, and
%% the help names its escape; the first of two refused characters is the
%% one reported, and U+200D and U+00E9 are lexed as text
bidirectional_refused_test() ->
    Fourteen = [16#061C, 16#200E, 16#200F, 16#202A, 16#202B, 16#202C, 16#202D, 16#202E,
                16#2066, 16#2067, 16#2068, 16#2069, 16#2028, 16#2029],
    Places = [{"// a ", " comment\n", 6}, {"/* a ", " */\n", 6}, {"/// a ", " doc\n", 7},
              {"let s = \"a", "b\"\n", 11}, {"let c = '", "'\n", 10},
              {"let r = `a", "b`\n", 11}, {"let x =", "1\n", 8}],
    lists:foreach(fun(Char) ->
                      Kind = case Char of
                                 16#2028 -> "line separator";
                                 16#2029 -> "paragraph separator";
                                 _ -> "bidirectional control"
                             end,
                      Message = lists:flatten(io_lib:format("~ts U+~4.16.0B", [Kind, Char])),
                      [?assertEqual({Char, {2, Column, Message}},
                                    {Char, refusal(["\n", Before, Char, After])})
                       || {Before, After, Column} <- Places]
                  end, Fourteen),
    Refused = fun(Text) ->
                  {error, #diagnostic{span = {Line, Column, _}, message = Message, help = Help}} =
                      ern_lexer:tokenize(Text),
                  {Line, Column, Message, Help}
              end,
    ?assertEqual({1, 11, "bidirectional control U+202E",
                  "a string or a character literal writes it `\\u{202E}`"},
                 Refused([<<"let s = \"a">>, 16#202E, <<"b\"">>])),
    ?assertEqual({1, 6, "line separator U+2028",
                  "a string or a character literal writes it `\\u{2028}`"},
                 Refused(["// a ", 16#2028, " comment"])),
    ?assertEqual({1, 10, "paragraph separator U+2029",
                  "a string or a character literal writes it `\\u{2029}`"},
                 Refused(["let c = '", 16#2029, "'"])),
    ?assertEqual({1, 8, "bidirectional control U+061C",
                  "a string or a character literal writes it `\\u{61C}`"},
                 Refused(["let x =", 16#061C, "1"])),
    %% the first of a control character and one of these is refused
    ?assertEqual({1, 4, "control character U+001B"}, refusal(["// \e ", 16#202E])),
    ?assertEqual({1, 4, "bidirectional control U+202E"}, refusal(["// ", 16#202E, " \e"])),
    ?assertMatch([{string, <<"a", 16#200D/utf8, 16#E9/utf8, "b">>}],
                 tokens(["// ", 16#200D, 16#E9, "\n\"a", 16#200D, 16#E9, "b\""])),
    ?assertMatch([{string, <<"a", 16#202E/utf8, "b">>}], tokens("\"a\\u{202E}b\"")).

%% report §2.4: the seventeen reserved words, `type`, `export`, `abstract`
%% and `foreign` among them, `true` and `false` tokens of their own
reserved_words_test() ->
    ?assertEqual([match, 'when', 'receive', 'after', 'or', as, 'if', then, 'else', fn, 'let',
                  type, export, abstract, foreign, {bool, true}, {bool, false}],
                 tokens("match when receive after or as if then else fn let type export"
                        " abstract foreign true false")).

%% report §2.4: the five words read by position, and `compare`, `negate`
%% and `show`, are identifiers, which the parser reads as Appendix A's
%% words where they stand
words_read_by_position_test() ->
    ?assertEqual([{ident, alias}, {ident, use}, {ident, derives}, {ident, needs},
                  {ident, receiving}, {ident, compare}, {ident, negate}, {ident, show}],
                 tokens("alias use derives needs receiving compare negate show")).

%% report §2.4, §2.5
literals_true_false_test() ->
    ?assertEqual([{bool, true}, {bool, false}], tokens("true false")).

%% report §2.3
identifiers_test() ->
    ?assertEqual([{ident, x}, {ident, foo_bar1}, {ident, '_x'}, '_', {ident, tryIt}],
                 tokens("x foo_bar1 _x _ tryIt")).

%% report §2.3
typenames_test() ->
    ?assertEqual([{typename, 'Int'}, {typename, 'Http_server'}, {typename, 'T1'}],
                 tokens("Int Http_server T1")).

%% report §2.3: a name is at most 255 characters long, and a longer one is
%% refused where it begins. A regression test: the lexer raised system_limit
%% from list_to_atom before
name_length_test() ->
    Long = lists:duplicate(255, $a),
    ?assertEqual([{ident, list_to_atom(Long)}], tokens(Long)),
    ?assertEqual({1, 3, "a name is at most 255 characters long"}, refusal("x " ++ Long ++ "a")),
    ?assertEqual({1, 1, "a name is at most 255 characters long"},
                 refusal(lists:duplicate(256, $A))).

%% report §2.3
qualified_name_test() ->
    ?assertEqual([{typename, 'Net'}, '.', {typename, 'Http'}, '.', {ident, parse}],
                 tokens("Net.Http.parse")),
    ?assertEqual([{typename, 'Int'}, '.', '+'], tokens("Int.+")).

%% report §2.5
integers_test() ->
    ?assertEqual([{int, 0}, {int, 42}, {int, 123456789012345678901234567890}],
                 tokens("0 42 123456789012345678901234567890")).

%% report §2.5: a float has a point or an exponent, `1e10` among them;
%% `1e` is still an integer an `e` follows
exponent_floats_test() ->
    ?assertEqual([{float, 1.0e10}, {float, 100.0}, {float, 2.0e-3}], tokens("1e10 1E+2 2e-3")),
    ?assertEqual({1, 2, "`e` cannot follow a number directly"}, refusal("1e")).

%% report §4.8: `!` is a symbol of its own, and `!=` stays one token
not_symbol_test() ->
    ?assertEqual(['!', {ident, ok}], tokens("!ok")),
    ?assertEqual([{ident, a}, '!=', {ident, b}], tokens("a != b")),
    ?assertEqual(['!', '(', {ident, a}, ')'], tokens("!(a)")).

%% report §2.5: hexadecimal, octal, and binary integers, the prefix lowercase
based_integers_test() ->
    ?assertEqual([{int, 16#10FFFF}, {int, 255}, {int, 8#644}, {int, 10}, {int, 0}],
                 tokens("0x10FFFF 0xfF 0o644 0b1010 0x0")),
    ?assertEqual({1, 5, "`2` is not a binary digit"}, refusal("0b102")),
    ?assertEqual({1, 1, "`0x` needs a hexadecimal digit"}, refusal("0x")),
    %% the article goes with the base: a regression test, which wrote "a octal"
    ?assertEqual({1, 1, "`0o` needs an octal digit"}, refusal("0o")),
    ?assertEqual({1, 4, "`8` is not an octal digit"}, refusal("0o78")),
    ?assertEqual({1, 1, "a base prefix is lowercase: `0x`"}, refusal("0XFF")).

%% report §2.5: nothing word-like directly after a number
number_then_word_test() ->
    ?assertEqual({1, 3, "`p` cannot follow a number directly"}, refusal("12px")),
    ?assertEqual({1, 4, "`x` cannot follow a number directly"}, refusal("1.5x")).

%% report §2.5: an `_` between two digits groups them; anywhere else in a
%% number it is an error
digit_separators_test() ->
    ?assertEqual([{int, 1000000}, {int, 16#FFFFFFFF}, {int, 2#10101010}, {int, 8#7_55},
                  {float, 3.141592}, {float, 1.0e10}],
                 tokens("1_000_000 0xFFFF_FFFF 0b1010_1010 0o7_55 3.141_592 1.0e1_0")),
    ?assertEqual({1, 2, "`_` must stand between two digits"}, refusal("1_")),
    ?assertEqual({1, 2, "`_` must stand between two digits"}, refusal("1__0")),
    ?assertEqual({1, 3, "`_` must stand between two digits"}, refusal("0x_FF")),
    ?assertEqual({1, 4, "`_` must stand between two digits"}, refusal("1.5_")),
    ?assertEqual([{int, 1000}, '..', {int, 2000}], tokens("1_000..2_000")).

%% report §2.5
floats_test() ->
    ?assertEqual([{float, 1.0}, {float, 3.25}, {float, 1.0e-9}, {float, 2.5e3},
                  {float, 1.0e9}],
                 tokens("1.0 3.25 1.0e-9 2.5E+3 1.0e9")).

%% report §2.5: a float literal beyond the largest finite Float is an error
%% at the literal, not a crash; one below the smallest is 0.0. A regression
%% test, written after the fix; it covers the lexer alone, not how `ern build` or
%% the shell shows the diagnostic.
float_literal_out_of_range_test() ->
    ?assertEqual({1, 5, "the float literal is beyond the largest finite Float"},
                 refusal("x = 1.0e400")),
    ?assertEqual({1, 1, "the float literal is beyond the largest finite Float"},
                 refusal("1.7976931348623159e308")),
    ?assertEqual([{float, 1.7976931348623157e308}], tokens("1.7976931348623157e308")),
    ?assertEqual([{float, 0.0}], tokens("1.0e-400")).

%% report §2.5, §2.6
int_then_dots_test() ->
    ?assertEqual([{int, 1}, '..', {int, 2}], tokens("1..2")),
    ?assertEqual([{int, 1}, '.', {ident, x}], tokens("1.x")).

%% report §2.5
negative_is_prefix_operator_test() ->
    ?assertEqual(['-', {int, 1}], tokens("-1")).

%% report §2.5
chars_test() ->
    ?assertEqual([{char, $a}, {char, $\n}, {char, $'}, {char, $\\}, {char, 16#1F600},
                  {char, $"}],
                 tokens("$a $\\n $\\' $\\\\ $\\u{1F600} $\"")),
    %% a quote needs no escape and takes one, and each character that is a
    %% symbol or begins a comment elsewhere is the character
    ?assertEqual([{char, $'}, {char, $"}, {char, $"}, {char, $`}, {char, $$}, {char, $_},
                  {char, $\t}, {char, $/}, {char, 16#E9}],
                 tokens("$' $\" $\\\" $` $$ $_ $\\t $/ $\x{e9}")),
    ?assertEqual(['(', {char, $)}, ')', {char, ${}, '}', {char, $a}, '<>', {string, <<"b">>}],
                 tokens("($)) ${} $a<>\"b\"")).

%% report §2.5: a space is the character of `$\s`, an escape of a character
%% literal alone
space_character_test() ->
    ?assertEqual([{ident, x}, '==', {char, $\s}, then], tokens("x == $\\s then")),
    ?assertEqual({1, 9, "`t` cannot follow a character literal directly"},
                 refusal("x == $\\sthen")),
    [?assertEqual({1, 2, "unknown escape `\\s`"}, refusal(Text)) || Text <- ["\"\\s\"", "'\\s'"]].

%% report §2.5
strings_test() ->
    ?assertEqual([{string, <<"hello, world">>}], tokens("\"hello, world\"")),
    ?assertEqual([{string, <<"a\nb\r\tc\"'\\">>}], tokens("\"a\\nb\\r\\tc\\\"'\\\\\"")),
    ?assertEqual([{string, <<"é"/utf8>>}], tokens("\"\\u{e9}\"")),
    ?assertEqual([{string, <<"ö"/utf8>>}], tokens(<<"\"ö\""/utf8>>)),
    ?assertEqual([{string, <<>>}], tokens("\"\"")).

%% report §2.5: a string is written between either quote, with the same
%% escapes and the same value, and the other quote stands in it as itself
strings_either_quote_test() ->
    ?assertEqual(tokens("\"foo\""), tokens("'foo'")),
    ?assertEqual([{string, <<>>}], tokens("''")),
    ?assertEqual([{string, <<"a">>}], tokens("'a'")),
    ?assertEqual([{string, <<"say \"hi\"">>}], tokens("'say \"hi\"'")),
    ?assertEqual([{string, <<"don't">>}], tokens("\"don't\"")),
    ?assertEqual([{string, <<"'">>}, {string, <<"'">>}], tokens("'\\'' \"\\'\"")),
    ?assertEqual([{string, <<"\"">>}, {string, <<"\"">>}], tokens("'\\\"' \"\\\"\"")),
    ?assertEqual([{string, <<"a\nb\r\tc\"'\\é"/utf8>>}],
                 tokens("'a\\nb\\r\\tc\\\"\\'\\\\\\u{e9}'")),
    %% neither a comment nor a character literal begins in one
    ?assertEqual([{string, <<"// $a">>}, {ident, x}], tokens("'// $a' x")).

%% report §2.6
symbols_max_munch_test() ->
    ?assertEqual(['#(', '<<', '>>', '<-', '->', '==', '!=', '<=', '>=', '&&', '||',
                  '|>', '<>', '::', '..'],
                 tokens("#( << >> <- -> == != <= >= && || |> <> :: ..")),
    ?assertEqual(['(', ')', '{', '}', '[', ']', ',', ';', ':', '=', '|', '.',
                  '+', '-', '*', '/', '%', '<', '>'],
                 tokens("( ) { } [ ] , ; : = | . + - * / % < >")),
    ?assertEqual([{ident, x}, '<-', {ident, y}], tokens("x<-y")),
    ?assertEqual([{ident, x}, '<', '-', {ident, y}], tokens("x< -y")),
    ?assertEqual([{ident, a}, '||', {ident, b}], tokens("a||b")),
    ?assertEqual([{ident, a}, '|', {ident, b}], tokens("a|b")).

%% report §2.2
line_comment_test() ->
    ?assertEqual([{ident, a}, {ident, b}], tokens("a // comment\nb")),
    ?assertEqual([{ident, a}], tokens("a // comment at eof")).

%% report §2.2
four_slashes_is_a_comment_test() ->
    %% a doc comment is `///` not followed by a fourth slash, so `////` is
    %% an ordinary comment, and it ends a doc block
    ?assertEqual([{ident, a}], tokens("//// ruler\na")),
    ?assertEqual([{doc, <<"one">>}, {ident, a}], tokens("/// one\n//// ruler\na")),
    ?assertEqual([{doc, <<"">>}, {ident, a}], tokens("///\na")).

%% report §2.2: one space after `///` is dropped, and a tab or a further space kept
doc_line_drops_one_space_test() ->
    ?assertEqual([{doc, <<"one">>}], tokens("/// one")),
    ?assertEqual([{doc, <<"    four">>}], tokens("///     four")),
    ?assertEqual([{doc, <<"\ttab">>}], tokens("///\ttab")),
    ?assertEqual([{doc, <<"x">>}], tokens("///x")),
    ?assertEqual([{doc, <<"a\n  b">>}], tokens("/// a\n///   b")).

%% report §2.2
block_comment_test() ->
    ?assertEqual([{ident, a}, {ident, b}], tokens("a /* x */ b")),
    ?assertEqual([{ident, a}, {ident, b}], tokens("a /* x /* nested */ still */ b")),
    ?assertEqual([{ident, a}, {ident, b}], tokens("a /* multi\nline\n*/ b")),
    ?assertEqual({1, 3, "the block comment never closes"}, refusal("a /* x /* y */")).

%% report §2.2, §11.6: with the formatter's `comments` option every
%% ordinary comment is a token, as written, and the other tokens' spans
%% are the same; without it there are none. Regression test.
comment_tokens_test() ->
    Source = <<"a // one\n/* two /* three */ */ b //// four">>,
    {ok, With} = ern_lexer:tokenize(Source, [comments]),
    ?assertEqual([{ident, a}, {comment, <<"// one">>}, {comment, <<"/* two /* three */ */">>},
                  {ident, b}, {comment, <<"//// four">>}, eof],
                 [case Token of {Kind, _, Value} -> {Kind, Value}; {Kind, _} -> Kind end
                  || Token <- With]),
    {ok, Without} = ern_lexer:tokenize(Source),
    ?assertEqual(Without, [Token || Token <- With, element(1, Token) =/= comment]).

%% report §2.2
doc_block_test() ->
    ?assertEqual([{doc, <<"one\ntwo">>}, {ident, a}], tokens("/// one\n/// two\na")),
    ?assertEqual([{doc, <<"x">>}, {ident, a}], tokens("  /// x\r\n  a")),
    ?assertEqual([{doc, <<"no space">>}], tokens("///no space")),
    ?assertEqual([{doc, <<"">>}], tokens("///")).

%% report §2.2: `///` lines with no token between them are one doc block,
%% whatever blank lines and comments stand among them, and a blank line
%% adds nothing to its text; an empty line of it is written `///`
doc_block_across_blank_lines_and_comments_test() ->
    ?assertEqual([{doc, <<"one\ntwo">>}, {ident, a}], tokens("/// one\n\n\n/// two\na")),
    ?assertEqual([{doc, <<"one\ntwo\nthree">>}, {ident, a}],
                 tokens("/// one\n// a note\n/// two\n/* a\nblock */ //// ruler\n/// three\na")),
    ?assertEqual([{doc, <<"one\n\ntwo">>}, {ident, a}], tokens("/// one\n///\n/// two\na")),
    ?assertEqual([{doc, <<"one">>}, {ident, a}, {doc, <<"two">>}, {ident, b}],
                 tokens("/// one\na\n/// two\nb")),
    %% each line with where its `///` stands
    {ok, [{doc, Position, DocLines}, {ident, {6, 1, _, _}, a} | _]} =
        ern_lexer:tokenize("/// one\n\n  // a note\n    /// two\n\na"),
    ?assertEqual({1, 1, {5, 1}, {1, 1}}, Position),
    ?assertEqual([{1, 1, <<"one">>}, {4, 5, <<"two">>}], DocLines).

%% report §2.2, §11.6: with `comments`, the comments among a doc block's
%% lines follow the block's token, in the order they stand, and a comment
%% after the block's last line follows as any other does
comments_among_doc_lines_test() ->
    {ok, Tokens} = ern_lexer:tokenize("/// one\n// a\n\n/* b */\n/// two\n// c\nx", [comments]),
    ?assertEqual([{doc, {1, 1}}, {comment, {2, 1}}, {comment, {4, 1}}, {comment, {6, 1}},
                  {ident, {7, 1}}, {eof, {7, 2}}],
                 [{element(1, Token), {Line, Column}}
                  || Token <- Tokens, {Line, Column, _, _} <- [ern_lexer:position(Token)]]).

%% report §2.2, and CLAUDE.md's *What the user wants of Ernest*: the work
%% of lexing a doc block grows with its lines and the comments among them,
%% and not with their square. The work is the host's count of the
%% reductions of the lexing, for a block of 1,000 lines with a comment
%% after each and for one eight times as long, with the comments kept and
%% without; the bound is a tenth over eight. Written with the fix, and
%% seen to fail without it: the comments gathered after each line were
%% appended to those of every later line
doc_block_comments_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      [?assert(doc_block_reductions(8000, Options)
                               < 8.8 * doc_block_reductions(1000, Options))
                       || Options <- [[], [comments]]]
                  end}.

%% The reductions of lexing a doc block of Count lines, a comment after
%% each, under Options.
doc_block_reductions(Count, Options) ->
    Text = lists:append(lists:duplicate(Count, "/// a line\n// a note\n")) ++ "x",
    {reductions, Before} = erlang:process_info(self(), reductions),
    {ok, [{doc, _, DocLines} | _]} = ern_lexer:tokenize(Text, Options),
    {reductions, After} = erlang:process_info(self(), reductions),
    Count = length(DocLines),
    After - Before.

%% report §2.2: `//!` to end of line is a module's doc comment, and its
%% lines with no token between them form one doc block, read as a `///`
%% block's; a `///` line ends it, as a `//!` line ends a `///` block
module_doc_comment_test() ->
    ?assertEqual([{module_doc, <<"The module.">>}, {ident, use}],
                 tokens("//! The module.\nuse")),
    ?assertEqual([{module_doc, <<"one\n\n  two">>}], tokens("//! one\n//!\n\n// note\n//!   two")),
    ?assertEqual([{module_doc, <<"m">>}, {doc, <<"d">>}, fn], tokens("//! m\n/// d\nfn")),
    ?assertEqual([{doc, <<"d">>}, {module_doc, <<"m">>}], tokens("/// d\n\n//! m")),
    ?assertEqual([{module_doc, <<"x">>}], tokens("//!x")).

%% report §2.2: a `///` after a token on its line is an error, where the
%% `///` stands; one after a block comment alone begins a doc block, and
%% `////` after code is an ordinary comment. A regression test: it began a
%% doc block, which documented what came after it
doc_comment_after_code_test() ->
    Said = "a doc comment `///` stands on a line of its own; a note after code is written `//`",
    ?assertEqual({1, 3, Said}, refusal("a /// note\nb")),
    ?assertEqual({2, 11, Said}, refusal("f(\n    x, y) /// note\n")),
    ?assertEqual([{doc, <<"doc">>}, {ident, a}], tokens("/* c */ /// doc\na")),
    ?assertEqual([{ident, a}, {ident, b}], tokens("a //// ruler\nb")).

%% report §2.2: a `//!` after a token on its line is an error, as a `///`
%% is, with the message the `///` has and the `//!` in its place
module_doc_comment_after_code_test() ->
    Said = "a doc comment `//!` stands on a line of its own; a note after code is written `//`",
    ?assertEqual({1, 3, Said}, refusal("a //! note\nb")),
    ?assertMatch({ok, _}, ern_lexer:tokenize("/* c */ //! doc\na")).

%% report §11.5 (line and column in errors)
positions_test() ->
    {ok, Tokens} = ern_lexer:tokenize("fn main() =\n    x"),
    ?assertEqual([{fn, {1, 1, {1, 3}, {1, 1}}}, {ident, {1, 4, {1, 8}, {1, 3}}, main},
                  {'(', {1, 8, {1, 9}, {1, 8}}}, {')', {1, 9, {1, 10}, {1, 9}}},
                  {'=', {1, 11, {1, 12}, {1, 10}}}, {ident, {2, 5, {2, 6}, {1, 12}}, x},
                  {eof, {2, 6, {2, 6}, {2, 6}}}],
                 Tokens).

%% report §11.5
position_after_multiline_things_test() ->
    {ok, [_, {ident, {3, 4, _, _}, b} | _]} = ern_lexer:tokenize("a /* x\ny\n*/ b"),
    {ok, [{string, {1, 1, _, _}, _, _}, {ident, {1, 11, _, _}, b} | _]} =
        ern_lexer:tokenize("\"a\\u{e9}\" b"),
    {ok, [{doc, {1, 1, _, _}, _}, {ident, {3, 1, _, _}, a} | _]} =
        ern_lexer:tokenize("/// x\n/// y\na"),
    {ok, [{char, {1, 1, _, _}, _, _}, {ident, {1, 5, _, _}, b} | _]} =
        ern_lexer:tokenize("$\\n b").

%% report §2.5, §11.5: a character literal ends after its character or its
%% escape, a space's among them, and a string between single quotes after
%% its closing quote
character_positions_test() ->
    ?assertEqual({ok, [{ident, {1, 1, {1, 2}, {1, 1}}, x},
                       {char, {1, 3, {1, 6}, {1, 2}}, $\s, []}, {eof, {1, 6, {1, 6}, {1, 6}}}]},
                 ern_lexer:tokenize("x $\\s")),
    ?assertEqual({ok, [{char, {1, 1, {1, 11}, {1, 1}}, 16#1F600, []},
                       {char, {1, 11, {1, 14}, {1, 11}}, $", []},
                       {',', {1, 14, {1, 15}, {1, 14}}},
                       {eof, {1, 15, {1, 15}, {1, 15}}}]},
                 ern_lexer:tokenize("$\\u{1F600}$\\\",")),
    ?assertEqual({ok, [{string, {1, 1, {1, 7}, {1, 1}}, <<"a\"b">>, "'"},
                       {ident, {1, 8, {1, 9}, {1, 7}}, c}, {eof, {1, 9, {1, 9}, {1, 9}}}]},
                 ern_lexer:tokenize("'a\\\"b' c")).

%% report §2.1
bom_is_stripped_test() ->
    ?assertEqual([{ident, a}], tokens([16#FEFF | "a"])).

%% report §2.1: a source is UTF-8, and bytes that are not are refused
%% where the first of them stands. A regression test: the catalog of
%% diagnostics, which cannot hold such bytes, found no test that gave the
%% error, and the release review found it placed at 1:1
not_utf8_test() ->
    ?assertEqual({1, 10, "input is not valid UTF-8"}, refusal(<<"fn f() = ", 16#FF>>)),
    ?assertEqual({2, 2, "input is not valid UTF-8"},
                 refusal(<<16#EF, 16#BB, 16#BF, "a\n\t", 16#C3, "b", 16#FF>>)),
    %% a sequence cut off at the end, an overlong one, an encoded surrogate
    %% and a lone continuation byte, each at the byte that begins it, and
    %% before a control character earlier in the source
    ?assertEqual({1, 3, "input is not valid UTF-8"}, refusal(<<"ab", 16#E2, 16#82>>)),
    ?assertEqual({1, 2, "input is not valid UTF-8"}, refusal(<<"a", 16#C0, 16#80>>)),
    ?assertEqual({1, 2, "input is not valid UTF-8"}, refusal(<<"a", 16#ED, 16#A0, 16#80>>)),
    ?assertEqual({1, 2, "input is not valid UTF-8"}, refusal(<<"a", 16#80>>)),
    ?assertEqual({2, 2, "input is not valid UTF-8"}, refusal(<<"a\e\nb", 16#FF>>)).

%% report §2.5: a string ends on its line, at its closing quote
string_literal_errors_test() ->
    ?assertEqual({1, 1, "the string literal never closes"}, refusal("\"abc")),
    ?assertEqual({1, 5, "a line break in a string literal"}, refusal("\"abc\ndef\"")),
    %% report §11.5: the fix stands in the help line
    ?assertMatch({error, #diagnostic{help = "use `\\n`"}}, ern_lexer:tokenize("\"abc\ndef\"")),
    %% the closing quote is the one that opened the string
    ?assertEqual({1, 1, "the string literal never closes"}, refusal("'abc\"")),
    ?assertEqual({1, 1, "the string literal never closes"}, refusal("\"don't")),
    ?assertEqual({1, 5, "a line break in a string literal"}, refusal("'abc\ndef'")),
    %% a carriage return ends the line too (report §2.1)
    ?assertEqual({1, 5, "a line break in a string literal"}, refusal("\"abc\rdef\"")).

%% report §2.5: an escape is one of §2.5's, and `\u{...}` names a Unicode
%% scalar value in one to six hex digits
escape_errors_test() ->
    %% an input that ends just after a backslash; a regression test, as the
    %% unterminated string
    ?assertEqual({1, 2, "the input ends inside an escape"}, refusal("\"\\")),
    ?assertEqual({1, 2, "unknown escape `\\q`"}, refusal("\"\\q\"")),
    %% a line break after a backslash is named, not printed into the message; a
    %% regression test, the catalog of diagnostics having found it printed
    ?assertEqual({1, 2, "a line break cannot follow `\\`"}, refusal("\"\\\nx\"")),
    ?assertMatch({error, #diagnostic{help = "use `\\n`"}}, ern_lexer:tokenize("\"\\\nx\"")),
    ?assertEqual({1, 2, "`\\u{D800}` is not a Unicode scalar value"}, refusal("\"\\u{D800}\"")),
    ?assertEqual({1, 2, "`\\u{110000}` is not a Unicode scalar value"}, refusal("\"\\u{110000}\"")),
    %% report Appendix I: a surrogate and a value above U+10FFFF are one
    %% error, named for its rule. A regression test: it was named for the
    %% surrogate alone
    [?assertMatch({error, #diagnostic{code = 'non-scalar-escape'}}, ern_lexer:tokenize(Text))
     || Text <- ["\"\\u{D800}\"", "\"\\u{110000}\""]],
    ?assertEqual({1, 2, "`\\u{` needs one to six hexadecimal digits followed by `}`"},
                 refusal("\"\\u{1234567}\"")),
    ?assertEqual({1, 2, "`\\u{` needs one to six hexadecimal digits"}, refusal("\"\\u{}\"")).

%% report §2.5, §11.5: an unknown escape's help lists the escapes, names
%% the one that writes any code point, and names the raw string, which takes
%% a backslash as written. A regression test, written after the code: it does
%% not cover the help's wording beyond this one escape
unknown_escape_help_test() ->
    {error, #diagnostic{help = Help}} = ern_lexer:tokenize("\"\\a\""),
    ?assertEqual("the escapes are `\\'`, `\\\"`, `\\\\`, `\\n`, `\\r`, `\\t` and `\\u{...}`, which"
                 " writes any code point, a bell as `\\u{7}`; a raw string, between backticks,"
                 " takes a backslash as written", Help),
    %% report §11.5: a `\(` in a string was meant as a hole, and in a
    %% character literal, which holds none, it has the help that lists the
    %% escapes, a space's among them, and names no raw string
    {error, #diagnostic{message = Message, help = Hole}} = ern_lexer:tokenize("\"n is \\(n)\""),
    ?assertEqual({"unknown escape `\\(`", "a hole is written `\\{...}`"}, {Message, Hole}),
    [begin
         {error, #diagnostic{help = Escapes}} = ern_lexer:tokenize(Text),
         ?assertEqual({Text, "the escapes are `\\'`, `\\\"`, `\\\\`, `\\n`, `\\r`, `\\t`, `\\s` and"
                             " `\\u{...}`, which writes any code point, a bell as `\\u{7}`"},
                      {Text, Escapes})
     end || Text <- ["$\\a", "$\\("]].

%% report §2.5, §11.5, §11.2: a `$` needs a character after it, which
%% whitespace is none of, and the refusal, at the `$`, writes a space's
%% escape and asks for no more input
character_without_one_test() ->
    Help = "a space is written `$\\s`, a tab `$\\t` and a line feed `$\\n`",
    [?assertEqual({Text, {error, #diagnostic{span = {1, 3, {1, 4}}, code = 'empty-character',
                                             message = "`$` needs a character after it",
                                             help = Help, incomplete = false}}},
                  {Text, ern_lexer:tokenize(Text)})
     || Text <- ["x $", "x $ ", "x $ y", "x $\t", "x $\n", "x $\r\n", "x $\ra"]],
    %% an escape in one is refused as it is in a string
    ?assertEqual({1, 2, "the input ends inside an escape"}, refusal("$\\")),
    ?assertEqual({1, 2, "a line break cannot follow `\\`"}, refusal("$\\\n")),
    ?assertEqual({1, 2, "unknown escape `\\q`"}, refusal("$\\q")),
    ?assertEqual({1, 2, "`\\u{D800}` is not a Unicode scalar value"}, refusal("$\\u{D800}")).

%% report §2.5: a letter, a digit or an `_` directly after a character
%% literal is refused where it stands, with no help
letter_after_character_test() ->
    [?assertMatch({Text, {error, #diagnostic{span = {1, Column, _}, code = 'letter-after-character',
                                             message = Message, help = undefined,
                                             incomplete = false}}},
                  {Text, ern_lexer:tokenize(Text)})
     || {Text, Column, Next} <- [{"$ab", 3, "b"}, {"$\\nx", 4, "x"}, {"$a_", 3, "_"},
                                 {"$a1", 3, "1"}, {"$__", 3, "_"}, {"$'Z", 3, "Z"},
                                 {"$\\u{41}b", 8, "b"}, {"$$a", 3, "a"}],
        Message <- ["`" ++ Next ++ "` cannot follow a character literal directly"]],
    ?assertEqual([{char, $a}, {char, $b}], tokens("$a$b")).

%% report §2.1, §2.3: a character no token begins with is refused where it
%% stands
illegal_character_test() ->
    ?assertEqual({2, 3, "illegal character `@`"}, refusal("a\n  @")),
    ?assertEqual({1, 1, "illegal character `é`"}, refusal(<<"é"/utf8>>)),
    ?assertEqual({1, 9, "illegal character `§`"}, refusal(<<"let x = §"/utf8>>)).

%% report §2.1, §11: a format character no token begins with, which every
%% escape escapes, is named by its code point, as a control character is,
%% and not written as itself. A regression test: it stood between the
%% backquotes, where the eye does not see it
illegal_format_character_test() ->
    [?assertEqual({1, 9, "illegal character U+" ++ Hex},
                  refusal(<<"let x = ", Char/utf8, "1">>))
     || {Char, Hex} <- [{16#200B, "200B"}, {16#FEFF, "FEFF"}, {16#00AD, "00AD"},
                        {16#2060, "2060"}, {16#E0001, "E0001"}]].

%% report §2.1: a `#` that no `(` follows begins no token; report §11.5:
%% one before a `{` has the help that makes a map
lone_hash_test() ->
    Map = "a map is made by `Map.fromList([#(k, v)])`",
    ?assertMatch({error, #diagnostic{span = {1, 9, _}, message = "illegal character `#`",
                                     help = Map}},
                 ern_lexer:tokenize("let m = #{a => 1}")),
    ?assertMatch({error, #diagnostic{message = "illegal character `#`", help = undefined}},
                 ern_lexer:tokenize("let m = # (1, 2)")),
    ?assertMatch({error, #diagnostic{message = "illegal character `#`", help = undefined}},
                 ern_lexer:tokenize("let m = #[1]")),
    ?assertMatch([_ | _], tokens("let t = #(1, 2)")).

%% report §2.1: an `@` begins no token; report §11.5, §4.7: Gleam's
%% `@external` has the help that writes a foreign function
external_attribute_test() ->
    Foreign = "a foreign function is declared `foreign fn now() : Int ="
              " \"erlang:system_time/0\"`",
    ?assertMatch({error, #diagnostic{span = {1, 1, _}, message = "illegal character `@`",
                                     help = Foreign}},
                 ern_lexer:tokenize("@external(erlang, \"erlang\", \"system_time\")")),
    ?assertMatch({error, #diagnostic{message = "illegal character `@`", help = undefined}},
                 ern_lexer:tokenize("let m = xs @ ys")).

%% report §11.5: a token's position is its line, column, end, and the end of the
%% token before it
token_spans_test() ->
    {ok, Tokens} = ern_lexer:tokenize("ab  +\n\"cd\" 12"),
    ?assertEqual([{ident, {1, 1, {1, 3}, {1, 1}}, ab},
                  {'+', {1, 5, {1, 6}, {1, 3}}},
                  {string, {2, 1, {2, 5}, {1, 6}}, <<"cd">>, "\""},
                  {int, {2, 6, {2, 8}, {2, 5}}, 12},
                  {eof, {2, 8, {2, 8}, {2, 8}}}], Tokens).

%% report Appendix B, the language guide §1
hello_program_test() ->
    Source = "export fn main() : Unit = Io.println(\"hello, world\")",
    ?assertEqual([export, fn, {ident, main}, '(', ')', ':', {typename, 'Unit'},
                  '=', {typename, 'Io'}, '.', {ident, println}, '(',
                  {string, <<"hello, world">>}, ')'],
                 tokens(Source)).

%% report §6.3
receive_clause_test() ->
    Source = "receive {\n    Inc(k) -> counter(n + k)\n  | after 0 -> world\n}",
    ?assertEqual(['receive', '{', {typename, 'Inc'}, '(', {ident, k}, ')', '->',
                  {ident, counter}, '(', {ident, n}, '+', {ident, k}, ')', '|', 'after',
                  {int, 0}, '->', {ident, world}, '}'],
                 tokens(Source)).

%% report §2.5: a raw string is a String taken as written, no escapes, and may
%% span lines, a CR before a line break dropped
raw_string_test() ->
    ?assertEqual([{string, <<"\\d+\\.\\d+">>}], tokens("`\\d+\\.\\d+`")),
    ?assertEqual([{string, <<>>}], tokens("``")),
    ?assertEqual([{string, <<"say \"hi\"">>}], tokens("`say \"hi\"`")),
    ?assertEqual([{string, <<"a\nb">>}], tokens("`a\nb`")),
    ?assertEqual([{string, <<"a\nb">>}], tokens("`a\r\nb`")),
    {ok, [_, {ident, {2, 4, _, _}, _} | _]} = ern_lexer:tokenize("`a\nb` x"),
    ?assertEqual({1, 1, "the raw string never closes"}, refusal("`abc")).

%%
%% Interpolations
%%

%% An interpolation's parts, each hole's tokens before its `}` without
%% positions, and an interpolation in a hole {interpolation, Parts} again.
parts(Text) ->
    [{interpolation, Parts}] = tokens(Text),
    hole_parts(Parts).

hole_parts(Parts) ->
    [case Part of
         {hole, _, HoleTokens} ->
             {'}', _} = lists:last(HoleTokens),
             [hole_token(Token) || Token <- lists:droplast(HoleTokens)];
         _ ->
             Part
     end || Part <- Parts].

hole_token({interpolation, _, Parts, _}) -> {interpolation, hole_parts(Parts)};
hole_token(Token) -> without_position(Token).

%% report §2.5: a hole makes a string between quotes an interpolation, its
%% text runs and its holes in order, a run that is empty left out: a hole
%% first, last, alone and beside another; a string without one is a string
%% literal still
interpolation_parts_test() ->
    ?assertEqual([<<"count is ">>, [{ident, count}]], parts("\"count is \\{count}\"")),
    ?assertEqual([[{ident, count}], <<" left">>], parts("\"\\{count} left\"")),
    ?assertEqual([[{ident, count}]], parts("\"\\{count}\"")),
    ?assertEqual([[{ident, first}], [{ident, last}]], parts("\"\\{first}\\{last}\"")),
    ?assertEqual([<<"a ">>, [{ident, x}], <<" b ">>, [{ident, y}], <<" c">>],
                 parts("\"a \\{x} b \\{y} c\"")),
    ?assertEqual([{string, <<"count is {count}">>}], tokens("\"count is {count}\"")),
    ?assertEqual([<<"\"">>, [{ident, count}], <<"\"'">>], parts("'\"\\{count}\"\\''")).

%% report §2.5: a hole holds an expression, whose tokens are those it has
%% outside a string: an operator's, a call's, a block's with its braces, a
%% list's, a character's, a brace among them, and spaces at either end
interpolation_expressions_test() ->
    [?assertEqual({Text, [tokens(Text)]}, {Text, parts("\"\\{" ++ Text ++ "}\"")})
     || Text <- ["micros / 1000", "Io.errorText(error)", " count ", "-by", "1.5e3", "0xff",
                 "String.join(fields, ', ')", "String.join(rows, '\\n')",
                 "if count == 1 then 'row' else 'rows'", "{ let x = 1; { x } }",
                 "match rows { [] -> 'none' | row :: _ -> row }", "$}", "${", "$'", "$\\s",
                 "'}'", "`}`", "`a\\b`", "'$'", "a > b", "[1, 2]", "f(x = x)", "1..2", "_",
                 "$\\u{7d}", "<<1:size(8)>>"]],
    ?assertEqual([[{string, <<"a\"b">>}]], parts("\"\\{'a\\\"b'}\"")),
    ?assertEqual([[{string, <<"a'b">>}]], parts("\"\\{'a\\'b'}\"")),
    ?assertEqual([[{char, $"}]], parts("\"\\{$\\\"}\"")),
    ?assertEqual([[{string, <<", ">>}]], parts("'\\{\", \"}'")),
    ?assertEqual([[{char, $'}]], parts("'\\{$\\'}'")).

%% report §2.5: an interpolation in a hole is one token of the hole, at any
%% depth, a raw string the string of a hole in a hole
interpolation_in_hole_test() ->
    ?assertEqual([[{interpolation, [<<"<">>, [{ident, name}], <<">">>]}]],
                 parts("\"\\{'<\\{name}>'}\"")),
    ?assertEqual([<<"a ">>, [{interpolation, [[{string, <<"x">>}, '<>', {ident, y}], <<"!">>]}],
                  <<" b">>],
                 parts("\"a \\{'\\{`x` <> y}!'} b\"")).

%% report §2.5: a hole's tokens stand at their own lines and columns, one
%% after a string and one of an interpolation in the hole among them, and
%% its `}` is its last
hole_positions_test() ->
    {ok, [{interpolation, {1, 1, {1, 24}, _},
           [{hole, {1, 2, {1, 21}, _},
             [{ident, {1, 4, _, _}, f}, {'(', _}, {string, {1, 6, {1, 10}, _}, <<"\"">>, _},
              {',', {1, 10, _, _}},
              {interpolation, {1, 12, {1, 19}, _},
               [<<"a">>, {hole, {1, 14, {1, 18}, _}, [{ident, {1, 16, _, _}, x},
                                                      {'}', {1, 17, {1, 18}, _}}]}], _},
              {')', {1, 19, _, _}}, {'}', {1, 20, {1, 21}, _}}]},
            <<" z">>], _},
          {eof, _}]} = ern_lexer:tokenize("\"\\{f('\\\"', 'a\\{x}')} z\"").

%% report §2.5: a hole holds a name, qualified or not, or a field selected
%% from one at any depth, its tokens those the name has outside a string
interpolation_paths_test() ->
    ?assertEqual([[{typename, 'Config'}, '.', {ident, port}]], parts("\"\\{Config.port}\"")),
    ?assertEqual([[{typename, 'Net'}, '.', {typename, 'Http'}, '.', {ident, limit}]],
                 parts("\"\\{Net.Http.limit}\"")),
    ?assertEqual([[{ident, request}, '.', {ident, target}, '.', {ident, authority}]],
                 parts("\"\\{request.target.authority}\"")),
    ?assertEqual([[{typename, 'M'}, '.', {ident, config}, '.', {ident, port}]],
                 parts("\"\\{M.config.port}\"")),
    ?assertEqual([[{ident, '_x2'}]], parts("\"\\{_x2}\"")).

%% report §2.5: an escape stands beside a hole as it stands anywhere in a
%% string, a `\\` before `{` among them, which writes a backslash and holds
%% no hole
interpolation_escapes_test() ->
    ?assertEqual([<<"\t">>, [{ident, x}], <<"\nA\"">>], parts("\"\\t\\{x}\\n\\u{41}\\\"\"")),
    ?assertEqual([<<"\\">>, [{ident, x}]], parts("\"\\\\\\{x}\"")),
    ?assertEqual([{string, <<"\\{x}">>}], tokens("\"\\\\{x}\"")),
    ?assertEqual([<<"\x{e9}"/utf8>>, [{ident, x}]], parts(<<"\"\x{e9}\\{x}\""/utf8>>)).

%% report §2.5, §11.5: a hole's tokens stand at their own columns inside
%% the string, an escape before it taking its written width, and the
%% interpolation spans the string from quote to quote
interpolation_positions_test() ->
    {ok, [{interpolation, {1, 1, {1, 26}, {1, 1}}, Parts, _}, {ident, {1, 27, _, {1, 26}}, b},
          {eof, _}]} = ern_lexer:tokenize("\"\\u{e9} \\{Config.port.n}\" b"),
    ?assertMatch([<<_/binary>>,
                  {hole, {1, 9, {1, 25}, _},
                   [{typename, {1, 11, {1, 17}, {1, 11}}, 'Config'},
                    {'.', {1, 17, {1, 18}, {1, 17}}}, {ident, {1, 18, {1, 22}, {1, 18}}, port},
                    {'.', {1, 22, {1, 23}, {1, 22}}}, {ident, {1, 23, {1, 24}, {1, 23}}, n},
                    {'}', {1, 24, {1, 25}, {1, 24}}}]}],
                 Parts).

%% report §2.5, §11.5: a hole that is empty, or that nothing closes before
%% a quote of its string or the line's end, is an error at its `\{`, one
%% whose string, raw string, character, braces or inner hole is cut there
%% among them
malformed_hole_test() ->
    Message = "`\\{` needs an expression followed by `}`",
    [?assertEqual({Text, {1, 4, Message}}, {Text, refusal(Text)})
     || Text <- ["\"a \\{}\"", "\"a \\{  }\"", "\"a \\{count\"", "\"a \\{count",
                 "\"a \\{count\n}\"", "\"a \\{",
                 "\"a \\{\"x\"}\"", "\"a \\{String.join(rows, \"\\n\")}\"",
                 "\"a \\{f('say \"hi\"')}\"", "\"a \\{'x\"", "\"a \\{'x}\"", "\"a \\{`x}\"",
                 "\"a \\{`x}\"\n`", "\"a \\{$\"", "\"a \\{$", "\"a \\{{ x }\"",
                 "\"a \\{f(x)", "'a \\{'x'}'"]],
    %% a hole in a hole is refused at its own `\{`, one that the outer
    %% string's quote cuts among them
    ?assertEqual({1, 5, Message}, refusal("\"\\{'\\{x'}\"")),
    ?assertEqual({1, 5, Message}, refusal("\"\\{'\\{\"x\"}'}\"")),
    %% a column after an escape is the escape's written width
    ?assertEqual({1, 9, Message}, refusal("\"\\u{e9} \\{\"")).

%% report §11.5, §2.5: the help of a malformed hole writes a string between
%% the quote that is left and names the raw string, where `\{` is text; it
%% says where a hole's line ended first; how a quote is written straight
%% after a `$` and in a string between the other quote; and that a value is
%% bound outside a hole where a raw string holds the quote, or both quotes
%% are open
malformed_hole_help_test() ->
    Raw = "; a raw string takes `\\{` as written",
    Other = fun(Single) ->
                "a string in a hole takes the other quote, "
                    ++ case Single of
                           true -> "`\"...\"` in `'...'`";
                           false -> "`'...'` in `\"...\"`"
                       end ++ Raw
            end,
    Line = "a hole stands on one line; bind its value with a `let` first",
    Bind = "bind the hole's value with a `let` first",
    [?assertEqual({Text, Help}, {Text, malformed_hole_help(Text)})
     || {Text, Help} <- [{"\"\\{x\"", Other(false)}, {"'\\{x'", Other(true)},
                         {"\"\\{}\"", Other(false)}, {"\"\\{ }", Other(false)},
                         {"\"\\{f(\"x\")}\"", Other(false)},
                         {"\"\\{f(\n'x')}\"", Line}, {"\"\\{f('x", Line}, {"\"\\{$\r\n}\"", Line},
                         {"\"\\{$\\\n}\"", Line},
                         {"\"\\{'\\{x", Line}, {"\"\\{`a\nb`}\"", Line},
                         {"\"\\{f($\")}\"", "the quote is written `$\\\"` in a hole"},
                         {"'\\{f($')}'", "the quote is written `$\\'` in a hole"},
                         {"\"\\{f('say \"x\"')}\"", "the quote is written `\\\"` in a hole"},
                         {"'\\{f(\"it's\")}'", "the quote is written `\\'` in a hole"},
                         {"\"\\{f(`say \"x\"`)}\"", Bind}, {"\"\\{'\\{x'}\"", Bind},
                         {"\"\\{'\\{\"x\"}'}\"", Bind}, {"\"\\{'\\{}'}\"", Bind}]].

malformed_hole_help(Text) ->
    {error, #diagnostic{code = 'malformed-hole', help = Help}} = ern_lexer:tokenize(Text),
    Help.

%% report §2.5, §11.5: a string and a character are told with the quotes
%% of the strings open around them, a string with its own first, by which
%% a help writes one for its place
opened_quotes_test() ->
    {ok, [{string, _, <<"a">>, "\""}, {string, _, <<"a">>, "'"}, {string, _, <<"a">>, "`"},
          {char, _, $a, []}, _]} = ern_lexer:tokenize("\"a\" 'a' `a` $a"),
    {ok, [{interpolation, _, [{hole, _, [{interpolation, _, [{hole, _, Inner}], "'\""}, _]}], "\""},
          _]} = ern_lexer:tokenize("\"\\{'\\{`a` <> $b}'}\""),
    ?assertMatch([{string, _, <<"a">>, "`'\""}, _, {char, _, $b, "'\""}, _], Inner).

%% report §2.5, §11.2: a malformed hole is no text that a further line
%% finishes, a raw string and a block comment in it among them
malformed_hole_is_not_incomplete_test() ->
    [begin
         {error, Diagnostic} = ern_lexer:tokenize(Text),
         ?assertMatch({Text, #diagnostic{code = 'malformed-hole', incomplete = false}},
                      {Text, Diagnostic})
     end || Text <- ["\"\\{", "\"\\{x", "\"\\{`x", "\"\\{/* x", "\"\\{{", "\"\\{f(", "\"\\{'\\{x"]].

%% report §2.5, §11.5: a hole holds no comment, refused at the comment
comment_in_hole_test() ->
    [begin
         {error, Diagnostic} = ern_lexer:tokenize("\"\\{x " ++ Comment ++ " }\""),
         ?assertMatch({Comment, #diagnostic{span = {1, 6, _}, code = 'malformed-hole',
                                            message = "a hole holds no comment",
                                            help = undefined, incomplete = false}},
                      {Comment, Diagnostic})
     end || Comment <- ["// c", "/* c */", "/* c", "/// c", "//! c"]],
    ?assertEqual([[{string, <<"// c">>}]], parts("\"\\{'// c'}\"")).

%% report §2.5, §11.5: a `\` in a hole outside a literal is the error it is
%% outside a string, with the help of a string in a hole before a quote,
%% and of the raw string elsewhere
backslash_in_hole_test() ->
    [?assertMatch({Text, {error, #diagnostic{span = {1, 6, _}, code = 'illegal-character',
                                             message = "illegal character `\\`", help = Help}}},
                  {Text, ern_lexer:tokenize(Text)})
     || {Text, Help} <- [{"\"a\\{3\\}b}\"",
                          "a raw string, between backticks, takes a backslash as written"},
                         {"\"a\\{3\\\"b\\\"}\"",
                          "a string in a hole takes the other quote, `'...'` in `\"...\"`;"
                          " a raw string takes `\\{` as written"}]],
    {error, Outside} = ern_lexer:tokenize("3\\"),
    ?assertMatch(#diagnostic{message = "illegal character `\\`", help = undefined}, Outside).

%% report §2.5, §11.5: any other error in a hole is the one it is outside a
%% string, at its own column; of two in one string the first is reported
lexical_errors_in_hole_test() ->
    ?assertEqual({1, 6, "`b` cannot follow a character literal directly"},
                 refusal("\"\\{$ab}\"")),
    ?assertEqual({1, 5, "unknown escape `\\q`"}, refusal("\"\\{'\\q'}\"")),
    ?assertEqual({1, 7, "illegal character `~`"}, refusal("\"a \\{ ~}\"")),
    ?assertEqual({1, 4, "illegal character `~`"}, refusal("\"\\{~} \\q\"")),
    ?assertEqual({1, 2, "unknown escape `\\q`"}, refusal("\"\\q \\{~}\"")),
    ?assertEqual({1, 4, "illegal character `~`"}, refusal("\"\\{~} \\{\"")).

%% report §2.4, §2.5: a word in a hole is the token it is outside a string,
%% a reserved word, `true` among them, at its own column, and a word read
%% by its position a name
words_in_hole_test() ->
    ?assertEqual([<<"a ">>, ['after']], parts("\"a \\{after}\"")),
    ?assertEqual([[{ident, r}, '.', 'when']], parts("\"\\{r.when}\"")),
    ?assertEqual([[{typename, 'Config'}, '.', 'if']], parts("\"\\{Config.if}\"")),
    ?assertEqual([[{bool, true}]], parts("\"\\{true}\"")),
    ?assertEqual([[type]], parts("\"\\{type}\"")),
    ?assertEqual([[{ident, alias}]], parts("\"\\{alias}\"")),
    ?assertEqual([[{ident, r}, '.', {ident, receiving}]], parts("\"\\{r.receiving}\"")),
    {ok, [{interpolation, _, [_, {hole, _, [{'after', {1, 6, {1, 11}, _}}, _]}], _}, _]} =
        ern_lexer:tokenize("\"a \\{after}\"").

%% report §2.5: a raw string takes `\{` as written, and a character
%% literal has no hole, `\{` being an unknown escape there
no_hole_in_raw_string_or_char_test() ->
    ?assertEqual([{string, <<"a\\{b}">>}], tokens("`a\\{b}`")),
    ?assertEqual({1, 2, "unknown escape `\\{`"}, refusal("$\\{")).

%% report §2.5, §11.2: under `no_new_names` a name in a hole the host has
%% not met is the stand-in, as an identifier's is outside a string, one in
%% a hole of a hole too
hole_no_new_names_test() ->
    {ok, [{interpolation, _, [{hole, _, [{ident, _, '$unmet'}, _]}], _}, {eof, _}]} =
        ern_lexer:tokenize("\"\\{zqxHoleNeverMet}\"", [no_new_names]),
    {ok, [{interpolation, _, [{hole, _, [{ident, _, count}, _]}], _}, {eof, _}]} =
        ern_lexer:tokenize("\"\\{count}\"", [no_new_names]),
    {ok, [{interpolation, _,
           [{hole, _, [{interpolation, _, [{hole, _, [{ident, _, '$unmet'}, _]}], _}, _]}], _},
          {eof, _}]} =
        ern_lexer:tokenize("\"\\{'\\{zqxHoleNeverMet}'}\"", [no_new_names]).
