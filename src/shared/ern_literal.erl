%% A value as Ernest writes its literal, report §2.5 and Appendix E.9: a
%% float's shortest digits laid out, and a string and a character with the
%% escapes they need. The runtime's printer of values (ern_show),
%% `Float.toString`, the parser's helps, which write a pattern back, and
%% the lexer's, which writes an escape, each write a literal so, and the
%% rule is written once, here, with the set of the characters every escape
%% escapes (is_escaped/1), a job's own escape of a text that is no literal
%% (control_free/1), and §2.1's set of the characters that no source holds
%% (is_in_no_source/1).
%%
%% A text is escaped by a walk of its binary that appends to its answer
%% (escaped/3), which a fault's cause is written by too
%% (ern_show:controls/2), so that writing a large text holds the text and
%% its answer and no list of its characters.
-module(ern_literal).

-export([float_text/1, string_text/1, string_text/2, char_text/1, char_text/2, escape/2, escaped/3,
         is_escaped/1, control_free/1, hex_byte/1, is_in_no_source/1,
         is_bidirectional_or_separator/1]).

%% Report Appendix E.9: the shortest digits that read back as the same
%% value, which float_to_list/2's `short` gives, written plain from 0.0001
%% to below 1.0e16 and as one digit, the point, the rest and the exponent
%% beyond, the exponent's sign only when negative. It is Erlang, since the
%% runtime's printer needs the same layout
%% (the log's *The Principles Review of 2026-10-09, the Judgments*).
-spec float_text(float()) -> string().
float_text(Float) when Float < 0 -> [$- | float_text(-Float)];
float_text(Float) when Float == 0 -> "0.0";
float_text(Float) ->
    {Digits, Point} = digits(float_to_list(Float, [short])),
    case Float >= 1.0e-4 andalso Float < 1.0e16 of
        true -> plain(Digits, Point);
        false -> scientific(Digits, Point)
    end.

%% The significant digits of short's text, and where the point stands among
%% them: the value is 0.Digits times ten to Point.
digits(Short) ->
    {Mantissa, Exponent} = case string:split(Short, "e") of
                               [Before, After] -> {Before, list_to_integer(After)};
                               [Before] -> {Before, 0}
                           end,
    [Whole, Fraction] = string:split(Mantissa, "."),
    All = Whole ++ Fraction,
    Leading = length(lists:takewhile(fun(Char) -> Char =:= $0 end, All)),
    Digits = lists:reverse(lists:dropwhile(fun(Char) -> Char =:= $0 end,
                                           lists:reverse(lists:nthtail(Leading, All)))),
    {Digits, length(Whole) - Leading + Exponent}.

plain(Digits, Point) when Point =< 0 ->
    "0." ++ lists:duplicate(-Point, $0) ++ Digits;
plain(Digits, Point) when Point >= length(Digits) ->
    Digits ++ lists:duplicate(Point - length(Digits), $0) ++ ".0";
plain(Digits, Point) ->
    {Whole, Fraction} = lists:split(Point, Digits),
    Whole ++ "." ++ Fraction.

scientific([First | Rest], Point) ->
    [First, $. | case Rest of [] -> "0"; _ -> Rest end] ++ "e" ++ integer_to_list(Point - 1).

-spec string_text(unicode:unicode_binary()) -> unicode:unicode_binary().
string_text(Text) ->
    string_text(Text, []).

%% Report §2.5, §11.5: a string as a literal in a hole writes it, Around
%% the quotes of the strings open around the hole: between the quote that
%% none of them has, a double one where either is free, and between
%% backticks, as its source wrote it, where both are open.
-spec string_text(unicode:unicode_binary(), [char()]) -> unicode:unicode_binary().
string_text(Text, Around) ->
    case [$", $'] -- Around of
        [Quote | _] ->
            Escape = fun(Char) -> escape(Char, [Quote | Around]) end,
            <<(escaped(Text, Escape, <<Quote>>))/binary, Quote>>;
        [] ->
            <<$`, Text/binary, $`>>
    end.

%% Report §2.5, Appendix E.1: a character after its `$`, a space as `$\s`
%% and each quote as itself, `$'`; in a hole, where Around holds the quotes
%% of the strings open around it, each of those as its escape, `$\"`.
-spec char_text(char()) -> unicode:chardata().
char_text(Char) ->
    char_text(Char, []).

-spec char_text(char(), [char()]) -> unicode:chardata().
char_text($\s, _Around) -> "$\\s";
char_text(Char, Around) -> [$$, escape(Char, Around)].

%% Report §2.5: the escapes a literal needs, Opened the quotes of the
%% strings the character stands in, `[]` for none. Report Appendix E.1,
%% §2.1: a character every escape escapes (is_escaped/1) is written as
%% `\u{...}`, `"a\u{FEFF}b"`.
-spec escape(char(), [char()]) -> unicode:chardata().
escape(Quote, Opened) when Quote =:= $"; Quote =:= $' ->
    case lists:member(Quote, Opened) of
        true -> [$\\, Quote];
        false -> [Quote]
    end;
escape($\\, _) -> "\\\\";
escape($\n, _) -> "\\n";
escape($\t, _) -> "\\t";
escape($\r, _) -> "\\r";
escape(Char, _) ->
    case is_escaped(Char) of
        true -> code_point_escape(Char);
        false -> [Char]
    end.

%% Report §2.5: a character as `\u{...}` writes it, its code point in hex,
%% upper case and unpadded, `\u{1B}`, `\u{202E}`.
code_point_escape(Char) -> "\\u{" ++ integer_to_list(Char, 16) ++ "}".

%% Text, appended to Acc, with each character as Escape writes it, which
%% answers `[Char]` for a character written as itself. A run of such
%% characters is appended as the bytes Text holds, taken whole where the
%% run ends, so that the walk makes no list of the characters. A text that
%% is not UTF-8 matches no clause and raises.
-spec escaped(unicode:unicode_binary(), fun((char()) -> unicode:chardata()), binary()) ->
          unicode:unicode_binary().
escaped(Text, Escape, Acc) ->
    escaped(Text, Text, 0, Escape, Acc).

%% Rest is what is left of Text, and the run not yet appended begins at
%% Start, a byte of Text.
escaped(<<Char/utf8, Rest/binary>>, Text, Start, Escape, Acc) ->
    case Escape(Char) of
        [Char] ->
            escaped(Rest, Text, Start, Escape, Acc);
        Escaped ->
            Next = byte_size(Text) - byte_size(Rest),
            Run = binary:part(Text, Start, Next - byte_size(<<Char/utf8>>) - Start),
            escaped(Rest, Text, Next, Escape,
                    <<Acc/binary, Run/binary, (unicode:characters_to_binary(Escaped))/binary>>)
    end;
escaped(<<>>, Text, Start, _, Acc) ->
    <<Acc/binary, (binary:part(Text, Start, byte_size(Text) - Start))/binary>>.

%% Report §2.1, §11, Appendix E.1: a character every escape of a written
%% value escapes, a literal's and a fault's cause's, `\u{FEFF}` (escape/2,
%% ern_show:controls/2), the job's own (control_free/1) and JSON's
%% (ern_conf:quoted/1): each character §2.1 refuses in source and each
%% format character, Unicode's general category Cf. A bidirectional control
%% is a format character, so the set is the control characters, U+0000 to
%% U+001F and U+007F to U+009F, the format characters, and the line and the
%% paragraph separators, U+2028 and U+2029. The category is the host's
%% table's, unicode_util's, as Char's properties are (the log's *A Format
%% Character Is Escaped, Decided*), and no character below U+00A0, where
%% none is a format character, is looked up.
-spec is_escaped(char()) -> boolean().
is_escaped(Char) when Char < 16#20; Char >= 16#7F, Char =< 16#9F -> true;
is_escaped(Char) when Char < 16#A0 -> false;
is_escaped(16#2028) -> true;
is_escaped(16#2029) -> true;
is_escaped(Char) -> unicode_util:category(Char) =:= {other, format}.

%% Report §11, §2.1: a text as a job writes it on standard output, on
%% standard error or in a file it writes, in the job's own escape: each
%% control character, each format character and each line or paragraph
%% separator (is_escaped/1) as its bytes in UTF-8, each `\xHH`, and every
%% other character, a backslash among them, as itself; a text that holds
%% none is as it was. An Io.Invalid that holds a job's words is written so
%% too (ern_io:invalid/1), and the path in an Io.BadFile
%% (ern_io:path_error/2).
-spec control_free(unicode:chardata()) -> string().
control_free(Text) ->
    lists:append([case is_escaped(Char) of
                      true -> lists:append([hex_byte(Byte)
                                            || <<Byte>> <= unicode:characters_to_binary([Char])]);
                      false -> [Char]
                  end || Char <- unicode:characters_to_list(Text)]).

%% A byte in the job's own escape, `\xHH`.
-spec hex_byte(byte()) -> string().
hex_byte(Byte) ->
    lists:flatten(io_lib:format("\\x~2.16.0B", [Byte])).

%% Report §2.1: a character that no source holds, wherever it stands: a
%% control character but tab, line feed and carriage return, a
%% bidirectional control and a line or a paragraph separator.
-spec is_in_no_source(char()) -> boolean().
is_in_no_source(Char) when Char =:= $\t; Char =:= $\n; Char =:= $\r -> false;
is_in_no_source(Char) when Char < 16#20; Char >= 16#7F, Char =< 16#9F -> true;
is_in_no_source(Char) -> is_bidirectional_or_separator(Char).

%% Report §2.1: a bidirectional control, U+061C, U+200E, U+200F, U+202A to
%% U+202E and U+2066 to U+2069, or a line or a paragraph separator, U+2028
%% and U+2029, which an excerpt draws as U+FFFD
%% (ern_diagnostic:shown/1). It is no class of the character's, and
%% Char.isControl keeps the control characters alone.
-spec is_bidirectional_or_separator(char()) -> boolean().
is_bidirectional_or_separator(Char) when Char < 16#061C; Char > 16#2069 ->
    false;
is_bidirectional_or_separator(Char) ->
    lists:member(Char, [16#061C, 16#200E, 16#200F, 16#2028, 16#2029])
        orelse (Char >= 16#202A andalso Char =< 16#202E)
        orelse (Char >= 16#2066 andalso Char =< 16#2069).
