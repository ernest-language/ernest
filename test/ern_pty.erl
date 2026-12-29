%% The pseudo-terminal harness, the Ernest program fixtures/pty/pty.ern,
%% which test/Makefile's pty target builds, as the shell's and the
%% terminal's tests call it, and the helpers both share: a command run
%% with a terminal of its own and the steps it is sent, one whose end a
%% watcher tells while the harness reads nothing, a command run without
%% one, and a count of what a screen shows.
-module(ern_pty).

-export([run/3, tried/3, watched/4, watcher/0, settings/2, paste_off/0, sh/1,
         count/2]).

-include_lib("eunit/include/eunit.hrl").

-type option() :: {size, non_neg_integer(), non_neg_integer()} | screen.

%% A step of the harness's (fixtures/pty/pty.ern), its signal named as the
%% harness names it, `termination`, `hangup` or `interrupt`.
-type step() :: {expect | resize | send | put | signal, string()} | hangup | stall | release.

%% Command with a terminal of its own, under the harness's Options, the
%% terminal's size, 24 rows and 80 columns where none is given, and
%% `screen`: {exit status, what the program wrote, or with `screen` the
%% screen as a reader sees it}, the status `timeout` where it did not end.
%%
%% The steps are the harness's, `{expect, Text}` before a `{send, Hex}` so
%% that a program slower under load is waited for rather than raced; a step
%% the harness could not meet fails the test. Each wait the harness runs,
%% an expect's and the program's end, is a step of the test's
%% (ern_harness:step/2), bounded by the time for one wait
%% (ern_harness:wait_ms/0), so that the session's bound is its steps'
%% sum, to which the harness's run is held too (ern_harness:collected/2),
%% and a step that fails is told by its own bound before the test's runs
%% out.
-spec run(string(), [step()], [option()]) -> {integer() | timeout, binary()}.
run(Command, Steps, Options) ->
    {Status, Data, Unmet} = tried(Command, Steps, Options),
    ?assertEqual([], Unmet),
    {Status, Data}.

%% As run/3, for a test that judges a run whose steps were not all met, a
%% program that never answered among them: the harness stops at the first
%% step it cannot meet (fixtures/pty/pty.ern), and `Unmet` holds its line
%% naming the steps left, none where it met them all.
-spec tried(string(), [step()], [option()]) ->
          {integer() | timeout, binary(), [binary()]}.
tried(Command, Steps, Options) ->
    Arguments = ["--timeout", integer_to_list(ern_harness:wait_ms())]
                ++ lists:append([["--step", step(Step)] || Step <- Steps])
                ++ lists:append([option(Option) || Option <- Options]) ++ ["--", Command],
    {0, Output} = ern_harness:collected(harness(Arguments),
                                        length([Text || {expect, Text} <- Steps]) + 1),
    Lines = [Line || Line <- binary:split(Output, <<"\n">>, [global]), Line =/= <<>>],
    [<<"status ", Status/binary>>] = [Line || <<"status ", _/binary>> = Line <- Lines],
    [<<"data ", Data/binary>>] = [Line || <<"data ", _/binary>> = Line <- Lines],
    {status(Status), base64:decode(Data), [Line || <<"unmet ", _/binary>> = Line <- Lines]}.

%% Command, its last word an `exec`, run by run/3 with Steps as the child
%% of a watcher of its end, the `sh` that is the terminal's program: the
%% watcher writes the terminal's settings as `stty -g` reads them before
%% the command starts and again once it has ended (settings/2), opens the
%% named pipe Ended for reading, which a `put` waits for, and exits with
%% the command's status. So a step after a stall learns of the end, which
%% the harness reads only with the rest.
%%
%% The settings are read before the terminal's program exits, since its
%% exit hangs the terminal up (report Appendix E.23). A signal step reaches
%% the watcher alone, which sends the command each termination and hangup
%% it takes; an interrupt it does not, and the command ignores one, as what
%% `sh` runs in the background does. A wait that a signal cut short is
%% begun again while the command is there to be waited for. The watcher's
%% own standard error is not the terminal, which may take nothing: `sh`
%% says there that a signal ended the command, and would wait to say it.
-spec watched(file:filename(), file:filename(), string(), [step()]) ->
          {integer() | timeout, binary()}.
watched(Watcher, Ended, Command, Steps) ->
    run("stty -g > " ++ Watcher ++ ".found; exec 6<&0 7>&2 2> /dev/null;"
        " trap 'kill -TERM $!' TERM; trap 'kill -HUP $!' HUP;"
        " ( " ++ Command ++ " ) <&6 2>&7 6<&- 7>&- &"
        " while wait $!; status=$?; kill -0 $!; do :; done;"
        " stty -g > " ++ Watcher ++ ".left; : < " ++ Ended ++ "; exit $status", Steps, []).

%% The name the files of a watcher of a command's end begin with
%% (watched/4), one of its own under the run's directory.
-spec watcher() -> file:filename().
watcher() ->
    filename:join(ern_helpers:run_dir(), "ern_watcher_" ++ os:getpid() ++ "_"
                                        ++ integer_to_list(erlang:unique_integer([positive]))).

%% The terminal's settings as `stty -g` read them, as the command found
%% them or as it left them, where a watcher (watched/4) wrote them.
-spec settings(file:filename(), found | left) -> {ok, binary()} | {error, term()}.
settings(Watcher, When) ->
    file:read_file(Watcher ++ "." ++ atom_to_list(When)).

%% Report §12.1: what ends the terminal's bracketed-paste mode, which the
%% end of a program the keys were read for writes.
-spec paste_off() -> binary().
paste_off() ->
    <<"\e[?2004l">>.

option({size, Rows, Columns}) ->
    ["--size", integer_to_list(Rows) ++ "x" ++ integer_to_list(Columns)];
option(screen) ->
    ["--screen"].

%% A step as the harness's argument, which reaches it whole (harness/1).
%% An expect's text holds no line feed: the terminal writes a program's
%% line feed as a carriage return and a line feed, so such a text could
%% never be met, and a step that is refused tells the test's own mistake.
step({expect, Text}) ->
    not lists:member($\n, Text) orelse error({expect_holds_a_line_feed, Text}),
    "expect:" ++ Text;
step({resize, Size}) -> "resize:" ++ Size;
step({send, Hex}) -> "send:" ++ Hex;
step({put, Path}) -> "put:" ++ Path;
step({signal, Name}) -> "signal:" ++ Name;
step(hangup) -> "hangup";
step(stall) -> "stall";
step(release) -> "release".

status(<<"timeout">>) -> timeout;
status(Text) -> binary_to_integer(Text).

%% A command run by the host's shell: its exit status and what it wrote to
%% its output and its standard error, a step of the test's, a session whose
%% inputs a file gives among them. The command is the shell's argument as
%% it stands, a variable's setting before it among what it may hold.
-spec sh(string()) -> {non_neg_integer(), binary()}.
sh(Command) ->
    ern_harness:collected(shell(Command), 1).

%% The port of the harness run with Arguments, which reach it as they are,
%% so that a step and the command reach it whole, a quote or a `;` among
%% them, and the harness runs the command under `/bin/sh -c`; its standard
%% error beside its standard output.
harness(Arguments) ->
    open_port({spawn_executable, "../bin/ern"},
              [{args, ["run", "build/pty/pty.erc" | Arguments]},
               exit_status, stderr_to_stdout, binary]).

%% The port of the host's shell running Command, its standard error beside
%% its standard output.
shell(Command) ->
    open_port({spawn_executable, "/bin/sh"},
              [{args, ["-c", Command]}, exit_status, stderr_to_stdout, binary]).

%% How many times Needle stands in Haystack.
-spec count(binary(), binary()) -> non_neg_integer().
count(Haystack, Needle) ->
    length(binary:matches(Haystack, Needle)).
