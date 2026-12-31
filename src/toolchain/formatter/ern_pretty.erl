%% The layout ern_format builds, and the printer that lays it out in 100
%% columns (report §11.6), less those of what stands before each of its
%% lines in the file, as a doc block's indentation and `/// ` stand before
%% an example's. It is Wadler's prettier printer, evaluated strictly as
%% Lindig's is, with what §11.6's layout needs beside it: alignment to a
%% column, a layout made for the indentation it begins at, as Leijen's
%% `nesting` is, a choice between two layouts made on the first line of
%% the first, a bracket whose first item keeps its line where what follows
%% that item fits on the line of its closing brace, and a trailing comment
%% that ends its line.
%%
%% A layout is text, a list of layouts one after the other, or one of these:
%%   line             a space on one line, a line break when the group
%%                    around it breaks
%%   hardline         a line break always; a group holding one breaks
%%   blank            a blank line where a line break falls here
%%   {nest, N, Inner}   Inner's line breaks indent N more
%%   {align, Inner}     Inner's line breaks indent to the column it begins at
%%   {nesting, LayoutOf}  the layout LayoutOf gives for the indentation of
%%                    the line it stands on
%%
%%   {group, Inner}     Inner on one line when that fits, else every break taken
%%   {bracket, Inner}   a group, which a fit after it takes flat, so that of
%%                      two brackets on a line the first breaks
%%   {choice, Kind, First, Second}  First when its first line fits and ends
%%                    as the Kind asks (accept/3), else Second
%%   {whole, Inner}   Inner, which a clauses choice's First holds whole on
%%                    the line it begins
%%
%%   {hug_first, Opening, Following, Otherwise}  Opening, a bracket's
%%                    opening and its first item, which opens a brace, then
%%                    Following, the items after it and the closing
%%                    bracket, when Opening's first line fits and ends in
%%                    that brace and Following fits flat on the line of
%%                    its closing; else Otherwise
%%   {suffix, Text}   Text at the end of the line, which then ends
%%   {comment, Text}  a comment, not counted in the line's width where the
%%                    line ends after it
-module(ern_pretty).

-export([render/1, render/2]).

-export_type([layout/0]).

-type layout() :: unicode:unicode_binary()
                | [layout()]
                | line | hardline | blank
                | {nest, integer(), layout()}
                | {align, layout()}
                | {nesting, fun((integer()) -> layout())}
                | {group, layout()}
                | {bracket, layout()}
                | {choice, hug | branch | body | lambda_body | alternative | result
                         | block_result | clauses,
                   layout(), layout()}
                | {whole, layout()}
                | {hug_first, layout(), layout(), layout()}
                | {suffix, unicode:unicode_binary()}
                | {comment, unicode:unicode_binary()}.

-define(WIDTH, 100).

%% The printer's state: the columns a line may fill; the column, and the
%% one the line's last code ended at, which is what a line that ends in a
%% comment is measured by (report §11.6); a line break not yet written (its
%% indentation, and whether a blank line goes with it); the line being
%% written, reversed, the lines finished, reversed, and whether anything
%% was written; the trailing comments waiting for the line's end; and, in
%% a choice's trial, whether the first line of a text of several passed the
%% width, and whether its mark was reached.
%%
%% The mark is not a layout but what the trial puts after the choice's
%% first layout, so that a choice inside it, whose own trial is over, marks
%% nothing.
-record(printer, {width = ?WIDTH, column = 0, code_column = 0, pending = none, line = [],
                  lines = [], started = false, suffixes = [], trial = false, passed = false,
                  marked = false}).

%% The text a layout lays out, each line without the spaces the layout
%% wrote at its end, ending in a line feed.
-spec render(layout()) -> unicode:unicode_binary().
render(Layout) ->
    render(Layout, 0).

%% The text a layout lays out where Before columns of other text stand
%% before each of its lines, so that the lines fit within the 100 counted
%% from the first of them; Before is negative where columns the text was
%% laid out with are taken from each of its lines.
-spec render(layout(), integer()) -> unicode:unicode_binary().
render(Layout, Before) ->
    Printer = print([{0, break, Layout}], #printer{width = ?WIDTH - Before}),
    Lines = lists:reverse([finish_line(Printer) | Printer#printer.lines]),
    unicode:characters_to_binary([lists:join($\n, Lines), $\n]).

%%
%% The printer: a stack of {Indent, Mode, Layout}, Mode flat or break.
%%

print([], Printer) ->
    Printer;
print([{Indent, Mode, Layout} | Rest], Printer) ->
    case Layout of
        Text when is_binary(Text) ->
            Written = text(Text, Indent, Printer),
            print(Rest, case is_space(Text) of
                            true -> Written;
                            false -> Written#printer{code_column = Written#printer.column}
                        end);
        Layouts when is_list(Layouts) ->
            print([{Indent, Mode, Part} || Part <- Layouts] ++ Rest, Printer);
        line when Mode =:= flat -> print(Rest, text(<<" ">>, Indent, Printer));
        line -> print(Rest, newline(Indent, Printer));
        hardline -> print(Rest, newline(Indent, Printer));
        blank -> print(Rest, blank(Printer));
        mark -> print(Rest, Printer#printer{marked = true});
        {nest, More, Inner} -> print([{Indent + More, Mode, Inner} | Rest], Printer);
        {align, Inner} -> print([{column(Printer), Mode, Inner} | Rest], Printer);
        {nesting, LayoutOf} -> print([{Indent, Mode, LayoutOf(Indent)} | Rest], Printer);
        {bracket, Inner} -> print([{Indent, Mode, {group, Inner}} | Rest], Printer);
        {group, Inner} when Mode =:= flat -> print([{Indent, flat, Inner} | Rest], Printer);
        {group, Inner} ->
            Room = Printer#printer.width - column(Printer),
            GroupMode = case fits(Room, [{Indent, flat, Inner} | Rest]) of
                            true -> flat;
                            false -> break
                        end,
            print([{Indent, GroupMode, Inner} | Rest], Printer);
        {choice, _, First, _} when Mode =:= flat -> print([{Indent, flat, First} | Rest], Printer);
        {hug_first, Opening, Following, _} when Mode =:= flat ->
            print([{Indent, flat, [Opening, Following]} | Rest], Printer);
        {hug_first, Opening, Following, Otherwise} ->
            Group = {Indent, break, {group, Following}},
            case hugged_first(Indent, Opening, Following, Rest, Printer) of
                true -> print([{Indent, break, Opening}, Group | Rest], Printer);
                false -> print([{Indent, break, Otherwise} | Rest], Printer)
            end;
        {choice, Kind, First, Second} ->
            case accept(Kind, [{Indent, break, First}, {Indent, break, mark} | Rest], Printer) of
                true -> print([{Indent, break, First} | Rest], Printer);
                false -> print([{Indent, break, Second} | Rest], Printer)
            end;
        %% a clauses choice's trial of its table catches what this throws,
        %% so the table it takes holds every whole on its line
        {whole, Inner} ->
            case accept(whole, [{Indent, Mode, Inner}, {Indent, Mode, mark} | Rest], Printer) of
                true -> print([{Indent, Mode, Inner} | Rest], Printer);
                false -> throw(not_whole)
            end;
        {suffix, Text} ->
            print(Rest, Printer#printer{suffixes = [Text | Printer#printer.suffixes]});
        {comment, Text} ->
            Written = text(Text, Indent, Printer),
            print(Rest, Written#printer{passed = Printer#printer.passed})
    end.

%% Report §11.6: a first item that opens a brace keeps the bracket's line
%% where that line fits up to the brace and the items after it fit after
%% the closing brace on its line. A trial of the bracket's line, as a
%% hug's; then Following must fit flat, as a group asks of its line, on
%% the line the brace closes, which is read from the end of Opening, so
%% that what stands inside the braces is laid out once.
hugged_first(Indent, Opening, Following, Rest, Printer) ->
    Group = {Indent, break, {group, Following}},
    accept(hug, [{Indent, break, Opening}, {Indent, break, mark}, Group | Rest], Printer)
        andalso case last_line(Opening, Indent, []) of
                    {broken, LineIndent, Tail} ->
                        fits(Printer#printer.width - LineIndent,
                             [{LineIndent, flat, Tail}, {Indent, flat, Following} | Rest]);
                    _ -> false
                end.

%% The last line of a layout printed in break mode at Indent, After
%% following it: {broken, LineIndent, Tail}, the indentation of its last
%% line break and what stands after it; {whole, Tail} where it holds no
%% line break; unknown where a group, an alignment or the like decides
%% it. A choice is read as its first layout, which a hug_first's trial of
%% the line that ends in its brace takes for each choice on the way to the
%% brace's close: a lambda's body, and a call's or a constructor's last
%% item.
last_line(Text, _Indent, After) when is_binary(Text) ->
    {whole, [Text | After]};
last_line(Layouts, Indent, After) when is_list(Layouts) ->
    last_line_of(lists:reverse(Layouts), Indent, After);
last_line(hardline, Indent, After) ->
    {broken, Indent, After};
last_line(blank, _Indent, After) ->
    {whole, After};
last_line({Kind, _} = Comment, _Indent, After) when Kind =:= suffix; Kind =:= comment ->
    {whole, [Comment | After]};
last_line({nest, More, Inner}, Indent, After) ->
    last_line(Inner, Indent + More, After);
last_line({choice, _, First, _}, Indent, After) ->
    last_line(First, Indent, After);
last_line(_, _Indent, _After) ->
    unknown.

last_line_of([Last | Earlier], Indent, After) ->
    case last_line(Last, Indent, After) of
        {whole, Tail} -> last_line_of(Earlier, Indent, Tail);
        Line -> Line
    end;
last_line_of([], _Indent, After) ->
    {whole, After}.

%%
%% Writing
%%

column(#printer{pending = {Indent, _}}) -> Indent;
column(#printer{column = Column}) -> Column.

%% Spaces that would begin a line are dropped: indentation is the
%% printer's. A trailing comment ends its line, so code after one on the
%% same line starts a new line first.
text(Text, Indent, #printer{suffixes = [_ | _], pending = none} = Printer) ->
    case is_space(Text) of
        true -> Printer;
        false -> text(Text, Indent, newline(Indent, Printer))
    end;
text(Text, _Indent, #printer{pending = {BreakIndent, Blank}} = Printer) ->
    case is_space(Text) of
        true -> Printer;
        false ->
            Lines = case Blank of
                        true -> [<<>>, finish_line(Printer) | Printer#printer.lines];
                        false -> [finish_line(Printer) | Printer#printer.lines]
                    end,
            Printer1 = Printer#printer{pending = none, lines = Lines, suffixes = [],
                                       line = [binary:copy(<<" ">>, BreakIndent)],
                                       column = BreakIndent, code_column = BreakIndent},
            append(Text, Printer1)
    end;
text(Text, _Indent, #printer{started = false} = Printer) ->
    case is_space(Text) of
        true -> Printer;
        false -> append(Text, Printer#printer{started = true})
    end;
%% A space the layout writes after one it wrote is one space: a block
%% comment is kept apart from what follows it by a space of its own, which
%% a space the layout puts there anyway joins.
text(Text, _Indent, #printer{line = [Last | _]} = Printer)
  when Text =:= <<" ">>, Last =:= <<" ">> ->
    Printer;
text(Text, _Indent, Printer) ->
    append(Text, Printer).

append(Text, #printer{width = Width, column = Column, passed = Passed} = Printer) ->
    Appended = Printer#printer{line = [Text | Printer#printer.line], started = true},
    case binary:split(Text, <<"\n">>, [global]) of
        [One] -> Appended#printer{column = Column + columns(One)};
        [First | Later] -> Appended#printer{column = columns(lists:last(Later)),
                                            passed = Passed orelse Column + columns(First) > Width}
    end.

%% A line break, not written until text follows it, so that two in a row
%% make one, the later's indentation winning, and one at the very end
%% makes none. In a trial, the first line ends here.
newline(_Indent, #printer{started = false} = Printer) ->
    Printer;
newline(_Indent, #printer{trial = true} = Printer) ->
    throw({first_line, Printer});
newline(Indent, #printer{pending = {_, Blank}} = Printer) ->
    Printer#printer{pending = {Indent, Blank}};
newline(Indent, Printer) ->
    Printer#printer{pending = {Indent, false}}.

blank(#printer{pending = {Indent, _}} = Printer) -> Printer#printer{pending = {Indent, true}};
blank(Printer) -> Printer.

%% The spaces the layout wrote at a line's end are dropped; a text keeps
%% the spaces it was written with, as a doc line does (report §11.6).
finish_line(#printer{line = Line, suffixes = Suffixes}) ->
    unicode:characters_to_binary([lists:reverse(without_laid_spaces(Line)),
                                  lists:reverse(Suffixes)]).

without_laid_spaces([Text | Rest] = Line) ->
    case is_space(Text) of
        true -> without_laid_spaces(Rest);
        false -> Line
    end;
without_laid_spaces([]) ->
    [].

is_space(<<>>) -> true;
is_space(<<" ", Rest/binary>>) -> is_space(Rest);
is_space(_) -> false.

%% The columns a text takes, one a code point (report §11.5).
columns(Text) ->
    length(unicode:characters_to_list(Text)).

%%
%% Fitting
%%

%% Whether what the stack writes up to its first line break fits in Room
%% columns: the group asked about flat, what follows it in the mode it has,
%% so that a group after it, which may yet break, ends the line at its
%% first break, as Prettier's printer has it; a bracket after it is taken
%% flat, since the first of two brackets on a line breaks first.
%%
%% No line ends inside a flat group, at a hard line break, within a text or
%% at a comment that the group goes on after. A body, a branch or a result
%% choice after the group may begin the next line, so the line may end
%% there; a head's result choice stands inside its parameters' bracket
%% (ern_format), whose own fit, taken flat, reads it flat.
%%
%% After is what the stack wrote since the line's last code: the columns of
%% the comments and the spaces, which count where code follows them on the
%% line, and whether a space came last, which another joins; or ended,
%% after a comment that ends the line or holds a line break.
fits(Room, Stack) ->
    fits(Room, Stack, {0, false}).

fits(Room, _, _) when Room < 0 -> false;
fits(_, [], _) -> true;
fits(Room, [{Indent, Mode, Layout} | Rest], After) ->
    case Layout of
        Text when is_binary(Text) ->
            case is_space(Text) of
                true -> fits(Room, Rest, spaced(After));
                false -> fits_code(Room, Text, Mode, Rest, After)
            end;
        Layouts when is_list(Layouts) ->
            fits(Room, [{Indent, Mode, Part} || Part <- Layouts] ++ Rest, After);
        line when Mode =:= flat -> After =/= ended andalso fits(Room, Rest, spaced(After));
        hardline when Mode =:= flat -> false;
        _ when Layout =:= line; Layout =:= hardline -> true;
        _ when Layout =:= blank; Layout =:= mark -> fits(Room, Rest, After);
        {nest, More, Inner} -> fits(Room, [{Indent + More, Mode, Inner} | Rest], After);
        {align, Inner} -> fits(Room, [{Indent, Mode, Inner} | Rest], After);
        {nesting, LayoutOf} -> fits(Room, [{Indent, Mode, LayoutOf(Indent)} | Rest], After);
        {group, Inner} -> fits(Room, [{Indent, Mode, Inner} | Rest], After);
        {bracket, Inner} -> fits(Room, [{Indent, flat, Inner} | Rest], After);
        {choice, hug, First, _} -> fits(Room, [{Indent, Mode, First} | Rest], After);
        {choice, _, First, _} when Mode =:= flat ->
            fits(Room, [{Indent, Mode, First} | Rest], After);
        {choice, _, _, _} -> true;
        {whole, Inner} when Mode =:= flat -> fits(Room, [{Indent, Mode, Inner} | Rest], After);
        %% a clause's head is laid out up to its arrow, as it is where the
        %% body begins the next line
        {whole, _} -> true;
        {hug_first, Opening, Following, _} ->
            fits(Room, [{Indent, Mode, [Opening, Following]} | Rest], After);
        {comment, Text} ->
            case binary:match(Text, <<"\n">>) of
                nomatch -> fits(Room, Rest, commented(After, columns(Text)));
                _ -> fits(Room, Rest, ended)
            end;
        {suffix, _} -> fits(Room, Rest, ended)
    end.

%% The same from a text of code, with which the comments and the spaces
%% before it on the line count; one that holds a line break ends the line
%% there.
fits_code(_Room, _Text, Mode, _Rest, ended) ->
    Mode =/= flat;
fits_code(Room, Text, Mode, Rest, {Columns, _}) ->
    case binary:split(Text, <<"\n">>) of
        [One] -> fits(Room - Columns - columns(One), Rest, {0, false});
        [First, _] -> Mode =/= flat andalso Room - Columns - columns(First) >= 0
    end.

spaced(ended) -> ended;
spaced({Columns, true}) -> {Columns, true};
spaced({Columns, false}) -> {Columns + 1, true}.

commented(ended, _More) -> ended;
commented({Columns, _}, More) -> {Columns + More, false}.

%% A construct's clauses are a table where a trial of the table holds
%% every body whole on its arrow's line (report §11.6). What follows the
%% clauses begins a line, so the trial ends with them.
accept(clauses, [Table | _], Printer) ->
    try print([Table], Printer) of
        _ -> true
    catch
        throw:not_whole -> false
    end;
%% A choice takes its first layout when a trial of it, written up to its
%% first line break, fits, and ends as its kind asks. It reaches the mark
%% where it holds the first layout whole.
%%
%%   hug, branch   it ends in the brace that opens what runs over lines
%%   body          a `let`'s: it reaches the mark, or ends in a brace or
%%                 `then`
%%   lambda_body   it reaches the mark or ends in a brace; not in `then`,
%%                 since an `else` at the lambda's line would read as what
%%                 follows the lambda
%%   alternative   a type's one alternative: it reaches the mark, or ends
%%                 in `(`, where a doc block breaks its bracket
%%   result        a head's result type: it reaches the mark, on a line
%%                 that fits up to the head's `=`
%%   block_result  a lambda's result type before a block: it reaches the
%%                 mark and ends in the block's brace
%%   whole         no choice, a layout of its own: it reaches its mark
accept(Kind, Stack, Printer) ->
    Start = case Printer#printer.pending of
                {Indent, _} ->
                    Printer#printer{pending = none, column = Indent, code_column = Indent,
                                    line = [], started = true};
                none ->
                    Printer#printer{line = []}
            end,
    Trial = Start#printer{trial = true, passed = false, marked = false},
    Tried = try print(Stack, Trial) catch throw:{first_line, Stopped} -> Stopped end,
    Written = string:trim(unicode:characters_to_binary(lists:reverse(Tried#printer.line)),
                          trailing, " "),
    Tried#printer.code_column =< Tried#printer.width andalso not Tried#printer.passed andalso
        case Kind of
            _ when Kind =:= hug; Kind =:= branch -> ends_in_brace(Written);
            _ when Kind =:= whole; Kind =:= result -> Tried#printer.marked;
            block_result -> Tried#printer.marked andalso ends_in_brace(Written);
            body -> Tried#printer.marked orelse ends_in_brace(Written)
                        orelse ends_with(Written, <<" then">>);
            lambda_body -> Tried#printer.marked orelse ends_in_brace(Written);
            alternative -> Tried#printer.marked orelse ends_with(Written, <<"(">>)
        end.

%% The `{` of the character literal `${` opens nothing (report §2.5). The
%% layout writes no other `{` directly after a `$`.
ends_in_brace(Text) ->
    ends_with(Text, <<"{">>) andalso not ends_with(Text, <<"${">>).

ends_with(Text, Ending) ->
    string:find(Text, Ending, trailing) =:= Ending.
