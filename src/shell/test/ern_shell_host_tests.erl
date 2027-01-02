%% The shell's host half, src/shell/ern_shell.erl: what its foreign functions
%% answer, without a terminal. The shell run whole is test/ern_shell_tests.erl's.
-module(ern_shell_host_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("builder/include/ern_build.hrl").

%% report §11.1, §4.2: the segment a path component names is the one the
%% path check accepts, since the shell's `:load` completion asks for it
%% rather than restating the rule; a regression test of the one owner
segment_test() ->
    ?assertEqual({'Some', <<"Http">>}, ern_shell:segment(<<"http">>)),
    ?assertEqual({'Some', <<"OrderedSet">>}, ern_shell:segment(<<"ordered_set">>)),
    ?assertEqual('None', ern_shell:segment(<<"Bad">>)).

%% report §11.2, §4.6: the type an input gives a name, `it` among them, is
%% closed as a top-level `let` that is not generalized closes its own, an
%% effect variable left in it none where it stands as a function type's
%% effect, and Never where it stands as a type argument; one a value
%% position holds, or a `receive` that takes anything makes process-only,
%% is still refused, and a lambda that sleeps receives nothing (Appendix
%% E.15). A regression test, written after the fix: the prompt refused a
%% pair of one lambda's type as undetermined, where a module's top-level
%% `let` closes it
input_type_closed_as_a_top_level_let_test() ->
    Pair = <<"List.partition([fn(x : Int) = x], fn(f) = true)">>,
    Inputs = [<<"let p = ", Pair/binary>>, Pair,
              <<"let k = Test.Case(name = \"k\", run = fn() = Test.equal(1, 1))">>,
              <<"let s = List.partition([fn() = self()], fn(f) = true)">>,
              <<"let t = List.partition([fn() = receive { _ -> Unit }], fn(f) = true)">>,
              <<"let w = List.partition([fn() = Clock.sleep(1)], fn(f) = true)">>],
    Type = fun(Session, Input) ->
               case ern_shell:check(Session, {'Prompt', 1}, Input) of
                   {'Right', {_, Checked}} -> ern_shell:type_text(Checked);
                   {'Left', Refused} -> Refused
               end
           end,
    [OfLet, OfPair, OfCase, OfS, OfT, OfW] =
        in_session(fun(Session) -> [Type(Session, Input) || Input <- Inputs] end),
    ?assertEqual(<<"#(List((Int) -> Int), List((Int) -> Int))">>, OfLet),
    ?assertEqual(<<"#(List((Int) -> Int), List((Int) -> Int))">>, OfPair),
    ?assertEqual(<<"Test.Case(Never)">>, OfCase),
    ?assertEqual(<<"#(List(() -> Unit), List(() -> Unit))">>, OfW),
    Undetermined = fun(Name, Text) ->
                           Said = <<"the type of ", Name/binary,
                                    " is not determined by this input">>,
                           ?assertMatch({_, _}, binary:match(Text, Said))
                   end,
    Undetermined(<<"s">>, OfS),
    Undetermined(<<"t">>, OfT).

%% report §11.2's **Inputs**, §4.2: an input whose first token is `use` is
%% read as an expression where `use` ends it, and otherwise as a `use`,
%% refused as a module's `use` is: one that shortens nothing, and one whose
%% target names nothing in scope
use_input_read_by_its_position_test() ->
    [Alone, Short, Nowhere] = checked([<<"use">>, <<"use Io">>, <<"use Nowhere.Thing">>]),
    Says = fun({'Left', Text}, Said) -> ?assertMatch({_, _}, binary:match(Text, Said)) end,
    Says(Alone, <<"[unknown-name] unknown name use">>),
    Says(Short, <<"[use-shortens-nothing] a `use` of Io shortens nothing">>),
    Says(Nowhere, <<"[unknown-module] no module Nowhere.Thing">>).

%% report §11.2: an input is checked against the prelude's environment
%% that the host built once, at its first session, and no session's record
%% holds that environment, so a check reads none of the standard library's
%% files and the record an input copies stays small. A regression test,
%% written after the fix (the log's *A Line-Mode Input's Cost*): the check
%% built the environment at every input, and the record held it, 52,592
%% words. It does not cover what the record holds beside, the session's
%% interfaces, which grow as the session declares
input_checked_against_the_prelude_built_once_test() ->
    Prelude = {ern_typecheck, prelude_env, 0},
    {Answers, Built, Words} =
        in_session(fun(Session) ->
                           1 = erlang:trace_pattern(Prelude, true, [call_count]),
                           Checked = [element(1, ern_shell:check(Session, {'Prompt', Count},
                                                                 <<"1">>))
                                      || Count <- [1, 2, 3]],
                           {call_count, Calls} = erlang:trace_info(Prelude, call_count),
                           1 = erlang:trace_pattern(Prelude, false, [call_count]),
                           {Checked, Calls, erts_debug:flat_size(Session)}
                   end),
    ?assertEqual(['Right', 'Right', 'Right'], Answers),
    ?assertEqual(0, Built),
    ?assert(Words < 5000).

%% report §11.2: the node makes one load or reload at a time, and one that
%% comes while another session's runs waits for it to end. The node's
%% lock is granted in the order its holder received the asks, the next as
%% its taker lets it go or ends. Other tests' sessions may take the lock
%% meanwhile, so the order is read among this test's takers alone; that
%% the next takes it with no wait between is not read here, since a time
%% would bound it
node_lock_taken_in_order_as_it_is_let_go_test() ->
    ok = ern_shell:node_locked(fun() -> ok end),
    Holder = ets:info(ern_shell, owner),
    Session = trace:session_create(?MODULE, self(), []),
    1 = trace:process(Session, Holder, true, ['receive']),
    try
        A = lock_taker(Holder, a),
        ?assertEqual({taken, a, A}, next_taken()),
        B = lock_taker(Holder, b),
        W = lock_taker(Holder, w),
        C = lock_taker(Holder, c),
        exit(W, kill),
        A ! go,
        ?assertEqual({taken, b, B}, next_taken()),
        exit(B, kill),
        ?assertEqual({taken, c, C}, next_taken()),
        MonitorRef = erlang:monitor(process, C),
        C ! go,
        receive {'DOWN', MonitorRef, process, C, normal} -> ok end
    after
        trace:session_destroy(Session)
    end.

%% A process that asks for the node's lock, says it took it, and lets it
%% go when told, given once the holder has received its ask.
lock_taker(Holder, Name) ->
    Self = self(),
    Taker = spawn(fun() ->
                          ern_shell:node_locked(fun() ->
                                                        Self ! {taken, Name, self()},
                                                        receive go -> ok end
                                                end)
                  end),
    receive {trace, Holder, 'receive', {lock, Taker, _}} -> Taker end.

next_taken() ->
    receive {taken, _, _} = Taken -> Taken end.

%% report §11.2's **Editing**: `Enter` takes another line where the
%% parser cannot finish the input, one whose last token is a `.` among
%% them, as `1 +`. Written with the fix: an input that ended in a `.` ran,
%% and was refused
dot_last_takes_another_line_test() ->
    ?assert(ern_shell:needs_more(<<"q.">>)),
    ?assert(ern_shell:needs_more(<<"Io.">>)),
    ?assert(ern_shell:needs_more(<<"1 +">>)),
    ?assertNot(ern_shell:needs_more(<<"q.x">>)).

%% report §11.2's **Inputs**, §5.5, §6.2: a `let` with `<-` gives its names
%% the type a `let` with `=` gives, a spawned function's mailbox type that
%% nothing fixed `Never`, on a peer too; the rest the session stands for
%% fixes nothing.
%% And report §11.5: a `let` whose pattern is not a name, or that has
%% `<-`, is refused where its syntax error stands, and not at the pattern.
%% Written with the fix: the `<-` was refused as undetermined, or on a peer
%% as `crossing-type-variable`, and the
%% errors were placed at the pattern, `expected a name instead of `#(``,
%% or at the `<-` as a top-level `let`'s
let_input_read_as_a_blocks_test() ->
    Inputs = [<<"let w <- Right(spawn(fn() = Unit))">>,
              <<"let far <- Peer.spawn(\"foo\", fn() = Unit, 2000)">>,
              <<"let #(x, y) = #(1 2)">>,
              <<"let [h, t] = [1 2]">>,
              <<"let v <- Right(1 2)">>],
    [Arrow, Far, Tuple, List, Bound] = checked(Inputs),
    ?assertMatch({'Right', _}, Arrow),
    ?assertMatch({'Right', _}, Far),
    Says = fun({'Left', Text}, Said) -> ?assertMatch({_, _}, binary:match(Text, Said)) end,
    Says(Tuple, <<"input 1:1:19: [unexpected-token] the integer `2` cannot follow an"
                  " expression">>),
    Says(List, <<"input 1:1:17: [unexpected-token] the integer `2` cannot follow an"
                 " expression">>),
    Says(Bound, <<"input 1:1:18: [unexpected-token] the integer `2` cannot follow an"
                  " expression">>).

%% What the check of each of Inputs answers, each the first of a session's.
checked(Inputs) ->
    in_session(fun(Session) ->
                       [ern_shell:check(Session, {'Prompt', 1}, Input) || Input <- Inputs]
               end).

%% What Asked answers of a session. Report §11.2: a session's front end
%% runs in a launch, its own screen the session's, and no local half, whose
%% source root is none.
in_session(Asked) ->
    ern_shell:loaded(#loaded{}),
    Self = self(),
    Main = fun() ->
               Session = ern_shell:start(undefined, self(), {'Path', <<".">>}, {'Path', <<".">>},
                                         false, self()),
               Self ! {answered, Asked(Session)}
           end,
    try
        ok = ern_rt:run_main(Main, <<"main">>, #{stdout => fun(_) -> ok end})
    after
        persistent_term:erase({ern_shell, loaded})
    end,
    receive {answered, Answered} -> Answered end.

%% report §11.2's **Printing**: the region cuts a line into the rows it
%% fills a small part of the line at a time, in a process whose heap may not
%% pass 32 times the line: a line of letters, one of sequences, and one that
%% text after a carriage return replaces. The rows and the bytes written of
%% them take up to 16, as lines of a row each do. A regression test: the line
%% was taken apart whole, which took more than 64, and a line of 8 MB took
%% the shell to 3 GB
long_line_cut_within_bound_test() ->
    Letters = binary:copy(<<"a">>, 2000000),
    Styled = binary:copy(<<"\e[31mab\e[0m", 16#e5/utf8>>, 2000000 div 13),
    Lines = [Letters, Styled, <<Letters/binary, "\rb">>],
    Self = self(),
    Init = fun() -> lists:foreach(fun initialized/1, ['ern@ansi', 'ern@ernest@shell@region']) end,
    ok = ern_rt:run_main(fun() -> Self ! {ended, [long_line_cut(Line) || Line <- Lines]} end,
                         <<"main">>, #{init => Init, stdout => fun(_) -> ok end}),
    receive {ended, Ended} -> ?assertEqual([cut, cut, cut], Ended) end.

%% A unit loaded and its top-level bindings evaluated, as a run's start
%% evaluates them (report §8.5).
initialized(Unit) ->
    {module, Unit} = ern_code:ensure_loaded(Unit),
    ern_program:init(Unit).

%% `cut` where the region wrote Line within the bound, and `killed` where
%% the host ended the process that did.
long_line_cut(Line) ->
    Region = ern_named:functions('ern@ernest@shell@region'),
    Empty = (Region(new))({'Size', 24, 80}),
    Wrote = Region(wrote),
    Limit = #{size => 32 * byte_size(Line) div erlang:system_info(wordsize),
              kill => true, error_logger => false},
    {Pid, Monitor} = spawn_opt(fun() -> Wrote(Empty, Line), exit(cut) end,
                               [monitor, {max_heap_size, Limit}]),
    receive {'DOWN', Monitor, process, Pid, Reason} -> Reason end.
