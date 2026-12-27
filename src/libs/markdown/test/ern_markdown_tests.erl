%% The library's reading (report Appendix G.2) from the Erlang side, where
%% its work and the memory it holds can be measured: the host's count of
%% the reductions of a parse, and of the words a process holds at each of
%% its collections. libs/markdown's own cases hold what it reads.
-module(ern_markdown_tests).

-include_lib("eunit/include/eunit.hrl").

%% report Appendix G.2, and CLAUDE.md's *What the user wants of Ernest*: the
%% work of `Markdown.parse`, which every page is read with, grows with a
%% list's items and not with their square. The work is the host's count of
%% the reductions of the parse, for a list of 1,000 items and for eight
%% times as many. Work that grows with the items grows eight times. The host
%% charges an append a reduction for some twenty elements it copies, so a
%% square of copies is a small part of the reductions at these sizes, and
%% grew them near ten times; the bound is a tenth over eight. A regression
%% test, seen to fail without the mend: each item was appended to the items
%% read and its leaves to theirs
list_parse_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      One = list_reductions(1000),
                      ?assert(list_reductions(8000) < 8.8 * One)
                  end}.

%% The reductions of `Markdown.parse` over a list of Count items, `- a`
%% each, which it reads as one list of them, in a run's process of its own,
%% whose error handler loads the units the parse calls at their first call
%% (report §11.2); a list of one item makes those calls before the count
%% begins.
list_reductions(Count) ->
    Self = self(),
    Text = binary:copy(<<"- a\n">>, Count),
    ok = ern_rt:run_main(
           fun() ->
               {Parse, 1} = ern_code:function('ern@markdown', ['Markdown', parse]),
               [{'Items', 'None', [_]}] = apply('ern@markdown', Parse, [<<"- a\n">>]),
               {reductions, Before} = erlang:process_info(self(), reductions),
               [{'Items', 'None', Items}] = apply('ern@markdown', Parse, [Text]),
               {reductions, After} = erlang:process_info(self(), reductions),
               Count = length(Items),
               Self ! {reductions, After - Before}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(reductions).

%% report Appendix G.2, §10: `Markdown.parse` reads a paragraph's inlines
%% in one pass over its bytes, so that its work grows with the text and not
%% with its square: four times at four times the text. Each shape is read
%% at 2,000 bytes and at 8,000, and the host's count of the reductions of
%% the parse grows under eight times. A regression test, seen to fail
%% without the mend: each run of marks, bracket and backtick run that
%% nothing closed, and each `](` whose destination did not end, was searched
%% to the text's end, and a link's text found was read a second time; the
%% work grew 13 to 16 times, and 7.9 for backtick runs of growing size.
inlines_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      Shapes = inline_shapes(),
                      Small = parse_reductions([Shape(2000) || {_, Shape} <- Shapes]),
                      Large = parse_reductions([Shape(8000) || {_, Shape} <- Shapes]),
                      Over = [{Name, One, Four}
                              || {{Name, _}, One, Four} <- lists:zip3(Shapes, Small, Large),
                                 Four >= 8 * One],
                      ?assertEqual([], Over)
                  end}.

%% Each shape the inline reader once read in time that grew with the
%% square of its text, as a paragraph of about Size bytes: runs of marks
%% that open emphasis nothing closes, brackets and images that open no
%% link, brackets nested, destinations that do not end, links nested in a
%% link's text, and backtick runs that nothing closes, of one size after a
%% backslash and of growing sizes.
inline_shapes() ->
    Repeated = fun(Unit) -> fun(Size) -> binary:copy(Unit, Size div byte_size(Unit)) end end,
    [{marks, Repeated(<<"*a ">>)},
     {underscores, Repeated(<<"_a ">>)},
     {strong_marks, Repeated(<<"**a ">>)},
     {alternating_marks, Repeated(<<"*a _a ">>)},
     {brackets, Repeated(<<"[a ">>)},
     {images, Repeated(<<"![a ">>)},
     {nested_brackets,
      fun(Size) -> iolist_to_binary([binary:copy(<<"[">>, Size div 2), "a",
                                     binary:copy(<<"]">>, Size div 2)]) end},
     {open_destinations, Repeated(<<"[a](">>)},
     {destinations, Repeated(<<"[a](b">>)},
     {nested_links,
      fun(Size) -> iolist_to_binary([binary:copy(<<"[">>, Size div 5), "a",
                                     binary:copy(<<"](u)">>, Size div 5)]) end},
     {escaped_ticks, Repeated(<<"\\``a">>)},
     {growing_ticks, fun(Size) -> growing_ticks(1, Size, []) end}].

%% Runs of backticks of sizes 1, 2, 3 and on, an `a` after each, to about
%% Size bytes.
growing_ticks(Run, Size, Acc) when Size =< Run ->
    iolist_to_binary(lists:reverse(Acc));
growing_ticks(Run, Size, Acc) ->
    growing_ticks(Run + 1, Size - Run - 1, [[binary:copy(<<"`">>, Run), "a"] | Acc]).

%% The reductions of `Markdown.parse` over each text, in a run's process as
%% list_reductions/1 counts them, which a text of each kind of inline and
%% of block makes the first calls in.
parse_reductions(Texts) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {Parse, 1} = ern_code:function('ern@markdown', ['Markdown', parse]),
               First = <<"*a* **b** `c` [d](e \"f\") ![g](<h>) <i:j>\n\n"
                         "> a\n\n+ b\n1. c\n\n  d\n\n|e|\n|-|\n|f|\n">>,
               [_ | _] = apply('ern@markdown', Parse, [First]),
               Self ! {reductions, [text_reductions(Parse, Text) || Text <- Texts]}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(reductions).

text_reductions(Parse, Text) ->
    {reductions, Before} = erlang:process_info(self(), reductions),
    [_ | _] = apply('ern@markdown', Parse, [Text]),
    {reductions, After} = erlang:process_info(self(), reductions),
    After - Before.

%% report Appendix G.2, §10: `Markdown.parse` reads each line once, and a
%% container's part of it once, so that its work grows with the text and
%% not with its nesting or its square: four times at four times the text.
%% Each shape is read at 4,000 bytes and at 16,000, and the host's count of
%% the reductions of the parse grows under eight times. A regression test,
%% seen to fail without the mend: each container read its lines again from
%% the one around it, and an item searched its blank lines for the next
%% line at each, so that `>` repeated 4,000 times took 2.1 s and 16,000
%% times 34 s; and each blank line read every item open, so that 16,000
%% bytes of items nested in items and blank lines took 1.4 s.
blocks_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      Shapes = block_shapes(),
                      Small = parse_reductions([Shape(4000) || {_, Shape} <- Shapes]),
                      Large = parse_reductions([Shape(16000) || {_, Shape} <- Shapes]),
                      Over = [{Name, One, Four}
                              || {{Name, _}, One, Four} <- lists:zip3(Shapes, Small, Large),
                                 Four >= 8 * One],
                      ?assertEqual([], Over)
                  end}.

%% Each shape the block reader once read in time that grew with the square
%% of its text, as a text of about Size bytes: quotes nested in quotes,
%% items in items of each kind of marker, blank lines in an item, blank
%% lines after items nested in items, in a code block of the innermost, in
%% a quote around them and with a quote between them, and a table whose
%% rows each lack the cells of all its columns but one.
block_shapes() ->
    Repeated = fun(Unit) -> fun(Size) -> binary:copy(Unit, Size div byte_size(Unit)) end end,
    [{quotes, Repeated(<<">">>)},
     {bullets, Repeated(<<"+ ">>)},
     {numbers, Repeated(<<"1. ">>)},
     {blank_lines,
      fun(Size) -> iolist_to_binary(["- a\n", binary:copy(<<"\n">>, Size), "  b"]) end},
     {blank_lines_after_items, nested(<<"+ ">>, <<"a\n">>, <<"\n">>)},
     {blank_lines_in_code, nested(<<"+ ">>, <<"```\n">>, <<"\n">>)},
     {blank_lines_in_a_quote,
      fun(Size) -> iolist_to_binary(["> ", (nested(<<"+ ">>, <<"a\n">>, <<">\n">>))(Size)]) end},
     {blank_lines_over_a_quote,
      fun(Size) -> iolist_to_binary([binary:copy(<<"+ ">>, Size div 6), "> ",
                                     (nested(<<"+ ">>, <<"a\n">>, <<"\n">>))(Size div 3 * 2)])
      end},
     {short_rows, fun short_rows/1}].

%% A text of about Size bytes, half of it the containers' marks on one line
%% with First after them, and half the lines after it, each Line.
nested(Marks, First, Line) ->
    fun(Size) ->
        iolist_to_binary([binary:copy(Marks, Size div (2 * byte_size(Marks))), First,
                          binary:copy(Line, Size div (2 * byte_size(Line)))])
    end.

%% A table of Size div 8 columns and as many rows, each of one cell.
short_rows(Size) ->
    Columns = Size div 8,
    iolist_to_binary([binary:copy(<<"|a">>, Columns), "|\n",
                      binary:copy(<<"|-">>, Columns), "|\n",
                      binary:copy(<<"|b\n">>, Columns)]).

%% report Appendix G.2, §10: `Markdown.render`, with styles and without, and
%% `Markdown.roff` lay a document out in work that grows with the document
%% and what they write, at any depth of emphasis, of images, of lists and
%% of quotes: four times at four times the text. Each shape is parsed at
%% 4,000 bytes and at 16,000, and the host's count of the reductions of
%% each layout of it grows under eight times. A regression test, seen to
%% fail without the mend: the layouts copied what each level of nesting
%% held at each level around it, and read each link's text whole, and the
%% work grew 8.3 to 16 times; and each row of a paragraph had a margin for
%% each quote and item around it, past any width, and the work grew near
%% 16 times.
layouts_without_a_square_test_() ->
    {timeout, 60, fun() ->
                      Shapes = layout_shapes(),
                      Small = layout_reductions([Shape(4000) || {_, Shape} <- Shapes]),
                      Large = layout_reductions([Shape(16000) || {_, Shape} <- Shapes]),
                      Over = [{Name, Layout, One, Four}
                              || {{Name, _}, Ones, Fours} <- lists:zip3(Shapes, Small, Large),
                                 {Layout, One, Four} <- lists:zip3([plain, styled, roff], Ones,
                                                                   Fours),
                                 Four >= 8 * One],
                      ?assertEqual([], Over)
                  end}.

%% Each shape a layout once wrote in time that grew with the square of its
%% depth, as a text of about Size bytes: emphasis and strong emphasis
%% nested in each other, images nested in images, items nested in items,
%% and quotes nested in quotes, each around a word, and items and quotes
%% around a paragraph of many lazy lines, whose rows a hard break ends.
layout_shapes() ->
    [{emphasis,
      fun(Size) -> iolist_to_binary([binary:copy(<<"*a **b ">>, Size div 14),
                                     binary:copy(<<"c** d* ">>, Size div 14)]) end},
     {images,
      fun(Size) -> iolist_to_binary([binary:copy(<<"![">>, Size div 6), "a",
                                     binary:copy(<<"](u)">>, Size div 6)]) end},
     {items, fun(Size) -> iolist_to_binary([binary:copy(<<"+ ">>, Size div 2), "a"]) end},
     {quotes, fun(Size) -> iolist_to_binary([binary:copy(<<">">>, Size), " a"]) end},
     {items_of_rows, nested(<<"+ ">>, <<"a\\\n">>, <<"b\\\n">>)},
     {quotes_of_rows, nested(<<">">>, <<"a\\\n">>, <<"b\\\n">>)}].

%% The reductions of `Markdown.render` without styles and with them, at 80
%% columns, and of `Markdown.roff`, over each text's blocks, in a run's
%% process as list_reductions/1 counts them, which a text of each kind
%% makes the first calls in.
layout_reductions(Texts) ->
    Self = self(),
    ok = ern_rt:run_main(
           fun() ->
               {Parse, 1} = ern_code:function('ern@markdown', ['Markdown', parse]),
               {Render, 3} = ern_code:function('ern@markdown', ['Markdown', render]),
               {Roff, 2} = ern_code:function('ern@markdown', ['Markdown', roff]),
               Manual = {'Manual', <<"x">>, <<"1">>, [], <<"x">>, <<"x">>},
               Layouts = [fun(Blocks) -> apply('ern@markdown', Render, [Blocks, 80, 'Plain']) end,
                          fun(Blocks) -> apply('ern@markdown', Render, [Blocks, 80, 'Styled']) end,
                          fun(Blocks) -> apply('ern@markdown', Roff, [Blocks, Manual]) end],
               First = apply('ern@markdown', Parse, [<<"> *a **b `c`** d*\n\n+ [e](f)\n">>]),
               _ = [Layout(First) || Layout <- Layouts],
               Self ! {reductions,
                       [[layout_reductions(Layout, apply('ern@markdown', Parse, [Text]))
                         || Layout <- Layouts]
                        || Text <- Texts]}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(reductions).

layout_reductions(Layout, Blocks) ->
    {reductions, Before} = erlang:process_info(self(), reductions),
    [_ | _] = Layout(Blocks),
    {reductions, After} = erlang:process_info(self(), reductions),
    After - Before.

%% report Appendix G.2, §10: `Markdown.parse` and `Markdown.located` hold, as
%% they read, what they have read for their answer and the lines still to
%% read, and let a line go once its block is read. Each reads 2,000
%% sections, a heading, a paragraph, a list and a code block each, whose
%% lines take under half the words of what is read from them, so a reading
%% holds about its answer at most; the bound, a quarter over the answer's
%% words with the stack counted, leaves room for the block being read. A
%% regression test, seen to fail without the mend: each recursed once per
%% block, held the lines after every block until the text ended and
%% gathered both answers, 1.7 times its own.
parse_holds_what_it_reads_test_() ->
    Section = <<"## Section\n\nA paragraph with *emphasis*, **strong** words, `code` and a\n"
                "[link](https://example.org/), which runs over a second line.\n\n"
                "- one item\n- another item with `code`\n- the last item\n\n"
                "```ernest\nlet x = 1\n```\n\n">>,
    {timeout, 60, fun() ->
                      Over = [{Function, Held, Words} || Function <- [parse, located],
                                                         {Held, Words} <- [held(Function, Section)],
                                                         Held > Words * 5 div 4],
                      ?assertEqual([], Over)
                  end}.

%% report Appendix G.2, §10: `Markdown.parse` reads a paragraph's inlines
%% from the paragraph's bytes, and holds as it reads them its answer and
%% what it has read for it, which is under half its answer's words. It
%% reads one paragraph of 2,000 pieces, each with emphasis, strong
%% emphasis, a code span and a link, and the bound is twice the answer's
%% words. A regression test, seen to fail without the mend: the reader held
%% the paragraph as lists of its characters, and copies of them, near three
%% times its answer here.
paragraph_held_test_() ->
    Piece = <<"A paragraph with *emphasis*, **strong** words, `code` and a\n"
              "[link](https://example.org/), which runs over a second line.\n">>,
    {timeout, 60, fun() ->
                      {Held, Words} = held(parse, Piece),
                      ?assert(Held < 2 * Words)
                  end}.

%% The most words `Markdown.Function` holds at a collection, its stack among
%% them, and its answer's words, as it reads 2,000 copies of Piece in a
%% process whose every collection is a full one (`fullsweep_after` 0), so
%% that each counts all the process holds, which the host's trace of its
%% collections reads. A run's process makes the calls that load the units
%% first, reading one copy (report §11.2), as list_reductions/1 has it, and
%% is the trace's receiver.
held(Function, Piece) ->
    Self = self(),
    Text = binary:copy(Piece, 2000),
    ok = ern_rt:run_main(
           fun() ->
               {Name, 1} = ern_code:function('ern@markdown', ['Markdown', Function]),
               _ = apply('ern@markdown', Name, [Piece]),
               Main = self(),
               Reader = spawn_opt(fun() ->
                                          receive read -> ok end,
                                          Answer = apply('ern@markdown', Name, [Text]),
                                          Main ! {answer, self(), erts_debug:flat_size(Answer)}
                                  end, [{fullsweep_after, 0}]),
               1 = erlang:trace(Reader, true, [garbage_collection]),
               Reader ! read,
               Self ! {held, most_held(Reader, 0)}
           end, <<"main">>, ern_helpers:quiet()),
    ern_waits:wait(held).

%% The most words the reader held after a collection, its stack among them,
%% and then its answer's words; a wait in a test's code, the host's to the
%% deadlock detector.
most_held(Reader, Most) ->
    receive
        {trace, Reader, gc_major_end, Info} ->
            {heap_size, Heap} = lists:keyfind(heap_size, 1, Info),
            {stack_size, Stack} = lists:keyfind(stack_size, 1, Info),
            most_held(Reader, max(Most, Heap + Stack));
        {trace, Reader, _, _} ->
            most_held(Reader, Most);
        {answer, Reader, Words} ->
            {Most, Words}
    end.
