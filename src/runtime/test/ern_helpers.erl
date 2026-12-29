%% The helpers the tests share beside their waits (ern_waits): the run's
%% directories, files, sockets and mask; a leased file; a module compiled from
%% text, loaded, unloaded or forged; a mailbox's messages of one tag; a
%% run's fault reports; the side of an Either; a run whose standard output
%% is let go; a supervised child; what EUnit has captured; a manual page's
%% title; the words allocated and held; an I/O server that keeps its input;
%% process numbers masked; another node's process; the launch's killer; a
%% host whose tables a test fills and one under a limit or a mask; a
%% node's certificate; a document's fenced blocks and their record; a
%% line's time stamp; a directory removed; an example's doc block and its
%% runs; a build and a command run to its end, by test/ern_harness.erl's
%% steps; a word quoted for the shell, the launcher's path among them; and
%% an installation of Ernest.
-module(ern_helpers).

-export([run_dir/0, tmp/1, tmp/2, write/3, leased/3, bound/1, umask/0, loaded/2, unloaded/1,
         forge/2, forge/3, taken/1, reporter/0, reported/0, side/1, quiet/0, quiet/1, silent/0,
         supervised/1, captured_output/0, roff_escaped/1, allocated/1, applied/1, held/1, device/0,
         device_bytes/1, stamp/0, line_stamp/0, unnumbered/1, far_process/0, killer/0,
         in_a_small_host/3, in_a_host_under/4, filled_table/0, filled_ports/0, filled_files/0,
         forged_certificate/2, record_checked/3, blocks/1, record_of/1, installation/2, del/1,
         unstamped_lines/1, unstamped_line/1, doc_lines/1, code_blocks/2, block/2, runs/1, shown/2,
         quotes/2, is_quoted/2, build/1, sh/1, sh/2, succeed/1, succeed/2, quoted/1, launcher/0]).

-include_lib("kernel/include/file.hrl").
-include_lib("public_key/include/public_key.hrl").

%% The directory a run of the tests makes what it needs under: the one
%% `make` makes for the run and removes when it ends (RUN_UNIT_TESTS), or
%% the host's temporary directory for a run of a test by itself.
-spec run_dir() -> file:filename().
run_dir() ->
    os:getenv("ERN_TEST_DIR", os:getenv("TMPDIR", "/tmp")).

%% A fresh directory under the run's, named by Prefix, the operating
%% system's pid and a count, so that no earlier run's is read.
-spec tmp(string()) -> file:filename().
tmp(Prefix) ->
    Dir = filename:join(run_dir(), Prefix ++ os:getpid() ++ "_"
                                   ++ integer_to_list(erlang:unique_integer([positive]))),
    ok = filelib:ensure_path(Dir),
    Dir.

%% What Test answers, run in a fresh directory (tmp/1), which goes when
%% Test ends, whatever its outcome, since the flake hunt runs a test again
%% in the same host.
-spec tmp(string(), fun((file:filename()) -> Result)) -> Result.
tmp(Prefix, Test) ->
    Dir = tmp(Prefix),
    try Test(Dir) after file:del_dir_r(Dir) end.

%% The path of Relative under Dir, written with Text, its directories made.
-spec write(file:filename(), file:filename(), iodata()) -> file:filename().
write(Dir, Relative, Text) ->
    Path = filename:join(Dir, Relative),
    ok = filelib:ensure_dir(Path),
    ok = file:write_file(Path, Text),
    Path.

%% Report Appendix E.17: what Work answers while another process, a program
%% in C made in Dir, holds a lease to write on File, Linux's alone, which
%% every open of the file breaks and which the kernel takes from its holder
%% after 45 seconds. The lease is let go once Work has ended.
-spec leased(file:filename(), file:filename(), fun(() -> Result)) -> Result.
leased(Dir, File, Work) ->
    Source = write(Dir, "hold.c",
                   "#define _GNU_SOURCE\n#include <fcntl.h>\n#include <signal.h>\n"
                   "#include <unistd.h>\n"
                   "int main(int argc, char **argv)\n{\n"
                   "    int fd = argc == 2 ? open(argv[1], O_RDWR) : -1;\n    char byte;\n"
                   "    signal(SIGIO, SIG_IGN);\n"
                   "    if (fd < 0 || fcntl(fd, F_SETLEASE, F_WRLCK) < 0)\n        return 1;\n"
                   "    if (write(1, \"h\", 1) != 1)\n        return 1;\n"
                   "    return read(0, &byte, 1) == 1 ? 0 : 1;\n}\n"),
    Program = filename:join(Dir, "hold"),
    [] = os:cmd("cc -o " ++ Program ++ " " ++ Source),
    Holder = erlang:open_port({spawn_executable, Program},
                              [{args, [File]}, binary, exit_status]),
    receive {Holder, {data, <<"h">>}} -> ok end,
    Result = Work(),
    true = erlang:port_command(Holder, <<"x">>),
    receive {Holder, {exit_status, 0}} -> Result end.

%% A Unix datagram socket bound at Path, which the test closes and deletes.
%% The host holds a socket's bound name in 108 bytes, which a long run
%% directory passes, so the name bound is Path's own, from its directory
%% made the working directory for the bind alone and put back after.
-spec bound(file:filename()) -> gen_udp:socket().
bound(Path) ->
    {ok, Cwd} = file:get_cwd(),
    ok = file:set_cwd(filename:dirname(Path)),
    try
        {ok, Socket} = gen_udp:open(0, [{ifaddr, {local, filename:basename(Path)}}]),
        Socket
    after
        file:set_cwd(Cwd)
    end.

%% The host's file mode creation mask, as a program it starts inherits it.
-spec umask() -> non_neg_integer().
umask() ->
    list_to_integer(string:trim(os:cmd("umask")), 8).

%% Module compiled from Forms, each the text of one form, every function of
%% no argument exported, and loaded from memory, so that no file is
%% written; a test unloads it once it ends (unloaded/1), since the flake
%% hunt runs a test again in the same host.
-spec loaded(module(), [iodata()]) -> module().
loaded(Module, Forms) ->
    Texts = [io_lib:format("-module(~w).", [Module]),
             "-compile([export_all, nowarn_export_all])." | Forms],
    {ok, Module, Binary} = compile:forms([form(Text) || Text <- Texts]),
    {module, Module} = code:load_binary(Module, atom_to_list(Module) ++ ".erl", Binary),
    Module.

form(Text) ->
    {ok, Tokens, _} = erl_scan:string(lists:flatten(Text)),
    {ok, Form} = erl_parse:parse_form(Tokens),
    Form.

%% Report §8.7, §11.2: Module out of the code table, where it is a unit
%% there, and out of the host, its old code and its current purged; a
%% module the host does not hold is passed over.
-spec unloaded(module()) -> ok.
unloaded(Module) ->
    ok = ern_code:unloaded(Module),
    _ = code:purge(Module),
    _ = code:delete(Module),
    _ = code:purge(Module),
    ok.

%% A compiled module, Beam, with its interface chunk changed by Change.
-spec forge(binary() | file:filename(), fun((term()) -> term())) -> binary().
forge(Beam, Change) ->
    forge(Beam, "ErnI", Change).

%% The same, the chunk changed the one named ForgedId.
-spec forge(binary() | file:filename(), string(), fun((term()) -> term())) -> binary().
forge(Beam, ForgedId, Change) ->
    {ok, _, Chunks} = beam_lib:all_chunks(Beam),
    Rewritten = [case Id of
                     ForgedId -> {Id, term_to_binary(Change(binary_to_term(Chunk)))};
                     _ -> {Id, Chunk}
                 end || {Id, Chunk} <- Chunks],
    {ok, Forged} = beam_lib:build_module(Rewritten),
    Forged.

%% What the calling process's mailbox holds under Tag, every `{Tag, Value}`
%% so far, taken, their values in the order they came.
-spec taken(term()) -> [term()].
taken(Tag) ->
    receive {Tag, Value} -> [Value | taken(Tag)] after 0 -> [] end.

%% Report §11.2: a run's `faults` option (ern_rt:run_main/3), which sends
%% the calling process each fault report as `{reported, Report}`.
-spec reporter() -> fun((term(), term()) -> term()).
reporter() ->
    Self = self(),
    fun(Report, _Peer) -> Self ! {reported, Report} end.

%% The fault reports reporter/0 has sent the calling process so far, taken,
%% in the order they came.
-spec reported() -> [term()].
reported() ->
    taken(reported).

%% Which side of an Either a result is, Left or Right.
-spec side({'Left' | 'Right', term()}) -> 'Left' | 'Right'.
side({Side, _}) -> Side.

%% A run's options, ern_rt:run_main/3's, its standard output let go.
-spec quiet() -> map().
quiet() ->
    #{stdout => fun(_) -> ok end}.

%% The same, with Options beside it.
-spec quiet(map()) -> map().
quiet(Options) ->
    maps:merge(quiet(), Options).

%% A run's options, its standard output and its standard error let go.
-spec silent() -> map().
silent() ->
    quiet(#{stderr => fun(_) -> ok end}).

%% Report §6.9, Appendix E.22: Child run by a process of the run's as a
%% child of a supervisor's group under `OneForAll`, beside a sibling that
%% faults once Fault is called, so that the group asks Child to restart at
%% its next wait: Child's address and Fault. The sibling waits in a module
%% of the host's, which the look reads as foreign code.
-spec supervised(fun(() -> term())) -> {ern_rt:address(), fun(() -> ok)}.
supervised(Child) ->
    Joined = ern_named:function('ern@supervisor', child),
    Group = (ern_named:function('ern@supervisor', group))('OneForAll', 'Unlimited'),
    Supervisor = ern_rt:spawn(Group, <<"supervisor">>),
    Faulting = fun() -> receive fault -> ern_rt:fault(<<"boom">>) end end,
    Sibling = ern_rt:spawn(Joined(Supervisor, Faulting), <<"sibling">>),
    Fault = fun() -> ern_rt:process_of(Sibling) ! fault, ok end,
    {ern_rt:spawn(Joined(Supervisor, Child), <<"child">>), Fault}.

%% What EUnit has captured of the test's output so far, as UTF-8, asked of
%% the test's group leader, which is EUnit's. EUnit's own ?capturedOutput
%% first asks whether it is by the function it is running, which under load
%% it can sample while that process runs another module's code, and then
%% answers "".
-spec captured_output() -> binary().
captured_output() ->
    group_leader() ! {get_output, self()},
    receive {output, Output} -> unicode:characters_to_binary(Output) end.

%% Text as a manual page's roff writes it in a field of its `.TH` line,
%% where a footer stands: a hyphen-minus as `\-`, the one character of a
%% version's text that roff escapes (report §11.4, Appendix G.2).
-spec roff_escaped(string()) -> unicode:chardata().
roff_escaped(Text) ->
    string:replace(Text, "-", "\\-", all).

%% The words of heap the calling process allocates while Fun runs, by the
%% host's count of a call's memory. A walk that copies what it has
%% gathered at each step shows its square here, where its count of
%% reductions hides it: the host charges a list's copy one reduction for
%% about every sixteen of its cells.
-spec allocated(fun(() -> term())) -> non_neg_integer().
allocated(Fun) ->
    Applied = {?MODULE, applied, 1},
    1 = erlang:trace_pattern(Applied, true, [call_memory]),
    1 = erlang:trace(self(), true, [call]),
    try
        _ = ?MODULE:applied(Fun),
        {call_memory, [{_, 1, Words}]} = erlang:trace_info(Applied, call_memory),
        Words
    after
        erlang:trace(self(), false, [call]),
        erlang:trace_pattern(Applied, false, [call_memory])
    end.

%% What Fun answers, the call allocated/1 counts.
-spec applied(fun(() -> T)) -> T.
applied(Fun) ->
    Fun().

%% The most words a process of its own holds at a collection as it runs
%% Work, its stack among them, and what Work answers. The process's every
%% collection is a full one (`fullsweep_after` 0), so that each counts all
%% the process holds, which the host's trace of its collections reads; the
%% calling process is the trace's receiver.
-spec held(fun(() -> Answer)) -> {non_neg_integer(), Answer}.
held(Work) ->
    Self = self(),
    Worker = spawn_opt(fun() ->
                               receive work -> ok end,
                               Self ! {answer, self(), Work()}
                       end, [{fullsweep_after, 0}]),
    1 = erlang:trace(Worker, true, [garbage_collection]),
    Worker ! work,
    most_held(Worker, 0).

%% The most words the worker held after a collection, its stack among them,
%% and then its answer; a wait in a test's code, the host's to the
%% deadlock detector.
most_held(Worker, Most) ->
    receive
        {trace, Worker, gc_major_end, Info} ->
            {heap_size, Heap} = lists:keyfind(heap_size, 1, Info),
            {stack_size, Stack} = lists:keyfind(stack_size, 1, Info),
            most_held(Worker, max(Most, Heap + Stack));
        {trace, Worker, _, _} ->
            most_held(Worker, Most);
        {answer, Worker, Answer} ->
            {Most, Answer}
    end.

%% An I/O server that keeps what it is given, for a job's error device;
%% device_bytes/1 ends it.
-spec device() -> pid().
device() ->
    Owner = self(),
    spawn(fun() -> kept(Owner, []) end).

%% What Device was given, as bytes, Device then ended.
-spec device_bytes(pid()) -> binary().
device_bytes(Device) ->
    Device ! {done, self()},
    receive {kept, Device, Bytes} -> Bytes end.

kept(Owner, Acc) ->
    receive
        {io_request, From, ReplyAs, {put_chars, Encoding, Chars}} ->
            From ! {io_reply, ReplyAs, ok},
            kept(Owner, [bytes(Chars, Encoding) | Acc]);
        {io_request, From, ReplyAs, {put_chars, Encoding, Module, Function, Arguments}} ->
            From ! {io_reply, ReplyAs, ok},
            kept(Owner, [bytes(apply(Module, Function, Arguments), Encoding) | Acc]);
        {io_request, From, ReplyAs, _} ->
            From ! {io_reply, ReplyAs, {error, enotsup}},
            kept(Owner, Acc);
        {done, Owner} ->
            Owner ! {kept, self(), iolist_to_binary(lists:reverse(Acc))}
    end.

bytes(Chars, latin1) -> iolist_to_binary(Chars);
bytes(Chars, unicode) -> unicode:characters_to_binary(Chars).

%% Report §11.2: the time a stamped line begins with, in UTC as RFC 3339
%% writes it to the millisecond, as a pattern.
-spec stamp() -> string().
stamp() ->
    "[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z".

%% The same at a line's start, with the space after it.
-spec line_stamp() -> string().
line_stamp() ->
    "^" ++ stamp() ++ " ".

%% Report §11.2, Appendix E.1: Text with the number the host gives each
%% process it writes masked, `<process.N>` for `<process.84>` and
%% `<process.store.N>` for `<process.store.84>`, since the number is the
%% host's count and varies from run to run.
-spec unnumbered(unicode:chardata()) -> binary().
unnumbered(Text) ->
    re:replace(Text, "<process\\.([^>\\n]*?)[0-9]+>", "<process.\\1N>",
               [global, unicode, {return, binary}]).

%% Report §8.7: a process of another node, `other@node.er`, which no
%% connection names, read from its external term.
-spec far_process() -> pid().
far_process() ->
    binary_to_term(<<131, 88, 119, 13, "other@node.er", 0:32, 1:32, 1:32>>).

%% Report §6.9: the launch's killer, which the reaper holds.
-spec killer() -> pid().
killer() ->
    {links, Links} = erlang:process_info(ern_rt:launch_reaper(), links),
    [Killer] = [Pid || Pid <- Links, is_pid(Pid), is_killer(Pid)],
    Killer.

is_killer(Pid) ->
    case erlang:process_info(Pid, current_function) of
        {current_function, {ern_rt, killer_loop, _}} -> true;
        _ -> false
    end.

%% Report §12.5: what the function answers, called in a host of its own,
%% whose tables hold 1024 processes and 1024 ports and which runs on one
%% scheduler, so that the test can fill either (filled_table/0,
%% filled_ports/0).
-spec in_a_small_host(module(), atom(), [term()]) -> term().
in_a_small_host(Module, Function, Arguments) ->
    in_a_host(#{}, ["+P", "1024", "+Q", "1024", "+S", "1:1"], Module, Function, Arguments).

%% What the function answers, called in a host of its own that a shell
%% starts after Setting, a mask or a limit of open files (filled_files/0).
-spec in_a_host_under(string(), module(), atom(), [term()]) -> term().
in_a_host_under(Setting, Module, Function, Arguments) ->
    Started = Setting ++ " && exec erl \"$@\"",
    in_a_host(#{exec => {"/bin/sh", ["-c", Started, "sh"]}}, [], Module, Function, Arguments).

in_a_host(Options, Flags, Module, Function, Arguments) ->
    Own = [Dir || Dir <- code:get_path(), not lists:prefix(code:root_dir(), Dir)],
    {ok, Host, _} = peer:start(Options#{connection => standard_io,
                                        args => Flags ++ ["-kernel", "logger_level", "notice"
                                                          | lists:append([["-pz", Dir]
                                                                          || Dir <- Own])]}),
    try
        peer:call(Host, Module, Function, Arguments, 60000)
    after
        peer:stop(Host)
    end.

%% Processes that wait for ever, made until the table of processes has no
%% room for another.
-spec filled_table() -> [pid()].
filled_table() ->
    try erlang:spawn(fun() -> receive after infinity -> ok end end) of
        Pid -> [Pid | filled_table()]
    catch
        error:system_limit -> []
    end.

%% Ports opened until the table of ports has no room for another, each
%% kept, and none of them a file.
-spec filled_ports() -> [port()].
filled_ports() ->
    try erlang:open_port({fd, 2, 2}, [out]) of
        Port -> [Port | filled_ports()]
    catch
        error:system_limit -> []
    end.

%% Files opened until the operating system's limit has no room for another,
%% each kept.
-spec filled_files() -> [file:fd()].
filled_files() ->
    case file:open("/dev/null", [read, raw, binary]) of
        {ok, File} -> [File | filled_files()];
        {error, emfile} -> []
    end.

%% Report §12.5: a certificate signed with the key of the configuration
%% directory Dir that names the host given, its DER, for the rule to refuse
%% where the host is another node's or none a key gives.
-spec forged_certificate(file:filename(), string()) -> binary().
forged_certificate(Dir, Host) ->
    {ok, Pem} = file:read_file(filename:join(Dir, "private-key.pem")),
    [Entry] = public_key:pem_decode(Pem),
    {'ECPrivateKey', _, Private, _, _, _} = Key = public_key:pem_entry_decode(Entry),
    {Point, _} = crypto:generate_key(eddsa, ed25519, Private),
    Name = {rdnSequence, [[#'AttributeTypeAndValue'{type = ?'id-at-commonName',
                                                    value = {utf8String, <<"ernest">>}}]]},
    Tbs = #'OTPTBSCertificate'{
             version = v3, serialNumber = 1,
             signature = #'SignatureAlgorithm'{algorithm = ?'id-Ed25519'},
             issuer = Name, subject = Name,
             validity = #'Validity'{notBefore = {utcTime, "700101000000Z"},
                                    notAfter = {generalTime, "99991231235959Z"}},
             subjectPublicKeyInfo = #'OTPSubjectPublicKeyInfo'{
                                       algorithm = #'PublicKeyAlgorithm'{algorithm = ?'id-Ed25519'},
                                       subjectPublicKey = #'ECPoint'{point = Point}},
             extensions = [#'Extension'{extnID = ?'id-ce-subjectAltName', critical = false,
                                        extnValue = [{dNSName, Host}]}]},
    public_key:pkix_sign(Tbs, Key).

%% Test checked the fenced blocks of Document, a path from the working
%% directory, whose fences open at Lines, each counted from 1, which
%% tools/documents.ern's listing `unchecked` reads. The record is a line a
%% fact: first the run that wrote it, its host's number and the moment the
%% host started; then a `checked` line for each block, its document's path
%% from the repository's root and the line after its fence, its code's
%% first line, the line libs/markdown's `located` gives the block (report
%% Appendix G.2), and a `covers` line for each document Test chose blocks
%% from. A run's first record replaces the earlier run's, so that the
%% record is the last run's, and the test's processes write it one at a
%% time. A line that opens no block fails the test that counted it.
-spec record_checked(module(), file:filename(), [pos_integer()]) -> ok.
record_checked(Test, Document, Lines) ->
    {ok, Text} = file:read_file(Document),
    Relative = from_tree(Document),
    Opening = opening(binary:split(Text, <<"\n">>, [global]), 1, false),
    [lists:member(Line, Opening) orelse error({opens_no_block, Relative, Line})
     || Line <- Lines],
    Facts = [<<"covers ", Relative/binary>>
             | [<<"checked ", Relative/binary, ":", (integer_to_binary(Line + 1))/binary>>
                || Line <- Lines]],
    Run = iolist_to_binary(["run ", os:getpid(), " ", integer_to_list(host_started())]),
    true = global:trans({{record_checked, Test}, self()},
                        fun() -> recorded(record_of(Test), Run, Facts) end, [node()]),
    ok.

%% The numbers of the lines that open a fenced block, a fence (is_fence/1)
%% opening one or closing the one open, as the listing reads a fence.
opening([], _, _) ->
    [];
opening([Line | Lines], Number, Fenced) ->
    case {is_fence(Line), Fenced} of
        {true, false} -> [Number | opening(Lines, Number + 1, true)];
        {true, true} -> opening(Lines, Number + 1, false);
        {false, _} -> opening(Lines, Number + 1, Fenced)
    end.

%% The fenced blocks of a document's numbered lines, as record_checked/3
%% reads its fences: each the line its fence opens on, the heading it
%% stands under, the last line outside a block that begins with `#`, or
%% none, the word after its fence, and its lines. A block left open fails.
-spec blocks([{pos_integer(), binary()}]) ->
          [{pos_integer(), binary() | none, binary(), [binary()]}].
blocks(Numbered) ->
    blocks(Numbered, none).

blocks([], _) ->
    [];
blocks([{Number, <<"```", Info/binary>>} | Rest], Heading) ->
    {Code, [_ | After]} = lists:splitwith(fun({_, Line}) -> not is_fence(Line) end, Rest),
    [{Number, Heading, Info, [Line || {_, Line} <- Code]} | blocks(After, Heading)];
blocks([{_, <<"#", _/binary>> = Heading} | Rest], _) ->
    blocks(Rest, Heading);
blocks([_ | Rest], Heading) ->
    blocks(Rest, Heading).

%% Whether a line is a fence, one that begins with three backticks.
is_fence(<<"```", _/binary>>) -> true;
is_fence(_) -> false.

%% The record of the blocks Test checks, build/checked/Test.txt.
-spec record_of(module()) -> file:filename().
record_of(Test) ->
    filename:join(ern_tree:build("checked"), atom_to_list(Test) ++ ".txt").

%% The record with Facts beside those Run wrote before, written whole.
recorded(Record, Run, Facts) ->
    Earlier = case file:read_file(Record) of
                  {ok, Bytes} ->
                      case binary:split(Bytes, <<"\n">>, [global, trim_all]) of
                          [Run | Kept] -> Kept;
                          _ -> []
                      end;
                  {error, enoent} ->
                      []
              end,
    ok = filelib:ensure_dir(Record),
    Written = Record ++ "." ++ os:getpid(),
    ok = file:write_file(Written, [[Line, <<"\n">>]
                                   || Line <- [Run | lists:usort(Earlier ++ Facts)]]),
    ok = file:rename(Written, Record),
    true.

%% The moment this host started, in milliseconds since the epoch.
host_started() ->
    erlang:convert_time_unit(erlang:system_info(start_time) + erlang:time_offset(), native,
                             millisecond).

%% Path, from the working directory, as a path from the toolchain's tree,
%% the repository's root.
from_tree(Path) ->
    Tree = filename:split(ern_tree:tree()),
    Segments = normalized(filename:split(filename:absname(Path)), []),
    {Tree, Relative} = lists:split(length(Tree), Segments),
    unicode:characters_to_binary(filename:join(Relative)).

normalized([], Acc) -> lists:reverse(Acc);
normalized(["." | Rest], Acc) -> normalized(Rest, Acc);
normalized([".." | Rest], [_ | Acc]) -> normalized(Rest, Acc);
normalized([Segment | Rest], Acc) -> normalized(Rest, [Segment | Acc]).

%% Report §11.9: an installation of Ernest under Dir, its toolchain's tree
%% `lib/ernest` as `make install` lays one out (docs/design/install.md),
%% made in a moment, where `make install` takes minutes: in its `bin` a
%% copy of the launcher, which follows only its own links to its tree, and
%% in its `build` a link to each build of the repository the toolchain was
%% loaded from, so that the toolchain finds its tree here, from where its
%% modules were loaded (ern_tree:tree/0); its `installed`, which tells an
%% installation from a checkout (ern_tree:is_installation/0), listing the
%% launcher's link as `make install` lists it; and beside them the
%% installation's package, `build/package`, whose manifest holds Manifest,
%% with an empty `lib`, or none where Manifest is none. No test writes the
%% repository's own `build/package`, which holds no package by design.
%% Answers the tree as the launcher finds it, with no link in its path.
-spec installation(file:filename(), iodata() | none) -> file:filename().
installation(Dir, Manifest) ->
    Tree = filename:join(Dir, "lib/ernest"),
    Repository = ern_tree:tree(),
    Launcher = filename:join(Tree, "bin/ern"),
    ok = filelib:ensure_dir(Launcher),
    {ok, _} = file:copy(filename:join(Repository, "bin/ern"), Launcher),
    ok = file:change_mode(Launcher, 8#755),
    write(Tree, "installed", "bin/ern\n"),
    {ok, Builds} = file:list_dir(filename:join(Repository, "build")),
    ok = filelib:ensure_path(filename:join(Tree, "build")),
    [ok = file:make_symlink(filename:join([Repository, "build", Build]),
                            filename:join([Tree, "build", Build]))
     || Build <- Builds, Build =/= "package"],
    case Manifest of
        none ->
            ok;
        _ ->
            write(Tree, "build/package/package.conf", Manifest),
            ok = filelib:ensure_path(filename:join(Tree, "build/package/lib"))
    end,
    string:trim(os:cmd("cd '" ++ Tree ++ "' && pwd -P"), trailing, "\n").

%% A directory removed whole, each directory under it made writable first,
%% since a test that ended early, its time run out, may leave one
%% read-only, and nothing in one can be removed: the install test's
%% `closed`, so left, stopped the next run's cleanup with `eexist`.
-spec del(file:filename()) -> ok.
del(Dir) ->
    opened(Dir),
    case file:del_dir_r(Dir) of
        ok -> ok;
        {error, enoent} -> ok
    end.

%% Each directory under Path, Path among them, made writable and readable by
%% its owner, a link left as it is.
opened(Path) ->
    case file:read_link_info(Path) of
        {ok, #file_info{type = directory, mode = Mode}} ->
            ok = file:change_mode(Path, Mode bor 8#700),
            {ok, Names} = file:list_dir_all(Path),
            lists:foreach(fun(Name) -> opened(filename:join(Path, Name)) end, Names);
        _ ->
            ok
    end.

%% Report §11.2: the lines a run wrote on standard error, in their order,
%% without the time each begins with where it is a file, and one such line
%% without it.
-spec unstamped_lines(binary()) -> [binary()].
unstamped_lines(Text) ->
    [unstamped_line(Line) || Line <- binary:split(Text, <<"\n">>, [global, trim])].

-spec unstamped_line(binary()) -> binary().
unstamped_line(Line) ->
    re:replace(Line, line_stamp(), "", [{return, binary}]).

%% Report §2.2: the lines of an example's module doc block, as the
%% toolchain's lexer reads them, each without its `//!` and the one space
%% after it, whatever blank lines and comments stand before and among them.
%% Example is a path under examples/, read from test/, where the tests
%% run.
doc(Example) ->
    doc_lines("../examples/" ++ Example).

-spec doc_lines(file:filename()) -> [binary()].
doc_lines(Path) ->
    {ok, Text} = file:read_file(Path),
    {ok, [{module_doc, _, DocLines} | _]} = ern_lexer:tokenize(Text, [no_new_names]),
    [Line || {_, _, Line} <- DocLines].

%% The code blocks of an example's doc block, each its lines without the
%% four spaces that indent them.
code_blocks(Example) ->
    code_blocks(doc(Example), []).

-spec code_blocks([binary()], [[binary()]]) -> [[binary()]].
code_blocks(Lines, Blocks) ->
    case lists:dropwhile(fun(Line) -> not is_code(Line) end, Lines) of
        [] ->
            lists:reverse(Blocks);
        Code ->
            {Block, Rest} = lists:splitwith(fun is_code/1, Code),
            code_blocks(Rest, [[Line || <<"    ", Line/binary>> <- Block] | Blocks])
    end.

is_code(<<"    ", _/binary>>) -> true;
is_code(_) -> false.

%% The code block of an example's doc block that begins with First, whole.
-spec block(string(), binary()) -> [binary()].
block(Example, First) ->
    [Block] = [Block || [Line | _] = Block <- code_blocks(Example), Line =:= First],
    Block.

%% The commands of the doc block's code blocks that begin with one, each
%% after its `$ `, in order, each with the lines below it up to the next.
-spec runs(string()) -> [{binary(), [binary()]}].
runs(Example) ->
    lists:append([commands(Block) || [<<"$ ", _/binary>> | _] = Block <- code_blocks(Example)]).

commands([<<"$ ", Command/binary>> | Rest]) ->
    {Printed, Next} = lists:splitwith(fun(<<"$ ", _/binary>>) -> false; (_) -> true end, Rest),
    [{Command, Printed} | commands(Next)];
commands([]) ->
    [].

%% The lines an example's doc block shows Command printing, as a terminal
%% shows them, in their order.
-spec shown(string(), binary() | string()) -> [binary()].
shown(Example, Command) ->
    [Printed] = [Printed || {Shown, Printed} <- runs(Example),
                            Shown =:= iolist_to_binary(Command)],
    Printed.

%% Whether an example's doc block quotes Text as code, `Text`, its lines
%% joined as a reader reads them, each without the spaces it begins with,
%% so that a span a line break parts is found, in a list item too.
-spec quotes(string(), iodata()) -> boolean().
quotes(Example, Text) ->
    is_quoted(doc(Example), Text).

-spec is_quoted([binary()], iodata()) -> boolean().
is_quoted(Lines, Text) ->
    Joined = iolist_to_binary(lists:join(<<" ">>, [string:trim(Line, leading, " ")
                                                   || Line <- Lines])),
    binary:match(Joined, iolist_to_binary(["`", Text, "`"])) =/= nomatch.

%% A build in this node, as `ern build` does it: a launch of `ern` costs
%% the start of a host, which the builds here, which only ready what a test
%% runs through the launcher, need not pay. The launcher's own build is
%% tested where it is the point, a word it refuses and a directory's build.
%% One step of the harness's (ern_harness:built/1).
-spec build(string()) -> integer().
build(Args) ->
    ern_harness:built(string:lexemes(Args, " ")).

%% A command run by the host's shell to its end: its status, and what it
%% wrote, its standard error beside its standard output, Options given to
%% its port beside. One step of the harness's (ern_harness:collected/2).
-spec sh(string()) -> {integer(), binary()}.
sh(Command) ->
    sh(Command, []).

-spec sh(string(), [term()]) -> {integer(), binary()}.
sh(Command, Options) ->
    Shell = open_port({spawn, Command}, [exit_status, stderr_to_stdout, binary | Options]),
    ern_harness:collected(Shell, 1).

%% The output of a command that must succeed. Where it does not, its whole
%% output is printed before the test fails, since EUnit shows a value that
%% does not match cut short, and a failure that comes under load alone may
%% not come again.
-spec succeed(string()) -> binary().
succeed(Command) ->
    succeed(Command, []).

-spec succeed(string(), [term()]) -> binary().
succeed(Command, Options) ->
    case sh(Command, Options) of
        {0, Output} ->
            Output;
        {Status, Output} ->
            io:format(user, "~n~ts ended with status ~B:~n~ts~n", [Command, Status, Output]),
            erlang:error({ended_with, Status})
    end.

%% A word the shell reads as the text itself, whatever the text holds.
-spec quoted(string()) -> string().
quoted(Text) ->
    "'" ++ lists:flatten(string:replace(Text, "'", "'\\''", all)) ++ "'".

%% The checkout's launcher as one word of a command, which runs from any
%% directory, whatever the checkout's path holds.
-spec launcher() -> string().
launcher() ->
    quoted(filename:join(ern_tree:tree(), "bin/ern")).
