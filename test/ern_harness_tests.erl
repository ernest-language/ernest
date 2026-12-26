%% The harness's own steps (ern_harness): a test's count of the waits it
%% runs, which no node, shell or program of these tests is needed to hold.
-module(ern_harness_tests).

-include_lib("eunit/include/eunit.hrl").

%% the log's *The Harness Counts a Test's Steps*: a step past a test's
%% count fails the test at once, naming the step and the count, and a
%% failed test leaves no count behind in its process. A regression test,
%% written after the counter; it does not cover a step taken in another
%% process, which counts nothing.
steps_past_the_count_test() ->
    {timeout, _, {_, Counted}} = ern_harness:counted_test({waits, 1}, fun two_steps/0),
    ?assertError({steps_past_the_count, 1, second}, Counted()),
    ?assertEqual(undefined, ern_harness:counting()).

two_steps() ->
    ern_harness:step(first),
    ern_harness:step(second).

%% the log's *The Harness Counts a Test's Steps*: a test that ends short
%% of its count fails, naming the steps it took and its count. A regression
%% test, written after the counter.
fewer_steps_than_counted_test() ->
    {timeout, _, {_, Counted}} = ern_harness:counted_test({waits, 2}, fun one_step/0),
    ?assertError({fewer_steps_than_counted, 1, 2}, Counted()),
    ?assertEqual(undefined, ern_harness:counting()).

one_step() ->
    ern_harness:step(first).

%% Report §8.6: a nodes test's cleanup, which kills the nodes a failed test
%% leaves, first lets go each named pipe under the test's directory. A
%% reader started before it ends: one that waits in its open of the pipe
%% is let go, with status 0, and one that comes to its open only after the
%% cleanup finds the pipe gone, with status 1. No signal tells which of
%% the two the first reader was; a reader started after the cleanup is the
%% second every time. A regression test, written after the cleanup, which
%% left a reader that opened late waiting for ever; it does not cover a
%% node of its own.
pipe_let_go_test() ->
    {setup, Setup, Cleanup, _} = ern_harness:nodes_test("pipe", {waits, 1}, fun(_) -> ok end),
    Base = Setup(),
    Pipe = filename:join([Base, "node", "held.pipe"]),
    ok = filelib:ensure_dir(Pipe),
    "" = os:cmd("mkfifo " ++ Pipe),
    Reader = fun() ->
                 open_port({spawn_executable, "/bin/cat"},
                           [{args, [Pipe]}, exit_status, stderr_to_stdout])
             end,
    Early = Reader(),
    ok = Cleanup(Base),
    receive {Early, {exit_status, EarlyStatus}} -> ?assert(lists:member(EarlyStatus, [0, 1])) end,
    Late = Reader(),
    receive {Late, {exit_status, LateStatus}} -> ?assertEqual(1, LateStatus) end.
