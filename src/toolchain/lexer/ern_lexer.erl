%% Lexer for Ernest, report section 2. Input is Unicode text; output is a
%% flat token list ending in {eof, Position}. Every token carries a
%% position(): the line and column of its first character, both 1-based,
%% columns in code points, then where it ends and where the token before it
%% ended.
%%
%% Tokens: {int | float | bool | ident | typename | doc | module_doc,
%% Position, Value}, {char | string, Position, Value, Opened} and {Symbol,
%% Position} for reserved words, operators, and delimiters. A doc token
%% holds a `///` block's lines, a module_doc token a `//!` block's, each
%% line with where its `///` or `//!` stands (report §2.2); doc_text/1
%% joins them. With `comments`, an ordinary comment is a token {comment,
%% Position, Text} too, one among a doc block's lines after the block's
%% token (tokenize/2).
%%
%% A string between quotes, `"foo"` or `'foo'`, that holds a hole is
%% {interpolation, Position, Parts, Opened} (report §2.5): its text runs,
%% each a binary that is not empty, and its holes, each {hole, Position,
%% Tokens}, the tokens of the expression it holds at their own columns, as
%% they are lexed outside a string, and the `}` that ends it, last. One
%% without a hole is a `string` token, and so is a raw string.
%%
%% Opened is the quotes of the strings open around a character, the
%% innermost first, and of a string or an interpolation its own quote, or
%% a raw string's backtick, before them, by which a help writes a literal
%% for the place it stands in (report §11.5).
-module(ern_lexer).

-export([tokenize/1, tokenize/2, doc_text/1, symbol/1, position/1]).

-include_lib("shared/include/ern_diagnostic.hrl").

-export_type([position/0, token/0, part/0, opened/0, doc_line/0]).

-type position() :: ern_diagnostic:position().
%% line, column, the end (exclusive) as line and column, and the end of the
%% previous token, from which the parser sets a node's end (report §11.5)
-type token() ::
    {int, position(), integer()}
  | {float, position(), float()}
  | {char, position(), char(), opened()}
  | {string, position(), unicode:unicode_binary(), opened()}
  | {interpolation, position(), [part()], opened()}
  | {bool, position(), boolean()}
  | {ident, position(), atom()}
  | {typename, position(), atom()}
  | {doc | module_doc, position(), [doc_line()]}
  | {comment, position(), unicode:unicode_binary()}
  | {atom(), position()}.

%% Report §2.2: a doc block's line, the line and the column of its `///`
%% or `//!` and its text.
-type doc_line() :: {pos_integer(), pos_integer(), unicode:unicode_binary()}.

%% Report §2.5: an interpolation's text run, or one of its holes.
-type part() :: unicode:unicode_binary() | {hole, position(), [token()]}.

%% Report §2.5: the quotes of the strings open at a place, the innermost
%% first.
-type opened() :: [char()].

%% Report §2.4: the reserved words but `true` and `false`, which
%% word_token/3 makes tokens of their own; a word read by its position is
%% an identifier to the lexer, and the parser reads it at its place.
-define(RESERVED, [match, 'when', 'receive', 'after', 'or', as, 'if', then, 'else', fn,
                   'let', type, export, abstract, foreign]).

%% Longest first, so that the first symbol symbol_at/2 finds in the list
%% is the longest, max-munch.
-define(SYMBOLS, ["#(", "<<", ">>", "<-", "->", "==", "!=", "<=", ">=", "&&",
                  "||", "|>", "<>", "::", "..",
                  "(", ")", "{", "}", "[", "]", ",", ";", ":", "=", "|", ".",
                  "+", "-", "*", "/", "%", "<", ">", "!"]).

%% What a call reads under its options, read once: whether a comment is a
%% token, and whether a name the host has not met is the stand-in; and the
%% hole the text at hand stands in, or none.
-record(lexing, {comments, no_new_names, hole = none}).

%% Report §2.5: a hole whose tokens are read: where its `\{` stands; the
%% quotes of the strings open around it; what ends the text it is read
%% from, the quote of one of those strings or `line`; and how many `{`
%% tokens of its own are open.
-record(open_hole, {line, column, opened, ended_by, braces = 0}).

%% What the end of a hole's text cuts short, which the refusal's help reads
%% (hole_help/2): a character literal, a string between quotes, a raw
%% string, or any other token or the space between two; `none` where the
%% hole ends before its text does.
-type cut() :: character | string | raw_string | token | none.

-spec tokenize(unicode:chardata()) -> {ok, [token()]} | {error, ern_diagnostic:diagnostic()}.
tokenize(Source) ->
    tokenize(Source, []).

%% With `comments`, every ordinary comment is a token too, `{comment,
%% Position, Text}` with the text as written, for the formatter (report
%% §11.6); it moves no other token's previous end, so the parser's spans
%% are the same. With `no_new_names`, a name the host has not met is the
%% stand-in `'$unmet'`: the host keeps a name it has met for ever, so text
%% that is read and not run, a line being typed, is read so (report §11.2).
-spec tokenize(unicode:chardata(), [comments | no_new_names]) ->
          {ok, [token()]} | {error, ern_diagnostic:diagnostic()}.
tokenize(Source, Options) ->
    Lexing = #lexing{comments = lists:member(comments, Options),
                     no_new_names = lists:member(no_new_names, Options)},
    case unicode:characters_to_list(Source) of
        Chars when is_list(Chars) ->
            Text = ern_diagnostic:without_bom(Chars),
            try refuse_controls(Text, 1, 1), lex(Text, 1, 1, {1, 1}, [], Lexing) of
                {Tokens, [], _EndColumn} -> {ok, Tokens}
            catch
                throw:{lex_error, Diagnostic} -> {error, Diagnostic}
            end;
        {_, Decoded, _} ->
            {Line, Column} = place(ern_diagnostic:without_bom(Decoded), 1, 1),
            {error, diagnostic(Line, Column, 'invalid-utf8', "input is not valid UTF-8", false)}
    end.

%% Report §2.1: where the byte after the characters stands, the first that
%% begins no UTF-8 character.
place([], Line, Column) -> {Line, Column};
place([$\n | Rest], Line, _) -> place(Rest, Line + 1, 1);
place([_ | Rest], Line, Column) -> place(Rest, Line, Column + 1).

%% Report §2.1: a character that no source holds (ern_literal) is an error
%% wherever it stands, a comment and a doc block among them,
%% so that no source carries one to a terminal or reorders the line a
%% reader sees; the first is refused, and its help writes the escape
%% (§11.5).
refuse_controls([], _, _) ->
    ok;
refuse_controls([$\n | Rest], Line, _) ->
    refuse_controls(Rest, Line + 1, 1);
refuse_controls([Char | Rest], Line, Column) ->
    case ern_literal:is_in_no_source(Char) of
        true -> refused(Line, Column, refused_kind(Char), Char);
        false -> refuse_controls(Rest, Line, Column + 1)
    end.

-spec refused(pos_integer(), pos_integer(), string(), char()) -> no_return().
refused(Line, Column, Kind, Char) ->
    error_at(Line, Column, 'control-character', io_lib:format("~ts U+~4.16.0B", [Kind, Char]),
             lists:flatten(["a string or a character literal writes it `",
                            ern_literal:escape(Char, []), "`"])).

refused_kind(Char) when Char < 16#A0 -> "control character";
refused_kind(16#2028) -> "line separator";
refused_kind(16#2029) -> "paragraph separator";
refused_kind(_) -> "bidirectional control".

%%
%% Main loop. Acc is reversed; PreviousEnd is the end of the last token
%% emitted. It answers the tokens, what follows them and the column after
%% them: a source's to its end, the last of them `eof`, and a hole's to the
%% `}` that ends it.
%%

lex([], Line, Column, PreviousEnd, Acc, #lexing{hole = none}) ->
    {lists:reverse([{eof, {Line, Column, {Line, Column}, PreviousEnd}} | Acc]), [], Column};
lex([], _Line, _Column, _PreviousEnd, _Acc, #lexing{hole = Hole}) ->
    malformed_hole(token, Hole);
lex([$} | Rest], Line, Column, PreviousEnd, Acc,
    #lexing{hole = #open_hole{braces = 0} = Hole}) ->
    %% report §2.5: a hole ends at the first `}` that closes no `{` of its
    %% own, and one that holds no expression is an error
    Acc =/= [] orelse malformed_hole(none, Hole),
    EndColumn = Column + 1,
    {lists:reverse([{'}', {Line, Column, {Line, EndColumn}, PreviousEnd}} | Acc]), Rest,
     EndColumn};
lex([$\n | Rest], Line, _Column, PreviousEnd, Acc, Lexing) ->
    lex(Rest, Line + 1, 1, PreviousEnd, Acc, Lexing);
lex([Char | Rest], Line, Column, PreviousEnd, Acc, Lexing)
  when Char =:= $\s; Char =:= $\t; Char =:= $\r ->
    lex(Rest, Line, Column + 1, PreviousEnd, Acc, Lexing);
%% report §2.2: `///` begins a doc comment, `//!` a module's doc comment
%% and `////` an ordinary one
lex("////" ++ _ = Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_comment(Input, Line, Column, PreviousEnd, Acc, Lexing);
lex("///" ++ Rest, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_doc(doc, Rest, Line, Column, PreviousEnd, Acc, Lexing);
lex("//!" ++ Rest, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_doc(module_doc, Rest, Line, Column, PreviousEnd, Acc, Lexing);
lex("//" ++ _ = Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_comment(Input, Line, Column, PreviousEnd, Acc, Lexing);
lex("/*" ++ _ = Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    lex_comment(Input, Line, Column, PreviousEnd, Acc, Lexing);
lex([Char | _] = Input, Line, Column, PreviousEnd, Acc, Lexing)
  when Char >= $0, Char =< $9 ->
    {Kind, Value, Rest, EndColumn} = number(Input, Line, Column),
    refuse_word_after_number(Rest, Line, EndColumn),
    lex(Rest, Line, EndColumn, {Line, EndColumn},
        [{Kind, {Line, Column, {Line, EndColumn}, PreviousEnd}, Value} | Acc], Lexing);
lex([Quote | Rest], Line, Column, PreviousEnd, Acc, Lexing) when Quote =:= $"; Quote =:= $' ->
    {Body, After} = string_end(Rest, Quote, []),
    %% a hole of the string's own that is cut short is refused before the
    %% hole the string stands in
    {Parts, BodyEnd} = string_body(Body, After, Quote, Line, Column + 1, [], [], Lexing),
    After =/= [] orelse cut_short(string, Lexing),
    Rest1 = after_string(After, Line, Column, BodyEnd),
    EndColumn = BodyEnd + 1,
    Position = {Line, Column, {Line, EndColumn}, PreviousEnd},
    lex(Rest1, Line, EndColumn, {Line, EndColumn},
        [quoted(Position, Parts, [Quote | around(Lexing)]) | Acc], Lexing);
lex([$` | Rest], Line, Column, PreviousEnd, Acc, Lexing) ->
    %% report §2.5: a raw string, no escapes, may span lines
    {Chars, Rest1, EndLine, EndColumn} = raw_body(Rest, Line, Column + 1, Line, Column, [], Lexing),
    lex(Rest1, EndLine, EndColumn, {EndLine, EndColumn},
        [{string, {Line, Column, {EndLine, EndColumn}, PreviousEnd},
          unicode:characters_to_binary(Chars), [$` | around(Lexing)]} | Acc], Lexing);
lex([$$ | Rest], Line, Column, PreviousEnd, Acc, Lexing) ->
    {Char, Rest1, EndColumn} = char_body(Rest, Line, Column, Lexing),
    refuse_word_after_character(Rest1, Line, EndColumn),
    lex(Rest1, Line, EndColumn, {Line, EndColumn},
        [{char, {Line, Column, {Line, EndColumn}, PreviousEnd}, Char, around(Lexing)} | Acc],
        Lexing);
lex([Char | _] = Input, Line, Column, PreviousEnd, Acc, Lexing)
  when Char >= $a, Char =< $z; Char =:= $_ ->
    {Name, Rest} = word(Input, Line, Column),
    EndColumn = Column + length(Name),
    lex(Rest, Line, EndColumn, {Line, EndColumn},
        [word_token(Name, {Line, Column, {Line, EndColumn}, PreviousEnd}, Lexing) | Acc],
        Lexing);
lex([Char | _] = Input, Line, Column, PreviousEnd, Acc, Lexing)
  when Char >= $A, Char =< $Z ->
    {Name, Rest} = word(Input, Line, Column),
    EndColumn = Column + length(Name),
    lex(Rest, Line, EndColumn, {Line, EndColumn},
        [{typename, {Line, Column, {Line, EndColumn}, PreviousEnd}, name(Name, Lexing)} | Acc],
        Lexing);
lex(Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    case symbol_at(Input, ?SYMBOLS) of
        {Symbol, Rest, Length} ->
            EndColumn = Column + Length,
            lex(Rest, Line, EndColumn, {Line, EndColumn},
                [{Symbol, {Line, Column, {Line, EndColumn}, PreviousEnd}} | Acc],
                braces_counted(Symbol, Lexing));
        none ->
            %% report §2.1: a character that begins no token, `#` with no
            %% `(` after it among them
            error_at(Line, Column, 'illegal-character', illegal(hd(Input)),
                     illegal_help(Input, Lexing))
    end.

%% Report §2.5: Lexing after a symbol, a hole's own `{` and `}` counted.
braces_counted('{', #lexing{hole = #open_hole{braces = Braces} = Hole} = Lexing) ->
    Lexing#lexing{hole = Hole#open_hole{braces = Braces + 1}};
braces_counted('}', #lexing{hole = #open_hole{braces = Braces} = Hole} = Lexing) ->
    Lexing#lexing{hole = Hole#open_hole{braces = Braces - 1}};
braces_counted(_Symbol, Lexing) ->
    Lexing.

%% Report §11.5: the help of the character Input begins with, which begins
%% no token: a `#` before a `{` writes a map as another language does; an
%% `@external` declares a foreign function as Gleam does (§4.7); a `\` in
%% a hole before a quote was meant as a string's quote; and one before
%% anything else as text, which a raw string takes.
illegal_help([$#, ${ | _], _Lexing) ->
    "a map is made by `Map.fromList([#(k, v)])`";
illegal_help("@external" ++ _, _Lexing) ->
    "a foreign function is declared `foreign fn now() : Int = \"erlang:system_time/0\"`";
illegal_help([$\\, Quote | _], #lexing{hole = #open_hole{} = Hole})
  when Quote =:= $"; Quote =:= $' ->
    hole_help(none, Hole);
illegal_help([$\\ | _], #lexing{hole = #open_hole{}}) ->
    "a raw string, between backticks, takes a backslash as written";
illegal_help(_Input, _Lexing) ->
    undefined.

%% Report §2.1, §11: a character that begins no token as its refusal names
%% it, between backquotes, or, one every escape escapes, a format
%% character, by its code point, as a control character is named
%% (refused/4), so that none stands unseen in the line.
illegal(Char) ->
    case ern_literal:is_escaped(Char) of
        true -> ["illegal character U+", string:pad(integer_to_list(Char, 16), 4, leading, $0)];
        false -> io_lib:format("illegal character `~ts`", [[Char]])
    end.

%%
%% Comments
%%

%% Report §2.5: no comment stands in a hole.
no_comment_in_hole(_Line, _Column, #lexing{hole = none}) ->
    ok;
no_comment_in_hole(Line, Column, #lexing{hole = #open_hole{}}) ->
    error_at(Line, Column, 'malformed-hole', "a hole holds no comment").

%% A comment between tokens, kept as a token where the lexing asks for
%% comments.
lex_comment(Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    no_comment_in_hole(Line, Column, Lexing),
    {Text, Rest, EndLine, EndColumn} = comment(Input, Line, Column),
    Position = {Line, Column, {EndLine, EndColumn}, PreviousEnd},
    lex(Rest, EndLine, EndColumn, PreviousEnd,
        with_comment(Lexing#lexing.comments, Text, Position, Acc), Lexing).

%% Report §2.2: the comment Input begins with, a `//` or `////` comment,
%% which runs to the end of its line, or a block comment: its text, what
%% follows it, and the line and the column it ends at. The lexer reads a
%% comment between tokens and one among a doc block's lines by it.
comment("/*" ++ Rest, Line, Column) ->
    block_comment(Rest, 1, Line, Column + 2, Line, Column, "*/");
comment(Input, Line, Column) ->
    {Text, Rest} = line(Input),
    {Text, Rest, Line, Column + length(Text)}.

%% Report §2.2: a doc block, of `///` lines or of `//!` lines, Kind, whose
%% first line's text is Input, a token of its own; with `comments`, the
%% comments among its lines follow it. A doc comment after a token on its
%% line is an error.
lex_doc(Kind, Input, Line, Column, PreviousEnd, Acc, Lexing) ->
    no_comment_in_hole(Line, Column, Lexing),
    not is_after_token(Acc, Line)
        orelse error_at(Line, Column, 'trailing-doc-comment',
                        ["a doc comment `", opener(Kind), "` stands on a line of its own; a note"
                         " after code is written `//`"]),
    {DocLines, Comments, Rest, EndLine} = doc_block(Kind, Input, Line, Column, PreviousEnd, [], []),
    Token = {Kind, {Line, Column, {EndLine, 1}, PreviousEnd}, DocLines},
    Among = case Lexing#lexing.comments of
                true -> Comments;
                false -> []
            end,
    lex(Rest, EndLine, 1, {EndLine, 1}, Among ++ [Token | Acc], Lexing).

opener(doc) -> "///";
opener(module_doc) -> "//!".

%% Report §2.2: whether a token stands before this point on the line.
is_after_token([{Kind, _, _} | Before], Line)
  when Kind =:= comment; Kind =:= doc; Kind =:= module_doc ->
    is_after_token(Before, Line);
is_after_token([Token | _], Line) ->
    {_, _, {EndLine, _}, _} = position(Token),
    EndLine =:= Line;
is_after_token([], _Line) ->
    false.

with_comment(true, Text, Position, Acc) ->
    [{comment, Position, unicode:characters_to_binary(Text)} | Acc];
with_comment(false, _Text, _Position, Acc) ->
    Acc.

%% Report §2.2: a doc block's lines, from the text after the first one's
%% `///` or `//!`, Input: each line of its Kind after it with no token
%% between, whatever blank lines and comments stand among them. One space
%% after the `///` or the `//!` is dropped. Answers the lines, the comments
%% among them as tokens, reversed, the rest from the line after the last
%% one, and that line's number. Lines and Comments gather in reverse, so
%% that a block's cost grows with its lines and its comments.
doc_block(Kind, Input, Line, Column, PreviousEnd, Lines, Comments) ->
    Content = case Input of [$\s | Rest] -> Rest; _ -> Input end,
    {Text, Rest1} = line(Content),
    Lines1 = [{Line, Column, unicode:characters_to_binary(Text)} | Lines],
    %% Rest1 is the line's line feed and what follows, or nothing, so no
    %% column is read before the next line's
    case next_doc_line(Kind, Rest1, Line, Column, PreviousEnd, []) of
        {yes, Rest2, NextLine, NextColumn, Among} ->
            doc_block(Kind, Rest2, NextLine, NextColumn, PreviousEnd, Lines1, Among ++ Comments);
        no ->
            {lists:reverse(Lines1), Comments, after_newline(Rest1), Line + 1}
    end.

line(Input) -> line(Input, []).

line([$\n | _] = Rest, Acc) -> {ern_diagnostic:without_return(lists:reverse(Acc)), Rest};
line([], Acc) -> {ern_diagnostic:without_return(lists:reverse(Acc)), []};
line([Char | Rest], Acc) -> line(Rest, [Char | Acc]).

after_newline([$\n | Rest]) -> Rest;
after_newline(Rest) -> Rest.

%% The next line of a doc block of Kind, past blank lines and comments, the
%% comments gathered reversed: the text after its `///` or `//!`, where it
%% stands, and the comments; no where a token, the end of the input or a
%% doc comment of the other kind comes first.
next_doc_line(Kind, [$\n | Rest], Line, _Column, PreviousEnd, Comments) ->
    next_doc_line(Kind, Rest, Line + 1, 1, PreviousEnd, Comments);
next_doc_line(Kind, [Char | Rest], Line, Column, PreviousEnd, Comments)
  when Char =:= $\s; Char =:= $\t; Char =:= $\r ->
    next_doc_line(Kind, Rest, Line, Column + 1, PreviousEnd, Comments);
next_doc_line(Kind, "////" ++ _ = Input, Line, Column, PreviousEnd, Comments) ->
    among_comment(Kind, Input, Line, Column, PreviousEnd, Comments);
next_doc_line(doc, "///" ++ Rest, Line, Column, _PreviousEnd, Comments) ->
    {yes, Rest, Line, Column, Comments};
next_doc_line(module_doc, "//!" ++ Rest, Line, Column, _PreviousEnd, Comments) ->
    {yes, Rest, Line, Column, Comments};
next_doc_line(_Kind, "///" ++ _, _Line, _Column, _PreviousEnd, _Comments) ->
    no;
next_doc_line(_Kind, "//!" ++ _, _Line, _Column, _PreviousEnd, _Comments) ->
    no;
next_doc_line(Kind, "//" ++ _ = Input, Line, Column, PreviousEnd, Comments) ->
    among_comment(Kind, Input, Line, Column, PreviousEnd, Comments);
next_doc_line(Kind, "/*" ++ _ = Input, Line, Column, PreviousEnd, Comments) ->
    among_comment(Kind, Input, Line, Column, PreviousEnd, Comments);
next_doc_line(_Kind, _Input, _Line, _Column, _PreviousEnd, _Comments) ->
    no.

%% A comment among a doc block's lines, and the next line after it.
among_comment(Kind, Input, Line, Column, PreviousEnd, Comments) ->
    {Text, Rest, EndLine, EndColumn} = comment(Input, Line, Column),
    Comment = {comment, {Line, Column, {EndLine, EndColumn}, PreviousEnd},
               unicode:characters_to_binary(Text)},
    next_doc_line(Kind, Rest, EndLine, EndColumn, PreviousEnd, [Comment | Comments]).

%% Report §2.2: a doc block's text, its lines joined by line feeds.
-spec doc_text([doc_line()]) -> unicode:unicode_binary().
doc_text(DocLines) ->
    iolist_to_binary(lists:join(<<"\n">>, [Text || {_, _, Text} <- DocLines])).

%% A block comment's text, from its `/*` to its `*/`, gathered reversed in
%% Seen as it is read, each of its lines without a carriage return at its
%% end, as a doc block's and a raw string's are, and what follows it.
block_comment([], _Depth, _Line, _Column, StartLine, StartColumn, _Seen) ->
    unfinished_at(StartLine, StartColumn, 'unclosed-delimiter', "the block comment never closes");
block_comment("*/" ++ Rest, 1, Line, Column, _StartLine, _StartColumn, Seen) ->
    {lists:reverse("/*" ++ Seen), Rest, Line, Column + 2};
block_comment("*/" ++ Rest, Depth, Line, Column, StartLine, StartColumn, Seen) ->
    block_comment(Rest, Depth - 1, Line, Column + 2, StartLine, StartColumn, "/*" ++ Seen);
block_comment("/*" ++ Rest, Depth, Line, Column, StartLine, StartColumn, Seen) ->
    block_comment(Rest, Depth + 1, Line, Column + 2, StartLine, StartColumn, "*/" ++ Seen);
block_comment([$\r, $\n | Rest], Depth, Line, Column, StartLine, StartColumn, Seen) ->
    block_comment([$\n | Rest], Depth, Line, Column + 1, StartLine, StartColumn, Seen);
block_comment([$\n | Rest], Depth, Line, _Column, StartLine, StartColumn, Seen) ->
    block_comment(Rest, Depth, Line + 1, 1, StartLine, StartColumn, [$\n | Seen]);
block_comment([Char | Rest], Depth, Line, Column, StartLine, StartColumn, Seen) ->
    block_comment(Rest, Depth, Line, Column + 1, StartLine, StartColumn, [Char | Seen]).

%%
%% Numbers, report §2.5: int = decimal | "0x" hexdigit {["_"] hexdigit} |
%% "0o" ... | "0b" ...; float = decimal ("." decimal [exponent] | exponent); decimal =
%% digit {["_"] digit}. Returns the kind, the value, the rest, and the
%% column after the text, underscores counted.
%%

number([$0, Prefix | Rest], Line, Column) when Prefix =:= $x; Prefix =:= $o; Prefix =:= $b ->
    {Base, Name} = case Prefix of
                       $x -> {16, "a hexadecimal"};
                       $o -> {8, "an octal"};
                       $b -> {2, "a binary"}
                   end,
    {Digits, Consumed, Rest1} = digits(Rest, fun(Char) -> digit_value(Char) < Base end),
    case {Digits, Rest} of
        {[], [$_ | _]} ->
            error_at(Line, Column + 2, 'misplaced-underscore', "`_` must stand between two digits");
        {[], _} ->
            error_at(Line, Column, 'empty-base-prefix',
                     [$`, $0, Prefix, $`] ++ " needs " ++ Name ++ " digit");
        _ -> ok
    end,
    EndColumn = Column + 2 + Consumed,
    case Rest1 of
        [Char | _] when Char =/= $_ ->
            case is_word_char(Char) of
                true -> error_at(Line, EndColumn, 'digit-outside-base',
                                 [$`, Char, $`] ++ " is not " ++ Name ++ " digit");
                false -> ok
            end;
        _ ->
            ok
    end,
    {int, list_to_integer(Digits, Base), Rest1, EndColumn};
number([$0, Prefix | _], Line, Column) when Prefix =:= $X; Prefix =:= $O; Prefix =:= $B ->
    error_at(Line, Column, 'uppercase-base-prefix',
             "a base prefix is lowercase: `0" ++ [Prefix + 32, $`]);
number(Input, Line, Column) ->
    {Whole, WholeWidth, AfterWhole} = digits(Input, fun is_digit/1),
    case AfterWhole of
        [$., Digit | _] when Digit >= $0, Digit =< $9 ->
            {Fraction, FractionWidth, AfterFraction} = digits(tl(AfterWhole), fun is_digit/1),
            {Exponent, ExponentWidth, AfterExponent} = exponent(AfterFraction),
            Text = Whole ++ "." ++ Fraction ++ Exponent,
            {float, float_value(Text, Line, Column), AfterExponent,
             Column + WholeWidth + 1 + FractionWidth + ExponentWidth};
        _ ->
            case exponent(AfterWhole) of
                {"", 0, _} ->
                    {int, list_to_integer(Whole), AfterWhole, Column + WholeWidth};
                %% report §2.5: an exponent alone makes a float, `1e10`;
                %% the host reads a float only with its point
                {Exponent, ExponentWidth, AfterExponent} ->
                    {float, float_value(Whole ++ ".0" ++ Exponent, Line, Column), AfterExponent,
                     Column + WholeWidth + ExponentWidth}
            end
    end.

%% Report §2.5: nothing word-like directly after a number.
refuse_word_after_number([$_ | _], Line, Column) ->
    error_at(Line, Column, 'misplaced-underscore', "`_` must stand between two digits");
refuse_word_after_number([Next | _], Line, Column) ->
    case is_word_char(Next) of
        true -> error_at(Line, Column, 'letter-after-number',
                         [$`, Next, $`] ++ " cannot follow a number directly");
        false -> ok
    end;
refuse_word_after_number([], _, _) ->
    ok.

%% A float literal's value, rounded to the nearest Float. One that rounds
%% beyond the largest finite Float is an error at the literal (report §2.5);
%% one that rounds below the smallest is 0.0.
float_value(Text, Line, Column) ->
    try
        list_to_float(Text)
    catch
        error:badarg ->
            error_at(Line, Column, 'float-too-large',
                     "the float literal is beyond the largest finite Float")
    end.

%% The digits IsDigit accepts, a single `_` allowed between two of them:
%% the digits without it, the characters consumed, and the rest. An `_`
%% that does not stand between two digits is left in the rest.
digits(Input, IsDigit) ->
    digits(Input, IsDigit, [], 0).

digits([$_, Digit | Rest], IsDigit, Acc, Consumed) when Acc =/= [] ->
    case IsDigit(Digit) of
        true -> digits(Rest, IsDigit, [Digit | Acc], Consumed + 2);
        false -> {lists:reverse(Acc), Consumed, [$_, Digit | Rest]}
    end;
digits([Digit | Rest] = Input, IsDigit, Acc, Consumed) ->
    case IsDigit(Digit) of
        true -> digits(Rest, IsDigit, [Digit | Acc], Consumed + 1);
        false -> {lists:reverse(Acc), Consumed, Input}
    end;
digits([], _, Acc, Consumed) ->
    {lists:reverse(Acc), Consumed, []}.

is_digit(Char) -> digit_value(Char) < 10.

is_hex(Char) -> digit_value(Char) < 16.

digit_value(Char) when Char >= $0, Char =< $9 -> Char - $0;
digit_value(Char) when Char >= $a, Char =< $f -> Char - $a + 10;
digit_value(Char) when Char >= $A, Char =< $F -> Char - $A + 10;
digit_value(_) -> 99.

exponent([Marker, Sign, Digit | Rest]) when (Marker =:= $e orelse Marker =:= $E),
                                            (Sign =:= $+ orelse Sign =:= $-),
                                            Digit >= $0, Digit =< $9 ->
    {Digits, Consumed, Rest1} = digits([Digit | Rest], fun is_digit/1),
    {[Marker, Sign | Digits], Consumed + 2, Rest1};
exponent([Marker, Digit | Rest]) when (Marker =:= $e orelse Marker =:= $E),
                                      Digit >= $0, Digit =< $9 ->
    {Digits, Consumed, Rest1} = digits([Digit | Rest], fun is_digit/1),
    {[Marker | Digits], Consumed + 1, Rest1};
exponent(Rest) ->
    {"", 0, Rest}.

%%
%% Strings and characters, report §2.5. Both take the escapes, and a line
%% break stands in neither.
%%

%% Report §2.5: a string's text, parted where the string ends, before its
%% holes are read: at the first Quote, the one that opened it, that no `\`
%% passes over, in a hole as in the text; or, where none stands before it,
%% at the line's end or the input's.
string_end([$\\, Char | Rest], Quote, Body) when Char =/= $\n, Char =/= $\r ->
    string_end(Rest, Quote, [Char, $\\ | Body]);
string_end([Char | _] = After, Quote, Body) when Char =:= Quote; Char =:= $\n; Char =:= $\r ->
    {lists:reverse(Body), After};
string_end([Char | Rest], Quote, Body) ->
    string_end(Rest, Quote, [Char | Body]);
string_end([], _Quote, Body) ->
    {lists:reverse(Body), []}.

%% What follows a string's closing quote; After is what stands where the
%% string's text ends, at BodyEnd, the string beginning at Column. Only a
%% line break or the input's end stands there but the quote.
after_string([], Line, Column, _BodyEnd) ->
    error_at(Line, Column, 'unclosed-delimiter', "the string literal never closes");
after_string([Char | _], Line, _Column, BodyEnd) when Char =:= $\n; Char =:= $\r ->
    error_at(Line, BodyEnd, 'line-break-in-literal', "a line break in a string literal",
             "use `\\n`");
after_string([_Quote | Rest], _Line, _Column, _BodyEnd) ->
    Rest.

%% A string's parts, read from its text alone (string_end/3), and the
%% column after them. After is what follows the text, which an escape that
%% the text's end cuts short names; Chars is the text run being read and
%% Parts the parts before it, both reversed.
string_body([], _After, _Quote, _Line, Column, Chars, Parts, _Lexing) ->
    {lists:reverse(with_text(Chars, Parts)), Column};
string_body([$\\, ${ | Rest], After, Quote, Line, Column, Chars, Parts, Lexing) ->
    {Hole, Rest1, EndColumn} = hole(Rest, After, Quote, Line, Column, Lexing),
    string_body(Rest1, After, Quote, Line, EndColumn, [], [Hole | with_text(Chars, Parts)],
                Lexing);
string_body([$\\], After, _Quote, Line, Column, _Chars, _Parts, Lexing) ->
    After =/= [] orelse cut_short(string, Lexing),
    escape(After, Line, Column, string);
string_body([$\\ | Rest], After, Quote, Line, Column, Chars, Parts, Lexing) ->
    {Char, Rest1, Length} = escape(Rest, Line, Column, string),
    string_body(Rest1, After, Quote, Line, Column + 1 + Length, [Char | Chars], Parts, Lexing);
string_body([Char | Rest], After, Quote, Line, Column, Chars, Parts, Lexing) ->
    string_body(Rest, After, Quote, Line, Column + 1, [Char | Chars], Parts, Lexing).

%% The parts read so far with the text run Chars, where it is not empty.
with_text([], Parts) -> Parts;
with_text(Chars, Parts) -> [unicode:characters_to_binary(lists:reverse(Chars)) | Parts].

%% Report §2.5: a string between quotes is a `string` token where it holds
%% no hole, and an `interpolation` where it holds one.
quoted(Position, [], Opened) -> {string, Position, <<>>, Opened};
quoted(Position, [Text], Opened) when is_binary(Text) -> {string, Position, Text, Opened};
quoted(Position, Parts, Opened) -> {interpolation, Position, Parts, Opened}.

%% The quotes of the strings open around the text at hand.
around(#lexing{hole = none}) -> [];
around(#lexing{hole = #open_hole{opened = Opened}}) -> Opened.

%% Report §2.5: a hole after its `\{`, which stands at Column in a string
%% between Quotes: its tokens, read as they are outside a string, from
%% Input, the string's text after the `\{`, After what follows that text;
%% the rest of it, and the column after the hole's `}`.
hole(Input, After, Quote, Line, Column, Lexing) ->
    Start = Column + 2,
    Open = #open_hole{line = Line, column = Column, opened = [Quote | around(Lexing)],
                      ended_by = ended_by(After, Lexing)},
    {Tokens, Rest, EndColumn} =
        lex(Input, Line, Start, {Line, Start}, [], Lexing#lexing{hole = Open}),
    {{hole, {Line, Column, {Line, EndColumn}, {Line, Column}}, Tokens}, Rest, EndColumn}.

%% What ends the text of a string, After what follows it: where nothing
%% does, the end of the text around its hole, or the input's, which ends
%% the line.
ended_by([], #lexing{hole = #open_hole{ended_by = EndedBy}}) -> EndedBy;
ended_by([Quote | _], _Lexing) when Quote =:= $"; Quote =:= $' -> Quote;
ended_by(_After, _Lexing) -> line.

%% Report §2.5: a hole that holds no expression, or that the string's end
%% or the line's meets before its `}`, a token of its own cut short there
%% among them, refused at its `\{` with the help of what is cut
%% (hole_help/2). More input finishes none.
-spec malformed_hole(cut(), #open_hole{}) -> no_return().
malformed_hole(Cut, #open_hole{line = Line, column = Column} = Hole) ->
    error_at(Line, Column, 'malformed-hole', "`\\{` needs an expression followed by `}`",
             hole_help(Cut, Hole)).

%% Report §11.5: the help of a hole that is refused. No raw string holds
%% the quote that ends the text, and where both quotes are open around the
%% hole none is left for a string in it, so its value is bound outside it.
-spec hole_help(cut(), #open_hole{}) -> string().
hole_help(Cut, #open_hole{ended_by = line}) when Cut =/= none ->
    "a hole stands on one line; bind its value with a `let` first";
hole_help(character, #open_hole{ended_by = Quote}) ->
    "the quote is written `$\\" ++ [Quote] ++ "` in a hole";
hole_help(string, #open_hole{ended_by = Quote}) ->
    "the quote is written `\\" ++ [Quote] ++ "` in a hole";
hole_help(Cut, #open_hole{opened = Opened}) when Cut =:= raw_string; length(Opened) =:= 2 ->
    "bind the hole's value with a `let` first";
hole_help(_Cut, #open_hole{opened = [Quote]}) ->
    {Around, Within} = case Quote of
                           $" -> {"`\"...\"`", "`'...'`"};
                           $' -> {"`'...'`", "`\"...\"`"}
                       end,
    "a string in a hole takes the other quote, " ++ Within ++ " in " ++ Around
        ++ "; a raw string takes `\\{` as written".

%% Report §2.5: a token that the end of the text cuts short. In a hole the
%% text is the string's around it, so the hole has no `}`; outside one the
%% token's own refusal follows.
cut_short(_Cut, #lexing{hole = none}) -> ok;
cut_short(Cut, #lexing{hole = Hole}) -> malformed_hole(Cut, Hole).

%% Report §2.5: everything up to the next backtick, a line break being a
%% line feed and a carriage return before it dropped.
raw_body([], _Line, _Column, StartLine, StartColumn, _Acc, Lexing) ->
    cut_short(raw_string, Lexing),
    unfinished_at(StartLine, StartColumn, 'unclosed-delimiter', "the raw string never closes");
raw_body([$` | Rest], Line, Column, _StartLine, _StartColumn, Acc, _Lexing) ->
    {lists:reverse(Acc), Rest, Line, Column + 1};
raw_body([$\r, $\n | Rest], Line, _Column, StartLine, StartColumn, Acc, Lexing) ->
    raw_body(Rest, Line + 1, 1, StartLine, StartColumn, [$\n | Acc], Lexing);
raw_body([$\n | Rest], Line, _Column, StartLine, StartColumn, Acc, Lexing) ->
    raw_body(Rest, Line + 1, 1, StartLine, StartColumn, [$\n | Acc], Lexing);
raw_body([Char | Rest], Line, Column, StartLine, StartColumn, Acc, Lexing) ->
    raw_body(Rest, Line, Column + 1, StartLine, StartColumn, [Char | Acc], Lexing).

%% Report §2.5: a character literal after its `$`, which stands at Column:
%% the code point, the rest, and the column after the literal. It holds one
%% character or escape and has no closing quote, so a quote after the `$`
%% is the character; whitespace is none, a space having an escape of a
%% character literal's own, and more input finishes no `$` that has none.
char_body([$\\, $s | Rest], _Line, Column, _Lexing) ->
    {$\s, Rest, Column + 3};
char_body([$\\ | Rest], Line, Column, Lexing) ->
    Rest =/= [] orelse cut_short(character, Lexing),
    {Char, Rest1, Length} = escape(Rest, Line, Column + 1, character),
    {Char, Rest1, Column + 2 + Length};
char_body([Char | Rest], _Line, Column, _Lexing)
  when Char =/= $\s, Char =/= $\t, Char =/= $\n, Char =/= $\r ->
    {Char, Rest, Column + 2};
char_body(After, Line, Column, Lexing) ->
    After =/= [] orelse cut_short(character, Lexing),
    error_at(Line, Column, 'empty-character', "`$` needs a character after it",
             "a space is written `$\\s`, a tab `$\\t` and a line feed `$\\n`").

%% Report §2.5: nothing word-like directly after a character literal, so
%% that `$ab` is not read as `$a` and `b`.
refuse_word_after_character([Next | _], Line, Column) ->
    case is_word_char(Next) of
        true -> error_at(Line, Column, 'letter-after-character',
                         [$`, Next, $`] ++ " cannot follow a character literal directly");
        false -> ok
    end;
refuse_word_after_character([], _, _) ->
    ok.

%% After the backslash: the code point, the rest, and the characters the
%% escape took after the backslash. Literal says which literal it stands in,
%% for an unknown escape's help.
escape([$' | Rest], _Line, _Column, _Literal) -> {$', Rest, 1};
escape([$" | Rest], _Line, _Column, _Literal) -> {$", Rest, 1};
escape([$\\ | Rest], _Line, _Column, _Literal) -> {$\\, Rest, 1};
escape([$n | Rest], _Line, _Column, _Literal) -> {$\n, Rest, 1};
escape([$r | Rest], _Line, _Column, _Literal) -> {$\r, Rest, 1};
escape([$t | Rest], _Line, _Column, _Literal) -> {$\t, Rest, 1};
escape([$u, ${ | Rest], Line, Column, _Literal) ->
    {Hex, Rest1} = lists:splitwith(fun is_hex/1, Rest),
    case {Hex, Rest1} of
        {[], _} -> error_at(Line, Column, 'malformed-unicode-escape',
                            "`\\u{` needs one to six hexadecimal digits");
        {_, [$} | Rest2]} when length(Hex) =< 6 ->
            CodePoint = list_to_integer(Hex, 16),
            case CodePoint =< 16#10FFFF
                andalso not (CodePoint >= 16#D800 andalso CodePoint =< 16#DFFF) of
                true -> {CodePoint, Rest2, 3 + length(Hex)};
                false ->
                    error_at(Line, Column, 'non-scalar-escape',
                             "`\\u{" ++ Hex ++ "}` is not a Unicode scalar value")
            end;
        _ -> error_at(Line, Column, 'malformed-unicode-escape',
                      "`\\u{` needs one to six hexadecimal digits followed by `}`")
    end;
escape([Char | _], Line, Column, _Literal) when Char =:= $\n; Char =:= $\r ->
    error_at(Line, Column, 'line-break-in-literal', "a line break cannot follow `\\`", "use `\\n`");
escape([Char | _], Line, Column, Literal) ->
    error_at(Line, Column, 'unknown-escape', io_lib:format("unknown escape `\\~ts`", [[Char]]),
             unknown_escape_help(Char, Literal));
escape([], Line, Column, _Literal) ->
    error_at(Line, Column, 'unclosed-delimiter', "the input ends inside an escape").

%% Report §11.5, §2.5: the help of the unknown escape of Char lists the
%% escapes of the literal it stands in, and the one that writes any code
%% point, and in a string names the raw string, which takes a backslash as
%% written; a string's `\(` is Swift's interpolation.
unknown_escape_help($(, string) ->
    "a hole is written `\\{...}`";
unknown_escape_help(_Char, string) ->
    "the escapes are `\\'`, `\\\"`, `\\\\`, `\\n`, `\\r`, `\\t` and `\\u{...}`, which"
    " writes any code point, a bell as `\\u{7}`; a raw string, between backticks,"
    " takes a backslash as written";
unknown_escape_help(_Char, character) ->
    "the escapes are `\\'`, `\\\"`, `\\\\`, `\\n`, `\\r`, `\\t`, `\\s` and `\\u{...}`, which"
    " writes any code point, a bell as `\\u{7}`".

%%
%% Words: identifiers, type names, reserved words, bool literals, wildcard.
%%

%% Report §2.3: a word is at most 255 characters long.
word(Input, Line, Column) ->
    {Name, Rest} = lists:splitwith(fun is_word_char/1, Input),
    case length(Name) =< 255 of
        true -> {Name, Rest};
        false -> error_at(Line, Column, 'name-too-long', "a name is at most 255 characters long")
    end.

is_word_char(Char) -> (Char >= $a andalso Char =< $z) orelse (Char >= $A andalso Char =< $Z)
                      orelse (Char >= $0 andalso Char =< $9) orelse Char =:= $_.

word_token("_", Position, _) -> {'_', Position};
word_token("true", Position, _) -> {bool, Position, true};
word_token("false", Position, _) -> {bool, Position, false};
word_token(Name, Position, Lexing) ->
    Atom = name(Name, Lexing),
    case lists:member(Atom, ?RESERVED) of
        true -> {Atom, Position};
        false -> {ident, Position, Atom}
    end.

%% A name as the atom a token carries; under `no_new_names`, one the host
%% has not met is the stand-in, and no atom is made.
name(Name, #lexing{no_new_names = true}) ->
    try list_to_existing_atom(Name) catch error:badarg -> '$unmet' end;
name(Name, #lexing{no_new_names = false}) ->
    list_to_atom(Name).

%%
%% Symbols
%%

symbol_at(_Input, []) ->
    none;
symbol_at(Input, [Text | Texts]) ->
    case lists:prefix(Text, Input) of
        true -> {list_to_atom(Text), lists:nthtail(length(Text), Input), length(Text)};
        false -> symbol_at(Input, Texts)
    end.

%% A token is a tuple whose shape is the lexer's own, its symbol first, its
%% kind or the reserved word or the symbol it is, and then its position.
-spec symbol(token()) -> atom().
symbol(Token) -> element(1, Token).

-spec position(token()) -> position().
position(Token) -> element(2, Token).

%%
%% Errors
%%

%% Report §11.5: each refusal with its error code, one of Appendix I's.
-spec error_at(pos_integer(), pos_integer(), ern_error_code:code(), io_lib:chars()) ->
          no_return().
error_at(Line, Column, ErrorCode, Message) ->
    error_at(Line, Column, ErrorCode, Message, undefined).

-spec error_at(pos_integer(), pos_integer(), ern_error_code:code(), io_lib:chars(),
               string() | undefined) -> no_return().
error_at(Line, Column, ErrorCode, Message, Help) ->
    Diagnostic = diagnostic(Line, Column, ErrorCode, lists:flatten(Message), false),
    throw({lex_error, Diagnostic#diagnostic{help = Help}}).

%% Report §11.2, §2.5: a raw string and a block comment may span lines, so
%% more input can finish one, and the diagnostic says so; a string between
%% quotes and a character literal may not, and an unfinished one is an error
%% whatever follows.
-spec unfinished_at(pos_integer(), pos_integer(), ern_error_code:code(), string()) ->
          no_return().
unfinished_at(Line, Column, ErrorCode, Message) ->
    throw({lex_error, diagnostic(Line, Column, ErrorCode, Message, true)}).

%% A diagnostic at the character at Line and Column.
diagnostic(Line, Column, ErrorCode, Message, Incomplete) ->
    #diagnostic{span = {Line, Column, {Line, Column + 1}}, code = ErrorCode, message = Message,
                incomplete = Incomplete}.
