%% Appendix E.28: the Code module's four primitives, run as `ern run`
%% runs a program in this node: Code.load's loads, its refusals and its
%% undone evaluation (ern_code_load), Code.hashes and Code.docBlocks
%% (ern_code_file), and Code.running over the
%% processes of a run (ern_code:running/1). A regression test, written
%% after the code, but for Code.docBlocks's, written before it; Code.load
%% past a count of the host's ends the host, which ern_integration_tests
%% holds in a host of its own, and the loads on nodes, a bare node's among
%% them, are ern_nodes_tests'.
-module(ern_code_load_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("checker/include/ern_canonical.hrl").
-include_lib("builder/include/ern_build.hrl").

%%
%% Helpers
%%

%% A fresh directory under the run's own (the Makefile's RUN_UNIT_TESTS).
tmp() ->
    ern_helpers:tmp("ern_code_").

write(Dir, Relative, Text) ->
    ern_helpers:write(Dir, Relative, Text).

%% A module built under the source root Root.
built(Root, Relative) ->
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Root,
                                 filename:join(Root, Relative)])).

%% What a run of the program at File printed, its lines; the run's status
%% is 0. Options come before the file on the command line.
ran(File) ->
    ran(File, []).

ran(File, Options) ->
    Before = ern_helpers:captured_output(),
    ?assertEqual(0, ern_cli:ern(["run"] ++ Options ++ [File])),
    binary:split(since(Before), <<"\n">>, [global, trim]).

%% What a run of the program at File printed and what it said on its error
%% device, an I/O server of the test's own (ern_helpers:device/0); the
%% run's status is 0. Options come before the file on the command line.
ran_said(File) ->
    ran_said(File, []).

ran_said(File, Options) ->
    Device = ern_helpers:device(),
    Before = ern_helpers:captured_output(),
    ?assertEqual(0, ern_cli:ern(["run"] ++ Options ++ [File], Device)),
    {since(Before), ern_helpers:device_bytes(Device)}.

%% What a program prints of an answer `Left(Invalid(text))`, by Io.show.
%% Report Appendix E.28, §11.2: the text is what `ern run` says where it
%% refuses the same file, without the job's name.
invalid(Text) ->
    iolist_to_binary(["Left(Io.Invalid(\"", Text, "\"))"]).

%% What `ern run` writes on standard error where it refuses File, without
%% the job's name and the line feed.
run_refusal(File, Options) ->
    Device = ern_helpers:device(),
    ?assertEqual(1, ern_cli:ern(["run"] ++ Options ++ [File], Device)),
    [<<>>, Text] = binary:split(ern_helpers:device_bytes(Device), <<"ern run: ">>),
    string:trim(Text, trailing, "\n").

%% What EUnit has captured since it had captured Before.
since(Before) ->
    After = ern_helpers:captured_output(),
    binary:part(After, byte_size(Before), byte_size(After) - byte_size(Before)).

%%
%% Code.load, Appendix E.28
%%

%% A library of three modules: Util, which Greet uses, and Bad, whose
%% binding spawns a process and then faults.
library(Dir) ->
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/util.ern",
          "export let greeting : String = \"hello\"\n\n"
          "export fn shout(text : String) : String =\n"
          "    text <> \"!\"\n"),
    write(Lib, "plug/greet.ern",
          "let started : Unit = Io.println(\"Greet's bindings evaluated\")\n\n"
          "export fn greet(name : String) : Unit =\n"
          "    Io.println(Plug.Util.shout(Plug.Util.greeting <> \" \" <> name))\n"),
    write(Lib, "plug/bad.ern",
          "let worker : Address(Int) =\n"
          "    spawn(fn() : Unit receiving Int = receive {\n"
          "        n -> Io.println(Int.toString(n))\n"
          "    })\n\n"
          "let broken : Int = 1 / List.size([])\n"),
    built(Lib, "plug/util.ern"),
    built(Lib, "plug/greet.ern"),
    built(Lib, "plug/bad.ern"),
    Lib.

%% Appendix E.28, report §8.5, §11.2: a module loads with its reach from
%% its own root, its bindings evaluated once, in the calling process; a
%% load of what the node holds evaluates nothing again; a binding that
%% faults answers its fault as §8.5 reports it, every process the
%% evaluation started killed and nothing loaded, so that the same load
%% faults again; a path with no file and a module of the reach the load
%% path lacks answer NotFound, and a file that is no `.erc` Invalid. The
%% unit the refused load brought stays loaded, out of reach, and the load
%% refused again makes no unit: a regression test of that, written after
%% the code, which deleted and purged the unit
load_test() ->
    Dir = tmp(),
    Lib = library(Dir),
    write(Dir, "lone/plug/greet.erc", element(2, file:read_file(filename:join(Lib,
                                                                         "plug/greet.erc")))),
    Main = write(Dir, "main.ern",
                 "fn shown(path : String) : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(path))))\n\n"
                 "export fn main() : Unit = {\n"
                 "    shown(\"" ++ Lib ++ "/plug/greet.erc\");\n"
                 "    shown(\"" ++ Lib ++ "/plug/greet.erc\");\n"
                 "    shown(\"" ++ Lib ++ "/plug/bad.erc\");\n"
                 "    Io.println(Int.toString(List.size(Process.live())));\n"
                 "    shown(\"" ++ Lib ++ "/plug/bad.erc\");\n"
                 "    shown(\"" ++ Lib ++ "/plug/none.erc\");\n"
                 "    shown(\"" ++ Dir ++ "/lone/plug/greet.erc\");\n"
                 "    shown(\"" ++ Dir ++ "/main.ern\")\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Greet's bindings evaluated">>,
                  <<"Right(Unit)">>,
                  <<"Right(Unit)">>,
                  <<"Left(Io.Other(\"Plug.Bad.broken:6 faulted: division by zero\"))">>,
                  <<"1">>,
                  <<"Left(Io.Other(\"Plug.Bad.broken:6 faulted: division by zero\"))">>,
                  <<"Left(Io.NotFound)">>,
                  <<"Left(Io.NotFound)">>,
                  invalid([Dir, "/main.ern is not a compiled module"])],
                 ran(filename:rootname(Main) ++ ".erc")),
    %% report §11.2, Appendix E.28: the faulting load's unit stays, and the
    %% load refused again made no other
    ?assert(erlang:module_loaded('ern@plug@bad')),
    ?assertNot(erlang:module_loaded('ern@plug@bad$2')).

%% Appendix E.28, report §8.6: a binding a load evaluates that waits on what
%% nothing will send is a deadlock, which faults the load's evaluator in the
%% caller's place and refuses the load, the process the binding spawned
%% killed with it, so that the program goes on with the entry process alone,
%% since the load marks its caller inside foreign code only while it reads,
%% places and loads. A regression test, written after the code: the whole
%% load was marked, the evaluation among it, so the look never saw the wait
%% and the program waited for ever; then the deadlock faulted the caller,
%% before the evaluator; it does not cover a load on a node started with
%% `--config-dir`, where the look seeks no deadlock (§8.6)
load_deadlock_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/stuck.ern",
          "type Msg = Ask(Reply(Int))\n\n"
          "fn silent() : Unit receiving Msg =\n"
          "    receive {\n"
          "        Ask(_) -> silent()\n"
          "    }\n\n"
          "let stuck : Int = Address.callForever(spawn(silent), Ask)\n"),
    built(Lib, "plug/stuck.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/stuck.erc\"))));\n"
                 "    Io.println(Int.toString(List.size(Process.live())))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    {Output, Said} = ran_said(filename:rootname(Main) ++ ".erc"),
    ?assertEqual(<<"Left(Io.Other(\"Plug.Stuck.stuck:8 faulted: deadlock\"))\n1\n">>, Output),
    %% report §8.6, Appendix E.28: the load's answer is the fault's one report
    ?assertEqual(<<>>, Said).

%% Appendix E.28, report §6.5, §6.9: a load whose caller ends while it
%% waits for the evaluator ends as where a binding faults: the evaluator
%% and every process the evaluation started killed and nothing loaded, so
%% that the same load evaluates the bindings again. The binding kills its
%% caller and holds the evaluation for ever.
%%
%% Report §6.3, §6.9, §8.6, Appendix E.28: a fault that stands in the
%% caller's mailbox does not end the load. The second load's binding kills
%% a process its caller monitors through a wrap that faults, and holds the
%% evaluation for ever: the caller waits on, until the runtime finds the
%% deadlock and faults the evaluator in its place, and then meets the
%% wrap's fault at the `receive` after the load.
%%
%% A regression test, written after the code: the evaluator and what it
%% started ran on past a killed caller, and the program deadlocked waiting
%% for them; and again as the fault left every wait but a `receive`'s. A
%% restart asked for at the wait is load_caller_restarts_test's
load_caller_ends_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/cut.ern",
          "type Watch = Ask(Reply(Unit))\n\n"
          "let started : Unit = Io.println(\"Cut's bindings evaluated\")\n\n"
          "let worker : Address(Int) =\n"
          "    spawn(fn() : Unit receiving Int = receive {\n"
          "        n -> Io.println(Int.toString(n))\n"
          "    })\n\n"
          "fn silent() : Unit receiving Watch =\n"
          "    receive {\n"
          "        Ask(_) -> silent()\n"
          "    }\n\n"
          "fn isTarget(process : Process) : Bool =\n"
          "    match Process.status(process) {\n"
          "        Some(status) -> status.site == \"Main.main:13\""
          " || status.site == \"Main.main:18\"\n"
          "      | None -> false\n"
          "    }\n\n"
          "let cut : Unit =\n"
          "    match List.filter(Process.live(), isTarget) {\n"
          "        [] -> Unit\n"
          "      | targets -> {\n"
          "            List.forEach(targets, kill);\n"
          "            Address.callForever(spawn(silent), Ask)\n"
          "        }\n"
          "    }\n"),
    built(Lib, "plug/cut.ern"),
    Main = write(Dir, "main.ern",
                 "type Msg = Ended(Down)\n\n"
                 "fn shown() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/cut.erc\"))))\n\n"
                 "fn isLoads(process : Process) : Bool =\n"
                 "    match Process.status(process) {\n"
                 "        Some(status) -> String.startsWith(status.site, \"Plug.Cut.\")\n"
                 "      | None -> false\n"
                 "    }\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    let _ = spawnMonitored(fn() = shown(), Ended);\n"
                 "    ended();\n"
                 "    undone();\n"
                 "    let _ = spawnMonitored(\n"
                 "        fn() : Unit receiving Int = {\n"
                 "            let watched : Address(Int) ="
                 " spawn(fn() : Unit receiving Int = receive { _ -> Unit });\n"
                 "            monitor(Process.fromAddress(watched),"
                 " fn(_) = fault(\"the watched process ended\"));\n"
                 "            shown();\n"
                 "            receive { _ -> Unit }\n"
                 "        },\n"
                 "        Ended\n"
                 "    );\n"
                 "    ended();\n"
                 "    undone();\n"
                 "    shown()\n"
                 "}\n\n"
                 "fn ended() : Unit receiving Msg =\n"
                 "    receive {\n"
                 "        Ended(down) -> Io.println(Io.show(down.reason))\n"
                 "    }\n\n"
                 "fn undone() : Unit receiving Msg = {\n"
                 "    let started = List.filter(Process.live(), isLoads);\n"
                 "    List.forEach(started, fn(process) = monitor(process, Ended));\n"
                 "    awaited(List.size(started));\n"
                 "    Io.println(Int.toString(List.size(Process.live())))\n"
                 "}\n\n"
                 "fn awaited(count : Int) : Unit receiving Msg =\n"
                 "    if count == 0 then Unit"
                 " else receive { Ended(_) -> awaited(count - 1) }\n"),
    built(Dir, "main.ern"),
    {Output, Said} = ran_said(filename:rootname(Main) ++ ".erc"),
    ?assertEqual([<<"Cut's bindings evaluated">>,
                  <<"Killed">>,
                  <<"1">>,
                  <<"Cut's bindings evaluated">>,
                  <<"Left(Io.Other(\"Plug.Cut.cut:21 faulted: deadlock\"))">>,
                  <<"Fault(\"the watched process ended\")">>,
                  <<"1">>,
                  <<"Cut's bindings evaluated">>,
                  <<"Right(Unit)">>],
                 binary:split(Output, <<"\n">>, [global, trim])),
    ?assertMatch({_, _}, binary:match(Said, <<"Main.main:16 faulted: the watched process"
                                              " ended\n">>)).

%% Appendix E.28, report §6.9, Appendix E.22: a load whose caller is asked
%% to restart while it waits for the evaluator ends as where a binding
%% faults, the evaluator and every process the evaluation started killed
%% and nothing loaded, and the caller runs its function again. Its next
%% run waits for the processes the evaluation started to end, which the
%% undoing alone ends, and loads again, the bindings evaluated anew; the
%% settler hands the restart on only once the reaper has told it of the
%% evaluator's end.
%%
%% The caller is a child of a OneForAll group. The load's binding kills
%% the process main watches and holds the evaluation for ever; main then
%% asks the other child to fault, and the group asks the loading child to
%% restart, which it does at once, since it waits (§6.9). A regression
%% test, written after the code (the log's *The Release Review Before
%% 0.7.0*, *The round*); not covered: a restart asked for by a supervisor
%% that is itself a child, and one a restart monitor's wrap holds up
load_caller_restarts_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/hold.ern",
          "type Watch = Ask(Reply(Unit))\n\n"
          "let started : Unit = Io.println(\"Hold's bindings evaluated\")\n\n"
          "let worker : Address(Int) =\n"
          "    spawn(fn() : Unit receiving Int = receive {\n"
          "        n -> Io.println(Int.toString(n))\n"
          "    })\n\n"
          "fn silent() : Unit receiving Watch =\n"
          "    receive {\n"
          "        Ask(_) -> silent()\n"
          "    }\n\n"
          "fn isSignal(process : Process) : Bool =\n"
          "    match Process.status(process) {\n"
          "        Some(status) -> status.site == \"Main.main:23\"\n"
          "      | None -> false\n"
          "    }\n\n"
          "let held : Unit =\n"
          "    match List.filter(Process.live(), isSignal) {\n"
          "        [] -> Unit\n"
          "      | signals -> {\n"
          "            List.forEach(signals, kill);\n"
          "            Address.callForever(spawn(silent), Ask)\n"
          "        }\n"
          "    }\n"),
    built(Lib, "plug/hold.ern"),
    Main = write(Dir, "main.ern",
                 "type Msg = Ended(Down) | Loaded\n\n"
                 "type FailMsg = Fail\n\n"
                 "fn isLoads(process : Process) : Bool =\n"
                 "    match Process.status(process) {\n"
                 "        Some(status) -> String.startsWith(status.site, \"Plug.Hold.\")\n"
                 "      | None -> false\n"
                 "    }\n\n"
                 "fn loading(entry : Address(Msg)) : Unit receiving Msg = {\n"
                 "    undone();\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/hold.erc\"))));\n"
                 "    send(entry, Loaded)\n"
                 "}\n\n"
                 "fn faulting() : Unit receiving FailMsg =\n"
                 "    receive {\n"
                 "        Fail -> fault(\"asked to fault\")\n"
                 "    }\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    let signal : Address(Int) ="
                 " spawn(fn() : Unit receiving Int = receive { _ -> Unit });\n"
                 "    monitor(Process.fromAddress(signal), Ended);\n"
                 "    let limit = RestartLimit(restarts = 3, within = 10000);\n"
                 "    let group = spawn(Supervisor.group(Supervisor.OneForAll, limit));\n"
                 "    let entry = self();\n"
                 "    let faulter = spawn(Supervisor.child(group, faulting));\n"
                 "    let _ = spawn(Supervisor.child(group, fn() = loading(entry)));\n"
                 "    receive {\n"
                 "        Ended(_) -> send(faulter, Fail)\n"
                 "    };\n"
                 "    receive {\n"
                 "        Loaded -> Unit\n"
                 "    }\n"
                 "}\n\n"
                 "fn undone() : Unit receiving Msg = {\n"
                 "    let started = List.filter(Process.live(), isLoads);\n"
                 "    List.forEach(started, fn(process) = monitor(process, Ended));\n"
                 "    awaited(List.size(started));\n"
                 "    Io.println(Int.toString(List.size(List.filter(Process.live(), isLoads))))\n"
                 "}\n\n"
                 "fn awaited(count : Int) : Unit receiving Msg =\n"
                 "    if count == 0 then Unit"
                 " else receive { Ended(_) -> awaited(count - 1) }\n"),
    built(Dir, "main.ern"),
    {Output, Said} = ran_said(filename:rootname(Main) ++ ".erc"),
    ?assertEqual([<<"0">>,
                  <<"Hold's bindings evaluated">>,
                  <<"0">>,
                  <<"Hold's bindings evaluated">>,
                  <<"Right(Unit)">>],
                 binary:split(Output, <<"\n">>, [global, trim])),
    %% report §6.9: the other child's fault is reported, and the restart
    %% asked for is not
    ?assertEqual(<<"the process <process.N> of Main.main:28 faulted, restarted: asked to"
                   " fault\n    Main.faulting:19\n">>,
                 ern_helpers:unnumbered(Said)).

%% Appendix E.28, report §8.5, §8.6, §6.8: a load evaluates in an evaluator
%% of its own while the caller waits, so a binding that calls a function
%% generic in its mailbox type takes none of the caller's messages: it
%% waits at `Never` for one that cannot come, a deadlock, which faults the
%% evaluator in the caller's place and refuses the load, and the caller
%% then receives the message it sent itself. A regression test, the
%% readers' program (the log's *The Argument's Four Decisions*): the
%% binding ran in the caller, took its `Hello(41)` and faulted on it, and
%% the caller waited for ever
load_takes_no_message_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "grab.ern",
          "fn take() = receive { x -> x }\n\n"
          "export let shown : String = Io.show(take())\n"),
    built(Lib, "grab.ern"),
    Main = write(Dir, "main.ern",
                 "type Msg = Hello(Int)\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    send(self(), Hello(41));\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/grab.erc\"))));\n"
                 "    receive {\n"
                 "        Hello(n) -> Io.println(Int.toString(n))\n"
                 "    }\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Left(Io.Other(\"Grab.shown:3 faulted: deadlock\"))">>, <<"41">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, E.21: a load's caller is Calling while it waits for the
%% evaluator, naming no callee, the evaluator being the runtime's own,
%% without limit, since the moment its wait began; the binding waits for a
%% message no one sends while the entry process waits for the status in
%% Test.reaches (E.24), and the caller's kill ends the evaluation. A
%% regression test, written after the code: the caller was read as
%% Receiving there
load_caller_calling_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "held.ern",
          "fn take() = receive { x -> x }\n\n"
          "export let shown : String = Io.show(take())\n"),
    built(Lib, "held.ern"),
    Main = write(Dir, "main.ern",
                 "fn calling(statuses : List(Process.Status), began : Int) : Bool =\n"
                 "    match statuses {\n"
                 "        [Process.Status(activity = Process.Calling(=callee, =limited,\n"
                 "                                                   =since))] -> {\n"
                 "            Io.println(Io.show(#(callee, limited, since >= began)));\n"
                 "            true\n"
                 "        }\n"
                 "      | _ -> false\n"
                 "    }\n\n"
                 "export fn main() : Unit = {\n"
                 "    let began = Clock.monotonic();\n"
                 "    let loader = Process.fromAddress(spawn(fn() =\n"
                 "        Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/held.erc\"))))));\n"
                 "    let _ =\n"
                 "        Test.reaches([loader], fn(statuses) = calling(statuses, began), 60000);\n"
                 "    kill(loader)\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"#(None, false, true)">>], ran(filename:rootname(Main) ++ ".erc")).

%%
%% One load at a time, Appendix E.28
%%

%% A module's source whose binding waits for the end of the latch, a
%% process main spawned at Site, and then prints Said. A binding that runs
%% once the latch has ended prints at once.
latched(Site, Said) ->
    "fn isLatch(process : Process) : Bool =\n"
    "    match Process.status(process) {\n"
    "        Some(status) -> status.site == \"" ++ Site ++ "\"\n"
    "      | None -> false\n"
    "    }\n\n"
    "let started : Unit = {\n"
    "    List.forEach(List.filter(Process.live(), isLatch), fn(latch) = {\n"
    "        let _ = Test.ends(latch, 60000);\n"
    "        Unit\n"
    "    });\n"
    "    Io.println(\"" ++ Said ++ "\")\n"
    "}\n".

%% An Ernest function of `Test.reaches`: whether each process waits for a
%% load, for its turn or its evaluator, Calling with no callee and no limit
%% (Appendix E.21).
waiting() ->
    "fn waiting(statuses : List(Process.Status)) : Bool =\n"
    "    List.all(statuses, fn(status) = match status.activity {\n"
    "        Process.Calling(callee = None, limited = false) -> true\n"
    "      | _ -> false\n"
    "    })\n\n".

%% The first lines of a main that spawns loads: `loading`, a load whose
%% answer it prints, and waiting/0. Main's latch is spawned on line 11.
loads_head() ->
    "fn loading(path : String) : Unit =\n"
    "    Io.println(Io.show(Code.load(Path(path))))\n\n" ++
    waiting() ++
    "export fn main() : Unit = {\n"
    "    let latch = Process.fromAddress(spawn(fn() : Unit receiving Unit ="
    " receive { _ -> Unit }));\n".

%% Appendix E.28, E.21: two loads of one module asked for at once are made
%% one after the other: the second waits for the first to end, Calling
%% with no callee and no limit as the first waits for its evaluator, then
%% finds the bindings with their values, which are evaluated once, and both
%% answer `Right(Unit)`. The binding holds the first load until both wait.
%% Written before the fix: the bindings were evaluated twice, or a load
%% answered that the host did not load the module
two_loads_at_once_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/slow.ern", latched("Main.main:11", "Slow's bindings evaluated")),
    built(Lib, "turn/slow.ern"),
    Main = write(Dir, "main.ern",
                 loads_head() ++
                 "    let loaders = List.map([1, 2], fn(_) =\n"
                 "        Process.fromAddress(spawn(fn() = loading(\""
                 ++ Lib ++ "/turn/slow.erc\"))));\n"
                 "    Io.println(Io.show(Test.reaches(loaders, waiting, 60000)));\n"
                 "    kill(latch);\n"
                 "    List.forEach(loaders, fn(loader) = {\n"
                 "        let _ = Test.ends(loader, 60000);\n"
                 "        Unit\n"
                 "    })\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Test.Passed">>,
                  <<"Slow's bindings evaluated">>,
                  <<"Right(Unit)">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28: four modules that each use a fifth, loaded at once by
%% `Process.runEach`, evaluate the fifth's bindings once, and no load is
%% refused, in each of 20 runs. Written before the fix: in every run one
%% or two loads answered that the host did not load the fifth, not purged,
%% and its bindings were evaluated twice or three times
loads_from_each_process_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/util.ern",
          "let counted : Unit = Io.println(\"Util's bindings evaluated\")\n\n"
          "export fn shout(text : String) : String = text <> \"!\"\n"),
    Plugs = ["a", "b", "c", "d"],
    [write(Lib, "turn/plug_" ++ Plug ++ ".ern",
           "let started : Unit = Io.println(Turn.Util.shout(\"plug " ++ Plug ++ " started\"))\n")
     || Plug <- Plugs],
    built(Lib, "turn/util.ern"),
    [built(Lib, "turn/plug_" ++ Plug ++ ".ern") || Plug <- Plugs],
    Paths = lists:join(", ", ["\"" ++ Lib ++ "/turn/plug_" ++ Plug ++ ".erc\"" || Plug <- Plugs]),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Process.runEach([" ++ Paths ++ "],\n"
                 "        fn(path) = Code.load(Path(path)))))\n"),
    built(Dir, "main.ern"),
    Expected = [<<"Util's bindings evaluated">>]
        ++ [<<"plug ", (list_to_binary(Plug))/binary, " started!">> || Plug <- Plugs]
        ++ [<<"[Right(Right(Unit)), Right(Right(Unit)), Right(Right(Unit)),"
              " Right(Right(Unit))]">>],
    Runs = [ran(filename:rootname(Main) ++ ".erc") || _ <- lists:seq(1, 20)],
    ?assertEqual(lists:duplicate(20, {hd(Expected), lists:sort(Expected)}),
                 [{hd(Lines), lists:sort(Lines)} || Lines <- Runs]).

%% Appendix E.28, report §6.9: a load whose caller is killed while it waits
%% for its turn leaves the queue and loads nothing, and the load before it
%% goes on: the module the killed caller asked for is evaluated once, by a
%% later load. Written before the fix: the killed caller's load evaluated
%% the bindings at once, and the later load again
load_caller_killed_waiting_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/first.ern", latched("Main.main:11", "First's bindings evaluated")),
    write(Lib, "turn/second.ern",
          "let started : Unit = Io.println(\"Second's bindings evaluated\")\n"),
    built(Lib, "turn/first.ern"),
    built(Lib, "turn/second.ern"),
    Second = "\"" ++ Lib ++ "/turn/second.erc\"",
    Main = write(Dir, "main.ern",
                 loads_head() ++
                 "    let first = Process.fromAddress(spawn(fn() = loading(\""
                 ++ Lib ++ "/turn/first.erc\")));\n"
                 "    Io.println(Io.show(Test.reaches([first], waiting, 60000)));\n"
                 "    let second = Process.fromAddress(spawn(fn() = loading(" ++ Second ++ ")));\n"
                 "    Io.println(Io.show(Test.reaches([second], waiting, 60000)));\n"
                 "    kill(second);\n"
                 "    Io.println(Io.show(Test.ends(second, 60000)));\n"
                 "    kill(latch);\n"
                 "    Io.println(Io.show(Test.ends(first, 60000)));\n"
                 "    loading(" ++ Second ++ ")\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Test.Passed">>,
                  <<"Test.Passed">>,
                  <<"Test.Passed">>,
                  <<"First's bindings evaluated">>,
                  <<"Right(Unit)">>,
                  <<"Test.Passed">>,
                  <<"Second's bindings evaluated">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §6.9, Appendix E.22: a load whose caller is asked
%% to restart while it waits for its turn withdraws its ask, and the
%% caller runs its function again, whose load waits for its turn anew and
%% is made once the load before it ends. The caller is a child of a
%% OneForAll group, whose other child main asks to fault once the caller
%% waits. Written with the fix
load_caller_restarts_waiting_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/held.ern", latched("Main.main:23", "Held's bindings evaluated")),
    write(Lib, "turn/asked.ern", "export let value : Int = 7\n"),
    built(Lib, "turn/held.ern"),
    built(Lib, "turn/asked.ern"),
    Main = write(Dir, "main.ern",
                 "type Msg = Asking | Loaded\n\n"
                 "type FailMsg = Fail\n\n"
                 "fn faulting() : Unit receiving FailMsg =\n"
                 "    receive {\n"
                 "        Fail -> fault(\"asked to fault\")\n"
                 "    }\n\n" ++
                 waiting() ++
                 "fn loading(entry : Address(Msg)) : Unit = {\n"
                 "    send(entry, Asking);\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/asked.erc\"))));\n"
                 "    send(entry, Loaded)\n"
                 "}\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    let latch = Process.fromAddress(spawn(fn() : Unit receiving Unit ="
                 " receive { _ -> Unit }));\n"
                 "    let first = Process.fromAddress(spawn(fn() =\n"
                 "        Io.println(Io.show(Code.load(Path(\""
                 ++ Lib ++ "/turn/held.erc\"))))));\n"
                 "    Io.println(Io.show(Test.reaches([first], waiting, 60000)));\n"
                 "    let entry = self();\n"
                 "    let limit = RestartLimit(restarts = 3, within = 10000);\n"
                 "    let group = spawn(Supervisor.group(Supervisor.OneForAll, limit));\n"
                 "    let faulter = spawn(Supervisor.child(group, faulting));\n"
                 "    let child =\n"
                 "        Process.fromAddress(spawn(Supervisor.child(group,"
                 " fn() = loading(entry))));\n"
                 "    receive { Asking -> Unit };\n"
                 "    Io.println(Io.show(Test.reaches([child], waiting, 60000)));\n"
                 "    send(faulter, Fail);\n"
                 "    receive { Asking -> Unit };\n"
                 "    Io.println(Io.show(Test.reaches([child], waiting, 60000)));\n"
                 "    kill(latch);\n"
                 "    receive { Loaded -> Unit };\n"
                 "    Io.println(Io.show(Test.ends(first, 60000)))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    {Output, _} = ran_said(filename:rootname(Main) ++ ".erc"),
    ?assertEqual([<<"Test.Passed">>,
                  <<"Test.Passed">>,
                  <<"Test.Passed">>,
                  <<"Held's bindings evaluated">>,
                  <<"Right(Unit)">>,
                  <<"Right(Unit)">>,
                  <<"Test.Passed">>],
                 binary:split(Output, <<"\n">>, [global, trim])).

%% Appendix E.28: a load whose binding faults ends, and the load that
%% waited for its turn is made. Written with the fix
load_fault_frees_the_next_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/broken.ern",
          latched("Main.main:10", "Broken's bindings begin")
          ++ "\nlet broken : Int = 1 / List.size([])\n"),
    write(Lib, "turn/after.ern", "export let value : Int = 7\n"),
    built(Lib, "turn/broken.ern"),
    built(Lib, "turn/after.ern"),
    Loaded = fun(Tag, Module) ->
                     "spawn(fn() = send(entry, " ++ Tag ++ "(Code.load(Path(\""
                         ++ Lib ++ "/turn/" ++ Module ++ ".erc\")))))"
             end,
    Main = write(Dir, "main.ern",
                 "type Msg = First(Either(Io.Error, Unit)) | Second(Either(Io.Error, Unit))\n\n" ++
                 waiting() ++
                 "export fn main() : Unit receiving Msg = {\n"
                 "    let latch = Process.fromAddress(spawn(fn() : Unit receiving Unit ="
                 " receive { _ -> Unit }));\n"
                 "    let entry = self();\n"
                 "    let first = Process.fromAddress(" ++ Loaded("First", "broken") ++ ");\n"
                 "    Io.println(Io.show(Test.reaches([first], waiting, 60000)));\n"
                 "    let second = Process.fromAddress(" ++ Loaded("Second", "after") ++ ");\n"
                 "    Io.println(Io.show(Test.reaches([second], waiting, 60000)));\n"
                 "    kill(latch);\n"
                 "    receive { First(answer) -> Io.println(Io.show(answer)) };\n"
                 "    receive { Second(answer) -> Io.println(Io.show(answer)) }\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Test.Passed">>,
                  <<"Test.Passed">>,
                  <<"Broken's bindings begin">>,
                  <<"Left(Io.Other(\"Turn.Broken.broken:15 faulted: division by zero\"))">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28: a load that a binding asks for is made at once, within
%% the load that evaluates the binding, and the load around it passes over
%% the module whose bindings it evaluated: Top uses Early and Late, and
%% Early's binding loads Late. The load within settles with the load
%% around it, which is made whole, so Late loaded again evaluates nothing.
%% Written before the fix: Late's bindings were evaluated twice, within
%% and at Late's turn
load_within_a_binding_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/late.ern",
          "export let mark : Int = {\n"
          "    Io.println(\"Late's bindings evaluated\");\n"
          "    7\n"
          "}\n"),
    write(Lib, "turn/early.ern",
          "export let loaded : String = {\n"
          "    Io.println(\"Early's binding begins\");\n"
          "    let answer = Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/late.erc\")));\n"
          "    Io.println(\"Early's binding: \\{answer}\");\n"
          "    answer\n"
          "}\n"),
    write(Lib, "turn/top.ern",
          "let said : Unit = {\n"
          "    let mark = Int.toString(Turn.Late.mark);\n"
          "    Io.println(\"Top: \\{Turn.Early.loaded} \\{mark}\")\n"
          "}\n"),
    built(Lib, "turn/late.ern"),
    built(Lib, "turn/early.ern"),
    built(Lib, "turn/top.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/top.erc\"))));\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/late.erc\"))))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Early's binding begins">>,
                  <<"Late's bindings evaluated">>,
                  <<"Early's binding: Right(Unit)">>,
                  <<"Top: Right(Unit) 7">>,
                  <<"Right(Unit)">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% The modules of a load whose binding faults after a load within it was
%% made, under Lib: Box, which main uses, holds the last function handed
%% to it and counts the loads that ask it; Top uses Early and Box, and its
%% binding faults where Box counts no load before; Early uses Low, and its
%% binding loads Mid, which uses Low, and says how many processes Mid's and
%% Deep's bindings started live; Mid's binding starts a process, loads Deep,
%% whose binding starts one too, and hands Box a function that reads Mid's
%% binding.
within_undone_modules(Lib) ->
    write(Lib, "turn/box.ern",
          "export type Msg = Keep(() -> Int) | Kept(Reply(() -> Int)) | Loads(Reply(Int))\n\n"
          "fn hold(kept : () -> Int, loads : Int) : Unit receiving Msg =\n"
          "    receive {\n"
          "        Keep(given) -> hold(given, loads)\n"
          "      | Kept(reply) -> {\n"
          "            answer(reply, kept);\n"
          "            hold(kept, loads)\n"
          "        }\n"
          "      | Loads(reply) -> {\n"
          "            answer(reply, loads);\n"
          "            hold(kept, loads + 1)\n"
          "        }\n"
          "    }\n\n"
          "export let holder : Address(Msg) =\n"
          "    spawn(fn() : Unit receiving Msg = hold(fn() = 0, 0))\n"),
    write(Lib, "turn/low.ern",
          "export let base : Int = {\n"
          "    Io.println(\"Low's bindings evaluated\");\n"
          "    7\n"
          "}\n"),
    write(Lib, "turn/deep.ern",
          "export let depth : Int = {\n"
          "    let _ = spawn(fn() : Unit receiving Unit = receive { _ -> Unit });\n"
          "    Io.println(\"Deep's bindings evaluated\");\n"
          "    3\n"
          "}\n"),
    write(Lib, "turn/mid.ern",
          "export let value : Int = Turn.Low.base + 1\n\n"
          "let started : Unit = {\n"
          "    let _ = spawn(fn() : Unit receiving Unit = receive { _ -> Unit });\n"
          "    let deep = Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/deep.erc\")));\n"
          "    send(Turn.Box.holder, Turn.Box.Keep(fn() = value));\n"
          "    Io.println(\"Mid's bindings evaluated, Deep: \\{deep}\")\n"
          "}\n"),
    write(Lib, "turn/early.ern",
          "fn isStarted(process : Process) : Bool =\n"
          "    match Process.status(process) {\n"
          "        Some(status) -> String.startsWith(status.site, \"Turn.Mid.\")\n"
          "            || String.startsWith(status.site, \"Turn.Deep.\")\n"
          "      | None -> false\n"
          "    }\n\n"
          "export let loaded : Unit = {\n"
          "    let base = Int.toString(Turn.Low.base);\n"
          "    let answer = Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/mid.erc\")));\n"
          "    let started = Int.toString(List.size(List.filter(Process.live(), isStarted)));\n"
          "    Io.println(\"Early: \\{base} \\{answer} \\{started}\")\n"
          "}\n"),
    write(Lib, "turn/top.ern",
          "let said : Unit = Turn.Early.loaded\n\n"
          "let broken : Int =\n"
          "    if Address.callForever(Turn.Box.holder, Turn.Box.Loads) == 0"
          " then 1 / List.size([]) else 1\n"),
    [built(Lib, Module) || Module <- ["turn/box.ern", "turn/low.ern", "turn/deep.ern",
                                      "turn/mid.ern", "turn/early.ern", "turn/top.ern"]],
    ok.

%% The lines of a load of within_undone_modules/1's Top whose binding
%% faults, the load within it and the one within that made.
within_undone_lines() ->
    [<<"Low's bindings evaluated">>,
     <<"Deep's bindings evaluated">>,
     <<"Mid's bindings evaluated, Deep: Right(Unit)">>,
     <<"Early: 7 Right(Unit) 2">>,
     <<"Left(Io.Other(\"Turn.Top.broken:3 faulted: division by zero\"))">>].

%% Appendix E.28: a load within a load settles with it, and so does a load
%% within that one: where the load around them faults, each binding they
%% evaluated is without a value again, and every process their evaluation
%% started has ended before the load answers, though each answered its
%% binding `Right(Unit)` and Early saw both processes live. Main then finds
%% neither process, and the function Mid's binding handed Box faults as it
%% reads Mid's binding. Written before the fix: each load within settled
%% on its own, Mid's evaluating Low again, and Mid and Deep kept their
%% values, and their processes ran on
load_within_undone_with_the_load_around_it_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    within_undone_modules(Lib),
    Main = write(Dir, "main.ern",
                 "fn isStarted(process : Process) : Bool =\n"
                 "    match Process.status(process) {\n"
                 "        Some(status) -> String.startsWith(status.site, \"Turn.Mid.\")\n"
                 "            || String.startsWith(status.site, \"Turn.Deep.\")\n"
                 "      | None -> false\n"
                 "    }\n\n"
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/top.erc\"))));\n"
                 "    let started = Int.toString(List.size(List.filter(Process.live(),"
                 " isStarted)));\n"
                 "    Io.println(\"live: \\{started}\");\n"
                 "    let read = Address.callForever(Turn.Box.holder, Turn.Box.Kept);\n"
                 "    Io.println(Io.show(Process.run(read)))\n"
                 "}\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Dir, "--load-path", Lib, Main])),
    {Output, Said} = ran_said(filename:rootname(Main) ++ ".erc", ["--load-path", Lib]),
    NoValue = <<"the binding has no value, since its load did not finish">>,
    ?assertEqual(within_undone_lines()
                 ++ [<<"live: 0">>, <<"Left(Fault(\"", NoValue/binary, "\"))">>],
                 binary:split(Output, <<"\n">>, [global, trim])),
    %% report §6.9: the fault of the process Process.run started is reported
    [Reported | _] = binary:split(ern_helpers:unnumbered(Said), <<"\n">>),
    ?assertEqual(<<"the process <process.N> of Main.main:13 faulted: ", NoValue/binary>>,
                 Reported).

%% Appendix E.28: the load whose binding faulted, made again, evaluates
%% the bindings of the loads within it once more, each once, and is made
%% whole, so the function Mid's binding handed Box reads Mid's binding.
%% Written before the fix: Mid's load had marked Low initialized, which
%% the first load's fault left without values, so the second passed over
%% Low and Early's binding faulted as it read it
load_within_made_again_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    within_undone_modules(Lib),
    Top = "Code.load(Path(\"" ++ Lib ++ "/turn/top.erc\"))",
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(" ++ Top ++ "));\n"
                 "    Io.println(Io.show(" ++ Top ++ "));\n"
                 "    let read = Address.callForever(Turn.Box.holder, Turn.Box.Kept);\n"
                 "    Io.println(Io.show(Process.run(read)))\n"
                 "}\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Dir, "--load-path", Lib, Main])),
    ?assertEqual(within_undone_lines()
                 ++ [<<"Low's bindings evaluated">>,
                     <<"Deep's bindings evaluated">>,
                     <<"Mid's bindings evaluated, Deep: Right(Unit)">>,
                     <<"Early: 7 Right(Unit) 2">>,
                     <<"Right(Unit)">>,
                     <<"Right(8)">>],
                 ran(filename:rootname(Main) ++ ".erc", ["--load-path", Lib])).

%% Appendix E.28, report §8.5: a load within a load that faults leaves each
%% binding it evaluated without a value, and the load around it goes on and
%% evaluates it at its module's turn: Top uses Early and Low, Early's
%% binding loads Mid, which uses Low, and Mid's binding faults, so that
%% Low's binding is evaluated within Mid's load and again at Low's turn. A
%% regression test, written after the code
load_within_faulted_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/low.ern",
          "export let base : Int = {\n"
          "    Io.println(\"Low's bindings evaluated\");\n"
          "    7\n"
          "}\n"),
    write(Lib, "turn/mid.ern", "export let value : Int = Turn.Low.base / List.size([])\n"),
    write(Lib, "turn/early.ern",
          "export let loaded : Unit =\n"
          "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/mid.erc\"))))\n"),
    write(Lib, "turn/top.ern",
          "let said : Unit = {\n"
          "    let _ = Turn.Early.loaded;\n"
          "    Io.println(\"Top: \" <> Int.toString(Turn.Low.base))\n"
          "}\n"),
    [built(Lib, Module) || Module <- ["turn/low.ern", "turn/mid.ern", "turn/early.ern",
                                      "turn/top.ern"]],
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/top.erc\"))))\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Low's bindings evaluated">>,
                  <<"Left(Io.Other(\"Turn.Mid.value:1 faulted: division by zero\"))">>,
                  <<"Low's bindings evaluated">>,
                  <<"Top: 7">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28: a binding that loads its own module's file is refused
%% `NotLoaded`, since the module's bindings are being evaluated, and the
%% load around it goes on. Written before the fix: each load within
%% evaluated the bindings again, without end
load_of_its_own_module_refused_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/again.ern",
          "export let loaded : Unit =\n"
          "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/again.erc\"))))\n"),
    built(Lib, "turn/again.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/again.erc\"))))\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Left(Io.NotLoaded(\"the bindings of Turn.Again are being evaluated\"))">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, E.21, report §8.6: a load that a process a binding
%% started asks for waits for its turn as any other process's does,
%% Calling with no callee and no limit, until the load that evaluates the
%% binding ends; the binding here kills the process and ends. A binding
%% that waits for such a load waits for itself, a deadlock, which `ern run`
%% finds, faulting the evaluator and refusing the load around it.
%% Written before the fix: each process's load was made at once
load_by_a_process_a_binding_started_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/inner.ern",
          "let started : Unit = Io.println(\"Inner's bindings evaluated\")\n"),
    Inner = "Code.load(Path(\"" ++ Lib ++ "/turn/inner.erc\"))",
    write(Lib, "turn/spawner.ern",
          waiting() ++
          "let started : Unit = {\n"
          "    let loader = Process.fromAddress(spawn(fn() = Io.println(Io.show(" ++ Inner
          ++ "))));\n"
          "    Io.println(Io.show(Test.reaches([loader], waiting, 60000)));\n"
          "    kill(loader)\n"
          "}\n"),
    write(Lib, "turn/waiter.ern",
          "let started : Unit = Io.println(Io.show(Process.run(fn() = " ++ Inner ++ ")))\n"),
    built(Lib, "turn/inner.ern"),
    built(Lib, "turn/spawner.ern"),
    built(Lib, "turn/waiter.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/spawner.erc\"))));\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/waiter.erc\"))));\n"
                 "    Io.println(Io.show(" ++ Inner ++ "))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Test.Passed">>,
                  <<"Right(Unit)">>,
                  <<"Left(Io.Other(\"Turn.Waiter.started:1 faulted: deadlock\"))">>,
                  <<"Inner's bindings evaluated">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, E.1: a load that a binding asks for, of a module that
%% depends on one whose bindings are being evaluated, answers
%% `Left(NotLoaded(text))` naming that module, and `Io.errorText` gives the
%% text; the binding goes on, the load around it answers `Right(Unit)`, and
%% the refused load loaded nothing. Written before the fix: the load within
%% evaluated Base's bindings again, without end
load_within_refused_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/base.ern",
          "export let seven : Int = 7\n\n"
          "export let loaded : Unit =\n"
          "    match Code.load(Path(\"" ++ Lib ++ "/turn/user.erc\")) {\n"
          "        Left(error) -> {\n"
          "            let shown = Io.show(error);\n"
          "            let text = Io.errorText(error);\n"
          "            Io.println(\"\\{shown}: \\{text}\")\n"
          "        }\n"
          "      | Right(_) -> Io.println(\"loaded\")\n"
          "    }\n"),
    write(Lib, "turn/user.ern", "export let eight : Int = Turn.Base.seven + 1\n"),
    built(Lib, "turn/base.ern"),
    built(Lib, "turn/user.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/turn/base.erc\"))))\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Io.NotLoaded(\"the bindings of Turn.Base are being evaluated\"):"
                    " the bindings of Turn.Base are being evaluated">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")),
    ?assertNot(erlang:module_loaded('ern@turn@user')).

%% Appendix E.28, report §8.5: a program's start is a load until its last
%% binding has its value. A load that a binding asks for is made at once,
%% and one that a process a binding started asks for waits for the start's
%% end, Calling with no callee and no limit; a load that a binding asks for
%% of a module that depends on one being evaluated is refused. Written
%% before the fix: the process's load was made at once, and the refused
%% load evaluated Base's bindings again, without end
start_is_a_load_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "turn/later.ern",
          "let started : Unit = Io.println(\"Later's bindings evaluated\")\n"),
    built(Lib, "turn/later.ern"),
    Later = "Code.load(Path(\"" ++ Lib ++ "/turn/later.erc\"))",
    write(Dir, "base.ern",
          "export let seven : Int = 7\n\n"
          "export let refused : String = Io.show(Code.load(Path(\"" ++ Dir
          ++ "/user.erc\")))\n"),
    write(Dir, "user.ern", "export let eight : Int = Base.seven + 1\n"),
    built(Dir, "base.ern"),
    built(Dir, "user.ern"),
    write(Dir, "starts.ern",
          waiting() ++
          "fn loading() : Unit = {\n"
          "    let answer = Io.show(" ++ Later ++ ");\n"
          "    Io.println(\"the process: \\{answer}\")\n"
          "}\n\n"
          "export let within : String = Io.show(" ++ Later ++ ")\n\n"
          "export let loader : Process = Process.fromAddress(spawn(loading))\n\n"
          "export let last : Unit = {\n"
          "    Io.println(Io.show(Test.reaches([loader], waiting, 60000)));\n"
          "    Io.println(\"the last binding\")\n"
          "}\n"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Test.ends(Starts.loader, 60000)));\n"
                 "    Io.println(\"main: \\{Starts.within} \\{Base.refused}\")\n"
                 "}\n"),
    built(Dir, "starts.ern"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Later's bindings evaluated">>,
                  <<"Test.Passed">>,
                  <<"the last binding">>,
                  <<"the process: Right(Unit)">>,
                  <<"Test.Passed">>,
                  <<"main: Right(Unit) Left(Io.NotLoaded(\"the bindings of Base are being"
                    " evaluated\"))">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, E.18, E.21: the evaluator lives on after the load and
%% owns what a binding opened, a listener here, which stays open after the
%% load has answered and closes when the evaluator is killed; `self()` in
%% the binding is the evaluator's address, and `Process.live()` leaves the
%% evaluator out, the runtime's own, listing the program's processes and
%% the listener. Written with the code
load_evaluator_lives_on_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/registry.ern",
          "export type Msg =\n"
          "    Opened(listener : Address(Tcp.ListenerMsg), evaluator : Address(Never))\n"
          "  | Get(Reply(#(Address(Tcp.ListenerMsg), Address(Never))))\n\n"
          "fn waiting() : Unit receiving Msg =\n"
          "    receive {\n"
          "        Opened(=listener, =evaluator) ->"
          " holding(listener, evaluator)\n"
          "    }\n\n"
          "fn holding(listener : Address(Tcp.ListenerMsg), evaluator : Address(Never)) : Unit\n"
          "    receiving Msg =\n"
          "    receive {\n"
          "        Get(reply) -> {\n"
          "            answer(reply, #(listener, evaluator));\n"
          "            holding(listener, evaluator)\n"
          "        }\n"
          "    }\n\n"
          "export let holder : Address(Msg) = spawn(waiting)\n"),
    write(Lib, "plug/opener.ern",
          "let opened : Unit =\n"
          "    match Tcp.listen(\"127.0.0.1\", 0) {\n"
          "        Right(listener) -> send(Plug.Registry.holder,"
          " Plug.Registry.Opened(=listener, evaluator = self()))\n"
          "      | Left(_) -> Unit\n"
          "    }\n"),
    built(Lib, "plug/registry.ern"),
    built(Lib, "plug/opener.ern"),
    Main = write(Dir, "main.ern",
                 "type Msg = Closed(Down)\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/opener.erc\"))));\n"
                 "    match Address.callForever(Plug.Registry.holder, Plug.Registry.Get) {\n"
                 "        #(listener, evaluator) -> {\n"
                 "            let open = Process.status(Process.fromAddress(listener));\n"
                 "            Io.println(Io.show(Option.isSome(open)));\n"
                 "            Io.println(Int.toString(List.size(Process.live())));\n"
                 "            monitor(Process.fromAddress(listener), Closed);\n"
                 "            kill(Process.fromAddress(evaluator));\n"
                 "            receive {\n"
                 "                Closed(_) -> Io.println(\"closed\")\n"
                 "            }\n"
                 "        }\n"
                 "    }\n"
                 "}\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Dir, "--load-path", Lib, Main])),
    ?assertEqual([<<"Right(Unit)">>, <<"true">>, <<"3">>, <<"closed">>],
                 ran(filename:rootname(Main) ++ ".erc", ["--load-path", Lib])).

%% Appendix E.28, report §6.9: a load whose bindings open nothing leaves no
%% process: its evaluator, which a binding hands a process of the program,
%% has ended once the load answers, so a monitor made then gives the
%% reason `Unknown`. A regression test, written after the code: the
%% evaluator lived on, and the monitor's wait was a deadlock (the log's
%% *Sites, Sessions and Their Names*)
load_evaluator_ends_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/registry.ern",
          "export type Msg = Told(Process) | Get(Reply(Process))\n\n"
          "fn waiting() : Unit receiving Msg =\n"
          "    receive {\n"
          "        Told(process) -> holding(process)\n"
          "    }\n\n"
          "fn holding(process : Process) : Unit receiving Msg =\n"
          "    receive {\n"
          "        Get(reply) -> {\n"
          "            answer(reply, process);\n"
          "            holding(process)\n"
          "        }\n"
          "    }\n\n"
          "export let holder : Address(Msg) = spawn(waiting)\n"),
    write(Lib, "plug/teller.ern",
          "let told : Unit = send(Plug.Registry.holder, Plug.Registry.Told(Process.current()))\n"),
    built(Lib, "plug/registry.ern"),
    built(Lib, "plug/teller.ern"),
    Main = write(Dir, "main.ern",
                 "type Msg = Gone(Down)\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/teller.erc\"))));\n"
                 "    let evaluator =\n"
                 "        Address.callForever(Plug.Registry.holder, Plug.Registry.Get);\n"
                 "    monitor(evaluator, Gone);\n"
                 "    receive {\n"
                 "        Gone(down) -> Io.println(Io.show(down.reason))\n"
                 "    }\n"
                 "}\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Dir, "--load-path", Lib, Main])),
    ?assertEqual([<<"Right(Unit)">>, <<"Unknown">>],
                 ran(filename:rootname(Main) ++ ".erc", ["--load-path", Lib])).

%% Appendix E.28, report §6.3, §8.5: a fault that stands in the evaluator's
%% mailbox once every binding has its value fails the load as a binding's
%% fault does, at the last binding's site, and nothing is loaded, so that
%% the same load faults again. The fault is one in an adapted address's
%% function (§6.5), applied in the sender, which stands in its mailbox once
%% its `send` returns. Written before the code, on which it failed: the
%% load answered `Right(Unit)`, and the fault was said nowhere
load_fault_standing_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/standing.ern",
          "let standing : Unit = send(adapted(self(), fn(n : Int) = fault(\"standing\")), 1)\n\n"
          "let later : Int = 1 + List.size([])\n"),
    built(Lib, "plug/standing.ern"),
    Main = write(Dir, "main.ern",
                 "fn shown(path : String) : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(path))))\n\n"
                 "export fn main() : Unit = {\n"
                 "    shown(\"" ++ Lib ++ "/plug/standing.erc\");\n"
                 "    shown(\"" ++ Lib ++ "/plug/standing.erc\")\n"
                 "}\n"),
    built(Dir, "main.ern"),
    Refused = <<"Left(Io.Other(\"Plug.Standing.later:3 faulted: standing\"))">>,
    ?assertEqual([Refused, Refused], ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §6.9: a fault that comes to the evaluator once the
%% load has answered, while it lives on for the file a binding opened, from
%% that binding's monitor's wrap, ends it as a fault ends any process: a
%% monitor of it is told the fault, and the fault is reported at the
%% binding's site. The process the wrap's monitor watches ends once the
%% load has answered, when the program sends it a message. A regression
%% test, written with the code: the fault stood in the evaluator's mailbox,
%% said nowhere, and the program's wait for the evaluator's end was a
%% deadlock
load_fault_after_the_answer_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/registry.ern",
          "export type Msg =\n"
          "    Told(evaluator : Process, trigger : Address(Unit))\n"
          "  | Get(Reply(#(Process, Address(Unit))))\n\n"
          "fn waiting() : Unit receiving Msg =\n"
          "    receive {\n"
          "        Told(=evaluator, =trigger) -> holding(evaluator, trigger)\n"
          "    }\n\n"
          "fn holding(evaluator : Process, trigger : Address(Unit)) : Unit receiving Msg =\n"
          "    receive {\n"
          "        Get(reply) -> {\n"
          "            answer(reply, #(evaluator, trigger));\n"
          "            holding(evaluator, trigger)\n"
          "        }\n"
          "    }\n\n"
          "export let holder : Address(Msg) = spawn(waiting)\n"),
    write(Lib, "plug/late.ern",
          "let told : Unit = {\n"
          "    let _ = Fs.open(Path(\"" ++ Lib ++ "/plug/late.ern\"), 1000);\n"
          "    let trigger = spawn(fn() : Unit receiving Unit = receive { _ -> Unit });\n"
          "    monitor(Process.fromAddress(trigger), fn(_) = fault(\"late\"));\n"
          "    send(Plug.Registry.holder,"
          " Plug.Registry.Told(evaluator = Process.current(), =trigger))\n"
          "}\n"),
    built(Lib, "plug/registry.ern"),
    built(Lib, "plug/late.ern"),
    Main = write(Dir, "main.ern",
                 "type Msg = Ended(Down)\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/late.erc\"))));\n"
                 "    match Address.callForever(Plug.Registry.holder, Plug.Registry.Get) {\n"
                 "        #(evaluator, trigger) -> {\n"
                 "            monitor(evaluator, Ended);\n"
                 "            send(trigger, Unit);\n"
                 "            receive {\n"
                 "                Ended(down) -> Io.println(Io.show(down.reason))\n"
                 "            }\n"
                 "        }\n"
                 "    }\n"
                 "}\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Dir, "--load-path", Lib, Main])),
    {Output, Said} = ran_said(filename:rootname(Main) ++ ".erc", ["--load-path", Lib]),
    ?assertEqual({<<"Right(Unit)\nFault(\"late\")\n">>,
                  <<"the process <process.N> of Plug.Late.told:1 faulted: late\n"
                    "    Plug.Late.told:4\n">>},
                 {Output, ern_helpers:unnumbered(Said)}).

%% Appendix E.28, report §3.1, §7.4, §8.5: a binding that meets the float
%% fault in a load's evaluation answers it as §8.5 reports it, with the
%% binding's line, as the runtime reads it anywhere. A regression test,
%% written after the code (the log's *The Float chain*)
load_float_fault_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/floats.ern",
          "fn big() : Float = Float.max(1.0e300, 0.0)\n\n"
          "let broken : Float = big() * big()\n"),
    built(Lib, "plug/floats.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/floats.erc\"))))\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Left(Io.Other(\"Plug.Floats.broken:3 faulted: float arithmetic error\"))">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §6.9, §11.2: a load whose binding faults while a
%% monitor's wrap of the module it brought still runs, in the runtime's own
%% process for the Down's delivery, is undone all the same: the process the
%% evaluation started is killed, the wrap's delivery to it ending with it
%% (§6.9), and nothing else ends, so the program goes on, a later
%% monitor's Down delivered and the load refused alike when asked again.
%% The unit the load brought stays loaded, out of reach (§11.2): a process
%% running before the load, the holder of a module the program uses, was
%% handed a function of it by a binding before the fault, and calls it
%% after; refused again, the module makes no unit.
%%
%% A regression test, written after the code: the delivery's process was
%% linked to the runtime's reaper, which did not trap exits, so the purge
%% of the unit ended the reaper with it, and the program waited for ever at
%% its next monitor; once the reaper trapped exits, the purge left the
%% holder a function whose code was gone, which faulted at its call
load_under_a_running_wrap_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/hold.ern",
          "export type Msg = Keep(() -> Int) | Run(Reply(Int))\n\n"
          "fn hold(kept : () -> Int) : Unit receiving Msg =\n"
          "    receive {\n"
          "        Keep(given) -> hold(given)\n"
          "      | Run(reply) -> {\n"
          "            answer(reply, kept());\n"
          "            hold(kept)\n"
          "        }\n"
          "    }\n\n"
          "export let holder : Address(Msg) = spawn(fn() : Unit receiving Msg = hold(fn() = 0))\n"),
    write(Lib, "plug/watch.ern",
          "type Msg = Spinning | Done(Int) | Ready(Reply(Unit))\n\n"
          "fn spin(count : Int) : Int = spin(count + 1)\n\n"
          "let watcher : Address(Msg) = spawn(fn() : Unit receiving Msg = {\n"
          "    let watching = self();\n"
          "    monitor(Process.fromAddress(spawn(fn() = Unit)), fn(_) = {\n"
          "        send(watching, Spinning);\n"
          "        Done(spin(0))\n"
          "    });\n"
          "    receive {\n"
          "        Spinning -> receive {\n"
          "            Ready(reply) -> answer(reply, Unit)\n"
          "        }\n"
          "    };\n"
          "    receive {\n"
          "        Done(_) -> Unit\n"
          "    }\n"
          "})\n\n"
          "let spinning : Unit = Address.callForever(watcher, fn(reply) = Ready(reply))\n\n"
          "let handed : Unit = send(Plug.Hold.holder, Plug.Hold.Keep(fn() = 42))\n\n"
          "let broken : Int = 1 / List.size([])\n"),
    built(Lib, "plug/hold.ern"),
    built(Lib, "plug/watch.ern"),
    Main = write(Dir, "main.ern",
                 "type Msg = Ended(Down)\n\n"
                 "fn shown(path : String) : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(path))))\n\n"
                 "fn called() : Unit =\n"
                 "    Io.println(Int.toString(Address.callForever(Plug.Hold.holder,"
                 " Plug.Hold.Run)))\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    shown(\"" ++ Lib ++ "/plug/watch.erc\");\n"
                 "    called();\n"
                 "    monitor(Process.fromAddress(spawn(fn() = Unit)), fn(down) = Ended(down));\n"
                 "    receive {\n"
                 "        Ended(_) -> Io.println(\"a later monitor told\")\n"
                 "    };\n"
                 "    shown(\"" ++ Lib ++ "/plug/watch.erc\");\n"
                 "    called()\n"
                 "}\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Dir, "--load-path", Lib, Main])),
    Refused = <<"Left(Io.Other(\"Plug.Watch.broken:25 faulted: division by zero\"))">>,
    ?assertEqual([Refused, <<"42">>, <<"a later monitor told">>, Refused, <<"42">>],
                 ran(filename:rootname(Main) ++ ".erc", ["--load-path", Lib])),
    ?assert(erlang:module_loaded('ern@plug@watch')),
    ?assertNot(erlang:module_loaded('ern@plug@watch$2')).

%% Appendix E.28, report §6.9, §11.2: a process a monitor's wrap spawns,
%% where the monitor was made by a process the load's evaluation started,
%% is that process's, as if it had spawned it itself, and a refused load
%% kills it with that process, so that the program is left with the entry
%% process alone. A regression test, written after the code: the wrap's
%% delivery had no row, so the process it spawned headed a chain of its own
%% and lived on
load_kills_what_a_wrap_spawned_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/helped.ern",
          "type Msg = Helped | Ready(Reply(Unit))\n\n"
          "let watcher : Address(Msg) = spawn(fn() : Unit receiving Msg = {\n"
          "    monitor(Process.fromAddress(spawn(fn() = Unit)), fn(_) = {\n"
          "        let _ = spawn(fn() : Unit receiving Int = receive {\n"
          "            n -> Io.println(Int.toString(n))\n"
          "        });\n"
          "        Helped\n"
          "    });\n"
          "    receive {\n"
          "        Helped -> receive {\n"
          "            Ready(reply) -> answer(reply, Unit)\n"
          "        }\n"
          "    };\n"
          "    receive {\n"
          "        Helped -> Unit\n"
          "    }\n"
          "})\n\n"
          "let helped : Unit = Address.callForever(watcher, fn(reply) = Ready(reply))\n\n"
          "let broken : Int = 1 / List.size([])\n"),
    built(Lib, "plug/helped.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/helped.erc\"))));\n"
                 "    Io.println(Int.toString(List.size(Process.live())))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Left(Io.Other(\"Plug.Helped.broken:22 faulted: division by zero\"))">>,
                  <<"1">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §6.9: Code.load called in a monitor's wrap
%% evaluates the module's bindings in the wrap's delivery, as if the
%% process it delivers to had called it: a refusal names the binding that
%% faulted, and kills every process the evaluation started, so that the
%% program is left with the entry process alone. A regression test,
%% written after the code: the delivery had no row to mark, so the
%% refusal killed nothing, and named no binding
load_in_a_wrap_test() ->
    Dir = tmp(),
    Lib = library(Dir),
    Main = write(Dir, "main.ern",
                 "type Msg = Loaded(Either(Io.Error, Unit))\n\n"
                 "export fn main() : Unit receiving Msg = {\n"
                 "    monitor(Process.fromAddress(spawn(fn() = Unit)),\n"
                 "            fn(_) = Loaded(Code.load(Path(\"" ++ Lib ++ "/plug/bad.erc\"))));\n"
                 "    receive {\n"
                 "        Loaded(outcome) -> Io.println(Io.show(outcome))\n"
                 "    };\n"
                 "    Io.println(Int.toString(List.size(Process.live())))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Left(Io.Other(\"Plug.Bad.broken:6 faulted: division by zero\"))">>, <<"1">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §11.2: a module compiled against another
%% interface of a module it uses than the load path holds is Invalid, in
%% the words of `ern run`
other_interface_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/base.ern", "export fn one() : Int = 1\n"),
    write(Lib, "plug/user.ern", "export fn two() : Int = Plug.Base.one() + 1\n"),
    built(Lib, "plug/base.ern"),
    built(Lib, "plug/user.ern"),
    %% Base built again with another interface, User left as it was compiled
    write(Lib, "plug/base.ern", "export fn one() : Int = 1\n\nexport fn three() : Int = 3\n"),
    built(Lib, "plug/base.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/user.erc\"))))\n"),
    built(Dir, "main.ern"),
    Text = <<"Plug.User was compiled against another Plug.Base; ern build compiles Plug.User"
             " again">>,
    ?assertEqual(Text, run_refusal(Lib ++ "/plug/user.erc", [])),
    ?assertEqual([invalid(Text)], ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §11.1: a compiled form of a program's module at
%% the namespace of a library's module another library depends on, `Ansi`,
%% which the library Markdown uses, is Invalid, given and as a module of the
%% reach, its source outside the library's source root; the library's own
%% form of it loads, and so does a program's `Json`, which no library
%% uses. The program's forms are compiled in memory as `ern build` compiles
%% one, since the build refuses the first. Written before the code, which
%% loaded the first
library_hidden_test() ->
    Dir = tmp(),
    Plug = filename:join(Dir, "plug"),
    Hiding = compiled_form(Plug, "ansi.ern", "export fn mine() : String = \"mine\"\n"),
    Reaching = compiled_form(Plug, "reach.ern", "export fn mine() : String = Ansi.mine()\n"),
    Allowed = compiled_form(Plug, "json.ern", "export fn mine() : String = \"mine\"\n"),
    Library = filename:join(ern_tree:build("libs/ansi"), "ansi.erc"),
    Paths = lists:join("\", \"", [Hiding, Reaching, Allowed, Library]),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    List.forEach([\"" ++ Paths ++ "\"],\n"
                 "                 fn(path) = Io.println(Io.show(Code.load(Path(path)))))\n"),
    built(Dir, "main.ern"),
    Hides = invalid([ern_job:shown(Hiding), ": Ansi hides the library Ansi, which the library"
                     " Markdown names; give ansi another name"]),
    ?assertEqual([Hides, Hides, <<"Right(Unit)">>, <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% A module's compiled form under Root, compiled in memory as `ern build`
%% compiles a module (ern_build:compiled_in_order/3) and written beside its
%% source.
compiled_form(Root, Relative, Text) ->
    Source = write(Root, Relative, Text),
    SourceRoot = ern_job:absolute(Root),
    {[#build_module{namespace = Namespace}] = Order, []} =
        ern_build:parse_all([ern_build:module_of(ern_job:absolute(Source), SourceRoot)],
                            SourceRoot, ern_build:load_path_of([SourceRoot])),
    {[], #{Namespace := Beam}} = ern_build:compiled_in_order(Order, SourceRoot, SourceRoot),
    Erc = filename:rootname(Source) ++ ".erc",
    ok = file:write_file(Erc, Beam),
    Erc.

%% Appendix E.28, report §11.9: Code.load finds a named package's namespace
%% under that package's build, and answers Invalid for a module of the
%% reach at it, or under it, found under another root, though the package's
%% build holds the module too, the loaded module's root and a
%% `--load-path` root alike, and for a file given at it outside that
%% package's build; the same module over a root that holds none loads, and
%% so does the package's own
package_namespace_test() ->
    Dir = tmp(),
    [Pkg, Plug, Clean, Decoy, Elsewhere] =
        [filename:join(Dir, Leaf) || Leaf <- ["pkg", "plug", "clean", "decoy", "elsewhere"]],
    Leaf = filename:join(Pkg, "lib/cl_leaf"),
    write(Leaf, "src/cl_leaf.ern", "export let word : String = \"package\"\n"),
    write(Leaf, "src/cl_leaf/inner.ern", "export let word : String = \"inner\"\n"),
    [Src, Build] = [filename:join(Leaf, Sub) || Sub <- ["src", "build"]],
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Src, "--build-root", Build, Src])),
    write(Pkg, "package.conf",
          "{\"ernest\": \"0.11.0\",\n"
          " \"packages\": [{\"name\": \"cl_leaf\", \"version\": \"1.0.0\"}]}\n"),
    Users = [write(Plug, "cl_user.ern", "let said : Unit = Io.println(ClLeaf.word)\n"),
             write(Plug, "cl_inner_user.ern", "let said : Unit = Io.println(ClLeaf.Inner.word)\n")],
    [?assertEqual(0, ern_cli:ern(["build", "--source-root", Plug, "--load-path", Build, User]))
     || User <- Users],
    ok = filelib:ensure_path(Clean),
    [{ok, _} = file:copy(filename:join(Plug, File), filename:join(Clean, File))
     || File <- ["cl_user.erc", "cl_inner_user.erc"]],
    write(Elsewhere, "cl_leaf.ern", "export let word : String = \"decoy\"\n"),
    write(Elsewhere, "cl_leaf/inner.ern", "export let word : String = \"decoy\"\n"),
    ?assertEqual(0, ern_cli:ern(["build", Elsewhere])),
    {ok, _} = file:copy(filename:join(Elsewhere, "cl_leaf.erc"),
                        filename:join(Plug, "cl_leaf.erc")),
    ok = filelib:ensure_path(filename:join(Decoy, "cl_leaf")),
    {ok, _} = file:copy(filename:join(Elsewhere, "cl_leaf/inner.erc"),
                        filename:join(Decoy, "cl_leaf/inner.erc")),
    Paths = lists:join("\", \"", [filename:join(Plug, "cl_user.erc"),
                                  filename:join(Clean, "cl_inner_user.erc"),
                                  filename:join(Plug, "cl_leaf.erc"),
                                  filename:join(Clean, "cl_user.erc"),
                                  filename:join(Build, "cl_leaf.erc")]),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    List.forEach([\"" ++ Paths ++ "\"],\n"
                 "                 fn(path) = Io.println(Io.show(Code.load(Path(path)))))\n"),
    built(Dir, "main.ern"),
    Packages = [" is the package cl_leaf's, which ",
                ern_job:shown(filename:join(Pkg, "package.conf")), " names; "],
    ?assertEqual([invalid([ern_job:shown(filename:join(Plug, "cl_leaf.erc")), ": ClLeaf",
                           Packages, "give cl_leaf another name"]),
                  invalid([ern_job:shown(filename:join(Decoy, "cl_leaf/inner.erc")),
                           ": ClLeaf.Inner", Packages, "leave out --load-path ",
                           ern_job:shown(Decoy), ", or give cl_leaf another name"]),
                  invalid([ern_job:shown(filename:join(Plug, "cl_leaf.erc")), ": ClLeaf",
                           Packages, "give cl_leaf another name"]),
                  <<"package">>, <<"Right(Unit)">>, <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc",
                     ["--package-dir", Pkg, "--load-path", Decoy])).

%% Appendix E.28: Code.load and Code.hashes answer NotFound for a path with
%% no file, the empty path, a path under a file and a file's with a slash
%% after it among them, and take a path with a `..` in it that names one. A
%% regression test: Code.load took the empty path as the working directory,
%% answering Invalid, and a slash after a file's name as none
path_with_no_file_test() ->
    Dir = tmp(),
    write(Dir, "plug/leaf.ern", "export let word : String = \"leaf\"\n"),
    built(Dir, "plug/leaf.ern"),
    Leaf = filename:join(Dir, "plug/leaf.erc"),
    Paths = lists:join("\", \"", ["", filename:join(Dir, "none.erc"), Leaf ++ "/x", Leaf ++ "/",
                                  Leaf ++ "/.", filename:join(Dir, "plug/../plug/leaf.erc")]),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    List.forEach([\"" ++ Paths ++ "\"], fn(path) = {\n"
                 "        let hashes = Either.map(Code.hashes(Path(path)), fn(_) = Unit);\n"
                 "        Io.println(Io.show(#(Code.load(Path(path)), hashes)))\n"
                 "    })\n"),
    built(Dir, "main.ern"),
    ?assertEqual(lists:duplicate(5, <<"#(Left(Io.NotFound), Left(Io.NotFound))">>)
                 ++ [<<"#(Right(Unit), Right(Unit))">>],
                 ran(filename:rootname(Main) ++ ".erc", [])).

%% Appendix E.28, report §11.9: Code.load answers Invalid for a file given
%% in a named package's build at another namespace than the package's, and
%% loads the package's own module beside it
package_build_other_namespace_test() ->
    Dir = tmp(),
    [Pkg, Elsewhere] = [filename:join(Dir, Leaf) || Leaf <- ["pkg", "elsewhere"]],
    Leaf = filename:join(Pkg, "lib/co_leaf"),
    write(Leaf, "src/co_leaf.ern", "export let word : String = \"package\"\n"),
    [Src, Build] = [filename:join(Leaf, Sub) || Sub <- ["src", "build"]],
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Src, "--build-root", Build, Src])),
    write(Pkg, "package.conf",
          "{\"ernest\": \"0.11.0\",\n"
          " \"packages\": [{\"name\": \"co_leaf\", \"version\": \"1.0.0\"}]}\n"),
    write(Elsewhere, "co_stray.ern", "export let word : String = \"stray\"\n"),
    built(Elsewhere, "co_stray.ern"),
    {ok, _} = file:copy(filename:join(Elsewhere, "co_stray.erc"),
                        filename:join(Build, "co_stray.erc")),
    Paths = lists:join("\", \"", [filename:join(Build, "co_stray.erc"),
                                  filename:join(Build, "co_leaf.erc")]),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    List.forEach([\"" ++ Paths ++ "\"],\n"
                 "                 fn(path) = Io.println(Io.show(Code.load(Path(path)))))\n"),
    built(Dir, "main.ern"),
    ?assertEqual([invalid([ern_job:shown(filename:join(Build, "co_stray.erc")),
                           " holds CoStray, and the package co_leaf provides CoLeaf and what"
                           " stands under it"]),
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc", ["--package-dir", Pkg])).

%% Appendix E.28, report §11.1, §11.9: a compiled form of a program's module
%% at the namespace of a library's module on which a named package's module
%% depends, `Base64`, which the package `cd_server` uses and no library
%% does, is Invalid, given and as a module of the reach, its source outside
%% the library's source root. The program's forms are compiled in memory as
%% `ern build` compiles one, since the build refuses the first. A
%% regression test, written after the code
package_dependent_hidden_test() ->
    Dir = tmp(),
    [Pkg, Plug] = [filename:join(Dir, Leaf) || Leaf <- ["pkg", "plug"]],
    Server = filename:join(Pkg, "lib/cd_server"),
    write(Server, "src/cd_server.ern",
          "export fn decoded(text : String) : Option(Bytes) =\n    Base64.decode(text)\n"),
    [Src, Build] = [filename:join(Server, Sub) || Sub <- ["src", "build"]],
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Src, "--build-root", Build, Src])),
    write(Pkg, "package.conf",
          "{\"ernest\": \"0.11.0\",\n"
          " \"packages\": [{\"name\": \"cd_server\", \"version\": \"1.0.0\"}]}\n"),
    Hiding = compiled_form(Plug, "base64.ern", "export fn mine() : String = \"mine\"\n"),
    Reaching = compiled_form(Plug, "reach.ern", "export fn mine() : String = Base64.mine()\n"),
    Paths = lists:join("\", \"", [Hiding, Reaching]),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    List.forEach([\"" ++ Paths ++ "\"],\n"
                 "                 fn(path) = Io.println(Io.show(Code.load(Path(path)))))\n"),
    built(Dir, "main.ern"),
    Hides = invalid([ern_job:shown(Hiding), ": Base64 hides the library Base64, which the package"
                     " cd_server names; give base64 another name"]),
    ?assertEqual([Hides, Hides],
                 ran(filename:rootname(Main) ++ ".erc", ["--package-dir", Pkg])).

%% Appendix E.28, report §11: a compiled form whose code the host will not
%% load, its code chunk gone, is Invalid, where the host holds no code of
%% its name and where it holds another unit of it, beside which the load
%% would make one from the form's definitions; and Code.hashes answers its
%% definitions, which its forms give. A regression test: the first
%% answered Other in the host's word, `badfile`, and the second faulted
%% the caller
code_not_loadable_test() ->
    Dir = tmp(),
    [Good, Damaged] = [filename:join(Dir, Leaf) || Leaf <- ["good", "damaged"]],
    write(Good, "damage/held.ern", "export fn f() : Int = 1\n"),
    write(Damaged, "damage/held.ern", "export fn f() : Int = 2\n"),
    write(Damaged, "damage/fresh.ern", "export fn f() : Int = 3\n"),
    built(Good, "damage/held.ern"),
    built(Damaged, "damage/held.ern"),
    built(Damaged, "damage/fresh.ern"),
    [Held, Fresh] = [filename:join(Damaged, Leaf) || Leaf <- ["damage/held.erc",
                                                              "damage/fresh.erc"]],
    lists:foreach(fun(File) ->
                      {ok, Beam} = file:read_file(File),
                      {ok, _, Chunks} = beam_lib:all_chunks(Beam),
                      {ok, Gone} = beam_lib:build_module([Chunk || {Id, _} = Chunk <- Chunks,
                                                                   Id =/= "Code"]),
                      ok = file:write_file(File, Gone)
                  end, [Held, Fresh]),
    Main = write(Dir, "main.ern",
                 "fn shown(path : String) : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(path))))\n\n"
                 "export fn main() : Unit = {\n"
                 "    shown(\"" ++ Fresh ++ "\");\n"
                 "    shown(\"" ++ Good ++ "/damage/held.erc\");\n"
                 "    shown(\"" ++ Held ++ "\");\n"
                 "    Io.println(Io.show(Either.map(Code.hashes(Path(\"" ++ Held ++ "\")),"
                 " List.size)))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual([invalid([Fresh, " is not a compiled module"]), <<"Right(Unit)">>,
                  invalid([Held, " is not a compiled module"]), <<"Right(1)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §11.1: a compiled form another build of `ern`
%% wrote is Invalid, the module loaded and a module it uses alike, in the
%% words of `ern run`, and the form this build wrote loads. Written with
%% the code
another_build_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/base.ern", "export fn one() : Int = 1\n"),
    write(Lib, "plug/user.ern", "export fn two() : Int = Plug.Base.one() + 1\n"),
    built(Lib, "plug/base.ern"),
    built(Lib, "plug/user.ern"),
    [Base, User] = [filename:join(Lib, Leaf) || Leaf <- ["plug/base.erc", "plug/user.erc"]],
    {ok, BaseBeam} = file:read_file(Base),
    {ok, UserBeam} = file:read_file(User),
    Another = fun(Chunk) -> Chunk#{compiler => <<?VERSION "+another">>} end,
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ User ++ "\"))))\n"),
    built(Dir, "main.ern"),
    Program = filename:rootname(Main) ++ ".erc",
    Text = fun(File) ->
               [ern_job:shown(File), ": compiled by another build of ern " ?VERSION
                "; ern build compiles it again"]
           end,
    ok = file:write_file(User, ern_helpers:forge(UserBeam, Another)),
    ?assertEqual([invalid(Text(User))], ran(Program)),
    ?assertEqual(iolist_to_binary(Text(User)), run_refusal(User, [])),
    ok = file:write_file(User, UserBeam),
    ok = file:write_file(Base, ern_helpers:forge(BaseBeam, Another)),
    ?assertEqual([invalid(Text(Base))], ran(Program)),
    ok = file:write_file(Base, BaseBeam),
    ?assertEqual([<<"Right(Unit)">>], ran(Program)).

%% Appendix E.28, report §11.1: a compiled form this build of `ern` marks
%% as its own whose records are not of the kinds a build writes, its
%% namespace, its source's path, its modules used or the definitions of
%% theirs it references, is one another build wrote, and Invalid, the
%% module loaded and a module it uses alike. A regression test: such a
%% form faulted the load's caller
records_not_of_kind_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/base.ern", "export fn one() : Int = 1\n"),
    write(Lib, "plug/user.ern", "export fn two() : Int = Plug.Base.one() + 1\n"),
    built(Lib, "plug/base.ern"),
    built(Lib, "plug/user.ern"),
    [Base, User] = [filename:join(Lib, Leaf) || Leaf <- ["plug/base.erc", "plug/user.erc"]],
    {ok, BaseBeam} = file:read_file(Base),
    {ok, UserBeam} = file:read_file(User),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ User ++ "\"))))\n"),
    built(Dir, "main.ern"),
    Program = filename:rootname(Main) ++ ".erc",
    Forms = [fun(Chunk) -> Chunk#{source_path => 42} end,
             fun(Chunk) -> Chunk#{deps => 42} end,
             fun(Chunk) -> Chunk#{references => 42} end,
             fun(#{interface := Interface} = Chunk) ->
                     Chunk#{interface => setelement(2, Interface, 42)}
             end],
    Text = fun(File) ->
               [ern_job:shown(File), ": compiled by another build of ern " ?VERSION
                "; ern build compiles it again"]
           end,
    lists:foreach(fun(Forged) ->
                          ok = file:write_file(User, ern_helpers:forge(UserBeam, Forged)),
                          ?assertEqual([invalid(Text(User))], ran(Program)),
                          ok = file:write_file(User, UserBeam),
                          ok = file:write_file(Base, ern_helpers:forge(BaseBeam, Forged)),
                          ?assertEqual([invalid(Text(Base))], ran(Program)),
                          ok = file:write_file(Base, BaseBeam)
                  end, Forms),
    ?assertEqual([<<"Right(Unit)">>], ran(Program)).

%% Appendix E.28, Appendix H: a compiled form that records a definition with
%% another form than its hash is of is Invalid, a definition alone and a
%% member of a group alike, and with a group's members of other positions
%% than its forms have, and the form as it was built loads. Written after
%% the code
forged_forms_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/numbers.ern",
          "export fn one() : Int = 1\n"
          "export fn isEven(n : Int) : Bool = if n == 0 then true else isOdd(n - 1)\n"
          "export fn isOdd(n : Int) : Bool = if n == 0 then false else isEven(n - 1)\n"),
    built(Lib, "plug/numbers.ern"),
    Numbers = filename:join(Lib, "plug/numbers.erc"),
    {ok, Beam} = file:read_file(Numbers),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Numbers ++ "\"))))\n"),
    built(Dir, "main.ern"),
    Program = filename:rootname(Main) ++ ".erc",
    %% each literal of the definition named another value of its kind
    Changed = fun(Name) ->
                      fun(#definition{qualified_name = QualifiedName, form = Form} = Definition) ->
                              case lists:last(QualifiedName) of
                                  Name -> Definition#definition{form = other_literals(Form)};
                                  _ -> Definition
                              end
                      end
              end,
    Swapped = fun(#definition{group = {Hash, Position}} = Definition) ->
                      Definition#definition{group = {Hash, 3 - Position}};
                 (Definition) ->
                      Definition
              end,
    lists:foreach(
      fun(Change) ->
              Forged = ern_helpers:forge(
                         Beam, binary_to_list(ern_canonical:chunk_name()),
                         fun({Version, #recorded{definitions = Definitions} = Recorded}) ->
                                 Others = lists:map(Change, Definitions),
                                 ?assertNotEqual(Definitions, Others),
                                 {Version, Recorded#recorded{definitions = Others}}
                         end),
              ok = file:write_file(Numbers, Forged),
              ?assertEqual([invalid([Numbers, " is not a compiled module"])], ran(Program))
      end, [Changed(one), Changed(isOdd), Swapped]),
    ok = file:write_file(Numbers, Beam),
    ?assertEqual([<<"Right(Unit)">>], ran(Program)).

%% A form with each integer literal one more and each Bool literal the
%% other.
other_literals({literal, int, Value}) -> {literal, int, Value + 1};
other_literals({literal, bool, Value}) -> {literal, bool, not Value};
other_literals(Term) when is_tuple(Term) ->
    list_to_tuple(other_literals(tuple_to_list(Term)));
other_literals(Terms) when is_list(Terms) -> lists:map(fun other_literals/1, Terms);
other_literals(Term) -> Term.

%% Appendix E.28, report §4.1, §11.1: a module of a cycle through the load
%% path is Invalid, whichever of its modules is loaded: Plug.A uses Plug.B,
%% and B, compiled against an earlier A that used nothing, uses A. A
%% regression test, written after the fix: the load faulted its caller
%% with the host's badkey, placing B before the A it uses. The text is
%% that of `ern run`, which names the file each was read from
load_path_cycle_test() ->
    Dir = tmp(),
    [Lib, App, Earlier] = [filename:join(Dir, Leaf) || Leaf <- ["lib", "app", "earlier"]],
    write(Lib, "plug/b.ern", "export fn twice(x : Int) : Int = x * 2\n"),
    built(Lib, "plug/b.ern"),
    A = write(App, "plug/a.ern", "export fn four() : Int = Plug.B.twice(2)\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", App, "--load-path", Lib, A])),
    write(Earlier, "plug/a.ern", "export fn four() : Int = 4\n"),
    built(Earlier, "plug/a.ern"),
    B = write(Lib, "plug/b.ern", "export fn twice(x : Int) : Int = x * 2\n\n"
                                 "export fn eight() : Int = Plug.A.four() * 2\n"),
    ?assertEqual(0, ern_cli:ern(["build", "--source-root", Lib, "--load-path", Earlier, B])),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ App ++ "/plug/a.erc\"))));\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/b.erc\"))))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    Options = ["--load-path", Lib, "--load-path", App],
    Text = iolist_to_binary(["module cycle: Plug.A, Plug.B; ",
                             ern_job:shown(filename:join(App, "plug/a.erc")), " names Plug.B; ",
                             ern_job:shown(filename:join(Lib, "plug/b.erc")), " names Plug.A"]),
    ?assertEqual(Text, run_refusal(filename:join(App, "plug/a.erc"), Options)),
    ?assertEqual([invalid(Text), invalid(Text)],
                 ran(filename:rootname(Main) ++ ".erc", Options)).

%% Appendix E.28, report §11.2: a file that does not stand at the path of
%% the module it holds, given or at the path of a module the load needs, a
%% component of its path that is no module's, and a form compiled against
%% another standard library are Invalid, in the words of `ern run`
out_of_place_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Lib, "plug/base.ern", "export fn one() : Int = 1\n"),
    write(Lib, "plug/user.ern", "export fn two() : Int = Plug.Base.one() + 1\n"),
    built(Lib, "plug/base.ern"),
    built(Lib, "plug/user.ern"),
    [Base, User, Astray, Upper, Older] =
        [filename:join(Lib, Leaf) || Leaf <- ["plug/base.erc", "plug/user.erc", "plug/astray.erc",
                                              "Plug/base.erc", "older/plug/base.erc"]],
    {ok, UserBeam} = file:read_file(User),
    {ok, BaseBeam} = file:read_file(Base),
    [ok = filelib:ensure_dir(File) || File <- [Upper, Older]],
    ok = file:write_file(Astray, BaseBeam),
    ok = file:write_file(Upper, BaseBeam),
    ok = file:write_file(Older, ern_helpers:forge(BaseBeam, fun(Chunk) ->
                                                                Chunk#{stdlib => <<"another">>}
                                                            end)),
    ok = file:write_file(Base, UserBeam),
    Files = [Astray, User, Upper, Older],
    Texts = [[Astray, " is not at plug/base.erc, the path of its namespace Plug.Base"],
             [ern_job:shown(Base), " holds Plug.User, not Plug.Base; remove it, and build"
              " Plug.Base from its source root"],
             [ern_job:shown(Upper), ": path component `Plug` must be lowercase"],
             "Plug.Base was compiled against another standard library; ern build compiles"
             " Plug.Base again"],
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    List.forEach([\"" ++ lists:join("\", \"", Files) ++ "\"],\n"
                 "                 fn(path) = Io.println(Io.show(Code.load(Path(path)))))\n"),
    built(Dir, "main.ern"),
    ?assertEqual([iolist_to_binary(Text) || Text <- Texts],
                 [run_refusal(File, []) || File <- Files]),
    ?assertEqual([invalid(Text) || Text <- Texts], ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §11.2: a module the node holds other code of
%% loads beside it, a unit of a name of its own made from its forms, and
%% what the node ran before keeps running the code it had; loaded again,
%% it makes no unit
beside_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    write(Dir, "plug/word.ern", "export fn word() : String = \"first\"\n"),
    write(Lib, "plug/word.ern", "export fn word() : String = \"second\"\n"),
    built(Lib, "plug/word.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/word.erc\"))));\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/word.erc\"))));\n"
                 "    Io.println(Plug.Word.word())\n"
                 "}\n"),
    built(Dir, "plug/word.ern"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Right(Unit)">>, <<"Right(Unit)">>, <<"first">>],
                 ran(filename:rootname(Main) ++ ".erc")),
    ?assert(erlang:module_loaded('ern@plug@word$2')),
    ?assertNot(erlang:module_loaded('ern@plug@word$3')).

%% Appendix E.28, report §11.2: a module loaded beside another of its name
%% whose forms differ from a version's by their source's lines alone, its
%% definition moved down a line, makes a unit of its own, as its code,
%% whose lines differ, is other code; loaded again, each makes no unit, the
%% version made from the same forms found by its record, which it keeps
%% encoded, against the load's encoded so. Written with the change (the
%% log's *Each Definition Encoded Alone*)
beside_moved_test() ->
    Dir = tmp(),
    [Lib, Moved] = [filename:join(Dir, Leaf) || Leaf <- ["lib", "moved"]],
    write(Dir, "plug/line.ern", "export fn word() : String = \"first\"\n"),
    write(Lib, "plug/line.ern", "export fn word() : String = \"second\"\n"),
    write(Moved, "plug/line.ern", "\nexport fn word() : String = \"second\"\n"),
    built(Lib, "plug/line.ern"),
    built(Moved, "plug/line.ern"),
    [{'Right', LibHashes}, {'Right', MovedHashes}] =
        [ern_code_file:hashes({'Path', unicode:characters_to_binary(Root ++ "/plug/line.erc")})
         || Root <- [Lib, Moved]],
    Loads = [Lib, Moved, Lib, Moved],
    Main = write(Dir, "main.ern",
                 ["fn shown(path : String) : Unit =\n"
                  "    Io.println(Io.show(Code.load(Path(path))))\n\n"
                  "export fn main() : Unit = {\n",
                  ["    shown(\"" ++ Root ++ "/plug/line.erc\");\n" || Root <- Loads],
                  "    Io.println(Plug.Line.word())\n"
                  "}\n"]),
    built(Dir, "plug/line.ern"),
    built(Dir, "main.ern"),
    ?assertEqual(LibHashes, MovedHashes),
    ?assertEqual([<<"Right(Unit)">> || _ <- Loads] ++ [<<"first">>],
                 ran(filename:rootname(Main) ++ ".erc")),
    ?assert(erlang:module_loaded('ern@plug@line$2')),
    ?assert(erlang:module_loaded('ern@plug@line$3')),
    ?assertNot(erlang:module_loaded('ern@plug@line$4')).

%% Appendix E.28, report §11.1, §11.2: a module whose binding's initializer
%% is a ground term, loaded beside another of its name as a unit made from
%% its forms, reads its binding's value, and so does a module of the load
%% that uses it, made from its forms too and linked through the interface
%% of the first, which holds the value; the program's own module of the
%% name reads its own. Written after the code, so a regression test; it
%% does not tell a read compiled to the value from one through the getter,
%% which ern_cli_tests' ground_binding_test and ern_exchange_tests do
load_ground_test() ->
    Dir = tmp(),
    Lib = filename:join(Dir, "lib"),
    Word = fun(Limit, Said) ->
                   ["export let limit = ", Limit, "\n\n"
                    "let said : Unit = Io.println(\"", Said, " \" <> Int.toString(limit))\n\n"
                    "export fn word() : String = \"", Said, "\"\n"]
           end,
    write(Dir, "plug/word.ern", Word("3", "first")),
    write(Lib, "plug/word.ern", Word("7", "second")),
    write(Lib, "plug/user.ern",
          "let told : Unit = Io.println(\"user \" <> Int.toString(Plug.Word.limit * 2))\n"),
    built(Lib, "plug/word.ern"),
    built(Lib, "plug/user.ern"),
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ Lib ++ "/plug/user.erc\"))));\n"
                 "    Io.println(Plug.Word.word())\n"
                 "}\n"),
    built(Dir, "plug/word.ern"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"first 3">>, <<"second 7">>, <<"user 14">>, <<"Right(Unit)">>, <<"first">>],
                 ran(filename:rootname(Main) ++ ".erc")),
    ?assert(erlang:module_loaded('ern@plug@word$2')).

%%
%% Code.hashes, Appendix E.28
%%

%% Appendix E.28, Appendix H: each definition the `.erc` records, its
%% qualified name and its hash in lowercase hexadecimal, in the module's
%% order, a foreign declaration left out; NotFound for a path with no file
%% and Invalid for a file that is no `.erc`, and for one with a definition
%% whose name is no list of segments or holds an escape, a regression test:
%% the first ended the calling process, and the second answered the name
hashes_test() ->
    Dir = tmp(),
    File = write(Dir, "plug/shapes.ern",
                 "export type Shape = Dot | Box(Int)\n\n"
                 "foreign fn absolute(n : Int) : Int = \"erlang:abs/1\"\n\n"
                 "export fn size(shape : Shape) : Int =\n"
                 "    match shape {\n"
                 "        Dot -> 0\n"
                 "      | Box(side) -> absolute(side)\n"
                 "    }\n\n"
                 "export let one : Shape = Box(1)\n"),
    built(Dir, "plug/shapes.ern"),
    Erc = filename:rootname(File) ++ ".erc",
    {ok, #recorded{definitions = Definitions}} = ern_canonical:read(element(2,
                                                                         file:read_file(Erc))),
    Expected = [{unicode:characters_to_binary(ern_namespace:text(QualifiedName)),
                 binary:encode_hex(Hash, lowercase)}
                || #definition{qualified_name = QualifiedName, hash = Hash} <- Definitions],
    ?assertEqual([<<"Plug.Shapes.Shape">>, <<"Plug.Shapes.size">>, <<"Plug.Shapes.one">>],
                 [Name || {Name, _} <- Expected]),
    ?assertEqual({'Right', Expected}, ern_code_file:hashes({'Path', list_to_binary(Erc)})),
    ?assertEqual({'Left', 'NotFound'},
                 ern_code_file:hashes({'Path', list_to_binary(filename:join(Dir, "none.erc"))})),
    NoModule = fun(Path) ->
                   {'Left', {'Invalid', iolist_to_binary([Path, " is not a compiled module"])}}
               end,
    ?assertEqual(NoModule(File), ern_code_file:hashes({'Path', list_to_binary(File)})),
    {ok, Beam} = file:read_file(Erc),
    [begin
         Renamed = fun({Version, #recorded{definitions = [First | Rest]} = Recorded}) ->
                       {Version, Recorded#recorded{
                                   definitions = [First#definition{qualified_name = Name}
                                                  | Rest]}}
                   end,
         ok = file:write_file(Erc, ern_helpers:forge(Beam, "ErnC", Renamed)),
         ?assertEqual(NoModule(Erc), ern_code_file:hashes({'Path', list_to_binary(Erc)}))
     end || Name <- [42, ['Plug', 'a\e[31m']]],
    %% one another build wrote, whose interface this one cannot read
    ok = file:write_file(Erc, ern_helpers:forge(Beam, fun(Chunk) ->
                                                          Chunk#{format => 0,
                                                                 compiler => <<"0.1.0+a">>}
                                                      end)),
    ?assertEqual({'Left', {'Invalid', iolist_to_binary([Erc, ": compiled by ern 0.1.0, and this is"
                                                        " ern " ?VERSION "; ern build compiles it"
                                                        " again"])}},
                 ern_code_file:hashes({'Path', list_to_binary(Erc)})).

%% Appendix E.28, Appendix H, report §8.7: a top-level function's qualified
%% name is in its form, so two functions of one body are two definitions
%% with two hashes, and so are two that each call themselves alone; two
%% bindings of one initializer keep one hash, and are told apart by their
%% names. Written with the change that put the name in the form, where
%% `same` and `same2` had one hash
one_body_two_hashes_test() ->
    Dir = tmp(),
    File = write(Dir, "lib.ern",
                 "fn make() : List(Int) = List.range(1, 3)\n\n"
                 "export let x = make()\n\n"
                 "export let y = make()\n\n"
                 "export fn same(n : Int) : Int = n + 1\n\n"
                 "export fn same2(n : Int) : Int = n + 1\n\n"
                 "fn rec1(n : Int) : Int = if n == 0 then 0 else rec1(n - 1)\n\n"
                 "fn rec2(n : Int) : Int = if n == 0 then 0 else rec2(n - 1)\n"),
    built(Dir, "lib.ern"),
    {'Right', Hashes} =
        ern_code_file:hashes({'Path', list_to_binary(filename:rootname(File) ++ ".erc")}),
    Hash = fun(Name) -> proplists:get_value(<<"Lib.", Name/binary>>, Hashes) end,
    ?assertEqual(Hash(<<"x">>), Hash(<<"y">>)),
    ?assertNotEqual(Hash(<<"same">>), Hash(<<"same2">>)),
    ?assertNotEqual(Hash(<<"rec1">>), Hash(<<"rec2">>)),
    ?assertEqual(6, length(lists:usort([Held || {_, Held} <- Hashes]))),
    ?assertEqual(7, length(Hashes)).

%% Under Dir, a named pipe at `f.erc`, a link to a device at `dev.erc`,
%% and a directory at `d.erc`, each by its path.
unopened(Dir) ->
    Pipe = filename:join(Dir, "f.erc"),
    "" = os:cmd("mkfifo " ++ Pipe),
    Device = filename:join(Dir, "dev.erc"),
    ok = file:make_symlink("/dev/null", Device),
    Directory = filename:join(Dir, "d.erc"),
    ok = file:make_dir(Directory),
    [Pipe, Device, Directory].

%% Appendix E.28: `load` answers `Left(NotAFile)` for a path that names a
%% named pipe or a device, a link followed, and does not open it; a
%% directory answers `Left(Invalid(text))`. A socket is not covered
load_unopened_test() ->
    Dir = tmp(),
    Paths = unopened(Dir),
    Main = write(Dir, "main.ern",
                 ["fn shown(path : String) : Unit =\n"
                  "    Io.println(Io.show(Code.load(Path(path))))\n\n"
                  "export fn main() : Unit = {\n",
                  lists:join(";\n", ["    shown(\"" ++ Path ++ "\")" || Path <- Paths]),
                  "\n}\n"]),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Left(Io.NotAFile)">>, <<"Left(Io.NotAFile)">>,
                  invalid([lists:last(Paths), ": is no regular file"])],
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28: `hashes` answers as `load` does of the same paths, and
%% opens neither the pipe nor the device. A socket is not covered
hashes_unopened_test() ->
    Paths = unopened(tmp()),
    ?assertEqual([{'Left', 'NotAFile'}, {'Left', 'NotAFile'},
                  {'Left', {'Invalid', iolist_to_binary([lists:last(Paths),
                                                         ": is no regular file"])}}],
                 [ern_code_file:hashes({'Path', list_to_binary(Path)}) || Path <- Paths]).

%% Appendix E.28, E.1: `load`, `hashes` and `docBlocks` answer
%% `Left(Invalid(text))` for a path that holds U+0000, the text the path
path_with_nul_test() ->
    Dir = tmp(),
    Main = write(Dir, "main.ern",
                 "let path : Path = Path(\"a\\u{0}b\")\n\n"
                 "export fn main() : Unit = {\n"
                 "    Io.println(Io.show(Code.load(path)));\n"
                 "    Io.println(Io.show(Code.hashes(path)));\n"
                 "    Io.println(Io.show(Code.docBlocks(path)))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    ?assertEqual(lists:duplicate(3, invalid("the path \\\"a\\\\u{0}b\\\" holds U+0000")),
                 ran(filename:rootname(Main) ++ ".erc")).

%% Appendix E.28, report §11.2: `load` names a file that is no compiled
%% module as `ern run` names it, a `.` in the path left out, and `hashes`
%% and `docBlocks` name it as its path was given. A module that uses it is
%% refused in `ern run`'s words for a file found on the load path
named_as_the_run_names_test() ->
    Dir = tmp(),
    [write(Dir, File, Text) || {File, Text} <- [{"notes.erc", "none"},
                                                {"plug/base.ern", "export let one : Int = 1\n"},
                                                {"plug/user.ern",
                                                 "export let two = Plug.Base.one\n"}]],
    [built(Dir, File) || File <- ["plug/base.ern", "plug/user.ern"]],
    write(Dir, "plug/base.erc", "none"),
    [Notes, User] = [Dir ++ File || File <- ["/./notes.erc", "/plug/user.erc"]],
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit = {\n"
                 "    let path = Path(\"" ++ Notes ++ "\");\n"
                 "    Io.println(Io.show(Code.load(path)));\n"
                 "    Io.println(Io.show(Code.hashes(path)));\n"
                 "    Io.println(Io.show(Code.docBlocks(path)));\n"
                 "    Io.println(Io.show(Code.load(Path(\"" ++ User ++ "\"))))\n"
                 "}\n"),
    built(Dir, "main.ern"),
    [Run, Given] = [iolist_to_binary([File, " is not a compiled module"])
                    || File <- [Dir ++ "/notes.erc", Notes]],
    Used = iolist_to_binary([Dir, "/plug/base.erc: not a compiled module"]),
    ?assertEqual([Run, Used], [run_refusal(File, []) || File <- [Notes, User]]),
    ?assertEqual([invalid(Text) || Text <- [Run, Given, Given, Used]],
                 ran(filename:rootname(Main) ++ ".erc")).

%%
%% Code.docBlocks, Appendix E.28
%%

%% A module whose doc blocks stand at known lines: the module's, a type's,
%% two constructors', a named field's, a function's whose two runs of
%% `///` lines a block comment parts, a member's, and a private
%% function's. The type derives its `compare`, whose documentation stands
%% in no block.
documented_source() ->
    "//! Shapes.\n"
    "//!\n"
    "//! And more.\n"
    "\n"
    "/// A shape.\n"
    "export type Shape =\n"
    "    /// A dot.\n"
    "    Dot\n"
    "    /// A circle.\n"
    "  | Circle(\n"
    "        /// Its radius.\n"
    "        radius : Int\n"
    "    )\n"
    "    derives compare\n"
    "\n"
    "/// The size:\n"
    "/* a block comment\n"
    "   between the runs */\n"
    "/// its area.\n"
    "export fn size(shape : Shape) : Int =\n"
    "    0\n"
    "\n"
    "/// The sum.\n"
    "export fn Shape.+(left : Shape, right : Shape) : Shape =\n"
    "    left\n"
    "\n"
    "/// Private.\n"
    "fn hidden() : Int =\n"
    "    2\n"
    "\n"
    "export fn bare() : Int =\n"
    "    hidden()\n".

%% Appendix E.28, report §2.2, §11.1: each doc block of the compiled
%% module, in the source's order, a private declaration's among them, by
%% what it documents and with each line's number: the module's by its
%% namespace, a declaration and a constructor by their qualified names, a
%% member by its type's name and its own, and a named field by its
%% constructor's name and its own. A block comment between two runs of
%% `///` lines leaves one block, each line its own number. Written before
%% the code
doc_blocks_test() ->
    Dir = tmp(),
    write(Dir, "plug/shapes.ern", documented_source()),
    built(Dir, "plug/shapes.ern"),
    Erc = list_to_binary(filename:join(Dir, "plug/shapes.erc")),
    ?assertEqual({'Right', [{'DocBlock', <<"Plug.Shapes">>,
                             [{1, <<"Shapes.">>}, {2, <<>>}, {3, <<"And more.">>}]},
                            {'DocBlock', <<"Plug.Shapes.Shape">>, [{5, <<"A shape.">>}]},
                            {'DocBlock', <<"Plug.Shapes.Dot">>, [{7, <<"A dot.">>}]},
                            {'DocBlock', <<"Plug.Shapes.Circle">>, [{9, <<"A circle.">>}]},
                            {'DocBlock', <<"Plug.Shapes.Circle.radius">>,
                             [{11, <<"Its radius.">>}]},
                            {'DocBlock', <<"Plug.Shapes.size">>,
                             [{16, <<"The size:">>}, {19, <<"its area.">>}]},
                            {'DocBlock', <<"Plug.Shapes.Shape.+">>, [{23, <<"The sum.">>}]},
                            {'DocBlock', <<"Plug.Shapes.hidden">>, [{27, <<"Private.">>}]}]},
                 ern_code_file:doc_blocks({'Path', Erc})).

%% Appendix E.28: a program reads a module's doc blocks, which it answers
%% as `DocBlock` values; NotFound for a path with no file, Invalid for a
%% file that is no `.erc` and for one whose documentation is of another
%% shape, an earlier `ern`'s that records no line, or whose namespace is no
%% list of segments or holds an escape, and NotAFile for a named pipe and a
%% device, which it does not open. A regression test: the first namespace
%% ended the calling process, and the second was answered
doc_blocks_answers_test() ->
    Dir = tmp(),
    Source = write(Dir, "plug/leaf.ern", "/// A leaf.\nexport let word : String = \"leaf\"\n"),
    built(Dir, "plug/leaf.ern"),
    Erc = filename:rootname(Source) ++ ".erc",
    Main = write(Dir, "main.ern",
                 "export fn main() : Unit =\n"
                 "    Io.println(Io.show(Code.docBlocks(Path(\"" ++ Erc ++ "\"))))\n"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"Right([Code.DocBlock(name = \"Plug.Leaf.word\","
                    " lines = [#(1, \"A leaf.\")])])">>],
                 ran(filename:rootname(Main) ++ ".erc")),
    {ok, Bytes} = file:read_file(Erc),
    {ok, _, Chunks} = beam_lib:all_chunks(Bytes),
    {docs_v1, Anno, ernest, Format, ModuleDoc, Meta, Entries} =
        binary_to_term(proplists:get_value("Docs", Chunks)),
    Unlined = {docs_v1, Anno, ernest, Format, ModuleDoc, Meta,
               [{Key, EntryAnno, Signature, Doc, maps:remove(lines, EntryMeta)}
                || {Key, EntryAnno, Signature, Doc, EntryMeta} <- Entries]},
    {ok, Earlier} = beam_lib:build_module(lists:keystore("Docs", 1, Chunks,
                                                         {"Docs", term_to_binary(Unlined)})),
    Older = filename:join(Dir, "older.erc"),
    ok = file:write_file(Older, Earlier),
    NoModule = fun(Path) ->
                   {'Left', {'Invalid', iolist_to_binary([Path, " is not a compiled module"])}}
               end,
    Another = filename:join(Dir, "another.erc"),
    ok = file:write_file(Another,
                         ern_helpers:forge(Earlier,
                                           fun(Chunk) ->
                                               Chunk#{compiler => <<?VERSION "+another">>}
                                           end)),
    AnotherBuild = iolist_to_binary([Another, ": compiled by another build of ern " ?VERSION
                                     "; ern build compiles it again"]),
    ?assertEqual([{'Left', 'NotFound'}, NoModule(Source), NoModule(Older),
                  {'Left', {'Invalid', AnotherBuild}}],
                 [ern_code_file:doc_blocks({'Path', list_to_binary(Path)})
                  || Path <- [filename:join(Dir, "none.erc"), Source, Older, Another]]),
    [begin
         Renamed = fun(#{interface := Interface} = Chunk) ->
                       Chunk#{interface => setelement(2, Interface, Namespace)}
                   end,
         ok = file:write_file(Older, ern_helpers:forge(Bytes, Renamed)),
         ?assertEqual({'Left', {'Invalid', iolist_to_binary([Older, ": compiled by another build of"
                                                             " ern " ?VERSION "; ern build compiles"
                                                             " it again"])}},
                      ern_code_file:doc_blocks({'Path', list_to_binary(Older)}))
     end || Namespace <- [42, ['Plug', 'a\e[31m']]],
    Paths = unopened(tmp()),
    ?assertEqual([{'Left', 'NotAFile'}, {'Left', 'NotAFile'},
                  {'Left', {'Invalid', iolist_to_binary([lists:last(Paths),
                                                         ": is no regular file"])}}],
                 [ern_code_file:doc_blocks({'Path', list_to_binary(Path)}) || Path <- Paths]).

%%
%% Code.running, Appendix E.28
%%

%% Appendix E.28, report §3.11, §6.10: the processes whose stack holds a
%% frame of the declaration named: a process waiting in it, one whose
%% frame of it lies beneath thirty-two frames of others, and the caller
%% itself, but not a process a lambda written in it started; a process
%% moved off it by its own message, and ended, is listed no more. A
%% process in a receive with an `after` is listed, and a process in such a
%% receive written in a lambda is not: a regression test: a receive with an
%% `after` in a function's tail was no frame of the function's
running_test() ->
    Dir = tmp(),
    Main = write(Dir, "main.ern", running_program()),
    built(Dir, "main.ern"),
    ?assertEqual([<<"waiter 1">>, <<"bottom 1">>, <<"spawner 1">>, <<"main 1">>,
                  <<"timed 1">>, <<"lambda host 1">>, <<"moved 1">>, <<"waiter 0">>],
                 ran(filename:rootname(Main) ++ ".erc")).

running_program() ->
    "type Msg = Ping(reply : Reply(Unit)) | Stop | Upgrade(next : () -> Unit receiving Msg)\n\n"
    "fn waiter() : Unit receiving Msg =\n"
    "    receive {\n"
    "        Ping(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            waiter()\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "      | Upgrade(=next) -> next()\n"
    "    }\n\n"
    "fn idle() : Unit receiving Msg =\n"
    "    receive {\n"
    "        Ping(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            idle()\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "      | Upgrade(next = _) -> idle()\n"
    "    }\n\n"
    "fn bottom() : Unit receiving Msg = {\n"
    "    let _ = climb(30);\n"
    "    Unit\n"
    "}\n\n"
    "fn climb(n : Int) : Int receiving Msg =\n"
    "    if n == 0 then {\n"
    "        idle();\n"
    "        0\n"
    "    } else 1 + descend(n - 1)\n\n"
    "fn descend(n : Int) : Int receiving Msg =\n"
    "    if n == 0 then {\n"
    "        idle();\n"
    "        0\n"
    "    } else 1 + climb(n - 1)\n\n"
    "fn spawner() : Unit receiving Msg = {\n"
    "    let _ = spawn(fn() : Unit receiving Msg = idle());\n"
    "    receive {\n"
    "        Ping(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> Unit\n"
    "            }\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "    }\n"
    "}\n\n"
    "fn timed() : Unit receiving Msg =\n"
    "    receive {\n"
    "        Ping(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            timed()\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "      | Upgrade(next = _) -> Unit\n"
    "      | after 60000 -> Unit\n"
    "    }\n\n"
    "fn lambdaHost() : Unit receiving Msg = {\n"
    "    let inner = spawn(fn() : Unit receiving Msg = receive {\n"
    "        Ping(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> Unit\n"
    "              | after 60000 -> Unit\n"
    "            }\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "    });\n"
    "    receive {\n"
    "        Ping(=reply) -> {\n"
    "            ping(inner);\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> send(inner, Stop)\n"
    "            }\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "    }\n"
    "}\n\n"
    "fn ping(process : Address(Msg)) : Unit = {\n"
    "    let _ = Address.call(process, fn(reply) = Ping(=reply), 5000);\n"
    "    Unit\n"
    "}\n\n"
    "fn counted(name : String, count : Int) : Unit =\n"
    "    Io.println(name <> \" \" <> Int.toString(count))\n\n"
    "export fn main() : Unit receiving Down = {\n"
    "    let waiting = spawn(fn() = waiter());\n"
    "    let deep = spawn(fn() = bottom());\n"
    "    let spawning = spawn(fn() = spawner());\n"
    "    ping(waiting);\n"
    "    ping(deep);\n"
    "    ping(spawning);\n"
    "    counted(\"waiter\", List.size(Code.running(waiter)));\n"
    "    counted(\"bottom\", List.size(Code.running(bottom)));\n"
    "    counted(\"spawner\", List.size(Code.running(spawner)));\n"
    "    counted(\"main\", List.size(Code.running(main)));\n"
    "    let timing = spawn(fn() = timed());\n"
    "    let hosting = spawn(fn() = lambdaHost());\n"
    "    ping(timing);\n"
    "    ping(hosting);\n"
    "    counted(\"timed\", List.size(Code.running(timed)));\n"
    "    counted(\"lambda host\", List.size(Code.running(lambdaHost)));\n"
    "    let old = Code.running(waiter);\n"
    "    List.forEach(old, fn(process) = send(process, Upgrade(next = fn() = Unit)));\n"
    "    counted(\"moved\", List.size(old));\n"
    "    List.forEach(old, fn(process) = monitor(Process.fromAddress(process), fn(down) = down));\n"
    "    ended(List.size(old));\n"
    "    counted(\"waiter\", List.size(Code.running(waiter)));\n"
    "    List.forEach([deep, spawning, timing, hosting], fn(process) = send(process, Stop))\n"
    "}\n\n"
    "fn ended(left : Int) : Unit receiving Down =\n"
    "    if left == 0 then\n"
    "        Unit\n"
    "    else receive {\n"
    "        _ -> ended(left - 1)\n"
    "    }\n".

%% Appendix E.28, report §10: the host keeps consecutive frames that return
%% to one call as one, so a process whose frame of `waiter` lies beneath
%% 1,000 frames of one call is listed, and one whose frame lies beneath
%% 1,000 frames of two calls in turn, past the 64 kept, is not
running_beneath_a_recursion_test() ->
    Dir = tmp(),
    Main = write(Dir, "main.ern", running_beneath_program()),
    built(Dir, "main.ern"),
    ?assertEqual([<<"one call true">>, <<"two calls false">>],
                 ran(filename:rootname(Main) ++ ".erc")).

running_beneath_program() ->
    "type MainMsg = Deepened\n\n"
    "type WaiterMsg = Stop\n\n"
    "export fn main() : Unit receiving MainMsg = {\n"
    "    let starter = self();\n"
    "    let one = deepened(fn(count) = oneCall(count, starter));\n"
    "    let two = deepened(fn(count) = twoCalls(count, starter));\n"
    "    let listed = List.map(Code.running(waiter), Process.fromAddress);\n"
    "    let shown = fn(process) = Io.show(List.contains(listed, Process.fromAddress(process)));\n"
    "    Io.println(\"one call \" <> shown(one));\n"
    "    Io.println(\"two calls \" <> shown(two));\n"
    "    send(one, Stop);\n"
    "    send(two, Stop)\n"
    "}\n\n"
    "// A process on waiter, once its stack holds the frames deepen gives.\n"
    "fn deepened(deepen : (Int) -> Int receiving WaiterMsg) "
    ": Address(WaiterMsg) receiving MainMsg = {\n"
    "    let process = spawn(fn() = waiter(deepen));\n"
    "    receive {\n"
    "        Deepened -> process\n"
    "    }\n"
    "}\n\n"
    "fn waiter(deepen : (Int) -> Int receiving WaiterMsg) : Unit receiving WaiterMsg = {\n"
    "    let _ = deepen(1000);\n"
    "    Unit\n"
    "}\n\n"
    "fn oneCall(count : Int, starter : Address(MainMsg)) : Int receiving WaiterMsg =\n"
    "    if count == 0 then waitForStop(starter) else 1 + oneCall(count - 1, starter)\n\n"
    "fn twoCalls(count : Int, starter : Address(MainMsg)) : Int receiving WaiterMsg =\n"
    "    if count == 0 then waitForStop(starter) else 1 + otherCall(count - 1, starter)\n\n"
    "fn otherCall(count : Int, starter : Address(MainMsg)) : Int receiving WaiterMsg =\n"
    "    if count == 0 then waitForStop(starter) else 1 + twoCalls(count - 1, starter)\n\n"
    "fn waitForStop(starter : Address(MainMsg)) : Int receiving WaiterMsg = {\n"
    "    send(starter, Deepened);\n"
    "    receive {\n"
    "        Stop -> 0\n"
    "    }\n"
    "}\n".

%% Appendix E.28, report §5.9: a process that waits in the clauses a guard
%% in the definition's own body falls through to is listed, in a receive
%% and in a receive with an `after`, though the tail call to those clauses
%% leaves no other frame of the definition on its stack; one that waits in
%% such clauses of a lambda written in the definition, or of a local fn of
%% it spawned, is not, their frames being their own, so each host is
%% listed alone. A regression test, written after the code: before it the
%% first two were not listed
running_after_a_fallthrough_test() ->
    Dir = tmp(),
    Main = write(Dir, "main.ern", running_after_a_fallthrough_program()),
    built(Dir, "main.ern"),
    ?assertEqual([<<"untimed 1">>, <<"timed 1">>, <<"lambda host 1">>, <<"local host 1">>],
                 ran(filename:rootname(Main) ++ ".erc")).

running_after_a_fallthrough_program() ->
    "type Msg = Ping(reply : Reply(Unit)) | Stop\n\n"
    "fn negative(n : Int) : Bool = n < 0\n\n"
    "fn untimed(n : Int) : Unit receiving Msg = match n {\n"
    "    k when negative(k) -> Unit\n"
    "  | _ -> receive {\n"
    "        Ping(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> Unit\n"
    "            }\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "    }\n"
    "}\n\n"
    "fn timed(n : Int) : Unit receiving Msg = match n {\n"
    "    k when negative(k) -> Unit\n"
    "  | _ -> receive {\n"
    "        Ping(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> Unit\n"
    "            }\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "      | after 60000 -> Unit\n"
    "    }\n"
    "}\n\n"
    "fn lambdaHost(n : Int) : Unit receiving Msg = {\n"
    "    let inner = spawn(fn() : Unit receiving Msg = match n {\n"
    "        k when negative(k) -> Unit\n"
    "      | _ -> receive {\n"
    "            Ping(=reply) -> {\n"
    "                answer(reply, Unit);\n"
    "                receive {\n"
    "                    Stop -> Unit\n"
    "                }\n"
    "            }\n"
    "          | Stop -> Unit\n"
    "        }\n"
    "    });\n"
    "    receive {\n"
    "        Ping(=reply) -> {\n"
    "            ping(inner);\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> send(inner, Stop)\n"
    "            }\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "    }\n"
    "}\n\n"
    "fn localHost(n : Int) : Unit receiving Msg = {\n"
    "    fn served() : Unit receiving Msg = match n {\n"
    "        k when negative(k) -> Unit\n"
    "      | _ -> receive {\n"
    "            Ping(=reply) -> {\n"
    "                answer(reply, Unit);\n"
    "                receive {\n"
    "                    Stop -> Unit\n"
    "                }\n"
    "            }\n"
    "          | Stop -> Unit\n"
    "        }\n"
    "    };\n"
    "    let inner = spawn(served);\n"
    "    receive {\n"
    "        Ping(=reply) -> {\n"
    "            ping(inner);\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> send(inner, Stop)\n"
    "            }\n"
    "        }\n"
    "      | Stop -> Unit\n"
    "    }\n"
    "}\n\n"
    "fn ping(process : Address(Msg)) : Unit = {\n"
    "    let _ = Address.call(process, fn(reply) = Ping(=reply), 5000);\n"
    "    Unit\n"
    "}\n\n"
    "fn counted(name : String, count : Int) : Unit =\n"
    "    Io.println(name <> \" \" <> Int.toString(count))\n\n"
    "export fn main() : Unit = {\n"
    "    let processes = [spawn(fn() = untimed(1)), spawn(fn() = timed(1)),\n"
    "                     spawn(fn() = lambdaHost(1)), spawn(fn() = localHost(1))];\n"
    "    List.forEach(processes, ping);\n"
    "    counted(\"untimed\", List.size(Code.running(untimed)));\n"
    "    counted(\"timed\", List.size(Code.running(timed)));\n"
    "    counted(\"lambda host\", List.size(Code.running(lambdaHost)));\n"
    "    counted(\"local host\", List.size(Code.running(localHost)));\n"
    "    List.forEach(processes, fn(process) = send(process, Stop))\n"
    "}\n".

%% Appendix E.28, report §5.9: a process that waits in the body an
%% or-pattern's alternatives share, in the definition's own body, is
%% listed, whether the clause is a receive's or a match's, though the tail
%% call to that body leaves no other frame of the definition on its stack;
%% one that waits in such a body in a lambda written in the definition, or
%% in a local fn of it spawned, is not, so each host is listed alone. A
%% regression test: the first two were not listed
running_in_a_shared_body_test() ->
    Dir = tmp(),
    Main = write(Dir, "main.ern", running_in_a_shared_body_program()),
    built(Dir, "main.ern"),
    ?assertEqual([<<"received 1">>, <<"matched 1">>, <<"lambda host 1">>, <<"local host 1">>],
                 ran(filename:rootname(Main) ++ ".erc")).

running_in_a_shared_body_program() ->
    "type Msg = Ping(reply : Reply(Unit)) | Ask(reply : Reply(Unit)) | Stop\n\n"
    "fn received() : Unit receiving Msg = receive {\n"
    "    Ping(=reply) or Ask(=reply) -> {\n"
    "        answer(reply, Unit);\n"
    "        receive {\n"
    "            Stop -> Unit\n"
    "        }\n"
    "    }\n"
    "  | Stop -> Unit\n"
    "}\n\n"
    "fn matched(n : Int) : Unit receiving Msg = match n {\n"
    "    1 or 2 -> receive {\n"
    "        Ping(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> Unit\n"
    "            }\n"
    "        }\n"
    "    }\n"
    "  | _ -> Unit\n"
    "}\n\n"
    "fn lambdaHost() : Unit receiving Msg = {\n"
    "    let _ = hosting(spawn(fn() : Unit receiving Msg = receive {\n"
    "        Ping(=reply) or Ask(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> Unit\n"
    "            }\n"
    "        }\n"
    "    }));\n"
    "    Unit\n"
    "}\n\n"
    "fn localHost() : Unit receiving Msg = {\n"
    "    fn served() : Unit receiving Msg = receive {\n"
    "        Ping(=reply) or Ask(=reply) -> {\n"
    "            answer(reply, Unit);\n"
    "            receive {\n"
    "                Stop -> Unit\n"
    "            }\n"
    "        }\n"
    "    };\n"
    "    let _ = hosting(spawn(served));\n"
    "    Unit\n"
    "}\n\n"
    "// The wait of a host, whose frame lies beneath, for the process it spawned.\n"
    "fn hosting(inner : Address(Msg)) : Unit receiving Msg = receive {\n"
    "    Ping(=reply) -> {\n"
    "        ping(inner);\n"
    "        answer(reply, Unit);\n"
    "        receive {\n"
    "            Stop -> send(inner, Stop)\n"
    "        }\n"
    "    }\n"
    "}\n\n"
    "fn ping(process : Address(Msg)) : Unit = {\n"
    "    let _ = Address.call(process, fn(reply) = Ping(=reply), 5000);\n"
    "    Unit\n"
    "}\n\n"
    "fn counted(name : String, count : Int) : Unit =\n"
    "    Io.println(name <> \" \" <> Int.toString(count))\n\n"
    "export fn main() : Unit = {\n"
    "    let processes = [spawn(received), spawn(fn() = matched(1)), spawn(lambdaHost),\n"
    "                     spawn(localHost)];\n"
    "    List.forEach(processes, ping);\n"
    "    counted(\"received\", List.size(Code.running(received)));\n"
    "    counted(\"matched\", List.size(Code.running(matched)));\n"
    "    counted(\"lambda host\", List.size(Code.running(lambdaHost)));\n"
    "    counted(\"local host\", List.size(Code.running(localHost)));\n"
    "    List.forEach(processes, fn(process) = send(process, Stop))\n"
    "}\n".

%% Appendix E.28: a definition of the named function's qualified name whose
%% mailbox type is its own, on whichever version of its module the node
%% holds, is found: a build whose fix in the loop's callee gives the loop a
%% hash of its own finds the counter the program's build started, while a
%% function of that build of the loop's body under another name is another
%% definition, its qualified name being in its form (Appendix H), and finds
%% none, and so does a build whose message type changed. A regression test,
%% written after the code: before it the fixed build found none; the other
%% name's written with the change that put the name in the form, where the
%% two were one definition and it found the counter. A
%% shell's reload is ern_shell_tests' reload_running_by_name_test_; an
%% arrival, which the table reads alike (ern_code:namespaces/1), is not
%% covered
running_by_name_test() ->
    Dir = tmp(),
    Fixed = filename:join(Dir, "fixed"),
    Changed = filename:join(Dir, "changed"),
    Counter = fun(Step, Type, Reset, Rest) ->
                      ["export type Msg = Get(Reply(Int))", Type, " | Stop\n\n"
                       "fn step(n : Int) : Int = n + ", Step, "\n\n",
                       loop("count", Reset), Rest]
              end,
    write(Dir, "plug/counter.ern", Counter("1", "", "", "")),
    write(Fixed, "plug/counter.ern",
          Counter("2", "", "",
                  ["\n", loop("tally", ""),
                   "\nlet said : Unit = {\n"
                   "    Io.println(\"fixed \" <> Int.toString(List.size(Code.running(count))));\n"
                   "    Io.println(\"tally \" <> Int.toString(List.size(Code.running(tally))))\n"
                   "}\n"])),
    write(Changed, "plug/counter.ern",
          Counter("2", " | Reset", "      | Reset -> count(0)\n",
                  "\nlet said : Unit =\n"
                  "    Io.println(\"changed \"\n"
                  "               <> Int.toString(List.size(Code.running(count))))\n")),
    built(Fixed, "plug/counter.ern"),
    built(Changed, "plug/counter.ern"),
    Main = write(Dir, "main.ern",
                 ["export fn main() : Unit = {\n"
                  "    let counter = spawn(fn() = Plug.Counter.count(0));\n"
                  "    let _ = Address.call(counter, Plug.Counter.Get, 5000);\n"
                  "    Io.println(Io.show(Code.load(Path(\"", Fixed, "/plug/counter.erc\"))));\n"
                  "    Io.println(Io.show(Code.load(Path(\"", Changed, "/plug/counter.erc\"))));\n"
                  "    send(counter, Plug.Counter.Stop)\n"
                  "}\n"]),
    built(Dir, "plug/counter.ern"),
    built(Dir, "main.ern"),
    ?assertEqual([<<"fixed 1">>, <<"tally 0">>, <<"Right(Unit)">>, <<"changed 0">>,
                  <<"Right(Unit)">>],
                 ran(filename:rootname(Main) ++ ".erc")).

%% A counter's loop named Name, which answers its count and calls step,
%% with Reset's clause where it is given.
loop(Name, Reset) ->
    ["export fn ", Name, "(n : Int) : Unit receiving Msg =\n"
     "    receive {\n"
     "        Get(reply) -> {\n"
     "            answer(reply, n);\n"
     "            ", Name, "(step(n))\n"
     "        }\n",
     Reset,
     "      | Stop -> Unit\n"
     "    }\n"].
