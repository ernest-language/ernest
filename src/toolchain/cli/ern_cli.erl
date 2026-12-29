%% The toolchain of report §11: one command, ern, whose first word is its
%% job, build and doc (§11.1, §11.4), format (§11.6), run, test and shell
%% (§11.2), config (§11.3), reload and stop (§11.2, §12.5), and unpack,
%% install and uninstall (§11.9). The launcher bin/ern is thin;
%% everything is here so that the tests can call it.
%% `ern/1,2` returns the exit status, which the launcher's entry point ends
%% the host with.
-module(ern_cli).

-export([start/0, config_dir_flags/0, ern/1, ern/2, said_otherwise/2]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("builder/include/ern_build.hrl").
-include_lib("builder/include/ern_page.hrl").
-include_lib("nodes/include/ern_node.hrl").

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md).
-receives({ernest_wait, [waits/0, run_test/3, returned/4]}).
-receives({own_process, [host_end/0, in_runtime/2, read_input/2, cases_launch/6]}).

%% Report §11.2: what a job holds on one load path, `load_path`: the units
%% it has loaded there, `held`, each by its Erlang name with the namespaces
%% of the modules it uses, as its interface chunk records them, so that a
%% directory's run, whose modules and doc examples load one after another
%% on that path, finds, reads, checks and loads each unit once (program/4,
%% examples/5, reach/5); none on another load path. Beside them on any load
%% path, `read`: each `.erc` the job has read, by its absolute path, its
%% bytes or why they could not be read, which a load takes in place of
%% reading the file again, or `{taken, Namespace}` once a load took them,
%% so that each is read once for the job.
-record(holding, {load_path = none, held = #{}, read = #{}}).

%% A load under way: the units reached, the top first, the same as a set,
%% `seen`, the units held, those of this load among them, and the files
%% read (#holding{}, reach/5).
-record(loading, {units = [], seen = #{}, held = #{}, read = #{}}).

%% How a load reads: `reader` is `program`, which loads the modules a module
%% uses, or `config_dir`, a node started with `--config-dir`, which reads
%% every module of its load path (§8.7); `stdlib_hash` the standard
%% library's hash, which each module read is checked against; `say`, which
%% says each module read (§11.2, --verbose); `package`, the directory of the
%% job's root package, none where it has none of its own (nowhere_ending/4);
%% and `takes`, what the job takes (§4.2): `given`, the module it was given
%% and each it depends on, or `whole`, a node started with `--config-dir`,
%% its whole load path (taken/3).
-record(reading, {reader, stdlib_hash, say, package = none, takes = given}).

%% What each launch of a run of cases is given (§11.2): the job's
%% `error_device`; `node`, the options a node started with `--config-dir`
%% gives a launch, none without one (with_config_dir/5); `began`, which
%% says that a case begins (began/2); and `case_text`, the text that the
%% name of each case that runs holds, or none where every case runs
%% (is_picked/2).
-record(launching, {error_device, node, began, case_text}).

%% What a run of cases came to (§11.2): the cases that ran, those that
%% failed, those `--case` passed over, the faults outside a case (§11.8),
%% and whether the names of all its cases were read, which an initializer's
%% fault comes before.
-record(tally, {cases = 0, failed = 0, passed_over = 0, outside = 0, is_named = true}).

%%
%% Entry
%%

%% A word of the command line as the host gives it: decoded, or, where the
%% host's names are UTF-8 and the word is not, what decoding it left.
-type word() :: string() | {error | incomplete, string(), binary()}.

%% Report §11: the launcher's entry, the command line being what follows
%% the host's -extra. The host's signals are ern's before any of its work
%% (ern_signals). A running program writes to the process's own standard
%% output and standard error (reporting_options/2). A failure of the
%% toolchain itself is a defect, which is reported on standard error with
%% the host's stack and ends `ern` with status 70, and is never left as a
%% crash dump in the working directory. `ern` ends by the signal that ended
%% a running program once its output has flushed (§11.2), where the
%% program's outcome says the signal ended it (report_outcome/3), and
%% otherwise with the status.
-spec start() -> no_return().
start() ->
    ok = ern_signals:install(),
    %% report §11: the host's code path holds the working directory, so a
    %% `.beam` there would answer a module no other directory holds; no job
    %% reads one
    _ = code:del_path("."),
    Args = init:get_plain_arguments(),
    %% a job writes through ports of its own, the shell's screen among them,
    %% which end it when a stream can no longer be written (ern_out)
    ErrorDevice = ern_out:take(),
    Status = try
                 persistent_term:put({?MODULE, streams}, fds),
                 ern_job_line:set_stamped(not ern_out:is_terminal(stderr)
                                          andalso not is_journal()),
                 %% report §11.1: the build of `ern`, set at the job's start as
                 %% every persistent term is set at a launch (docs/design/runtime.md)
                 _ = ern_build:compiler_build(),
                 ern(Args, ErrorDevice)
             catch
                 Class:Error:Trace ->
                     host_end(),
                     %% the host's text of the exception, which may end in a
                     %% line break or not, ends the line
                     Text = erl_error:format_exception(Class, Error, Trace),
                     io:format(ErrorDevice, "ern: internal error: ~ts~n",
                               [string:trim(Text, trailing)]),
                     70
             end,
    host_end(),
    Gone = case ern_rt:ended_at_once() of
               %% report §8.6: a termination once the run's end had begun
               %% ended it at once, and nothing more is written out
               true -> [];
               false -> written_out(ErrorDevice)
           end,
    %% report §8.6, §11, Appendix E.18: the job halts without the host's
    %% flush, which waits for every port to write what it holds, a
    %% socket's among them, without a limit where the socket's far end
    %% takes nothing; a socket's bytes are sent until the runtime stops,
    %% and the stop is their bound. The job's own output is carried by its
    %% own code instead: its streams written out above, and a stream that
    %% is stopped writing out what its port holds (ern_rt)
    case {ern_signals:ended(), Gone} of
        {none, []} -> halt(Status, [{flush, false}]);
        {none, [Stream | _]} -> ern_out:end_job(Stream);
        {Signal, _} -> ern_signals:die(Signal, Status)
    end.

%% Report §12.5, §11.2: the lines a node's gateway or its checks said since
%% its last launch's end written before the job ends. Report §11.8: then
%% the job's streams written out, whatever ends it, so that what it said
%% last, a shell's line of its end among it, is not lost to the signal it
%% sends itself; the signal that ended the program stands over a stream
%% found gone as the end waited (§8.6). The streams found gone.
written_out(ErrorDevice) ->
    ok = ern_rt:wait_for_later(),
    ern_out:finish(ErrorDevice).

%% Report §12.5, §11.8: a node's dial from a full table of processes ends
%% the host, which writes its line and exits with status 1 once its kernel
%% has ended, since the host's process of connections and each supervisor
%% above it is permanent, restarted by none. From the moment that process
%% has ended (said_otherwise/2), the job waits for the host's end: it ends
%% with no status of its own, and reports nothing it meets meanwhile, a
%% process of the host's gone among it.
host_end() ->
    case persistent_term:get({?MODULE, host_ends}, false) of
        true -> receive after infinity -> ok end;
        false -> ok
    end.

%% Report §12.5: the launcher's first start of the host, where its
%% arguments hold `--config-dir`, since the host takes a node's carrier
%% only as it boots. The command line is parsed as its job parses it, and
%% the flags the host boots with are written to standard output as shell
%% words on one line, after the marker `ern-config-dir-flags`; none are
%% written where the command starts no carrier or is refused, which the
%% launcher's second start then says. Nothing the job would write reaches
%% standard output, which carries the flags alone, nor anything the host
%% logs: the host's log handler, which writes on standard output, is the
%% job's own first (ern_out:logged/0), which writes on the job's standard
%% error.
-spec config_dir_flags() -> no_return().
config_dir_flags() ->
    ok = ern_out:logged(),
    Out = group_leader(),
    %% the job's text is written to it in UTF-8, as its devices write it. A
    %% regression: one of the host's default, Latin-1, raised at a
    %% `--verbose` line naming a path beyond it, and the node was given no
    %% flags (report §11.2)
    {ok, Null} = file:open("/dev/null", [write, {encoding, utf8}]),
    group_leader(Null, self()),
    persistent_term:put({?MODULE, flags}, true),
    Args = init:get_plain_arguments(),
    %% the launcher starts this only for `ern run`, `ern test` and `ern
    %% shell` given `--config-dir` (bin/ern), since every other job's work,
    %% `ern config`'s among it, is the second start's
    Flags = try ern(Args, Null) of
                _ -> []
            catch
                throw:{config_dir_flags, Found} -> Found;
                _:_ -> []
            end,
    io:put_chars(Out, ["ern-config-dir-flags "
                       | lists:join(" ", [shell_quoted(Flag) || Flag <- Flags])]),
    halt(0, [{flush, false}]).

%% A word as the shell reads it back, in single quotes.
shell_quoted(Word) ->
    ["'", string:replace(Word, "'", "'\\''", all), "'"].

-spec ern([word()]) -> 0..255.
ern(Args) ->
    ern(Args, standard_error).

%% Report §11: the first word is the job, and --help and --version stand
%% alone; a working directory whose name is not UTF-8 the launcher refused
%% before the host started. ErrorDevice is the error device, ern_out's
%% for the launcher (start/0); a test passes its own and reads what the
%% user would see. The status is 0 or 1, or a program's, which Os.exit
%% or a signal may give (§11.2).
-spec ern([word()], io:device()) -> 0..255.
ern(["--help"], _ErrorDevice) ->
    usage(standard_io),
    0;
ern(["--version"], _ErrorDevice) ->
    io:format("ern ~s~n", [ern_release:version_text()]),
    0;
%% report §11: an empty first word names no job, as none does
ern([[] | _], ErrorDevice) ->
    refuse(jobs_help("a job is required"), ErrorDevice);
ern([Word | Args], ErrorDevice) ->
    case {is_utf8(Word), lists:keyfind(Word, 1, jobs())} of
        {false, _} -> refuse(not_utf8(Word), ErrorDevice);
        {true, {Word, Spec, Positional, Work}} ->
            job(Word, Spec, Positional, Args, Work, ErrorDevice);
        {true, false} -> refuse(no_job(Word), ErrorDevice)
    end;
ern([], ErrorDevice) ->
    refuse(jobs_help("a job is required"), ErrorDevice).

%% The jobs of §11, each with its options, what follows them, and its
%% function.
jobs() ->
    [{"build", build_options(), "file.ern | src-dir", fun build/3},
     {"doc", doc_options(), "file.ern | file.erc | src-dir", fun doc/3},
     {"format", format_options(), "path...", fun format/3},
     {"run", run_options(), "[file.erc [argument]...]", fun run/3},
     {"test", test_options(), "file.erc | dir", fun test/3},
     {"shell", shell_options(), "[file.erc]", fun shell/3},
     {"config", config_options(), "", fun config/3},
     {"reload", signal_options("the node that reads its configuration again"), "",
      fun reload/3},
     {"stop", signal_options("the node that ends"), "", fun stop/3},
     {"unpack", [verbose_option(), help_option()], "", fun unpack/3},
     {"install", [verbose_option(), help_option()], "[dir | name-version.tar.gz]", fun install/3},
     {"uninstall", [verbose_option(), help_option()], "name", fun uninstall/3}].

%% Report §11: a first word that is no job, refused with the jobs named
%% and `ern --help`, which describes them; an option a job takes, given
%% before it, is refused with where it goes, and the help named after it;
%% `--help` or `--version` with a `=` is refused as any flag is;
%% a compiled module given first, with the job that runs it, the file a
%% word of the command (§11.7, ern_job:command_clause/3).
no_job("--help") -> "--help stands alone: ern --help, or ern <job> --help";
no_job("--version") -> jobs_help("--version stands alone: ern --version");
no_job("-" ++ _ = Word) ->
    Name = option_name(Word),
    Taken = [Job || {Job, Spec, _, _} <- jobs(), {_, _, Long, _, _} <- Spec, "--" ++ Long =:= Name],
    case Taken of
        _ when Name =:= "--help"; Name =:= "--version" -> jobs_help(no_value_taken(Word, Name));
        [] -> no_such_job(Word);
        _ -> jobs_help(Name ++ " comes after the job: ern <job> " ++ Name)
    end;
no_job(Word) ->
    case filename:extension(Word) of
        ".erc" ->
            jobs_help("the job comes first" ++ ern_job:command_clause(": ern run ", Word, ""));
        _ -> no_such_job(Word)
    end.

%% Report §11: a refusal of the form of a command line before a job is read
%% ends by naming the help that describes the jobs.
jobs_help(Refusal) ->
    Refusal ++ "; ern --help describes the jobs".

no_such_job(Word) ->
    "no job " ++ Word ++ "; the jobs are build, doc, format, run, test, shell, config, reload,"
        " stop, unpack, install and uninstall; ern --help describes them".

%% An option's whole name, before any `=`.
option_name(Word) ->
    lists:takewhile(fun(Char) -> Char =/= $= end, Word).

%% An option's name as the command line writes it, `--load-path`, by its
%% key in the job's Spec.
long_name(Spec, Key) ->
    hd(["--" ++ Long || {Taken, _, Long, _, _} <- Spec, Taken =:= Key]).

%% Report §11: a refusal before a job, its text holding no control
%% character (ern_job:control_free/1), and nothing after it.
refuse(Message, ErrorDevice) ->
    io:format(ErrorDevice, "ern: ~ts~n", [ern_job:control_free(Message)]),
    1.

usage(Device) ->
    io:format(Device, "Usage: ern <job> [options] ...~n~n"
              "  build      compile a module, or every module under a directory~n"
              "  doc        write the documentation of a module or a directory~n"
              "  format     lay out modules in the language's one layout~n"
              "  run        run a program~n"
              "  test       run the tests of a module, or of every module under a directory~n"
              "  shell      run an interactive shell~n"
              "  config     create the configuration directory, or list a peer in it~n"
              "  reload     have a running node read its configuration again~n"
              "  stop       end a running node~n"
              "  unpack     unpack the archives of the packages a manifest names~n"
              "  install    enter a package into the installation, or build the installed"
              " packages and list them~n"
              "  uninstall  take a package out of the installation~n~n"
              "ern <job> --help lists a job's options; ern --version prints the version.~n",
              []).

%% Run a job with its options parsed by getopt. --help prints and stops
%% with status 0; a refusal of the form of the command line prints its
%% message and names the job's help (ern_job:form_fail/1), and any other
%% refusal its message, each one line on ErrorDevice with status 1 (report
%% §11).
job(Job, Spec, Positional, Args, Work, ErrorDevice) ->
    %% report §12.5, §11.2: the job's own standard error, where a line of the
    %% toolchain's own goes while no launch's takes it (ern_job_line)
    ern_job_line:set_error_device(ErrorDevice),
    %% report §11: the host's report of an outcome said otherwise, which the
    %% program sees as a value or a fault or the job says in a line of its
    %% own, is not written, nor what the host logs as it ends the job, in
    %% every job (said_otherwise/2). Each job makes a table of its own for
    %% the filter, deletes it as it ends, and puts its filter in the place of
    %% the job's before. The filter is the host's one, so in a test's host,
    %% which runs many jobs, some at once, the job begun last judges every
    %% job's warnings by its own table, and once it has ended every warning
    %% is written; a launch runs one job
    Warned = ets:new(ern_warned, [public]),
    _ = logger:remove_primary_filter(?MODULE),
    _ = logger:add_primary_filter(?MODULE, {fun ?MODULE:said_otherwise/2, Warned}),
    Name = "ern " ++ Job,
    {Own, Program} = case Job of
                         "run" -> program_words(Spec, Args, []);
                         _ -> {Args, []}
                     end,
    try
        lists:foreach(fun(Word) -> is_utf8(Word) orelse ern_job:fail(not_utf8(Word)) end, Own),
        %% report §11: `--` ends a job's options, and a word after it is
        %% none, whatever it is spelled
        lists:foreach(fun(Word) -> one_spelling(Word, Spec) end,
                      lists:takewhile(fun(Word) -> Word =/= "--" end, Own)),
        {Options, Rest} = case getopt:parse(Spec, Own) of
                              {ok, Parsed} -> Parsed;
                              {error, {Reason, Data}} -> parse_refused(Job, Spec, Reason, Data)
                          end,
        %% report §11: `--help` stands alone after the job as before it,
        %% the refusal naming the help itself
        case {lists:member(help, Options), Options ++ Rest ++ Program} of
            {true, [help]} -> job_usage(Spec, Name, Positional, standard_io), 0;
            {true, _} -> ern_job:fail("--help stands alone: " ++ Name ++ " --help");
            {false, _} ->
                given_once(Options, Spec),
                Resolved = [resolved_option(Option) || Option <- Options],
                named_directories(Job, Spec, Resolved),
                Arguments = resolved_arguments(Job, Rest),
                counted(Job, Resolved, Arguments),
                file_options(Job, Spec, Resolved, Arguments),
                Packaged = root_package(Job, Resolved, Arguments),
                unread_package_refused(Job, Packaged, Arguments),
                Work(Packaged, Arguments ++ Program, ErrorDevice)
        end
    catch
        throw:{cli_usage, Usage} ->
            io:format(ErrorDevice, "~s: ~ts; ~s --help describes the job~n", [Name, Usage, Name]),
            1;
        throw:{cli_error, Refusal} ->
            io:format(ErrorDevice, "~s: ~ts~n", [Name, Refusal]),
            1;
        %% report §11.9: every fault of a root package, a line each
        throw:{cli_errors, Refusals} ->
            [io:format(ErrorDevice, "~s: ~ts~n", [Name, Refusal]) || Refusal <- Refusals],
            1
    after
        ets:delete(Warned)
    end.

%% Report §11, §11.9: the count of a job's arguments, refused with the
%% rest of its command line, before its root package is read, so that a
%% job that refuses it says no refusal of its root package; the words
%% after `ern run`'s file are the program's, and are not counted. An
%% attached shell's file is refused with `--attach` (attachable/2), and so
%% is its `--main`. Report §8.1, §11.2: `--main` names a function of the
%% file, so it is refused where none is given, and a bare node has no
%% entry point; what it names is held to a name's form here too
%% (main_named/1), before the file is read. Report §11.6, §11.9: `ern
%% format` given no path, or `-` beside a path, is refused so, before its
%% test of the manifest's `ernest`.
counted(Job, Options, Arguments) ->
    case {Job, Arguments} of
        {"build", [_]} -> ok;
        {"doc", [_]} -> ok;
        {"test", [_]} -> ok;
        {Taken, _} when Taken =:= "build"; Taken =:= "doc" ->
            ern_job:form_fail(one_argument("a file or a directory", "one file or directory",
                                           Arguments));
        {"test", _} ->
            ern_job:form_fail(one_argument("a .erc or a directory", "one .erc or directory",
                                           Arguments));
        {"shell", [_, _ | _]} ->
            lists:keymember(attach, 1, Options)
                orelse ern_job:form_fail(too_many("one .erc or none", Arguments)),
            ok;
        {"shell", [_]} ->
            lists:keymember(attach, 1, Options) orelse main_named(Options),
            ok;
        {"shell", []} ->
            lists:keymember(attach, 1, Options) orelse not lists:keymember(main, 1, Options)
                orelse ern_job:form_fail(no_main_file(shell)),
            ok;
        {None, [_ | _]} when None =:= "unpack"; None =:= "config"; None =:= "reload";
                             None =:= "stop" ->
            ern_job:form_fail(none_taken(Arguments));
        {"format", []} ->
            ern_job:form_fail("a file, a directory or - is required");
        {"format", [_, _ | _]} ->
            %% report §11.6: `-` reads standard input, and stands alone
            lists:member(standard_input, Arguments)
                andalso ern_job:form_fail("- stands alone, for standard input"),
            ok;
        {"install", [_, _ | _]} ->
            ern_job:form_fail(too_many("one directory or archive, or none", Arguments));
        {"uninstall", [_]} ->
            ok;
        {"uninstall", _} ->
            ern_job:form_fail(one_argument("a package's name", "one package's name", Arguments));
        {"run", []} ->
            %% report §11.2: a run given `--config-dir` and no `.erc` is a
            %% bare node; a run without `--config-dir` runs a program
            has_config_dir(Options)
                orelse ern_job:form_fail("a .erc is required, or --config-dir for a bare node"),
            not lists:keymember(main, 1, Options) orelse ern_job:form_fail(no_main_file(run)),
            ok;
        {"run", [_ | _]} ->
            main_named(Options);
        _ ->
            ok
    end.

%% Report §11, §11.4: `ern doc` given a file writes its document to
%% standard output and nothing under the doc root, and given a `.erc` reads
%% that file alone, so an option that would decide nothing there is
%% refused, the first the command line gives, as a form of the command
%% line is, before the root package is read. A path that names no file is
%% left to the job, which refuses it with its own text.
file_options("doc", Spec, Options, [Path]) ->
    Erc = filename:extension(Path) =:= ".erc",
    Refused = [Key || {Key, _} <- Options,
                      Key =:= doc_root
                          orelse Erc andalso lists:member(Key, [source_root, build_root,
                                                                load_path])],
    case Refused =/= [] andalso ern_job:path_kind(Path) of
        regular ->
            case hd(Refused) of
                doc_root ->
                    ern_job:form_fail("--doc-root is not taken with a file: its document goes"
                                      " to standard output");
                Key ->
                    ern_job:form_fail(long_name(Spec, Key) ++ " is not taken with a .erc: its"
                                      " document is read from the file alone")
            end;
        _ ->
            ok
    end;
file_options(_Job, _Spec, _Options, _Arguments) ->
    ok.

%% Report §11, §11.9: the job's options, with its root package where it
%% reads one: the directory `--package-dir` names, which holds a manifest,
%% or else the working directory where it holds one and the job's
%% arguments lie under it, none naming a path outside, or else the
%% installation's package where the installation holds one, but for `ern
%% unpack`; an attached shell reads none. The look for the manifest's name
%% follows no link, and is all a job pays where there is none. `ern
%% format` reads no root package: where the working directory holds the
%% name `package.conf`, whatever paths it is given, the running `ern` is
%% held to the manifest's `ernest` alone, and the manifest to its size
%% (ern_package:release_held/1), and a look that fails is no manifest.
root_package("format", Options, _Arguments) ->
    holds_manifest(".") andalso ern_package:release_held("."),
    Options;
root_package(Job, Options, Arguments) ->
    case {reads_manifest(Job), lists:keymember(attach, 1, Options),
          proplists:get_value(package_dir, Options)} of
        {false, _, _} ->
            Options;
        {true, true, _} ->
            Options;
        {true, false, undefined} ->
            case lists:all(fun(Path) -> filename:pathtype(Path) =/= absolute end, Arguments) of
                true -> packaged(Options, ".", working_directory, Job, Arguments);
                false -> installation_packaged(Options, Job, Arguments)
            end;
        {true, false, Dir} ->
            packaged(Options, Dir, package_dir, Job, Arguments)
    end.

%% Report §11.9: Options with the installation's package as the root
%% package, `build/package` under the toolchain's tree, where it holds a
%% manifest, for every job that reads one but `ern unpack`, which is
%% refused where the working directory holds none (unpack/3). The
%% repository's own build holds none.
installation_packaged(Options, "unpack", _Arguments) ->
    Options;
installation_packaged(Options, Job, Arguments) ->
    packaged(Options, ern_tree:build("package"), installation, Job, Arguments).

%% Report §11.9: the jobs that read a manifest. What each takes of it is
%% the package's (ern_package:read/4).
reads_manifest(Job) ->
    lists:member(Job, ["build", "doc", "run", "test", "shell", "unpack"]).

%% Report §11.9: Options with the root package Dir, Place being the
%% `working_directory`, the `package_dir` `--package-dir` names or the
%% `installation`'s package, read where Dir holds the name `package.conf`,
%% whatever it reaches, by the job Job given the paths Arguments, its
%% `--build-root` and its `--doc-root`: the package's directory, whose `src`
%% and `build` are default roots (§11.1, §11.2), and its own `ebin` where
%% the job runs code and it is there, neither of the installation's
%% package, which has none; its named packages, as the load path holds them
%% (ern_build:load_path/1), under `ern build` the order it builds them in,
%% under `ern unpack` the entries with their `url` and their `sha256`, the
%% line said of an earlier minor where a module does not compile, and,
%% where `--verbose` asks, what it says of them, as data, since the build,
%% which is in the compiler's hash, calls no module of the package's
%% (ern_build:load_path/1).
%%
%% Where the package is a project's, the options carry too the reader of
%% the versions at which the installation's package holds its packages, a
%% function, which a refusal of a module found nowhere alone calls, since
%% it reads a manifest only then, once a module's check for all its
%% refusals; what it gives shapes no `.erc` (ern_build:installed_ending/2).
%%
%% A working directory that holds none gives the installation's package in
%% its place, and an installation that holds none no root package; a Dir
%% `--package-dir` names that holds none is refused, and so is one whose
%% name cannot be looked for.
packaged(Options, Dir, Place, Job, Arguments) ->
    Manifest = filename:join(Dir, "package.conf"),
    case {file:read_link_info(Manifest, [raw]), Place} of
        {{ok, _}, _} ->
            Given = [{argument, Path} || Path <- Arguments]
                ++ [{Key, Path} || {Key, Path} <- Options,
                                   Key =:= build_root orelse Key =:= doc_root],
            Package = ern_package:read(Dir, Place, Job, Given),
            Root = ern_job:absolute(Dir),
            Options ++ [case Place of
                            installation -> {installation_package, Root};
                            _ -> {root_package, Root}
                        end]
                ++ [{versions_installed, fun ern_package:installed_versions/0}
                    || Place =/= installation]
                ++ [{root_ebin, Ebin} || Place =/= installation,
                                         lists:member(Job, ["run", "test", "shell"]),
                                         Ebin <- [filename:join(Root, "ebin")],
                                         filelib:is_dir(Ebin)]
                ++ [{named_package, Named} || Named <- ern_package:packages(Package)]
                ++ [{package_order, Order} || Order <- [ern_package:built_order(Package)],
                                              Order =/= []]
                ++ [{written_earlier, Line} || Line <- [ern_package:written_earlier(Package)],
                                               Line =/= none]
                ++ [{package_entry, Entry} || Job =:= "unpack",
                                              Entry <- ern_package:entries(Package)]
                ++ [{package_said, Line} || lists:member(verbose, Options),
                                            Line <- ern_package:said(Package)];
        {{error, enoent}, working_directory} ->
            installation_packaged(Options, Job, Arguments);
        {{error, enoent}, installation} ->
            Options;
        {{error, Error}, _} ->
            ern_job:refused(Manifest, Error)
    end.

%% Report §11.1, §11.2, §11.4: the path a job is given is refused, before
%% the job reads it, where it stands in a package the job did not read, or,
%% given to `ern build` or `ern doc`, where the root package's `src` is not
%% built from it, but where the command says it is meant (is_path_meant/2).
%% An attached shell takes no path, `ern doc` takes a `.erc` in any
%% package, and an empty path names nothing, which the job itself refuses.
unread_package_refused(Job, Options, [[_ | _] = Path | _]) ->
    IsSources = is_sources_job(Job),
    IsTaken = IsSources orelse lists:member(Job, ["run", "test"])
        orelse Job =:= "shell" andalso not lists:keymember(attach, 1, Options),
    IsMeant = is_path_meant(Job, Options)
        orelse Job =:= "doc" andalso filename:extension(Path) =:= ".erc",
    case IsTaken andalso not IsMeant of
        true ->
            [beside_no_src(Job, Path, Dir) || IsSources, {root_package, Dir} <- Options],
            in_no_package(Job, Options, Path);
        false ->
            ok
    end;
unread_package_refused(_Job, _Options, _Arguments) ->
    ok.

%% Report §11.1, §11.2, §11.4: whether a job's options say that the path
%% it is given is meant, whatever package holds it: `--source-root` of a
%% job of sources, and `--package-dir` of one that runs what is compiled.
is_path_meant(Job, Options) ->
    Option = case is_sources_job(Job) of
                 true -> source_root;
                 false -> package_dir
             end,
    lists:keymember(Option, 1, Options).

is_sources_job(Job) ->
    lists:member(Job, ["build", "doc"]).

%% Report §11.1, §11.2: the path Path refused where the nearest package
%% above it (package_above/1) is one the job did not read: with the command
%% to start in the package for a job of sources, which takes no
%% `--package-dir`, and with `--package-dir` otherwise.
in_no_package(Job, Options, Path) ->
    Dir = package_above(ern_job:absolute(Path)),
    case Dir =:= none orelse is_package_read(Dir, Options) of
        true ->
            ok;
        false ->
            Remedy = case is_sources_job(Job) of
                         true -> start_in(Job, Path, Dir);
                         false -> ern_job:command_clause("; --package-dir ", ern_job:shown(Dir),
                                                         " reads it")
                     end,
            unread_fail(Job, Path, " stands in the package ", Dir, Remedy)
    end.

%% Report §11.1, §11.2, §11.4: what the walk of the directory Path calls
%% with each directory it meets beneath it that holds `package.conf`
%% (ern_job:sources/2): the first whose package the job did not read
%% refuses Path, with the command to start in the package, but where the
%% command says the path is meant.
package_met(Job, Options, Path) ->
    IsMeant = is_path_meant(Job, Options),
    fun(Dir) ->
        Absolute = ern_job:absolute(Dir),
        IsMeant orelse ern_package:is_sticky_open(Dir) orelse is_package_read(Absolute, Options)
            orelse unread_fail(Job, Path, " holds the package ", Absolute,
                               start_in(Job, Absolute, Absolute)),
        ok
    end.

%% Report §11.2: whether the job read the package of the directory Dir: its
%% root package, but the installation's, which no path is given to be in,
%% or one under the `lib` of either.
is_package_read(Dir, Options) ->
    IsUnderLib = fun(Root) ->
                     not lists:member(ern_job:relative(Dir, filename:join(Root, "lib")),
                                      [outside, "."])
                 end,
    lists:any(fun({root_package, Root}) -> Dir =:= Root orelse IsUnderLib(Root);
                 ({installation_package, Root}) -> IsUnderLib(Root);
                 (_) -> false
              end, Options).

-spec unread_fail(string(), file:filename(), string(), file:filename(), string()) -> no_return().
unread_fail(Job, Path, Relation, Dir, Remedy) ->
    ern_job:fail([ern_job:shown(Path), Relation, ern_job:shown(Dir), ", which ern ", Job,
                  " did not read", Remedy]).

%% The command to start in the package's directory Dir, or, for a path that
%% stands beside the package's `src`, those that build it against the
%% package (ern_build:against_package/3).
start_in(Job, Path, Dir) ->
    Start = "; start it in " ++ ern_job:shown(Dir) ++ ": ",
    case ern_build:against_package("ern " ++ Job, Path, Dir) of
        none ->
            ern_job:command_clause(Start ++ "ern " ++ Job ++ " ",
                                   path_from_package(Job, Path, Dir), "");
        Commands ->
            Start ++ Commands
    end.

%% The path Path as the job Job, started in the package's directory Dir, is
%% given it: for the directory itself, where it holds a `src`, that, or the
%% `build` it is built into for `ern test`.
path_from_package(Job, Path, Dir) ->
    case {ern_job:relative(Path, Dir), filelib:is_dir(filename:join(Dir, "src"))} of
        {".", true} when Job =:= "test" -> "build";
        {".", true} -> "src";
        {Relative, _} -> Relative
    end.

%% Report §11.1, §11.4: the directory Path refused where it holds the `src`
%% of the root package Dir, whose modules would be built under `src`'s name.
beside_no_src(Job, Path, Dir) ->
    Src = filename:join(Dir, "src"),
    case is_holding(Path, Src) andalso filelib:is_dir(Src) of
        true ->
            Makes = case Job of
                        "build" -> " builds it";
                        "doc" -> " documents it"
                    end,
            ern_job:fail([ern_job:shown(Path), " holds the package's src",
                          ern_job:command_clause("; ern " ++ Job ++ " ", ern_job:shown(Src),
                                                 Makes)]);
        false ->
            ok
    end.

%% Whether the path Below lies under the directory Path, and is not it.
is_holding(Path, Below) ->
    not lists:member(ern_job:relative(Below, Path), [outside, "."]).

%% Report §11.2: the nearest of Dir and the directories above it, to the
%% file system's root, that holds the name `package.conf`, whatever it
%% reaches; none where none does. One that every user may write and that has
%% the sticky bit is passed over, since another user may have put the name
%% there.
package_above(Dir) ->
    case {holds_manifest(Dir) andalso not ern_package:is_sticky_open(Dir),
          filename:dirname(Dir)} of
        {true, _} -> Dir;
        {false, Dir} -> none;
        {false, Parent} -> package_above(Parent)
    end.

holds_manifest(Dir) ->
    element(1, file:read_link_info(filename:join(Dir, "package.conf"), [raw])) =:= ok.

%% Report §11, §11.7: the option parser's refusal in the usage's words: an
%% option given no value with its metavariable, and one the job does not
%% take with the jobs that take it, which names them in place of the help.
-spec parse_refused(string(), [getopt:option_spec()], atom(), term()) -> no_return().
parse_refused(_Job, Spec, missing_option_arg, Key) ->
    Long = long_name(Spec, Key),
    ern_job:form_fail(Long ++ " takes a value: " ++ Long ++ " " ++ metavariable(Key));
parse_refused(Job, _Spec, invalid_option, Word) ->
    Name = option_name(Word),
    Refused = Name ++ " is not an option of ern " ++ Job,
    case [Other || {Other, Spec, _, _} <- jobs(), Other =/= Job,
                   lists:any(fun({_, _, Long, _, _}) -> "--" ++ Long =:= Name end, Spec)] of
        [] -> ern_job:form_fail(Refused);
        [Other] -> ern_job:fail(Refused ++ "; ern " ++ Other ++ " takes it");
        Others ->
            ern_job:fail(Refused ++ "; " ++ listed(["ern " ++ Other || Other <- Others])
                         ++ " take it")
    end.

%% Words in a sentence, the last after `and`.
listed([Word]) -> Word;
listed(Words) -> lists:join(", ", lists:droplast(Words)) ++ " and " ++ lists:last(Words).

%% Report §11: each path the command line gives, a job's argument or the
%% value of an option that names a file or a directory, is resolved once,
%% here, and the job judges, writes and opens it as resolved, and a refusal
%% names it so. A word after `ern run`'s file is the program's, and is no
%% path; `ern format`'s `-` is standard input, which a file named `-`,
%% `./-`, is not. An option's empty value is refused before (given_once/2).
resolved_option({Key, Path}) when Key =:= source_root; Key =:= build_root; Key =:= doc_root;
                                  Key =:= load_path; Key =:= libs_dir; Key =:= package_dir;
                                  Key =:= config_dir; Key =:= peer_dir ->
    {Key, resolved_path(Path)};
resolved_option(Option) ->
    Option.

%% Report §11.9: `ern uninstall`'s word is a package's name, and no path;
%% and `ern install`'s that begins as an address does, its scheme in either
%% case, is refused as it was given, here, since resolved it has lost a
%% slash. More words than one are counted/3's to refuse.
resolved_arguments("uninstall", Words) ->
    Words;
resolved_arguments("install", [Word]) ->
    case is_address(Word) of
        true -> address_fail(Word);
        false -> [resolved_path(Word)]
    end;
resolved_arguments("format", Words) ->
    [case Word of
         "-" -> standard_input;
         _ -> resolved_path(Word)
     end || Word <- Words];
resolved_arguments(_Job, Words) ->
    [resolved_path(Word) || Word <- Words].

%% Report §11.9: whether a word begins with `https://` or `http://`, the
%% scheme in either case.
is_address(Word) ->
    lists:any(fun(Scheme) -> string:prefix(string:lowercase(Word), Scheme) =/= nomatch end,
              ["https://", "http://"]).

%% Report §11.9: `ern install`'s refusal of an address.
-spec address_fail(string()) -> no_return().
address_fail(Address) ->
    ern_job:fail(Address ++ ": ern install reads no network; download the archive and name the"
                 " file").

%% Report §11, §11.5: a path absolute from the working directory, its `.`
%% and `..` segments resolved without following a link (ern_job:absolute/1),
%% written from the working directory where it lies under it, and absolute
%% otherwise. The host opens it as resolved, since no `..` is left in it to
%% climb back out of a link. An empty word names nothing and stays empty,
%% refused as a path that names nothing is, and not taken for the working
%% directory.
resolved_path("") ->
    "";
resolved_path(Path) ->
    ern_job:shown(Path).

%% Report §11.7: an option that names a directory to read names one that is
%% there, and one that is a directory; `ern config`'s `--config-dir` names
%% the one it creates or reads the key of, which ern_node:create/3 judges,
%% but with `--peer-dir`, which writes into it; and `--peer-dir` names a
%% configuration directory, which holds `ernest.conf` and its certificate.
named_directories(Job, Spec, Options) ->
    Creates = Job =:= "config" andalso not lists:keymember(peer_dir, 1, Options),
    lists:foreach(fun({Key, Directory}) when Key =:= load_path; Key =:= libs_dir;
                                            Key =:= package_dir; Key =:= source_root;
                                            Key =:= config_dir andalso not Creates ->
                          Named = ", which " ++ long_name(Spec, Key) ++ " names",
                          case {filelib:is_dir(Directory), filelib:is_file(Directory)} of
                              {true, _} -> ok;
                              {false, true} -> ern_job:fail(Directory ++ ": not a directory"
                                                            ++ Named);
                              {false, false} ->
                                  no_such_directory(Directory,
                                                    Named ++ makes_it(Job, Key, Directory))
                          end;
                     ({peer_dir, Directory}) ->
                          %% report §11.7: one that names nothing is refused as a
                          %% --load-path is
                          filelib:is_file(Directory)
                              orelse no_such_directory(Directory, ", which --peer-dir names"),
                          lists:all(fun filelib:is_regular/1,
                                    [ern_node:file(Directory, conf),
                                     ern_node:file(Directory, certificate)])
                              orelse ern_job:fail(Directory ++ ": no configuration directory,"
                                                  " which --peer-dir names");
                     (_) ->
                          ok
                  end, Options).

%% Report §11.7: a `--config-dir` of a job that starts a node from it says
%% what makes it, the directory a word of the command (ern_job:command_clause/3).
makes_it(Job, config_dir, Directory) when Job =:= "run"; Job =:= "shell"; Job =:= "test" ->
    ern_job:command_clause("; ern config --config-dir ", Directory, " makes it");
makes_it(_Job, _Key, _Directory) ->
    "".

%% Report §11, §11.7: a directory an option names that names nothing, in
%% the host's words for a missing path, and the option.
-spec no_such_directory(string(), string()) -> no_return().
no_such_directory(Directory, Named) ->
    ern_job:fail(Directory ++ ": " ++ file:format_error(enoent) ++ Named).

%% Report §11: an option's value is the next word, so `--name=value` is a
%% second spelling, refused with the first; a flag takes none. A name the
%% job does not take is getopt's to refuse.
one_spelling("--" ++ _ = Word, Spec) ->
    Name = option_name(Word),
    Known = lists:any(fun({_, _, Long, _, _}) -> "--" ++ Long =:= Name end, Spec),
    case {Name =:= Word, Known, takes_value(Spec, Name)} of
        {true, _, _} -> ok;
        {false, false, _} -> ok;
        {false, true, true} ->
            ern_job:form_fail(Word ++ ": an option's value is the next word, " ++ Name ++ " value");
        {false, true, false} ->
            ern_job:form_fail(no_value_taken(Word, Name))
    end;
one_spelling(_, _) ->
    ok.

%% Report §11: what a flag given with a `=` is refused with.
no_value_taken(Word, Name) ->
    Word ++ ": " ++ Name ++ " takes no value".

%% Report §11: only a `-path` option is given more than once, and no option
%% takes an empty value. A regression: a repeat took the first value, and
%% an empty directory was accepted.
given_once(Options, Spec) ->
    Keys = [Option || {Option, _} <- Options] ++ [Option || Option <- Options, is_atom(Option)],
    case [Option || Option <- lists:usort(Keys), Option =/= load_path,
                    length([Other || Other <- Keys, Other =:= Option]) > 1] of
        [] -> ok;
        [Option | _] -> ern_job:form_fail(long_name(Spec, Option) ++ " is given more than once")
    end,
    case [Option || {Option, ""} <- Options] of
        [] -> ok;
        [Empty | _] -> ern_job:form_fail(long_name(Spec, Empty) ++ " is given an empty value")
    end.

%% Report §11: a word of the command line that is not UTF-8 is refused,
%% each byte past ASCII written as §11.1 writes a name's.
is_utf8(Word) ->
    is_binary(unicode:characters_to_binary(word_bytes(Word), utf8, utf8)).

not_utf8(Word) ->
    "a word that is not UTF-8: " ++ ern_job:bytes_text(word_bytes(Word)).

%% A word's bytes. Where the host's names are UTF-8 it gives a word
%% decoded, and one that is not as the part it decoded and the bytes from
%% the first it could not; where they are not, it gives a word's bytes.
word_bytes({_, Decoded, Bytes}) ->
    <<(unicode:characters_to_binary(Decoded))/binary, Bytes/binary>>;
word_bytes(Word) ->
    case file:native_name_encoding() of
        utf8 -> unicode:characters_to_binary(Word);
        latin1 -> list_to_binary(Word)
    end.

%% Report §11.2: the words after `ern run`'s file are the program's,
%% whatever they look like, so they are split off before the options are
%% read: the job's own words, the file last, and the program's. An option
%% that takes a value takes the next word; one written with `=` takes none,
%% and is refused as a second spelling. Report §11: `--` ends the options,
%% so the word after it is the file, whatever it looks like.
program_words(_Spec, ["--", File | Rest], Own) ->
    {lists:reverse([File, "--" | Own]), Rest};
program_words(Spec, ["-" ++ _ = Option | Rest], Own) when Option =/= "-" ->
    case {Rest, takes_value(Spec, Option)} of
        {[Value | Rest1], true} -> program_words(Spec, Rest1, [Value, Option | Own]);
        _ -> program_words(Spec, Rest, [Option | Own])
    end;
program_words(_Spec, [File | Rest], Own) ->
    {lists:reverse([File | Own]), Rest};
program_words(_Spec, [], Own) ->
    {lists:reverse(Own), []}.

takes_value(Spec, "--" ++ Long) ->
    lists:any(fun({_, _, Spelled, Type, _}) ->
                  Spelled =:= Long andalso Type =/= undefined
              end, Spec);
takes_value(_Spec, _Short) ->
    false.

%% Report §11: a job's synopsis as §11 writes it, then getopt's list of
%% its options, on any device.
job_usage(Spec, Name, Positional, Device) ->
    %% getopt leaves a space at the end of a description's line it wraps
    Lines = [string:trim(Line, trailing, " ")
             || Line <- string:split(getopt:usage_options(Spec), "\n", all)],
    io:format(Device, "~ts~n~n~ts~n", [synopsis(Name, Spec, Positional), lists:join("\n", Lines)]).

%% Report §11: `Usage: ern build [--source-root src-root] ...`, each option
%% with the metavariable §11 gives it and --load-path's repetition, wrapped
%% at 80 columns under the job's name.
synopsis(Name, Spec, Positional) ->
    Words = [case lists:member(Name, required_by(Key)) of
                 true -> "--" ++ Long ++ " " ++ metavariable(Key);
                 false -> option_synopsis(Option)
             end || {Key, _, Long, _, _} = Option <- Spec, Key =/= help]
        ++ [Positional || Positional =/= ""],
    Head = "Usage: " ++ Name,
    Indent = lists:duplicate(length(Head) + 1, $\s),
    Wrap = fun(Word, {Done, Line}) when length(Line) + 1 + length(Word) > 80 ->
                   {Done ++ [Line], Indent ++ Word};
              (Word, {Done, Line}) ->
                   {Done, Line ++ " " ++ Word}
           end,
    {Lines, Last} = lists:foldl(Wrap, {[], Head}, Words),
    lists:join("\n", Lines ++ [Last]).

option_synopsis({_, _, Long, undefined, _}) ->
    "[--" ++ Long ++ "]";
option_synopsis({Key, _, Long, _, _}) ->
    "[--" ++ Long ++ " " ++ metavariable(Key) ++ "]" ++ repetition(Key).

metavariable(source_root) -> "src-root";
metavariable(build_root) -> "build-root";
metavariable(doc_root) -> "doc-root";
metavariable(load_path) -> "dir";
metavariable(libs_dir) -> "dir";
metavariable(package_dir) -> "dir";
metavariable('case') -> "text";
metavariable(config_dir) -> "dir";
metavariable(listen) -> "address:port";
metavariable(peer_dir) -> "dir";
metavariable(main) -> "name";
metavariable(attach) -> "name".

%% An option that may be given more than once, which §11 marks `...`.
repetition(load_path) -> "...";
repetition(_) -> "".

help_option() ->
    {help, undefined, "help", undefined, "print this text"}.

%%
%% ern build and ern doc, report §11.1 and §11.4
%%

build_options() ->
    [{source_root, undefined, "source-root", string,
      "the directory whose layout yields namespaces; default: the working"
      " directory, or src-dir, or the root package's src for a path under it"},
     {build_root, undefined, "build-root", string,
      "where the compiled tree goes; default: the source root, or the root"
      " package's build where that is its src"},
     {load_path, undefined, "load-path", string,
      "a root of compiled modules a module may use; may be repeated"},
     {emit_erl, undefined, "emit-erl", undefined,
      "write the module's Erlang source instead of .erc"},
     verbose_option(),
     help_option()].

%% Report §11.4, §11.7: `ern doc` takes the build's options but
%% `--emit-erl`, which is the build's alone; its `--build-root` is where a
%% current `.erc` is read from, and its own `--doc-root` where a
%% directory's documents go, the build root where it is not given.
doc_options() ->
    [{man, undefined, "man", undefined, "write manual pages in roff instead of CommonMark"}
     | lists:append(
         [case Key of
              build_root ->
                  [{build_root, undefined, "build-root", string,
                    "where a current .erc is read from; default: the source root, or the root"
                    " package's build where that is its src"},
                   {doc_root, undefined, "doc-root", string,
                    "where a directory's documents or pages go; default: the build root"}];
              _ ->
                  [Option]
          end || {Key, _, _, _, _} = Option <- build_options(), Key =/= emit_erl])].

build(Options, [Path], ErrorDevice) ->
    ern_build:compile("ern build", [{package_met, package_met("build", Options, Path)} | Options],
                      Path, ErrorDevice).

%% Report §11: the refusal of a job's words that are not the one it takes:
%% none, which names what is required, or several, which counts them.
one_argument(Required, _One, []) ->
    Required ++ " is required";
one_argument(_Required, One, Rest) ->
    too_many(One, Rest).

too_many(One, Rest) ->
    io_lib:format("~s is taken, and ~B were given", [One, length(Rest)]).

%% Report §11: the refusal of the words given to a job that takes none.
none_taken([_]) ->
    "no argument is taken, and 1 was given";
none_taken(Rest) ->
    io_lib:format("no argument is taken, and ~B were given", [length(Rest)]).

%% Report §11.4: a file's documentation to stdout, a directory's into the
%% doc root, one document per module and an index, or with --man one manual
%% page per module and no index.
doc(Options, [Path], ErrorDevice) ->
    try doc_path(Options, Path, ErrorDevice)
    catch
        throw:{ended, Status} -> Status
    end.

doc_path(Options, Path, ErrorDevice) ->
    case ern_job:path_kind(Path) of
        directory ->
            doc_dir(Options, Path, ErrorDevice);
        regular ->
            case beam_of(Options, Path, ErrorDevice) of
                {ok, Beam} ->
                    io:put_chars(page(Options, Beam, Path, ErrorDevice)),
                    0;
                {failed, Status} ->
                    Status
            end;
        Kind ->
            ern_job:given_refused(Path, Kind)
    end.

%% Report §11.4, §11.5: the source a page names, from the working
%% directory: the source given, or for a `.erc` the one its interface chunk
%% records, from its build root, which lies as many directories up as its
%% namespace is deep.
source_named(Path, Beam) ->
    case {filename:extension(Path), ern_build:interface_chunk(Beam)} of
        {".erc", {ok, #{interface := #interface{namespace = Namespace},
                        source_path := SourcePath}}} ->
            BuildRoot = ern_job:root_of(ern_job:absolute(Path), Namespace),
            ern_job:shown(filename:join(BuildRoot, unicode:characters_to_list(SourcePath)));
        _ ->
            ern_job:shown(Path)
    end.

%% Report §11.4: the documentation comes from the compiled module. A `.erc`
%% is read; a source is compiled first, in memory, as a directory's is, so
%% that asking for a page writes nothing, and a module that fails is
%% reported as a build reports it, and its status answered. Under --verbose
%% the `.erc`'s branch says the root package and the module read (§11.9),
%% and the source's compile says the source root, the build root, the root
%% package and each module read or compiled (ern_build:compile_in_memory/5).
%% A file that is neither is refused for both.
beam_of(Options, Path, ErrorDevice) ->
    lists:member(filename:extension(Path), [".ern", ".erc"])
        orelse ern_job:fail(ern_job:shown(Path) ++ " ends in neither .ern nor .erc"),
    case filename:extension(Path) of
        ".erc" ->
            Say = ern_build:verbose(Options, ErrorDevice),
            ern_build:package_said(Options, Say),
            Compiled = compiled(Path),
            %% both chunks a page is built from, so that a module whose
            %% chunks are not the compiler's is refused and no page begun;
            %% report §11.2: an interface chunk that does not read first,
            %% one whose records are not of their kinds among them, naming
            %% the build it records as a run does (chunk_refused/3), and
            %% documentation that does not read so too, where another build
            %% wrote the file (same_build/2)
            case {ern_build:interface_chunk(Compiled), ern_docs:read(Compiled)} of
                {{ok, #{interface := #interface{namespace = Namespace}}}, {ok, _}} ->
                    Say(["read ", ern_namespace:text(Namespace), " from ",
                         ern_job:shown(Path)]),
                    {ok, Compiled};
                {{error, Error}, _} -> chunk_refused(Path, Compiled, Error);
                {{ok, Chunk}, {error, Error}} ->
                    same_build(Path, Chunk),
                    ern_job:fail(ern_job:shown(Path) ++ ": " ++ Error)
            end;
        _ ->
            case ern_build:compile_in_memory("ern doc", Options, {file, Path}, ErrorDevice,
                                             fun(_) -> #{} end) of
                {0, Compiled} ->
                    [Beam] = maps:values(Compiled),
                    {ok, Beam};
                {Status, _} ->
                    {failed, Status}
            end
    end.

%% Report §11.4: the page of the module of the file Path, Beam, in
%% CommonMark or with --man as a manual page, naming its source, and in its
%% footer the package that holds it (page_footer/2).
page(Options, Beam, Path, ErrorDevice) ->
    Source = source_named(Path, Beam),
    case lists:member(man, Options) of
        true ->
            Footer = page_footer(Options, Path),
            in_runtime(fun() -> ern_page:manual(Beam, Source, Footer) end, ErrorDevice);
        false ->
            ern_page:page(Beam, Source)
    end.

%% Report §11.4, §11.9: what the footer of the manual page of the file
%% Path names: where Path is a compiled module under a named package's
%% build, that package and the version its own `VERSION` holds, written
%% whole, `leaf 1.2.0-dev`, and the toolchain's version text where it holds
%% none of its form; else the root package's version (root_version/1).
page_footer(Options, Path) ->
    case [Named || {named_package, #named_package{build = Build} = Named} <- Options,
                   ern_job:relative(Path, Build) =/= outside] of
        [#named_package{name = Name, build = Build} | _] ->
            case ern_package:version_held(filename:dirname(Build)) of
                {version, _, Written} -> {package, Name, Written};
                _ -> none
            end;
        [] ->
            ern_page:footer_of(root_version(Options))
    end.

%% Report §11.4, §11.9: the root package's `VERSION`, whose version the
%% footer of a manual page names, and that version: none where the job
%% has no root package of its own, the installation's being none, and
%% where the `VERSION` is absent or not of its form, which refuses nothing.
%% No job but `ern doc --man` reads the root package's `VERSION`, and it
%% reads it once (documented/5, page/4).
root_version(Options) ->
    case proplists:get_value(root_package, Options) of
        undefined ->
            none;
        Root ->
            case ern_package:version_held(Root) of
                {version, _, Written} -> {filename:join(Root, "VERSION"), Written};
                _ -> none
            end
    end.

%% Report §11.4, §8.5: a manual page is laid out by libs/markdown, whose code
%% runs as a program's does, in a started runtime, the standard library's
%% top-level bindings and the library's evaluated first, so that a function
%% that reads one finds its value. What Compute gives is passed back to the
%% job, which writes it. A fault there is reported as a run's is, its cause
%% and its trace whole on standard error (§11.2), and is then a failure of
%% ern itself; a signal ends the job as it ends a run, also where it cut
%% short an end begun by Compute's return (§11.8).
%%
%% Compute is the job's own code, which calls libs/markdown as foreign code
%% calls a program's (§8.4); where it waits, the prelude's page reading the
%% standard library's interfaces, it waits on the host's code server and
%% file server, whose functions the deadlock detector reads on top of the
%% process's stack as the host's work (§8.6).
in_runtime(Compute, ErrorDevice) ->
    Caller = self(),
    Ref = make_ref(),
    Options = reporting_options(#{init => fun() -> ern_rt:init_modules(['ern@markdown']) end},
                                ErrorDevice),
    Outcome = ern_rt:run_main(fun() -> Caller ! {Ref, Compute()} end, <<"ern doc">>, Options),
    case {Outcome, ern_signals:taken()} of
        {ok, none} -> receive {Ref, Result} -> Result end;
        {ok, Signal} -> throw({ended, ern_signals:ended(Signal)});
        {{signal, Signal}, _} -> throw({ended, ern_signals:ended(Signal)});
        _ -> erlang:error({libs_markdown, Outcome})
    end.

%% Report §11.4: a directory's documents, or with --man its manual pages,
%% each written under the doc root where it is not current. A page is made
%% from its module compiled, so that every page is of a module that
%% type-checks: a module whose .erc in build-root is as new as its source is
%% read from it, wherever the pages go, and the rest are compiled as `ern
%% build` compiles them, writing nothing.
%% Where every page is current, nothing is compiled, but where a module
%% hides a library's, which the build tests by the job's reach (§11.1,
%% §4.2). A file whose path is no module's fails as a module that does not
%% compile does (§11.1), whose page is never current.
%%
%% A module that fails does not stop the others, as in `ern build`: the
%% compiled modules are those that neither failed nor use one that failed,
%% each failure reported as the build reports it, and a page is written of
%% a compiled module alone, the prelude's being no module's. A page of a
%% module that failed is left as it is, and the index lists it.
doc_dir(Options, Path, ErrorDevice) ->
    SourceRoot = ern_build:source_root(Options, Path, Path),
    BuildRoot = ern_build:build_root(Options, SourceRoot),
    DocRoot = ern_build:doc_root(Options, BuildRoot),
    case ern_job:sources(Path, package_met("doc", Options, Path)) of
        [] -> no_source_documented(Options, Path, {SourceRoot, BuildRoot, DocRoot}, ErrorDevice);
        Sources -> documented(Options, Path, {SourceRoot, BuildRoot, DocRoot}, Sources, ErrorDevice)
    end.

%% Report §11.4: a directory under which the walk finds no source, said
%% after the roots --verbose says, with the flag or without. No document is
%% written and no directory made; the documents of the modules whose
%% sources are gone go, as in any run in which no module failed, and
%% `_index.md` is written again where it stands and lists one.
no_source_documented(Options, Path, {SourceRoot, BuildRoot, DocRoot}, ErrorDevice) ->
    Say = ern_build:verbose(Options, ErrorDevice),
    ern_build:started_said(Options, SourceRoot, BuildRoot, Say),
    ern_build:no_source_said("ern doc", Path, ErrorDevice),
    ern_build:sweep_documents(Path, SourceRoot, DocRoot, [], ern_build:saying(ErrorDevice)),
    is_regular_file(filename:join(DocRoot, "_index.md"))
        andalso write_index(doc_kind(Options), [], ern_build:is_stdlib_root(SourceRoot), DocRoot,
                            Say),
    0.

%% Report §11.4: what a directory's run writes, manual pages with --man and
%% documents without.
doc_kind(Options) ->
    case lists:member(man, Options) of
        true -> man;
        false -> markdown
    end.

%% Report §11.4: the documents or pages of a directory's modules, its
%% sources Sources.
documented(Options, Path, {SourceRoot, BuildRoot, DocRoot}, Sources, ErrorDevice) ->
    %% the modules by their files and namespaces, which is all that tells
    %% whether a page is current, so no source is parsed to tell it
    {Unsorted, Misnamed} = ern_build:modules_of(Sources, SourceRoot, tree,
                                                ern_build:load_path(Options)),
    Modules = lists:sort(Unsorted),
    IsStdlib = ern_build:is_stdlib_root(SourceRoot),
    Kind = doc_kind(Options),
    %% report §11.4: --verbose says each module read or compiled, and each
    %% document or page written
    Say = ern_build:verbose(Options, ErrorDevice),
    Held = case Kind of
               man -> root_version(Options);
               markdown -> none
           end,
    Outdated = ern_page:outdated(ern_page:pages(Kind, Modules, IsStdlib, BuildRoot, DocRoot,
                                                fun(#build_module{file = File}) ->
                                                    ern_job:shown(File)
                                                end,
                                                Held),
                                 ern_page:code_modified(Kind)),
    Libraries = ern_tree:libraries(),
    Hiding = [Module || #build_module{namespace = Namespace, file = File} = Module <- Modules,
                        ern_build:hidden_library(Namespace, File, Libraries) =/= none],
    {Status, Compiled} = case {Outdated, Misnamed, Hiding} of
                             {[], [], []} ->
                                 %% report §11.4: the roots and the root
                                 %% package said as a compile says them
                                 ern_build:started_said(Options, SourceRoot, BuildRoot,
                                                        Say),
                                 {0, #{}};
                             _ -> ern_build:compile_in_memory(
                                    "ern doc", Options, {directory, Path, Sources}, ErrorDevice,
                                    fun(SaidRead) ->
                                        ern_page:read_compiled(Modules, BuildRoot,
                                                               SaidRead)
                                    end)
                         end,
    write_outdated(Kind, [{File, Make} || #page{file = File, make = Make, namespace = Namespace}
                                              <- Outdated,
                                          Namespace =:= prelude
                                              orelse is_map_key(Namespace, Compiled)],
                   Compiled, ErrorDevice, Say),
    %% report §11.4: the documents of a module whose source is gone go,
    %% with --man or without, as the build's sweep takes its .erc, after a
    %% run in which every module compiled, each said with the flag or
    %% without; no page goes
    Status =:= 0
        andalso ern_build:sweep_documents(Path, SourceRoot, DocRoot,
                                          [Namespace || #build_module{namespace = Namespace}
                                                            <- Modules]
                                              ++ [['Prelude'] || IsStdlib],
                                          ern_build:saying(ErrorDevice)),
    %% report §11.4: the doc root made where it is not there, with `--man`
    %% or without, though no page was written, every module having failed
    ok = ern_job:make_dirs(filename:join(DocRoot, "_index.md")),
    write_index(Kind, directory_namespaces(Sources, SourceRoot), IsStdlib, DocRoot, Say),
    Status.

%% Report §11.4, §11.1: the namespaces of the directory's modules, Sources,
%% in order, each source whose path is a module's, one that failed among
%% them; a path that breaks the shape is no module's.
directory_namespaces(Sources, SourceRoot) ->
    lists:usort([Namespace || Source <- Sources, Namespace <- namespace_of(Source, SourceRoot)]).

namespace_of(Source, SourceRoot) ->
    try ern_build:module_of(ern_job:absolute(ern_job:found_path(Source)), SourceRoot, tree) of
        #build_module{namespace = Namespace} -> [Namespace]
    catch
        throw:{cli_error, _} -> []
    end.

%% Report §11.4: each page not current written, laid out from the compiled
%% modules. libs/markdown lays out the manual pages to be written, in a
%% started runtime, and none is started where there is none.
write_outdated(_Kind, [], _Compiled, _ErrorDevice, _Say) ->
    ok;
write_outdated(markdown, Outdated, Compiled, _ErrorDevice, Say) ->
    write_pages([{Output, Make(Compiled)} || {Output, Make} <- Outdated], Say);
write_outdated(man, Outdated, Compiled, ErrorDevice, Say) ->
    LaidOut = fun() -> [{Output, Make(Compiled)} || {Output, Make} <- Outdated] end,
    write_pages(in_runtime(LaidOut, ErrorDevice), Say).

%% Report §11.4: _index.md, listing each of the modules of Namespaces whose
%% document stands, the prelude first in the standard library's own build
%% root, written where its text would differ from the one there and left
%% as it is otherwise: a module that failed is listed where its document
%% stands from an earlier run, and a run of `--man`, which writes no
%% document, lists none the sweep removed. A run of `--man` writes it only
%% where it is there. What stands at its place or a document's and is no
%% regular file itself, a link among them, is none (§11.4): at the index's
%% place it is not opened, and a run of `--man` leaves it, and any other
%% run replaces it. It is said by Say as a document is, where it is written.
write_index(Kind, Namespaces, IsStdlib, DocRoot, Say) ->
    Index = filename:join(DocRoot, "_index.md"),
    Listed = [{Name, Document}
              || {Name, Document} <- [{"Prelude", "prelude.md"} || IsStdlib]
                     ++ [{ern_namespace:text(Namespace),
                          ern_namespace:module_path(Namespace) ++ ".md"}
                         || Namespace <- Namespaces],
                 is_regular_file(filename:join(DocRoot, Document))],
    Text = unicode:characters_to_binary(["# Modules\n\n",
                                         [["- [", Name, "](", Document, ")\n"]
                                          || {Name, Document} <- Listed]]),
    There = case file:read_link_info(Index) of
                {ok, #file_info{type = regular}} -> file:read_file(Index);
                _ -> none
            end,
    case {Kind, There} of
        {_, {ok, Text}} -> ok;
        {man, none} -> ok;
        _ -> write_page(Index, Text, Say)
    end.

%% Each page written to its file whole, as UTF-8, and said by Say.
write_pages(Pages, Say) ->
    lists:foreach(fun({Output, Page}) ->
                      ok = ern_job:make_dirs(Output),
                      write_page(Output, unicode:characters_to_binary(Page), Say)
                  end, Pages).

write_page(Output, Bytes, Say) ->
    ok = ern_job:write_output(Output, Bytes),
    Say(["wrote ", ern_job:shown(Output)]).

%% Report §11.4: whether a regular file stands at File itself; a link
%% there is not followed, and is none.
is_regular_file(File) ->
    case file:read_link_info(File) of
        {ok, #file_info{type = regular}} -> true;
        _ -> false
    end.

%%
%% ern format, report §11.6
%%

format_options() ->
    [{check, undefined, "check", undefined,
      "name the modules not in the layout, and change none"},
     verbose_option(), help_option()].

%% Report §11.6: each module named, and every module under each directory
%% named, laid out in place; with --check, none changed and nothing written
%% to standard output, each one not in the layout said on standard error
%% with the command that lays it out (not_in_layout/1), the status 1 when
%% there was one; with `-`, standard input laid out onto standard output
%% (resolved_arguments/2); with --verbose, each module written back said
%% on standard error, `formatted src/x.ern`. A module that does not parse
%% is left as it is and its diagnostic written, the status 1. No path, and
%% `-` beside a path, are refused with the command line (counted/3), and
%% the running `ern` is held to the working directory's manifest before
%% any path is judged (root_package/3).
format(Options, [standard_input], ErrorDevice) ->
    Text = read_input(open_input(), []),
    case ern_format:format(Text) of
        {ok, Text} -> format_result(Options, Text, same, ErrorDevice);
        {ok, Output} -> format_result(Options, Output, changed, ErrorDevice);
        %% report §11.6: a module that does not parse is written back as
        %% it came, since standard output stands for the file it came from:
        %% its bytes, whatever they are, one that is not UTF-8 among them
        {error, Diagnostic} ->
            io:format(ErrorDevice, "~ts~n", [ern_diagnostic:format("-", Text, Diagnostic)]),
            lists:member(check, Options) orelse file:write(standard_io, Text),
            1
    end;
format(Options, Paths, ErrorDevice) ->
    lists:foreach(fun(Path) ->
                      Kind = ern_job:path_kind(Path),
                      Kind =:= regular orelse Kind =:= directory
                          orelse ern_job:given_refused(Path, Kind)
                  end, Paths),
    Files = lists:append([files_named(Path, ErrorDevice) || Path <- Paths]),
    Results = [format_named(Options, File, Directory, ErrorDevice) || {File, Directory} <- Files],
    case lists:all(fun(Result) -> Result =:= ok end, Results) of
        true -> 0;
        false -> 1
    end.

%% Report §11.6: the files a path names, each with the directory it was
%% found under, or none for a file named alone. A directory under which no
%% source stands is said, with --check or without, as a build says one
%% (§11.1), and fails nothing.
files_named(Path, ErrorDevice) ->
    case filelib:is_dir(Path) andalso ern_job:sources(Path) of
        false -> [{Path, none}];
        [] -> ern_build:no_source_said("ern format", Path, ErrorDevice), [];
        Sources -> [{ern_job:found_path(File), Path} || File <- Sources]
    end.

%% Report §11.6, §11.1: a file laid out where it is a module, and refused
%% where it is none, which fails that file alone, the rest laid out; so is
%% a file the job cannot read, named alone or found under a directory, and
%% report §11: one that reaches no regular file is one the job cannot read
%% (ern_job:read/1).
format_named(Options, File, Directory, ErrorDevice) ->
    try
        shaped(File, Directory),
        ern_job:read(File)
    of
        Text -> format_file(Options, File, Text, ErrorDevice)
    catch
        throw:{cli_error, Refusal} ->
            io:format(ErrorDevice, "ern format: ~ts~n", [Refusal]),
            error
    end.

%% Report §11.6: whether a file is a module. One under a directory is found
%% as `ern build` finds them (§11.1), each component of the path under the
%% directory one word; the directory is no source root, so nothing that a
%% namespace decides is checked. A file named alone is a module when its
%% name ends in `.ern` and is otherwise one word. A refusal names the file
%% from the working directory (§11.5).
shaped(File, none) ->
    Shown = ern_job:shown(File),
    filename:extension(File) =:= ".ern" orelse ern_job:fail(Shown ++ " does not end in .ern"),
    ern_build:shape(Shown, filename:basename(File, ".ern"));
shaped(File, Directory) ->
    Relative = ern_job:relative(ern_job:absolute(File), ern_job:absolute(Directory)),
    Components = filename:split(filename:rootname(Relative)),
    Shown = ern_job:shown(File),
    lists:foreach(fun(Component) -> ern_build:shape(Shown, Component) end, Components).

%% Report §11.6: standard input laid out, Output, written to standard
%% output; with --check nothing written there, and a module not in the
%% layout said on standard error as `-` (not_in_layout/1), the status 1.
format_result(Options, Output, Same, ErrorDevice) ->
    case {lists:member(check, Options), Same} of
        {false, _} -> io:put_chars(Output), 0;
        {true, same} -> 0;
        {true, changed} ->
            io:format(ErrorDevice, "ern format: ~ts~n", [not_in_layout(standard_input)]),
            1
    end.

%% Report §11.6: a module laid out and written back where its layout
%% changed, and said so with --verbose; with --check none written back and
%% nothing written to standard output, a module not in the layout said on
%% standard error (not_in_layout/1); a module that does not parse left as
%% it is, its diagnostic written.
format_file(Options, File, Text, ErrorDevice) ->
    case ern_format:format(Text) of
        {ok, Text} -> ok;
        {ok, Output} ->
            case lists:member(check, Options) of
                true ->
                    io:format(ErrorDevice, "ern format: ~ts~n", [not_in_layout(File)]),
                    changed;
                false ->
                    ok = ern_job:write_whole(File, Output),
                    Say = ern_build:verbose(Options, ErrorDevice),
                    Say(["formatted ", ern_job:path_text(File)])
            end;
        {error, Diagnostic} ->
            io:format(ErrorDevice, "~ts~n",
                      [ern_diagnostic:format(ern_job:path_text(File), Text, Diagnostic)]),
            error
    end.

%% Report §11.6, §11.7: what `--check` says of a module not in the layout,
%% its path as §11.5 writes one and the command that lays it out, which
%% names the path as a help writes one into a command and is left out
%% where the path holds a character the job escapes; the module on
%% standard input is `-`, which the command names as it is, since `./-`
%% would name a file.
not_in_layout(standard_input) ->
    "-: not in the layout; ern format - lays it out";
not_in_layout(File) ->
    ern_job:path_text(File) ++ ": not in the layout"
        ++ ern_job:command_clause("; ern format ", ern_job:shown(File), " lays it out").

%% Standard input to its end, through a port on its descriptor, since
%% `bin/ern` starts the host with -noinput.
open_input() ->
    erlang:open_port({fd, 0, 1}, [in, binary, eof, stream]).

read_input(Port, Acc) ->
    receive
        {Port, {data, Data}} -> read_input(Port, [Data | Acc]);
        {Port, eof} ->
            port_close(Port),
            iolist_to_binary(lists:reverse(Acc))
    end.

%%
%% ern run, ern test, ern shell and ern config, report §11.2 and §11.3
%%

%% Report §8.3, §11.2, §11.3: the configuration directory, which gives a
%% run its key and peers and which `ern config` makes.
config_dir_option(What) ->
    {config_dir, undefined, "config-dir", string, "the configuration directory; " ++ What}.

load_path_option() ->
    {load_path, undefined, "load-path", string, "a root of compiled modules; may be repeated"}.

%% Report §11.2: a directory of the host's applications, each one's `ebin`
%% a directory of the load path.
libs_dir_option() ->
    {libs_dir, undefined, "libs-dir", string,
     "a directory of the host's applications; each one's ebin joins the load path"}.

%% Report §11.9: the root package, whose manifest the job reads, named in
%% place of the directory the job is started in.
package_dir_option() ->
    {package_dir, undefined, "package-dir", string,
     "the root package, whose manifest the job reads in place of the working directory's"}.

%% Report §11.2: --main of `ern run` names the entry point, and of `ern
%% shell` the function spawned beside the shell, the shell being the entry
%% point.
main_option(What) ->
    {main, undefined, "main", string, What}.

%% Report §11.1, §11.2: what the job decided, a line each on standard error.
verbose_option() ->
    {verbose, undefined, "verbose", undefined, "say on standard error what the job decided"}.

run_options() ->
    [config_dir_option("the run's key and peers"), load_path_option(), libs_dir_option(),
     package_dir_option(), main_option("the entry point, an exported function by its name"),
     verbose_option(), help_option()].

test_options() ->
    [{'case', undefined, "case", string, "run only the cases whose name holds the text"},
     config_dir_option("the tests' key and peers"), load_path_option(), libs_dir_option(),
     package_dir_option(), verbose_option(), help_option()].

shell_options() ->
    [config_dir_option("the shell's key and peers, and the startup it runs"),
     load_path_option(),
     libs_dir_option(),
     package_dir_option(),
     {source_root, undefined, "source-root", string,
      "where the shell finds a module's source; default: the root package's"
      " src, for a file the root of its module where that holds its source, or the"
      " working directory"},
     main_option("the function spawned beside the shell, from the file loaded"),
     {attach, undefined, "attach", string,
      "the listed peer the shell attaches to, its inputs run on that node"},
     help_option()].

%% Report §11.2: `ern reload` and `ern stop` name the node by its
%% directory, so --config-dir is theirs to require.
signal_options(What) ->
    [config_dir_option(What), help_option()].

required_by(config_dir) -> ["ern config", "ern reload", "ern stop"];
required_by(_) -> [].

%% Report §11.3: the directory made, its `listen`, or the peer listed in it.
config_options() ->
    [config_dir_option("the directory made, the one whose public key is printed where it"
                       " exists, or with --peer-dir the one written"),
     {listen, undefined, "listen", string,
      "the address and port the node listens on; without it, the node only dials"},
     {peer_dir, undefined, "peer-dir", string,
      "list the node of this configuration directory, on this machine, as a peer"},
     help_option()].

run(Options, [File | Words], ErrorDevice) ->
    given_file(File),
    Arguments = program_arguments(Words, 1),
    run_started(),
    Say = ern_build:verbose(Options, ErrorDevice),
    %% report §11.2, §11.9: --verbose says the root package first
    ern_build:package_said(Options, Say),
    compiled_given("run", File, Options),
    {Namespace, LoadPath, Loaded} = program(File, Options, Say),
    with_config_dir(Options, LoadPath, Say,
                    fun(Node) ->
                        run_entry(Options, Namespace, Loaded, Arguments, ErrorDevice, Node)
                    end);
run(Options, [], ErrorDevice) ->
    run_started(),
    Say = ern_build:verbose(Options, ErrorDevice),
    ern_build:package_said(Options, Say),
    LoadPath = ern_build:load_path(Options),
    host_path(LoadPath),
    with_config_dir(Options, LoadPath, Say, bare,
                    fun(Node) -> run_bare(Options, ErrorDevice, Node) end).

%% Report §11.2, Appendix E.23: the program's arguments, Os.arguments, as
%% UTF-8 text, one that is not UTF-8 refused by its position before
%% anything runs.
program_arguments([], _Position) ->
    [];
program_arguments([Word | Words], Position) ->
    is_utf8(Word) orelse ern_job:fail(io_lib:format("argument ~B is not UTF-8", [Position])),
    [word_bytes(Word) | program_arguments(Words, Position + 1)].

%% Report §8.1, §8.5, §8.6, §8.7, §11.8: a bare node's run. Its entry
%% process evaluates the standard library's bindings, which the runtime
%% evaluates in every run, and no other, its `init` saying the host's limits
%% alone, then listens and waits; the node ends by termination, by an
%% `Os.exit` a process spawned on it calls, or by a stream that can no
%% longer be written, each ending it as it ends a program. Report §8.1,
%% §6.9: its entry process's site is `bare node`.
run_bare(Options, ErrorDevice, Node) ->
    RunOptions = reporting_options(maps:merge(#{init => fun ern_carrier:say_limits/0,
                                                ended => ended_said(Options, ErrorDevice)},
                                              Node),
                                   ErrorDevice),
    report_outcome(ErrorDevice, <<"bare node">>,
                   ern_rt:run_main(fun waits/0, <<"bare node">>, RunOptions)).

%% Report §8.1, §8.6: a bare node's entry process does not return: it waits
%% for the node's end, which ends it with every other process, and no
%% process has its address to send it anything.
-spec waits() -> no_return().
waits() ->
    receive after infinity -> ok end.

%% Report §11.2: the tests of a module, or of every module under a
%% directory.
test(Options, [Path], ErrorDevice) ->
    run_started(),
    Say = ern_build:verbose(Options, ErrorDevice),
    %% report §11.2, §11.9: --verbose says the root package first
    ern_build:package_said(Options, Say),
    CaseText = case proplists:get_value('case', Options) of
                   undefined -> none;
                   Word -> word_bytes(Word)
               end,
    Launching = fun(Node) ->
                    #launching{error_device = ErrorDevice, node = Node,
                               began = began(Options, ErrorDevice), case_text = CaseText}
                end,
    case ern_job:path_kind(Path) of
        directory ->
            %% report §11.2: each `.erc` read once for the job, here, and
            %% the module each holds named before any runs
            Files = ern_job:compiled_under(Path, package_met("test", Options, Path)),
            Files =/= [] orelse ern_job:sources(Path) =:= [] orelse not_built(Path, Options),
            Read = [{File, ern_job:absolute(File), ern_job:regular_bytes(File)} || File <- Files],
            Held = [{File, Absolute, held_namespace(Bytes)} || {File, Absolute, Bytes} <- Read],
            %% report §11.2, §8.7: the load path of a run given
            %% `--config-dir` holds the root of each module found, as each
            %% module's run puts its own first
            Roots = case has_config_dir(Options) of
                        true -> module_roots(Held);
                        false -> []
                    end,
            LoadPath = lists:foldr(fun ern_build:with_root/2, ern_build:load_path(Options), Roots),
            Holding = #holding{read = #{Absolute => Bytes || {_, Absolute, Bytes} <- Read}},
            with_config_dir(Options, LoadPath, Say,
                            fun(Node) ->
                                report_tree(tree_tests(headed_files(Held), Options, Say,
                                                       Launching(Node), Holding),
                                            CaseText)
                            end);
        regular ->
            compiled_given("test", Path, Options),
            {Namespace, LoadPath, Loaded} = program(Path, Options, Say),
            with_config_dir(Options, LoadPath, Say,
                            fun(Node) ->
                                {Examples, _} = examples(Namespace, LoadPath, Loaded, CaseText,
                                                         Say, #holding{}),
                                tallied(run_tests(Namespace, Loaded, Examples, none,
                                                  Launching(Node)),
                                        CaseText)
                            end);
        Kind ->
            ern_job:given_refused(Path, Kind)
    end.

%% Report §11.2: the directory Path, which holds sources and no `.erc`,
%% refused with what builds it.
-spec not_built(file:filename(), [term()]) -> no_return().
not_built(Path, Options) ->
    ern_job:fail([ern_job:shown(Path), " holds no .erc", built_first("test", Path, Options)]).

%% Report §11.2: the ending of a refusal of sources given to the job Job,
%% the file or the directory Path: the command that builds them and, where
%% the build writes elsewhere than beside them, the command that takes what
%% it writes, both given in a package's directory where `--package-dir` is
%% (build_commands/2), each path a word of its command, and nothing where one
%% can be none (§11.7, ern_job:command_clause/3).
built_first(Job, Path, Options) ->
    {Place, Source, Compiled} = build_commands(Path, Options),
    Then = case Compiled of
               beside -> "";
               _ -> ern_job:command_clause(", then ern " ++ Job ++ " ", Compiled, "")
           end,
    ern_job:command_clause("; build it first" ++ Place ++ ": ern build ", Source, Then).

%% Report §11.2, §11.9: where `ern build` of the file or the directory Path
%% is started, ` in chart` or nothing for the working directory, the path it
%% is given there, and the path there of what it writes, `beside` where that
%% is beside the sources. A build reads no `--package-dir`,
%% and refuses a path in a package it did not read (§11.1), so under that
%% option it is started in the package: the root package where Path holds
%% its `src`, and else the one Path stands in.
build_commands(Path, Options) ->
    Beside = {"", ern_job:shown(Path), beside},
    Root = proplists:get_value(root_package, Options),
    case lists:keymember(package_dir, 1, Options) of
        false when Root =:= undefined ->
            Beside;
        false ->
            case built_from_src(Path, Root) of
                none -> Beside;
                {Source, Compiled} -> {"", Source, Compiled}
            end;
        true ->
            Dir = case is_holding(Path, filename:join(Root, "src")) of
                      true -> Root;
                      false -> package_above(ern_job:absolute(Path))
                  end,
            case Dir =/= none andalso built_from_src(Path, Dir) of
                false ->
                    Beside;
                none ->
                    Source = ern_job:relative(Path, Dir),
                    {in_directory(Dir), Source, compiled_path(Source)};
                {Source, Compiled} ->
                    {in_directory(Dir), Source, Compiled}
            end
    end.

in_directory(Dir) ->
    case ern_job:shown(Dir) of
        "." -> "";
        Shown -> " in " ++ Shown
    end.

%% Report §11.9: where the build of the package of the directory Dir takes
%% Path from its `src`, whole where Path is that or holds it, into its
%% `build`: the source and what is compiled of it, from Dir; none where it
%% does not.
built_from_src(Path, Dir) ->
    Src = filename:join(Dir, "src"),
    case {ern_job:relative(Path, Src), is_holding(Path, Src) andalso filelib:is_dir(Src)} of
        {outside, false} -> none;
        {outside, true} -> {"src", "build"};
        {".", _} -> {"src", "build"};
        {Relative, _} ->
            {filename:join("src", Relative), filename:join("build", compiled_path(Relative))}
    end.

%% The path of what a build compiles of a source at Path, or of the sources
%% of a directory there.
compiled_path(Path) ->
    case filename:extension(Path) of
        ".ern" -> filename:rootname(Path) ++ ".erc";
        _ -> Path
    end.

%% The namespace of the module a `.erc` read holds, or none where it was
%% not read or holds no interface chunk, which its run refuses at its turn.
held_namespace({ok, Beam}) ->
    case ern_build:interface_chunk(Beam) of
        {ok, #{interface := #interface{namespace = Namespace}}} -> Namespace;
        _ -> none
    end;
held_namespace({error, _}) ->
    none.

%% Report §11.2, §8.7: the root of each module of Held, once each, in
%% their order, a `.erc` at the path of the namespace it holds; one that
%% does not read or stands elsewhere gives none, and its run refuses it at
%% its turn (program/4).
module_roots(Held) ->
    lists:foldl(fun({_File, Absolute, Namespace}, Roots) ->
                        case module_root(Absolute, Namespace) of
                            {ok, Root} -> Roots ++ [Root || not lists:member(Root, Roots)];
                            none -> Roots
                        end
                end, [], Held).

module_root(_File, none) ->
    none;
module_root(File, Namespace) ->
    Root = ern_job:root_of(File, Namespace),
    case ern_job:relative(File, Root) =:= ern_namespace:module_path(Namespace) ++ ".erc" of
        true -> {ok, Root};
        false -> none
    end.

%% Report §11.2: each file of Held with the heading of its module's run:
%% the module's name, and after it, where another file holds a module of
%% that name, the file's path between parentheses, as §11.5 writes one,
%% `Board (build/board.erc)`; none for a file whose module was not read,
%% whose run refuses it before any heading.
headed_files(Held) ->
    Count = lists:foldl(fun({_, _, none}, Acc) -> Acc;
                           ({_, _, Namespace}, Acc) ->
                                maps:update_with(Namespace, fun(N) -> N + 1 end, 1, Acc)
                        end, #{}, Held),
    [{File, heading(File, Namespace, Count)} || {File, _, Namespace} <- Held].

heading(_File, none, _Count) ->
    none;
heading(File, Namespace, Count) ->
    Name = ern_namespace:text(Namespace),
    unicode:characters_to_binary(case Count of
                                     #{Namespace := 1} -> Name;
                                     #{} -> [Name, " (", ern_job:shown(File), ")"]
                                 end).

%% Report §11.2: the modules of a directory in the order of their paths,
%% each with cases run as `ern test file.erc` runs it, in a runtime of its
%% own, its name before its cases' lines, and one without passed over,
%% loaded and not run; what each run came to (run_tests/5). A run a signal
%% ended or whose end it cut short (report §11.8), or whose output could no
%% longer be written, is the last. Say says each module read (--verbose). A
%% module that cannot be loaded, or two of whose tests have one name, ends
%% the job at its turn, and report §11: a `.erc` found that reaches no
%% regular file is one the job cannot read (ern_job:read/1).
%%
%% Each module's run takes the units an earlier one loaded on its load path
%% as held (program/4), so a unit is read once in the job, said once
%% (--verbose), and its program still initializes the whole reach. Files
%% are each with its heading (headed_files/1), and Holding holds the bytes
%% of every one, read before the first run.
tree_tests([], _Options, _Say, _Launching, _Holding) ->
    [];
tree_tests([{File, Heading} | Files], Options, Say,
           #launching{case_text = CaseText} = Launching, Holding) ->
    {{Namespace, LoadPath, Loaded}, Holding1} = program(File, Options, Say, Holding),
    %% report §11.2: a module's doc examples are cases as its tests are
    {#examples{picked = Picked, passed_over = PassedOver} = Examples, Holding2} =
        examples(Namespace, LoadPath, Loaded, CaseText, Say, Holding1),
    case erlang:function_exported(ern_namespace:erlang_module(Namespace), '$tests', 0)
         orelse Picked =/= [] orelse PassedOver > 0 of
        false ->
            tree_tests(Files, Options, Say, Launching, Holding2);
        true ->
            case run_tests(Namespace, Loaded, Examples, Heading, Launching) of
                {ran, _, _} = Ran ->
                    [Ran | tree_tests(Files, Options, Say, Launching, Holding2)];
                Ended ->
                    [Ended]
            end
    end.

%% Report §11.2: the doc examples of the module Namespace, which the run
%% loaded from LoadPath with those it uses, Loaded, as ern_examples makes
%% them, those compiled that CaseText picks (is_picked/2): a module an
%% example names is found on LoadPath and loaded as the run loads a module
%% the documented one uses, said by Say as it is read. Holding holds the
%% units the job loaded before on LoadPath, taken as held, and the files it
%% read; and beside the examples is what the job holds after their loads,
%% which a later module's run takes as held.
examples(Namespace, LoadPath, Loaded, CaseText, Say, Holding) ->
    Reading = #reading{reader = program, stdlib_hash = ern_prelude:stdlib_hash(), say = Say},
    Load = fun(Named, Waiting, Acc, HoldingAcc) ->
               load(Named, Waiting, LoadPath, Acc, HoldingAcc, Reading)
           end,
    ern_examples:cases(Namespace, Loaded, LoadPath, fun(Name) -> is_picked(CaseText, Name) end,
                       Load, Holding).

%% Report §11.2: whether the case Name runs, which under `--case` it does
%% where its name, as its line writes it (case_line/3), holds the text. Both
%% are UTF-8, in which a text holds another where its bytes hold the
%% other's.
is_picked(none, _Name) ->
    true;
is_picked(CaseText, Name) ->
    binary:match(ern_show:controls(Name, line), CaseText) =/= nomatch.

%% Report §11.2, §11.8: status 1 where a case failed or a fault counted,
%% and the status of the run that ended the job where one did; and every
%% module's cases counted in one line, as a module's are (tallied/2).
report_tree(Runs, CaseText) ->
    case [Status || {ended, Status} <- Runs] of
        [Status] ->
            Status;
        [] ->
            tallied({ran, lists:max([0 | [Status || {ran, Status, _} <- Runs]]),
                     lists:foldl(fun added/2, #tally{}, [Tally || {ran, _, Tally} <- Runs])},
                    CaseText)
    end.

%% Report §11.2: what a job that ran its cases came to, its status, and the
%% line it ends with on standard output, which counts its cases, those that
%% failed, those `--case` passed over, and the faults that counted for the
%% status (§11.8) and stand in no case's line, `14 cases, 2 failed, 1 fault
%% outside a case`; none where a refusal or a signal ended it.
%%
%% A job that ran no case says that it has none, or under `--case` is
%% refused since no case's name holds the text. Where a module's
%% initializers faulted before its cases were named it can say neither, and
%% the fault has been reported.
tallied({ended, Status}, _CaseText) ->
    Status;
tallied({ran, Status, #tally{cases = 0, is_named = false}}, _CaseText) ->
    Status;
tallied({ran, Status, #tally{cases = 0}}, none) ->
    io:format("no tests~n"),
    Status;
tallied({ran, _, #tally{cases = 0}}, CaseText) ->
    ern_job:fail(["no case's name holds \"", CaseText, "\""]);
tallied({ran, Status, #tally{cases = Cases, failed = Failed, passed_over = PassedOver,
                             outside = Outside}}, _CaseText) ->
    io:format("~ts~n", [[plural(Cases, "case"), ", ", integer_to_list(Failed), " failed",
                         [[", ", integer_to_list(PassedOver), " passed over"] || PassedOver > 0],
                         [[", ", plural(Outside, "fault"), " outside a case"] || Outside > 0]]]),
    Status.

plural(1, Noun) -> ["1 ", Noun];
plural(Count, Noun) -> [integer_to_list(Count), " ", Noun, "s"].

added(#tally{cases = Cases, failed = Failed, passed_over = PassedOver, outside = Outside,
             is_named = IsNamed},
      #tally{cases = CasesAcc, failed = FailedAcc, passed_over = PassedOverAcc,
             outside = OutsideAcc, is_named = IsNamedAcc}) ->
    #tally{cases = Cases + CasesAcc, failed = Failed + FailedAcc,
           passed_over = PassedOver + PassedOverAcc, outside = Outside + OutsideAcc,
           is_named = IsNamed andalso IsNamedAcc}.

%% Report §12.5, §11.2: hangup sent to the node that holds the directory's
%% `ernest.pid`, which reads its configuration again; the directory is read
%% first as the node reads it at a reload, making no certificate, so that
%% one the node would refuse is refused here, with the node's refusal, and
%% not signaled. The status 0 says that the signal was delivered.
reload(Options, [], _ErrorDevice) ->
    ConfigDir = required_config_dir(Options),
    _ = ern_node:read(ConfigDir, left),
    ern_node:signaled(ConfigDir, ern_os:signal_number('Hangup')),
    0.

%% Report §8.6, §12.5, §11.2: termination sent to the node that holds the
%% directory's `ernest.pid`, which ends in order; the status says that the
%% node has ended, which the job waits for on the node's lock, with no time
%% of its own.
stop(Options, [], _ErrorDevice) ->
    ern_node:stopped(required_config_dir(Options)),
    0.

%% Report §11.9: `ern unpack`, started in its root package, the working
%% directory, whose manifest's entries and `--verbose` the job's Erlang
%% half holds (ern_unpack:given/1, ern_unpack:verbose/1) for its Ernest,
%% `Ernest.Unpack`, which the shell's build holds and is loaded as the
%% shell's is, and runs as `ern run` runs an entry point; started where
%% there is no manifest it is refused. Its status is 1 where it refused
%% anything (§11.8), which its `Os.exit` gives.
unpack(Options, [], ErrorDevice) ->
    lists:keymember(root_package, 1, Options)
        orelse ern_job:refused("package.conf", enoent),
    ern_unpack:given([Entry || {package_entry, Entry} <- Options]),
    ern_unpack:verbose(lists:member(verbose, Options)),
    run_toolchain(['Ernest', 'Unpack'], [], ErrorDevice).

%% Report §11.9: a job's Ernest of the toolchain's own, the module
%% Namespace of the shell's build, loaded as the shell's is and its `main`
%% run as `ern run` runs an entry point; a tree whose shell is not built is
%% refused. Report §8.5: the top-level bindings of Also, units its host
%% half calls that its Ernest does not, are evaluated with its own at the
%% run's start, as a program's are.
run_toolchain(Namespace, Also, ErrorDevice) ->
    run_started(),
    ErlangModule = ern_namespace:erlang_module(Namespace),
    case ern_code:ensure_loaded(ErlangModule) of
        {module, ErlangModule} -> ok;
        _ -> ern_job:fail(shell_not_built())
    end,
    %% report §11.1: the unit names its functions by their position
    {Main, 0} = ern_code:function(ErlangModule, Namespace ++ [main]),
    Site = entry_site(Namespace, main),
    RunOptions = reporting_options(#{init => init_fun(Also ++ [ErlangModule])}, ErrorDevice),
    report_outcome(ErrorDevice, Site,
                   ern_rt:run_main(fun() -> ErlangModule:Main() end, Site, RunOptions)).

%% Report §11.9: `ern install` and `ern uninstall`, whose command the job's
%% Erlang half holds (ern_installation:given/2) with the device the build
%% writes on, and whose `--verbose` the rules they share with `ern unpack`
%% hold (ern_unpack:verbose/1), for their Ernest, `Ernest.Install`, which the shell's build
%% holds and is loaded and run as `ern unpack`'s is (run_toolchain/3). The
%% status is 1 where the job refused anything or its build failed (§11.8),
%% which its `Os.exit` gives. Report §11.4: the host half lays out the
%% packages' manual pages by libs/markdown, whose code runs as a program's
%% does, its bindings evaluated first, as in_runtime/2 has them for `ern
%% doc --man`.
install(Options, Arguments, ErrorDevice) ->
    Path = case Arguments of
               [Given] -> Given;
               [] -> none
           end,
    ern_unpack:verbose(lists:member(verbose, Options)),
    ern_installation:given({install, Path}, ErrorDevice),
    run_toolchain(['Ernest', 'Install'], ['ern@markdown'], ErrorDevice).

uninstall(Options, [Name], ErrorDevice) ->
    ern_unpack:verbose(lists:member(verbose, Options)),
    ern_installation:given({uninstall, Name}, ErrorDevice),
    run_toolchain(['Ernest', 'Install'], ['ern@markdown'], ErrorDevice).

%% Report §11.2, §11.3: `ern config`, `ern reload` and `ern stop` name the
%% configuration directory they act on, which they require.
required_config_dir(Options) ->
    case proplists:get_value(config_dir, Options) of
        undefined -> ern_job:form_fail("--config-dir is required: it names the configuration"
                                       " directory");
        ConfigDir -> ConfigDir
    end.

%% Report §11.3: the configuration directory made, its `listen` the one
%% --listen gives or none, and the creation said on standard error, or one
%% that is there read, and the node's public key printed, which another
%% node's configuration lists; or, given --peer-dir, the node of that
%% directory listed among the directory's peers, and nothing printed.
config(Options, [], ErrorDevice) ->
    ConfigDir = required_config_dir(Options),
    case proplists:get_value(peer_dir, Options) of
        undefined ->
            Listen = proplists:get_value(listen, Options, none),
            Public = ern_node:create(ConfigDir, Listen, ern_build:saying(ErrorDevice)),
            io:format("~ts", [Public]);
        PeerDir ->
            proplists:is_defined(listen, Options)
                andalso ern_job:form_fail("--listen and --peer-dir are not given together:"
                                          " --peer-dir creates no directory"),
            ern_node:add_peer(ConfigDir, PeerDir)
    end,
    0.

%% Report §11.2: the shell is the entry process, and a file's entry point is
%% spawned beside it, so §8.6 ends the program when the shell ends and not
%% when that entry point returns. The shell spawns it itself, through the
%% front end, after it has subscribed to faults (E.21); what the runner does is load
%% the modules, put their interfaces in the session's scope, and run their
%% initializers (§8.5) before the shell starts.
shell(Options, Rest, ErrorDevice) ->
    run_started(),
    %% report §11.2: an attached shell takes no file and no load path, which
    %% are the node's, and needs `--config-dir`, which lists the peer it names
    case proplists:get_value(attach, Options) of
        undefined -> ok;
        _ -> attachable(Options, Rest)
    end,
    %% report §11.7: the shell takes no --verbose, and says nothing of what
    %% it reads
    Say = fun ern_build:unsaid/1,
    %% report §11.2, §4.2: the shell's modules, `Ernest.Shell` and those
    %% under it, are loaded from build/shell as each is first called
    %% (ern_code:ensure_loaded/1), and a node's start loads them whole
    %% (shell_build/0)
    ErlangModule = ern_namespace:erlang_module(['Ernest', 'Shell']),
    case ern_code:ensure_loaded(ErlangModule) of
        {module, ErlangModule} -> ok;
        _ -> ern_job:fail(shell_not_built())
    end,
    Attach = proplists:get_value(attach, Options, none),
    %% report §8.5: the shell's own modules are initialized as a program's
    %% are, before those of the file it loads
    {Init, LoadPath} =
        case Rest of
            [] ->
                %% report §11.2: an attached shell's own node holds the
                %% terminal and the operator's files, and its entry point is
                %% the local half, which spawns the session on the peer; it
                %% read no manifest, so its source root is `--source-root`'s
                %% or the working directory
                GivenLoadPath = ern_build:load_path(Options),
                host_path(GivenLoadPath),
                ern_shell:loaded(#loaded{load_path = GivenLoadPath,
                                         source_root = shell_source_root(Options, "."),
                                         config_startup = config_startup(Options),
                                         attach = Attach}),
                {init_fun([ErlangModule]), GivenLoadPath};
            [File] ->
                given_file(File),
                compiled_given("shell", File, Options),
                {Namespace, FileLoadPath, Loaded} = program(File, Options, Say),
                Entry = shell_entry(Options, Namespace),
                ern_shell:loaded(#loaded{load_path = FileLoadPath,
                                         source_root = shell_source_root(Options, File),
                                         interfaces = interfaces(Loaded),
                                         program = program_modules(
                                                     Loaded,
                                                     hd(ern_build:directories(FileLoadPath))),
                                         entry = Entry,
                                         config_startup = config_startup(Options)}),
                {init_fun(Loaded ++ [ErlangModule]), FileLoadPath}
        end,
    %% report §11.2: the sinks are the screen's, which the shell names
    Sink = fun(Bytes) -> ern_shell:to_screen(Bytes) end,
    %% report §11.1: the unit names its functions by their position
    {EntryName, EntrySite} = case Attach of
                                 none -> {main, <<"Ernest.Shell.main">>};
                                 _ -> {attach, <<"Ernest.Shell.attach">>}
                             end,
    {Main, 0} = ern_code:function(ErlangModule, ['Ernest', 'Shell', EntryName]),
    Run = fun(Node) ->
              %% report §11.2, Appendix E.27: an attached shell's own node
              %% tells no peer how busy it is, and says nothing of its
              %% session's node's end or loss
              Attach =:= none
                  orelse ern_carrier:attaching(unicode:characters_to_binary(Attach)),
              %% report §11.2: Os.exit faults the process that calls it
              ern_rt:run_main(fun() -> ErlangModule:Main() end, EntrySite,
                              Node#{stdout => Sink, stderr => Sink, init => Init,
                                    exit => fault, flush => fun ern_shell:flush_screen/0})
          end,
    Outcome = with_config_dir(Options, LoadPath, Say, Run),
    %% report §11.2, §11.8: an attached shell's end, its line said and its
    %% status given by its local half's Os.exit (Appendix E.23)
    report_shell_outcome(ErrorDevice, Outcome).

%% Report §11.2, §11.9: where the shell finds a module's source: the root
%% `--source-root` names, or else the root package's `src` where the shell
%% read a manifest and the package has one, then for a shell given a file
%% the root of the loaded module where that root holds the source the file
%% records (recorded_root/1), and the working directory otherwise; a path
%% under the toolchain's own roots takes that root, as a build's does. An
%% attached shell reads no manifest and is given no file, Path being the
%% working directory.
shell_source_root(Options, Path) ->
    Default = case [Src || {root_package, Dir} <- Options, Src <- [filename:join(Dir, "src")],
                           filelib:is_dir(Src)] of
                  [Src] -> Src;
                  [] -> recorded_root(Path)
              end,
    ern_build:source_root(Options, Path, Default).

%% Report §11.2, §11.1: the root of the loaded module File, the directory
%% reached from it by going up one directory per segment of its namespace,
%% where the source the file records, from that root, is a file under it;
%% the working directory otherwise, and for an attached shell's ".".
recorded_root(".") ->
    ".";
recorded_root(File) ->
    case ern_build:interface_chunk(compiled(File)) of
        {ok, #{interface := #interface{namespace = Namespace}, source_path := SourcePath}} ->
            Root = ern_job:root_of(ern_job:absolute(File), Namespace),
            Source = ern_job:absolute(filename:join(Root,
                                                    unicode:characters_to_list(SourcePath))),
            case ern_job:relative(Source, Root) =/= outside andalso filelib:is_regular(Source) of
                true -> Root;
                false -> "."
            end;
        _ ->
            "."
    end.

%% Report §11.2: `--attach` takes no file, `--main`, `--load-path`,
%% `--libs-dir` or `--package-dir`, each refused naming it, and needs
%% `--config-dir`.
attachable(Options, Rest) ->
    Rest =:= [] orelse ern_job:form_fail("a file is not taken with --attach: the node's program"
                                         " runs there, and :load loads a module"),
    lists:foreach(fun({Option, Why}) ->
                      not lists:keymember(Option, 1, Options)
                          orelse ern_job:form_fail([long_name(shell_options(), Option),
                                                    " is not taken with --attach: ", Why])
                  end, [{main, "the node's program runs there"},
                        {load_path, "the load path is the node's"},
                        {libs_dir, "the load path is the node's"},
                        {package_dir, "the load path is the node's"}]),
    has_config_dir(Options)
        orelse ern_job:form_fail("--attach needs --config-dir, which lists the peer it names").

%% Report §8.3: whether the run was given `--config-dir`, which gives it a
%% configuration directory, a key and peers.
has_config_dir(Options) ->
    proplists:is_defined(config_dir, Options).

%% Report §8.3, §8.7, §12.5, §11.2: a run given `--config-dir` has a
%% configuration directory, a key and peers: its directory checked and read
%% before anything of it runs, its carrier started once the bindings have
%% their values, which the run's options carry (ern_rt:run_main/3), and its
%% `ernest.pid` removed at its end, however it ends, a start refused once
%% the file is written among the ways; a run without it has none. The
%% directory is held absolute from the node's start, since a doc example's
%% run sets the host's working directory (ern_examples:in_directory/3) and
%% a reload reads the directory again (ern_carrier:reload/0); a path a
%% refusal names is still written from the working directory (§11.5). Where
%% the launcher asks for the host's flags (config_dir_flags/0), they are
%% answered and nothing runs, and a run whose `--config-dir` was a
%% program's word answers none. Say says each module the node's start reads
%% (§11.2, --verbose).
with_config_dir(Options, LoadPath, Say, Run) ->
    with_config_dir(Options, LoadPath, Say, program, Run).

%% The same, Holds bare for `ern run`'s bare node, which is refused where
%% it does not listen (§8.7, §11.2) before the host's flags are answered,
%% so that the launcher's second start says the refusal, and program for
%% every other run. Report §8.7, §11.2: a shell's with no `.erc` is a bare
%% node with a prompt, which dials from its prompt and is not refused
%% without `listen`.
with_config_dir(Options, LoadPath, Say, Holds, Run) ->
    case proplists:get_value(config_dir, Options) of
        undefined ->
            %% report §12.5, §11.2: the launcher's first start runs no
            %% program, which would read the standard input the second's
            %% is given and make its effects twice
            persistent_term:get({?MODULE, flags}, false) andalso throw({config_dir_flags, []}),
            Run(#{});
        Given ->
            ConfigDir = ern_job:absolute(Given),
            %% the configuration is read first: one the first start could not
            %% read gave it no flags, and its refusal is what is said
            Read = ern_node:read(ConfigDir),
            listens(Holds, ConfigDir, Read),
            case persistent_term:get({?MODULE, flags}, false) of
                true -> throw({config_dir_flags, ern_carrier:boot_flags(Read)});
                false -> run_configured(ConfigDir, Read, LoadPath, Say, Run)
            end
    end.

%% Report §8.7, §11.2: a bare node listens, since it never dials, and one
%% whose `ernest.conf` has no `listen` is refused at its start.
listens(bare, ConfigDir, #configuration{listen = none}) ->
    ern_job:fail("a bare node listens: " ++ ern_job:shown(ern_node:file(ConfigDir, conf))
                 ++ " has no listen");
listens(_Holds, _ConfigDir, _Configuration) ->
    ok.

%% A run given `--config-dir`, from its configuration read.
run_configured(ConfigDir, Read, LoadPath, Say, Run) ->
    ern_carrier:booted()
        orelse ern_job:fail("the host's distribution was not started, which ern starts"
                            " where the command line holds --config-dir"),
    Configuration = ern_node:start(ConfigDir, Read),
    try
        %% report §8.7: a node carries the shell of its build of `ern` and
        %% its whole build, so that a function a peer spawns finds its
        %% code, a shell's of that build among them; nothing of either is
        %% initialized because a peer asked
        shell_build(),
        whole_build(LoadPath, Say),
        %% report §8.7: its peers listed from its start, so that a find or a
        %% spawn in an initializer is a peer's, which no connection reaches
        %% yet
        ok = ern_carrier:list(Configuration),
        Run(#{carrier => fun() -> ern_carrier:start(Configuration) end})
    after
        %% report §8.7, §12.5: a node stops in order; its ernest.pid goes
        %% once its process has ended
        ern_carrier:depart(),
        ern_node:stop()
    end.

%% Report §11.2: `--main` names a function of the file the job is given, and
%% none is.
no_main_file(shell) ->
    "--main names the function to spawn from the file the shell loads, and no file is given";
no_main_file(run) ->
    "--main names the entry point of the file run, and no file is given: a bare node has none".

%% Report §11.2: every fault on standard error as it happens, a line each:
%% the process as `Io.show` writes it (ern_show:show/2), its spawn site and
%% the cause, the entry process's by its site alone, an initializer's
%% binding's among them (§8.5); after the cause, where a call carried the
%% fault from its callee or the cause says how the callee ended, the
%% callee's site (§6.6), where a compute or a call carried it from a peer,
%% the peer's name (§6.6, §8.7), and for a process a peer spawned, the
%% peer, named as a node's line names it (§12.5), since the site is the
%% spawner's; then Suffix, `ern test`'s case (cases_launch/6); and beneath
%% it the fault's trace (§7.3, ern_show:indented_trace/1). It goes through
%% standard error's process, so that it keeps its place among what the
%% program wrote there, and is flushed with it when the program ends.
%%
%% The runtime's own subscriber of Process.subscribeFaults (Appendix E.21),
%% given the peer's node or none, by which a peer a reload has removed since
%% is named as a node's line names one not listed, where the report's
%% `spawnedBy` is `None`. Where standard error is neither a terminal nor a
%% service manager's journal, each line begins with the moment the fault was
%% met, the report's `time`, in UTC as RFC 3339 writes it. A fault of a
%% process Test.faults or Test.faultsWith started never comes here, the
%% runtime telling no one of it (Appendix E.24, ern_rt:expected/1). Report §12.4: beneath a
%% deadlock's trace, the processes it left waiting (left_waiting/1).
report_fault({'FaultReport', Process, Site, Cause, Restarted, Trace, _, Callee, From, Time},
             Peer, Stamped, Suffix) ->
    Faulted = case {Restarted, ending(Process)} of
                  {true, _} -> <<" faulted, restarted: ">>;
                  {false, faulted} -> <<" faulted: ">>;
                  {false, host} -> <<" ended by the host: ">>
              end,
    SpawnedBy = case Peer of
                    none -> [];
                    _ -> [", spawned by ", ern_carrier:named(Peer)]
                end,
    Of = case ern_rt:entry_process() of
             Process -> [];
             _ -> ["the process ", ern_show:show(process, Process), " of "]
         end,
    ern_rt:send(ern_rt:system_process(stderr),
                iolist_to_binary([ern_job_line:stamp(Stamped, Time), Of,
                                  ern_show:controls(Site, line), Faulted,
                                  ern_show:controls(Cause, line), carried(Callee, From),
                                  SpawnedBy, Suffix, "\n",
                                  ern_show:indented_trace(Trace),
                                  left_waiting(Process)])).

%% Report §11.2, §6.9: how the process a fault's report names ended, read
%% as the reaper reports it: `host` where the host ended it and it met no
%% fault, which its line says `ended by the host` for, and `faulted`
%% otherwise (ern_rt:is_ended_by_host/1).
ending(Process) ->
    case ern_rt:is_ended_by_host(Process) of
        true -> host;
        false -> faulted
    end.

%% Report §11.2, §6.6, §8.7: what follows a fault's cause on its line, a
%% report's and a test's alike: the callee's site where a call carried the
%% fault from its callee, or where the cause says how the callee ended
%% (Appendix E.21), then the peer's name where a compute, or a call of a
%% callee on the peer, carried it from the peer, each escaped as a site is.
carried(Callee, From) ->
    [case Callee of
         {'Some', {'Faulted', Site}} ->
             [", the fault of the callee ", ern_show:controls(Site, line)];
         {'Some', {'Ended', Site}} -> [", the callee ", ern_show:controls(Site, line)];
         'None' -> []
     end,
     case From of
         {'Some', Name} -> [", on the peer ", ern_show:controls(Name, line)];
         'None' -> []
     end].

%% Report §12.4, §11.2: the lines of the processes a deadlock left waiting
%% beside the process it faulted, indented as a trace's frames are, beneath
%% the trace; none for any other fault.
left_waiting(Process) ->
    [["    ", Line, "\n"] || Line <- ern_rt:left_waiting(Process)].

%% The options of a launch that reports its faults. From the command line the
%% program writes to the process's own standard output and standard error,
%% through ports that learn when a stream has gone (report §12.1), and a
%% fault line, and the runtime's line of the end's wait (§8.6), carries
%% its time where standard error is neither a terminal nor a journal
%% (§11.2); in a test, standard error is the test's device. Each fault is
%% reported by fault_reporter/0's line, or by Faults where the launch gives
%% its own reporter (cases_launch/6).
reporting_options(RunOptions, ErrorDevice) ->
    Report = fault_reporter(),
    reporting_options(RunOptions, fun(FaultReport, Peer) -> Report(FaultReport, Peer, []) end,
                      ErrorDevice).

reporting_options(RunOptions, Faults, ErrorDevice) ->
    case persistent_term:get({?MODULE, streams}, device) of
        fds ->
            RunOptions#{faults => Faults, say => fun ern_carrier:say/1, stdout => {fd, 1},
                        stderr => {fd, 2}};
        device ->
            RunOptions#{faults => Faults,
                        stderr => fun(Bytes) -> file:write(ErrorDevice, Bytes) end}
    end.

%% A fault's line as report_fault/4 writes it, with what `ern test` writes
%% after everything else it names (cases_launch/6), stamped where the lines
%% of a launch from the command line are.
fault_reporter() ->
    Stamped = case persistent_term:get({?MODULE, streams}, device) of
                  fds -> ern_job_line:is_stamped();
                  device -> false
              end,
    fun(FaultReport, Peer, Suffix) -> report_fault(FaultReport, Peer, Stamped, Suffix) end.

%% Report §11.2: whether standard error is a service manager's journal,
%% which systemd says by JOURNAL_STREAM, the device and inode of the
%% stream it gave, so that a stream a shell has since redirected is not.
is_journal() ->
    case {os:getenv("JOURNAL_STREAM"), file:read_file_info("/dev/stderr")} of
        {false, _} -> false;
        {Stream, {ok, #file_info{major_device = Device, inode = Inode}}} ->
            Stream =:= integer_to_list(Device) ++ ":" ++ integer_to_list(Inode);
        _ -> false
    end.

%% Report §11: a compiled module's bytes, or the refusal of a file that is
%% none, named as the user named it and not by what it holds. A module the
%% host compiled from another language holds no interface, and is none.
compiled(File) ->
    compiled(File, none).

%% The same, of the file's bytes as the job read them before, or none.
compiled(File, Read) ->
    Beam = read_once(File, Read),
    case ern_chunk:read(Beam, ern_interface:chunk_name()) of
        {ok, _} -> Beam;
        _ -> ern_job:fail(File ++ " is not a compiled module")
    end.

%% Report §11.2: a file's bytes, as the job read them before, or read now,
%% where it read none or loaded them already, on another load path; one it
%% could not read refused as ern_job:read/1 refuses it.
read_once(_File, {ok, Bytes}) -> Bytes;
read_once(File, {error, Error}) -> ern_job:refused(File, Error);
read_once(File, _NoneOrTaken) -> ern_job:read(File).

%% Report §11.2: the file File, given to the job Job, is refused where it is
%% no `.erc`, a module's source with what builds it (built_first/3).
compiled_given(Job, File, Options) ->
    case filename:extension(File) of
        ".erc" -> ok;
        ".ern" -> ern_job:fail(File ++ " does not end in .erc" ++ built_first(Job, File, Options));
        _ -> ern_job:fail(File ++ " does not end in .erc")
    end.

%% Report §11: a file a job that takes a file alone is given, which reaches
%% a regular file, a link followed; it is refused otherwise, and not opened.
given_file(File) ->
    case ern_job:path_kind(File) of
        regular -> ok;
        Kind -> ern_job:given_refused(File, Kind)
    end.

%% The module of a `.erc` that is a regular file, its load path, and every
%% module loaded for it: the file's own dependencies first (report §11.2,
%% §4.2), each said by Say as it is read (--verbose).
program(File, Options, Say) ->
    {Program, _} = program(File, Options, Say, #holding{}),
    Program.

%% The same, where Holding holds the units the job loaded before, taken as
%% held where the module's load path is theirs, and beside the result what
%% the job holds after it on that load path.
program(File, Options, Say, #holding{read = Read} = Holding) ->
    Absolute = ern_job:absolute(File),
    {Namespace, Read1} = case maps:get(Absolute, Read, none) of
                             {taken, Holds} ->
                                 {Holds, Read};
                             Bytes ->
                                 Beam = compiled(File, Bytes),
                                 {given_namespace(File, Beam, Options),
                                  Read#{Absolute => {ok, Beam}}}
                         end,
    ModuleRoot = ern_job:root_of(Absolute, Namespace),
    %% report §11.2: the path shape of §11.1 holds for each directory
    %% between the root and the file and for the file's name, refused as
    %% `ern build` refuses a source's, before the path is held to the
    %% namespace
    Relative = ern_job:relative(Absolute, ModuleRoot),
    shaped_under(File, Relative),
    Placed = ern_namespace:module_path(Namespace) ++ ".erc",
    Relative =:= Placed
        orelse ern_job:fail([File, " is not at ", Placed, ", the path of its namespace ",
                             ern_namespace:text(Namespace)]),
    Given = ern_build:load_path(Options),
    %% report §11.9: a file at a named package's namespace outside that
    %% package's build, in the words of one found there, and one in a
    %% named package's build at another namespace, is refused before
    %% anything runs
    case ern_build:form_out_of_place(Absolute, Namespace, Given) of
        none -> ok;
        Refusal -> ern_job:fail(Refusal)
    end,
    LoadPath = ern_build:with_root(ModuleRoot, Given),
    host_path(LoadPath),
    Held = case Holding of
               #holding{load_path = LoadPath, held = Taken} -> Taken;
               #holding{} -> #{}
           end,
    Takes = case has_config_dir(Options) of
                true -> whole;
                false -> given
            end,
    Reading = #reading{reader = program, stdlib_hash = ern_prelude:stdlib_hash(), say = Say,
                       package = proplists:get_value(root_package, Options, none),
                       takes = Takes},
    #loading{units = Loaded, held = Held1, read = Read2} =
        reach(Namespace, [], LoadPath, #loading{held = Held, read = Read1}, Reading),
    not_hiding(Loaded, LoadPath, Reading),
    {{Namespace, LoadPath, Loaded}, #holding{load_path = LoadPath, held = Held1, read = Read2}}.

%% The namespace of the module a `.erc` given to a job holds.
given_namespace(File, Beam, Options) ->
    case ern_build:interface_chunk(Beam) of
        {ok, #{interface := #interface{namespace = Found}}} ->
            Found;
        {error, Error} ->
            %% report §11.9: the load path's refusals stand before that of
            %% another build's form
            _ = ern_build:load_path(Options),
            chunk_refused(File, Beam, Error)
    end.

%% Report §11.1, §11.2: each component of a `.erc`'s path from its root,
%% Relative, of the path shape, the refusal naming the file from the
%% working directory (§11.5).
shaped_under(File, Relative) ->
    Shown = ern_job:shown(File),
    lists:foreach(fun(Component) -> ern_build:shape(Shown, Component) end,
                  filename:split(filename:rootname(Relative))).

%% Report §11.2: an Erlang module a `foreign fn` names is the host's own or
%% a `.beam` in a directory of the load path, the host's own found first.
%% The working directory, which the host puts on its code path, is neither,
%% unless it is a root of the load path; start/0 has taken it off. A
%% library's shim is the toolchain's and so the host's own, which the
%% library's build, put ahead of the program's roots at the run's start
%% (ern_code:load_runtime/0), keeps found first, and which is not put there
%% again. A directory that gives up the application of its name
%% (ern_build:gives_up_application/1) is given in the form by which the host
%% names none.
%% Appendix E.28: the load path is kept, where Code.load finds the modules
%% a module it loads uses (ern_build:load_path/0).
host_path(LoadPath) ->
    ern_build:set_load_path(LoadPath),
    Libraries = ern_tree:libraries(),
    GivesUp = ern_build:gives_up_application(LoadPath),
    ok = code:add_pathsz([case GivesUp(Dir) of
                              true -> ern_code:without_application(Dir);
                              false -> Dir
                          end || Dir <- ern_build:directories(LoadPath),
                                 not lists:member(Dir, Libraries)]).

%% Report §11.2: the interfaces of the modules loaded, which the shell puts
%% in the session's scope, each with the hash of the source it was compiled
%% from, which `:reload` compares against the source it finds; both are in
%% the `ErnI` chunk of the `.erc` it came from (§11.1), as the load read it
%% (ern_code:chunk/1).
interfaces(Loaded) ->
    [{Interface, Hash} || ErlangModule <- lists:reverse(Loaded),
                          {ok, #{interface := Interface, source_hash := Hash}}
                              <- [ern_code:chunk(ErlangModule)]].

%% Report §11.2: the namespaces of the loaded modules whose compiled forms
%% lie under the file's own root, the program the shell runs, and not a
%% library's on another root of the load path.
program_modules(Loaded, ModuleRoot) ->
    [Namespace
     || {#interface{namespace = Namespace}, _}
            <- interfaces([ErlangModule || ErlangModule <- Loaded,
                                           lists:prefix(ModuleRoot ++ "/",
                                                        code:which(ErlangModule))])].

%% Report §11.2: the startup file of the configuration directory of §11.3,
%% run only where `--config-dir` names that directory; none otherwise. The
%% person's the shell finds itself.
config_startup(Options) ->
    case proplists:get_value(config_dir, Options) of
        undefined -> none;
        ConfigDir -> filename:join(ConfigDir, "startup")
    end.

%% Report §12: a run's start, before it reads a file of its own: the host's
%% signals quieted, and the toolchain's own Erlang of the run's side loaded
%% (ern_code:load_runtime/0). A library in C that does not load is refused
%% here, by its path and the way out.
run_started() ->
    quiet_signals(),
    case ern_code:load_runtime() of
        ok ->
            ok;
        no_library ->
            ern_job:fail([ern_tree:build("runtime/priv/ern_fs_open.so"),
                          " does not load; make builds it for this machine and its Erlang/OTP"])
    end.

%% Report §8.6, §12.4: the host's termination and hangup end the program as the
%% end of its entry process does, and the runtime prints nothing of its own
%% about them (ern_signals).
quiet_signals() ->
    ok = ern_signals:install(),
    %% the job's handler stands at warning from the job's start, the
    %% launcher's first start's among them (ern_out:logged/0), so the level
    %% set here matters only in a host that took no streams, a test's, whose
    %% handler, the host's own, would write the host's note about a signal,
    %% logged at notice level; a warning or an error from the host still
    %% comes through, but the reports said otherwise (said_otherwise/2,
    %% installed by job/6)
    _ = logger:set_handler_config(default, level, warning),
    ok.

%% Report §12.1, §7.4, §12.5: the host's own report of a spawn beyond its
%% limit of processes, which the job would write on standard error as the
%% host formats it (report §11), is dropped: the spawn faults its asker,
%% whose fault's line says it (§11.2). So are the reports of what such a
%% spawn ends in the host's own processes, a supervisor's child it could
%% not start and a process of the host's the spawn ended, the start of a
%% socket's processes over TLS and a node's handshake among them: the
%% operation answers, and the node says a connection it refused
%% (ern_tls_dist).
%%
%% Report §12, §11.2: so are the host's loader's report of a file it could
%% not read, a unit's or one that is no module's, an application's `.app`
%% at the limit of open files among them (unread_module/1), and the
%% emulator's of a unit's code it refuses, as a job loads the unit or asks
%% of its code (ern_chunk:is_loadable/2): the job refuses the file as no
%% compiled module, `ern build` compiles its source again, Code.load
%% answers `Invalid` (unit_refused/1), or a value holds the host's reason.
%% Report §11, §12.3: either's report of an Erlang module's file is
%% written, a foreign function's module's among them, whose reason the
%% call's cause does not hold.
%%
%% Report §12.5, §11.8: the host's process of a node's connections, ended
%% by a spawn beyond the limit as the node dials, ends the host after it,
%% and its report and every one after it, of what the host ends on its
%% way, are dropped: the host's line says it. The filter runs in that
%% process as it ends, before any process can see the loss, and the job's
%% end waits for the host's from then on (host_end/0).
%%
%% Report §11, §12.3: of a module's `on_load` function that failed, the
%% host's warning is dropped where it repeats the last one written of the
%% module, which Warned holds (is_new_warning/3). Where the function raised,
%% the emulator's report of the process that ran it, whose outermost frame
%% is the host's loader's, is dropped: the warning holds the raise too.
%%
%% Report §11, Appendix E.18: the host's report of a crash of its process
%% of a connection over TLS, and its supervisor's report of the child it
%% lost, are dropped: both may hold a listener's whole key, where that
%% process ends as it is given the pair. ern_tcp gives it no pair known to
%% end it (ern_tcp's pair/1), and the handshake's failure is answered.
-spec said_otherwise(logger:log_event(), ets:table()) -> logger:filter_return().
said_otherwise(#{msg := {report, #{label := {gen_server, terminate}, name := net_kernel,
                                   reason := {system_limit, _}}}}, _) ->
    persistent_term:put({?MODULE, host_ends}, true),
    ok = logger:set_primary_config(level, none),
    stop;
said_otherwise(#{msg := {"~s~n", ["Too many processes\n"]},
                 meta := #{error_logger := #{emulator := true}}}, _) ->
    stop;
said_otherwise(#{msg := {report, #{label := {supervisor, start_error}, report := Report}}}, _) ->
    case proplists:get_value(reason, Report) of
        {'EXIT', {system_limit, _}} -> stop;
        _ -> ignore
    end;
said_otherwise(#{msg := {"Error in process " ++ _, [_ | Args]},
                 meta := #{error_logger := #{emulator := true}}}, _) ->
    case lists:last(Args) of
        {system_limit, [{erlang, Spawn, _, _} | _]}
          when Spawn =:= spawn; Spawn =:= spawn_link; Spawn =:= spawn_opt;
               Spawn =:= spawn_monitor -> stop;
        {_, [_ | _] = Frames} ->
            case is_on_load_runner(lists:last(Frames)) of
                true -> stop;
                false -> ignore
            end;
        _ -> ignore
    end;
said_otherwise(#{msg := {report, #{label := {error_logger, warning_msg},
                                   format := "The on_load function for module " ++ _,
                                   args := [Module, Reason, Depth]}}}, Warned) ->
    %% the text the reader sees after the module's name, bounded by the
    %% host's depth, and never the whole reason
    try is_new_warning(Warned, Module,
                       iolist_to_binary(io_lib:format("~P", [Reason, Depth]))) of
        true -> ignore;
        false -> stop
    catch
        %% the host takes out a filter that raises, as this one would where
        %% a job's table has ended with the job, in a test's host
        error:_ -> ignore
    end;
said_otherwise(#{msg := {report, #{label := {erl_prim_loader, file_error},
                                   report := Report}}}, _) ->
    case unread_module(Report) of
        true -> ignore;
        false -> stop
    end;
said_otherwise(#{msg := {report, #{label := {proc_lib, crash}, report := [Crash | _]}}}, _)
  when is_list(Crash) ->
    case lists:keyfind(initial_call, 1, Crash) of
        {initial_call, {ssl_gen_statem, init, _}} -> stop;
        _ -> ignore
    end;
said_otherwise(#{msg := {report, #{label := {supervisor, child_terminated},
                                   report := Report}}}, _) when is_list(Report) ->
    case lists:keyfind(supervisor, 1, Report) of
        {supervisor, {_, tls_dyn_connection_sup}} -> stop;
        _ -> ignore
    end;
said_otherwise(#{msg := {"~s~n", ["beam/beam_load.c(" ++ Report]},
                 meta := #{error_logger := #{emulator := true}}}, _) ->
    case unit_refused(Report) of
        true -> stop;
        false -> ignore
    end;
said_otherwise(_Event, _) ->
    ignore.

%% Report §11, §12.3: whether a stack's outermost frame is of the function
%% in which the host's loader runs a module's `on_load` function, known by
%% the loader's function that holds it, since the compiler makes the rest
%% of its name, `'-schedule_on_load/4-fun-0-'`. The host keeps a stack's
%% innermost eight frames before a launch and 64 from it (ern_rt:run_main/3),
%% so one that raises beneath more has its report written.
is_on_load_runner({code_server, Function, _, _}) when is_atom(Function) ->
    lists:prefix("-schedule_on_load/", atom_to_list(Function));
is_on_load_runner(_Frame) ->
    false.

%% Report §11: whether Text differs from the last warning written of Module,
%% and it is then the last. The host logs each warning in a process of its
%% own, so two may ask at once, and one operation on the table answers each:
%% of two with one new text, one is written.
is_new_warning(Warned, Module, Text) ->
    ets:insert_new(Warned, {Module, Text})
        orelse ets:select_replace(Warned, [{{Module, '$1'}, [{'=/=', '$1', Text}],
                                            [{{Module, Text}}]}]) =:= 1.

%% Report §11.1, §12.3: whether the emulator's report of a refused load
%% names a unit, a module `ern@`. The emulator names the module it was
%% asked to load as, whatever the file holds, `module 'ern@top'` or
%% `function 'ern@top':main/0`, the atom quoted as it writes one, so a
%% `.erc` is named by its unit's name. A foreign function names no unit
%% (§11.1), so its module's report is never one.
unit_refused(Report) ->
    case string:split(Report, "Error loading ") of
        [_, "module 'ern@" ++ _] -> true;
        [_, "function 'ern@" ++ _] -> true;
        _ -> false
    end.

%% Report §11, §12.3: whether the host's loader's report of a file it could
%% not read names an Erlang module's, a `.beam` of no unit's name. The
%% report is one text, `File operation error: eacces. Target: ` with the
%% file, and `. Function: read_file. ` after it.
unread_module(Report) ->
    case string:split(Report, ". Target: ") of
        [_, Rest] ->
            File = filename:basename(hd(string:split(Rest, ". Function: ", trailing))),
            filename:extension(File) =:= ".beam" andalso not lists:prefix("ern@", File);
        _ ->
            false
    end.

%% Report §11.2: the status a running program ends `ern` with, and what it
%% prints of its entry process's end, whose site is Site: nothing when it
%% returned, `killed` when it was killed, its fault, nothing for a signal,
%% whose status is 128 plus its number, and nothing for Os.exit, whose
%% status is its own. The line of a kill is written as a fault's is, its
%% time first where the lines are stamped, then the site (report_fault/4),
%% on the job's standard error, since the launch has ended.
report_outcome(_ErrorDevice, _Site, ok) -> 0;
report_outcome(_ErrorDevice, _Site, {exit, Status}) -> Status;
%% report §12.5, §11.8: a run that could not start, a node whose carrier did
%% not, is the job's refusal, said in the job's line form with status 1
report_outcome(_ErrorDevice, _Site, {refused, Text}) ->
    ern_job:fail(unicode:characters_to_list(Text));
%% report §12.1, §11.8: keys that can no longer be read, or a stream that
%% can no longer be written, by the hangup's signal where the terminal has
%% gone, and otherwise as a shell reports a broken pipe (ern_out:gone_status/1)
report_outcome(_ErrorDevice, _Site, {gone, Stream}) ->
    case ern_out:gone_status(Stream) of
        sighup -> ern_signals:ended(sighup);
        Status -> Status
    end;
report_outcome(ErrorDevice, Site, killed) ->
    io:put_chars(ErrorDevice, [ern_job_line:stamp(ern_job_line:is_stamped()),
                               ern_show:controls(Site, line), " killed\n"]),
    1;
%% report §8.6, §11.2: the signal ended the program, and `ern` ends by it
report_outcome(_ErrorDevice, _Site, {signal, Signal}) -> ern_signals:ended(Signal);
%% report §11.2: the entry process's fault has been reported as it happened
report_outcome(_ErrorDevice, _Site, _Fault) -> 1.

%% Report §11.2: the shell reports the faults of the session's processes
%% itself, as a subscriber, so its own end, which no subscriber of its own
%% is left to see, is said here, its cause escaped as every fault's is. A
%% fault of the shell's own is a failure of ern itself, but for one its
%% standard input gave it, which ends the shell and is said as its end,
%% not as an input's fault (§11.8). Every such cause is the standard
%% input's, `the standard input is not UTF-8`.
report_shell_outcome(ErrorDevice, {fault, Cause, Trace}) ->
    case ern_stdin:by_input(Cause) of
        true ->
            <<"the ", Input/binary>> = Cause,
            io:format(ErrorDevice, "the shell ends: its ~ts~n", [ern_show:controls(Input, line)]),
            1;
        false ->
            io:format(ErrorDevice, "fault: ~ts~n~ts",
                      [ern_show:controls(Cause, line), ern_show:indented_trace(Trace)]),
            70
    end;
%% report §12.1, §11.8: keys the shell can no longer read, or its terminal
%% that can no longer be written, said as its end; a standard error that is
%% the terminal that has gone ends `ern` at the line, by the same signal
%% (ern_out).
report_shell_outcome(ErrorDevice, {gone, Stream} = Gone) ->
    case ern_out:gone_status(Stream) of
        sighup ->
            io:put_chars(ErrorDevice, "the shell ends: its terminal is gone\n"),
            ern_signals:ended(sighup);
        _ ->
            report_outcome(ErrorDevice, <<"Ernest.Shell.main">>, Gone)
    end;
%% report §8.5, §11.2: a binding that faulted before the shell began, its
%% line written as a fault's is, its time first where the lines are stamped
report_shell_outcome(ErrorDevice, {initializer_fault, Site, Cause, Trace}) ->
    io:put_chars(ErrorDevice, [ern_job_line:stamp(ern_job_line:is_stamped()), Site, " faulted: ",
                               ern_show:controls(Cause, line), "\n",
                               ern_show:indented_trace(Trace)]),
    1;
report_shell_outcome(ErrorDevice, Other) ->
    report_outcome(ErrorDevice, <<"Ernest.Shell.main">>, Other).

%% Report §8.5: every top-level let of the loaded modules, dependencies
%% first, once the runtime has bound the system references.
init_fun(Loaded) ->
    fun() ->
        ern_rt:init_modules(lists:reverse(Loaded)),
        ern_carrier:say_limits()
    end.

%% Report §11.2: every test of the module, one at a time in the order the
%% module declares them, each in a process of its own and its line printed
%% as it ends, then, once their launch has ended, its doc examples,
%% Examples, as ern_examples made them, each a program of its own, in a
%% launch of its own in an empty directory of its own. The units the
%% examples' compiling loaded go once the last has run. The entry
%% process's site is `the tests of` and the module's name.
%%
%% Under a directory the module's name, Heading, stands on a line before
%% everything its run writes, its initializers' output among it. Under
%% `--case` it stands before the first case that runs, a test
%% (tests_entry/5) or, where no test does, an example.
%%
%% It answers what the module's run came to, `{ran, Status, Tally}`, the
%% status 1 where a case failed or a fault counted (report §11.8), or
%% `{ended, Status}` where its end ends the job (run_examples/3). A tests'
%% launch that ends otherwise than by its entry process's return, by an
%% initializer's fault among them, or that a signal reached
%% (cases_launch/6), ends the module's run with the status that end gives
%% (report_outcome/3); an example's fails that example alone, but for a
%% signal's or a stream's (example_launch/2).
run_tests(Namespace, Loaded,
          #examples{picked = Examples, passed_over = ExamplesPassedOver, units = Units}, Heading,
          #launching{error_device = ErrorDevice, node = Node, case_text = CaseText} = Launching) ->
    Caller = self(),
    Line = [[Heading, "\n"] || Heading =/= none],
    {AtStart, AtCase} = case CaseText of
                            none -> {Line, []};
                            _ -> {[], Line}
                        end,
    Entry = fun(Running) ->
                tests_entry(ern_namespace:erlang_module(Namespace), AtCase, Caller, Running,
                            Launching)
            end,
    Init = fun() ->
               write_lines(AtStart),
               (init_fun(Loaded))()
           end,
    Site = unicode:characters_to_binary(["the tests of ", ern_namespace:text(Namespace)]),
    Ran = case cases_launch(tests, Entry, Site, Init, ErrorDevice, Node) of
              {told, refused, _} ->
                  {ended, 1};
              {told, #tally{cases = Cases, passed_over = PassedOver} = Tally, Outside} ->
                  Cases =:= 0 andalso Examples =/= [] andalso io:put_chars(AtCase),
                  run_examples(Examples, Tally#tally{passed_over = PassedOver + ExamplesPassedOver,
                                                     outside = Outside},
                               Launching);
              {ended, Ended, _, Outside} ->
                  case report_outcome(ErrorDevice, Site, Ended) of
                      Status when Status =:= 0; Status =:= 1 ->
                          {ran, Status, #tally{outside = Outside, is_named = false}};
                      Status ->
                          {ended, Status}
                  end
          end,
    ern_examples:unload(Units),
    Ran.

%% Report §11.2: each doc example run as a program of its own (§8.5), in
%% an empty directory of its own (ern_examples:in_directory/3), by a launch
%% of its own (example_launch/2), Tally counting the cases before, those
%% that failed and the faults outside a case; what the module's run came
%% to, `{ran, Status, Tally}`, the status 1 where a case failed or a fault
%% counted (report §11.8), or `{ended, Status}` where its end ends the job.
run_examples([], #tally{failed = Failed, outside = Outside} = Tally, _Launching) ->
    case Failed + Outside of
        0 -> {ran, 0, Tally};
        _ -> {ran, 1, Tally}
    end;
run_examples([Example | Examples], Tally, #launching{error_device = ErrorDevice} = Launching) ->
    Launched = fun(Ready) -> example_launch(Ready, Launching) end,
    case ern_examples:in_directory(Example, Launched, ErrorDevice) of
        {told, Passed, Outside} ->
            Failed = case Passed of
                         true -> 0;
                         false -> 1
                     end,
            run_examples(Examples,
                         added(#tally{cases = 1, failed = Failed, outside = Outside}, Tally),
                         Launching);
        {ended, Ended} ->
            {ended, Ended}
    end.

%% Report §11.2: an example's launch, which initializes the modules the
%% example uses, the documented one among them, and whose entry process
%% runs it as a test is run, in a process of its own, and prints its line;
%% nothing it leaves, a process or an offer, outlives its launch. An
%% example whose program ends before the example returns, an initializer's
%% fault among them, fails with `faulted` and the cause, its line written
%% as a test's is, its trace beneath it, and the fault is not reported
%% apart from it (cases_launch/6).
%%
%% The line is the job's own, written once the launch has ended, since the
%% launch's standard output has ended with it, flushed. A signal, or a
%% stream that can no longer be written, ends the module's run, as it ends
%% the tests' launch. It answers `{told, Passed, Outside}`, whether the
%% example passed, with the count of the faults outside its case, or
%% `{ended, Status}`, the status of that end.
example_launch(#example{test_case = {'Case', Name, _} = Case, initialized = Initialized,
                        frames = Frames},
               #launching{error_device = ErrorDevice, node = Node, began = Began}) ->
    Caller = self(),
    Entry = fun(Running) ->
                fun() ->
                    Passed = run_test(Case, Running, Frames),
                    %% report §11.2: a fault of the entry process's from
                    %% here is no end of the example's (cases_launch/6)
                    ets:insert(Running, {told}),
                    Caller ! {ern_tests, Passed}
                end
            end,
    %% report §11.2: an example that runs begins with its program's
    %% initializers; one that is only compiled or refused initializes none
    Initialized =:= [] orelse Began(Name),
    case cases_launch(example, Entry, Name, init_fun(Initialized), ErrorDevice, Node) of
        {told, _, _} = Told ->
            Told;
        {ended, Ended, {Ending, Carried}, Outside} ->
            case ended_reason(Ended) of
                {Reason, Trace} ->
                    io:put_chars(case_line(Name, [ended(Reason, Ending), Carried],
                                           Frames(Trace))),
                    {told, false, Outside};
                none ->
                    {ended, report_outcome(ErrorDevice, Name, Ended)}
            end
    end.

%% Report §11.2: the Reason (§9.3) of an example's program's end before
%% the example returned, as a test's Down carries it, and its fault's
%% trace; none for a signal or a stream that can no longer be written. The
%% program cannot end by Os.exit, which faults its caller here.
ended_reason(killed) -> {'Killed', <<>>};
ended_reason({fault, Cause, Trace}) -> {{'Fault', Cause}, Trace};
ended_reason({initializer_fault, _Site, Cause, Trace}) -> {{'Fault', Cause}, Trace};
ended_reason({signal, _}) -> none;
ended_reason({gone, _}) -> none.

%% Report §11.2: a launch whose entry process, Entry(Running), runs cases
%% by run_test/3 and tells the runner what they came to, Init run before it
%% (§8.5), the cases being the module's tests or a doc example; what it
%% told, or the outcome it ended with otherwise, and how an example's
%% entry process ended with what follows the cause on its fault's line
%% (ending/1, carried/2), each with the count of the faults outside a case. A case's own fault is
%% its line, and so, in an example's launch, is the entry process's before
%% it has told what the example came to, an initializer's among them, which
%% the outcome carries (example_launch/2).
%%
%% Every other fault is reported as `ern run` reports it, and counts as a
%% fault outside a case, since §11.8 has `ern test` exit with status 1
%% where any process faulted during the run, but one a case started,
%% directly or through one it started, which is killed as the case's
%% process ends (run_test/3), and those `Test.faults` and `Test.faultsWith`
%% started, which reach no report (Appendix E.24); the trace of a fault one
%% of those met whose cause was refused is kept for the case's line. The line of a
%% process a case started ends by naming the case (reported/4).
%%
%% A signal the job took during the launch makes its outcome the signal's,
%% whatever began the end (ern_signals:taken/0).
cases_launch(Cases, Entry, Site, Init, ErrorDevice, Node) ->
    %% the test that runs, which the reporter asks for: a row, since it
    %% changes with each test, and the host copies its table of persistent
    %% terms at each change of one
    Running = ets:new(running_test, [public]),
    Report = fault_reporter(),
    %% report §11.2: a test's own fault is its line, its trace, how its
    %% process ended and what follows its cause beneath it, which its row
    %% keeps until its end is here; an example's entry process's is the
    %% example's line, which the outcome carries, how it ended and what
    %% follows its cause kept under `entry`
    Reporter = fun({'FaultReport', Process, _, _, _, Trace, _, Callee, From, _} = FaultReport,
                   Peer) ->
                       case {ets:member(Running, Process), Cases} of
                           {true, _} ->
                               ets:insert(Running, {Process, Trace, carried(Callee, From),
                                                    ending(Process)});
                           {false, example} ->
                               case ern_rt:entry_process() =:= Process
                                    andalso not ets:member(Running, told) of
                                   true ->
                                       ets:insert(Running, {entry, {ending(Process),
                                                                    carried(Callee, From)}});
                                   false ->
                                       reported(Running, Report, FaultReport, Peer)
                               end;
                           {false, tests} ->
                               reported(Running, Report, FaultReport, Peer)
                       end
               end,
    %% report §11.2: Os.exit faults the test that calls it
    RunOptions = reporting_options(maps:merge(#{init => Init, exit => fault}, Node), Reporter,
                                   ErrorDevice),
    %% Appendix E.24: the first fault whose cause a case's `Test.faults` or
    %% `Test.faultsWith` refused, its trace kept under the case for its
    %% line
    Unasked = fun(Process, Trace) ->
                      Root = ern_rt:root_of(Process),
                      ets:member(Running, Root)
                          andalso ets:insert_new(Running, {{unasked, Root}, Trace})
              end,
    Outcome = ern_rt:run_main(Entry(Running), Site, RunOptions#{unasked => Unasked}),
    Carried = case ets:lookup(Running, entry) of
                  [{entry, EntryCarried}] -> EntryCarried;
                  [] -> {faulted, []}
              end,
    Outside = case ets:lookup(Running, outside) of
                  [{outside, Count}] -> Count;
                  [] -> 0
              end,
    ets:delete(Running),
    Launched = case Outcome of
                   ok -> receive {ern_tests, Told} -> {told, Told, Outside} end;
                   Ended -> ended_after_told(Ended, Carried, Outside)
               end,
    %% report §11.8: a signal the launch took ends the job at its end, by
    %% the signal, also where it cut short an end begun otherwise, whose
    %% outcome is what began it (§8.6)
    case ern_signals:taken() of
        none -> Launched;
        Signal -> {ended, {signal, Signal}, Carried, Outside}
    end.

%% Report §11.2, §11.8, §6.3: a launch whose entry process told what its
%% cases came to and then faulted, a fault that stood in its mailbox as it
%% returned among them, an initializer's wrap's: what it told stands, and
%% its fault, reported as `ern run` reports it, counts outside a case
%% (reported/4). The runner is this process, and the entry process's word
%% comes before its end, so it is here once the launch has ended
%% (ern_rt:run_main/3). Any other end is the launch's outcome.
ended_after_told({fault, _, _} = Ended, Carried, Outside) ->
    receive
        {ern_tests, Told} -> {told, Told, Outside}
    after 0 ->
        {ended, Ended, Carried, Outside}
    end;
ended_after_told(Ended, Carried, Outside) ->
    {ended, Ended, Carried, Outside}.

%% Report §11.2, §11.8: a fault reported as `ern run` reports it, beside a
%% case's line, and counted as a fault outside a case, but where the
%% process is one a case started, directly or through one it started,
%% whose root the case is (run_test/3): that fault counts nothing, and its
%% line ends by naming the case, as a string literal is written (§2.5).
%%
%% A case's name stands for the launch, as the runner's list of the tests
%% holds it (tests_entry/5): the reaper, which applies the reporter, may
%% report a fault of the case's chain after the kill that ends the chain
%% has returned, as it reports a fault however late it learns of it.
reported(Running, Report, {'FaultReport', Process, _, _, _, _, _, _, _, _} = FaultReport, Peer) ->
    Suffix = case ets:lookup(Running, {'case', ern_rt:root_of(Process)}) of
                 [{_, Name}] ->
                     [", started by the case ", ern_show:show(string, Name)];
                 [] ->
                     ets:update_counter(Running, outside, 1, {outside, 0}),
                     []
             end,
    Report(FaultReport, Peer, Suffix).

%% Lines written by a launch on its standard output, and nothing sent where
%% there are none.
write_lines([]) ->
    ok;
write_lines(Lines) ->
    ern_rt:send(ern_rt:system_process(stdout), iolist_to_binary(Lines)).

%% Report §11.2: what says under --verbose that the case Name begins, its
%% name written as its own line writes it (case_line/3), so that the last
%% line of a run that hangs names the case it waits in; nothing without the
%% flag. The line keeps its place among what the cases before it wrote on
%% standard error (ern_rt:say/2).
began(Options, ErrorDevice) ->
    case lists:member(verbose, Options) of
        true ->
            fun(Name) ->
                ern_rt:say(iolist_to_binary(["began ", ern_show:controls(Name, line), "\n"]),
                           fun(Line) -> io:put_chars(ErrorDevice, Line) end)
            end;
        false ->
            fun(_Name) -> ok end
    end.

%% The entry point of a module's tests, which runs those `--case` picks one
%% at a time and tells Caller how many ran, how many of them failed and how
%% many were passed over, or that they were refused, before the module's
%% doc examples run. Heading is written before the first. Began says that
%% each begins, before its process starts.
tests_entry(ErlangModule, Heading, Caller, Running,
            #launching{began = Began, case_text = CaseText}) ->
    fun() ->
        Tests = case erlang:function_exported(ErlangModule, '$tests', 0) of
                    true -> ErlangModule:'$tests'();
                    false -> []
                end,
        Names = [Name || {'Case', Name, _} <- Tests],
        %% report §11.2: a module two of whose tests have one name is
        %% refused before any runs, those `--case` passes over among them
        case Names -- lists:usort(Names) of
            [Twice | _] ->
                ern_rt:send(ern_rt:system_process(stderr),
                            <<"ern test: two tests are named \"",
                              (ern_show:controls(Twice, line))/binary, "\"\n">>),
                Caller ! {ern_tests, refused};
            [] ->
                Picked = [Case || {'Case', Name, _} = Case <- Tests, is_picked(CaseText, Name)],
                Picked =:= [] orelse write_lines(Heading),
                Passed = [begin
                              Began(Name),
                              run_test(Case, Running, fun(Trace) -> Trace end)
                          end || {'Case', Name, _} = Case <- Picked],
                Caller ! {ern_tests, #tally{cases = length(Passed),
                                            failed = length([false || false <- Passed]),
                                            passed_over = length(Tests) - length(Picked)}}
        end
    end.

%% One test, Test.Case(name, run) in declared field order, in a process of
%% its own, monitored from its start so that a fault is reported, however
%% soon it comes, and not taken for the entry process's (report §6.9). A
%% deadlock while it runs is its fault (§11.2). As its process ends, every
%% process it started, directly or through one it started, is killed and
%% waited for, so that the case has ended once they have, and no later
%% case meets one; they are killed together, so that none faults with
%% `callee was killed` for a callee the kill took first (§11.2,
%% ern_rt:kill_started/1).
%%
%% Its line goes through standard output's process then, after what the
%% test wrote there, a fault's cause followed by the callee or the peer it
%% was carried from, and the trace of its fault beneath it, both of which
%% the reporter kept in its row; Appendix E.24: a case that failed carries
%% beneath its line the trace of the first fault whose cause its
%% `Test.faults` or `Test.faultsWith` refused. A trace is written by Frames, which names a
%% doc example's frames as its case is (ern_examples); whether it passed,
%% its line saying `passed`, `compiled` or `refused` (report §11.2), is
%% returned.
run_test({'Case', Name, Run}, Running, Frames) ->
    Self = erlang:self(),
    Ref = make_ref(),
    %% report §11.8: the case heads a spawn chain of its own, so that a
    %% process it started, directly or through one it started, is known as
    %% the case's by its root (cases_launch/6)
    Pid = ern_rt:spawn_monitored_root(fun() -> receive {Ref, go} -> Self ! {Ref, Run()} end end,
                                      fun(Down) -> {Ref, down, Down} end, Name),
    ok = ern_rt:deadlock_victim(Pid),
    %% the reporter hears of the test's fault before this process does,
    %% so the test is known before it runs and forgotten only once its end
    %% is here; its name stands for the launch (reported/4)
    ets:insert(Running, [{Pid}, {{'case', Pid}, Name}]),
    Pid ! {Ref, go},
    {Outcome, IsPassed} =
        receive
            {Ref, 'Passed'} -> passed(Ref, <<"passed">>, Running, Pid);
            {Ref, 'Compiled'} -> passed(Ref, <<"compiled">>, Running, Pid);
            {Ref, 'Refused'} -> passed(Ref, <<"refused">>, Running, Pid);
            {Ref, {'Failed', Text}} ->
                {returned(Ref, <<"failed: ", (ern_show:controls(Text, line))/binary>>, Running,
                          Pid),
                 false};
            {Ref, down, {'Down', _, Reason, _}} -> {ended(Reason, case_ending(Running, Pid)), false}
        end,
    %% report §8.6: no deadlock is the ended case's; the kill is a source
    %% until the launch's killer has carried it out, and a killed process's
    %% end follows at once, so none is found while this process waits for
    %% the ends (the kill of what the case started, ern_rt:kill_started/1)
    ok = ern_rt:deadlock_victim(none),
    _ = ern_rt:kill_started([Pid]),
    Unasked = case ets:take(Running, {unasked, Pid}) of
                  [{_, UnaskedTrace}] -> UnaskedTrace;
                  [] -> <<>>
              end,
    {Trace, Carried} = case {ets:take(Running, Pid), Outcome} of
                           {[{_, Faulted, FaultCarried, _}], _} -> {Faulted, FaultCarried};
                           {[{_}], <<"failed: ", _/binary>>} -> {Unasked, []};
                           {[{_}], _} -> {<<>>, []}
                       end,
    ern_rt:send(ern_rt:system_process(stdout),
                iolist_to_binary([case_line(Name, [Outcome, Carried], Frames(Trace)),
                                  left_waiting(Pid)])),
    IsPassed.

%% Report §11.2: what a case that answered it passed, Word, came to, and
%% whether it passed, which it did not where it faulted as it returned
%% (returned/4).
passed(Ref, Word, Running, Pid) ->
    Outcome = returned(Ref, Word, Running, Pid),
    {Outcome, Outcome =:= Word}.

%% Report §11.2: a case's line, its name written as a cause is, its
%% controls escaped, then what it came to, and beneath the line of a case
%% that faulted its trace, and beneath a deadlock's the processes it left
%% waiting (§12.4).
case_line(Name, Outcome, Trace) ->
    iolist_to_binary([ern_show:controls(Name, line), ": ", Outcome, "\n",
                      ern_show:indented_trace(Trace)]).

%% Report §11.2, §6.3: a test that returned still sends its Down, which
%% says what the case came to where a fault stood as the test returned:
%% the case faulted, whatever the test returned. The Down is taken so that
%% it is not left in the runner's mailbox.
returned(Ref, Outcome, Running, Pid) ->
    receive
        {Ref, down, {'Down', _, {'Fault', _} = Reason, _}} ->
            ended(Reason, case_ending(Running, Pid));
        {Ref, down, _} ->
            Outcome
    end.

%% Report §11.2, §6.9: how the process of the case Pid ended, as the
%% reporter kept it (cases_launch/6): `host` where the host ended it, and
%% `faulted` otherwise.
case_ending(Running, Pid) ->
    case ets:lookup(Running, Pid) of
        [{_, _, _, Ending}] -> Ending;
        _ -> faulted
    end.

%% Report §11.2: what a case whose process ended before it returned, or by
%% a fault that stood as it returned (§6.3), came to, the Reason (§9.3) its
%% Down carries and how it ended, Ending (case_ending/2): `killed` where it
%% was killed, and `faulted`, or `ended by the host` where the host ended
%% it (§6.9), with the cause, its controls escaped. A case's process is
%% monitored on this node from its spawn and by no restart monitor, so its
%% Down is neither Unknown, Unreachable nor Restarted (§6.9), and the
%% program's end, which ends its runner with it, delivers no Down
%% (ern_rt:run_main/3).
ended('Killed', _Ending) ->
    <<"killed">>;
ended({'Fault', Cause}, faulted) ->
    <<"faulted: ", (ern_show:controls(Cause, line))/binary>>;
ended({'Fault', Cause}, host) ->
    <<"ended by the host: ", (ern_show:controls(Cause, line))/binary>>.

run_entry(Options, Namespace, Loaded, Arguments, ErrorDevice, Node) ->
    EntryFunction = entry_point(Options, Namespace),
    EntryModule = ern_namespace:erlang_module(Namespace),
    Init = init_fun(Loaded),
    Site = entry_site(Namespace, EntryFunction),
    %% report §11.1: the unit names its functions by their position
    {Function, 0} = ern_code:function(EntryModule, Namespace ++ [EntryFunction]),
    %% report §8.6: a deadlock is the entry process's fault
    RunOptions = reporting_options(maps:merge(#{init => Init, arguments => Arguments,
                                                ended => ended_said(Options, ErrorDevice)},
                                              Node),
                                   ErrorDevice),
    Outcome = ern_rt:run_main(fun() -> EntryModule:Function() end, Site, RunOptions),
    report_outcome(ErrorDevice, Site, Outcome).

%% Report §11.2, §8.6: what `--verbose` says once the program's end has
%% ended its processes, how many it ended, `the end ended 3 processes`, and
%% `the end ended 1 process` for one.
ended_said(Options, ErrorDevice) ->
    Say = ern_build:verbose(Options, ErrorDevice),
    fun(1) -> Say("the end ended 1 process");
       (Count) -> Say(["the end ended ", integer_to_list(Count), " processes"])
    end.

%% Report §11.2: the entry point the shell spawns beside it, or none for a
%% file without one, which is loaded to be tried. A `main` that is not an
%% entry point (§8.1) leaves the file without one; a function `--main`
%% names must be one.
shell_entry(Options, Namespace) ->
    ErlangModule = ern_namespace:erlang_module(Namespace),
    case proplists:get_value(main, Options) =:= undefined
         andalso entry_shape(ErlangModule, main) =/= entry of
        true ->
            none;
        false ->
            EntryFunction = entry_point(Options, Namespace),
            %% report §11.1: the unit names its functions by their position
            {Function, 0} = ern_code:function(ErlangModule, Namespace ++ [EntryFunction]),
            #entry_point{erlang_module = ErlangModule, function = Function,
                         site = entry_site(Namespace, EntryFunction)}
    end.

%% Report §8.1: the entry point, the loaded module's `main` or the function
%% of that module `--main` names (§11.2), by its name. It is an exported
%% `fn` of no parameters whose result is `Unit`, receiving or not; a
%% top-level `let`, a function of another shape, and one the module keeps
%% private, in §11.5's words for a private name, is refused.
entry_point(Options, Namespace) ->
    EntryFunction = case proplists:get_value(main, Options) of
                        undefined -> main;
                        %% an ident, as main_named/1 found it
                        Given -> list_to_atom(Given)
                    end,
    Name = ern_namespace:text(Namespace ++ [EntryFunction]),
    Shape = "; an entry point is an exported fn of no parameters whose result is Unit",
    case entry_shape(ern_namespace:erlang_module(Namespace), EntryFunction) of
        entry -> ok;
        missing -> ern_job:fail("no exported function " ++ Name ++ Shape);
        {private, Kind} ->
            ern_job:fail([Name, " is a ", atom_to_list(Kind), " ", ern_namespace:text(Namespace),
                          " keeps private", Shape]);
        {'let', Type} ->
            ern_job:fail(Name ++ " is not an entry point: it is a let of type " ++ Type ++ Shape);
        {other, Type} ->
            ern_job:fail(Name ++ " is not an entry point: its type is " ++ Type ++ Shape)
    end,
    EntryFunction.

%% Report §11.2, Appendix A: `--main`, where it is given, names a function
%% of the file given by its name alone, an ident as the lexer reads it, so
%% the file and the option never name two modules to run; a qualified name
%% is refused with what to write, its last segment, and any other word with
%% the form.
main_named(Options) ->
    Given = proplists:get_value(main, Options, "main"),
    Named = case ern_lexer:tokenize(Given, []) of
                {ok, Tokens} -> qualified_name(Tokens, 1);
                {error, _} -> error
            end,
    Takes = "--main takes the function's name: --main ",
    case Named of
        {ok, [], _Function} -> ok;
        {ok, _Namespace, Function} -> ern_job:form_fail(Takes ++ atom_to_list(Function));
        error -> ern_job:form_fail(Takes ++ "name")
    end.

%% The namespace and the function a qualified name's tokens spell, each
%% token beginning in the column where the one before it ended.
qualified_name([{typename, {1, Column, {1, End}, _}, Segment},
                {'.', {1, End, {1, Next}, _}} | Rest], Column) ->
    case qualified_name(Rest, Next) of
        {ok, Namespace, Function} -> {ok, [Segment | Namespace], Function};
        error -> error
    end;
qualified_name([{ident, {1, Column, {1, End}, _}, Function}, {eof, {1, End, _, _}}], Column) ->
    {ok, [], Function};
qualified_name(_, _) ->
    error.

%% What the interface of a loaded module says of one of its names: an entry
%% point, a `let`, a function of another shape, a name it keeps private,
%% or nothing it exports. A result type that is a type variable is
%% instantiated to `Unit`, as a polymorphic mailbox type is to `Never`
%% (report §8.1). The file it was loaded from is read as every file a job
%% reads is (report §11).
entry_shape(ErlangModule, Function) ->
    Beam = ern_job:read(code:which(ErlangModule)),
    {ok, #{interface := #interface{namespace = Namespace, values = Values, lets = Lets,
                                   private_values = Private}}} = ern_interface:read(Beam),
    QualifiedName = Namespace ++ [Function],
    case {maps:find(QualifiedName, Values), Private} of
        {error, #{QualifiedName := {Kind, _}}} ->
            {private, Kind};
        {error, _} ->
            missing;
        {{ok, #scheme{type = SchemeType} = Scheme}, _} ->
            Type = ern_types:format_scheme(Scheme, ern_types:new()),
            case {lists:member(QualifiedName, Lets), SchemeType} of
                {true, _} -> {'let', Type};
                {false, {tfn, [], _, {tcon, ['Unit'], []}}} -> entry;
                {false, {tfn, [], _, {tvar, _}}} -> entry;
                {false, _} -> {other, Type}
            end
    end.

entry_site(Namespace, Function) ->
    unicode:characters_to_binary(ern_namespace:text(Namespace ++ [Function])).

%% Load a module and, first, its dependencies, each once, beside Loaded;
%% the result lists modules most recently loaded first, so dependencies
%% come last. Waiting are the modules whose loads wait on Namespace's, the
%% one that uses it first, and none for one loaded for itself. Holding holds
%% the units the job loaded before on LoadPath, each with the modules it
%% uses, and the files it read (#holding{}); beside the result, Holding
%% with the units this load loaded and the files it took.
load(Namespace, Waiting, LoadPath, Loaded, #holding{held = Held, read = Read} = Holding,
     Reading) ->
    #loading{units = Units, held = Held1, read = Read1} =
        reach(Namespace, Waiting, LoadPath,
              #loading{units = Loaded, seen = maps:from_keys(Loaded, []), held = Held,
                       read = Read}, Reading),
    %% a load that took no unit beside Loaded takes nothing a load before
    %% it did not test
    Units =:= Loaded orelse not_hiding(Units, LoadPath, Reading),
    {Units, Holding#holding{held = Held1, read = Read1}}.

%% Report §11.2: a unit held, which the job loaded before on this load
%% path, is taken as it was loaded, with the modules it uses, which were
%% loaded before it and are held too: it is not found, read, checked or
%% loaded again, and so not said again (--verbose). A held unit's reach
%% holds no cycle, which its own load would have refused.
reach(Namespace, Waiting, LoadPath, #loading{seen = Seen, held = Held} = Loading, Reading) ->
    ErlangModule = ern_namespace:erlang_module(Namespace),
    case {Seen, Held} of
        {#{ErlangModule := _}, _} ->
            Loading;
        {_, #{ErlangModule := Dependencies}} ->
            reached_unit(ErlangModule,
                         lists:foldl(fun(Dependency, Acc) ->
                                         reach(Dependency, [Namespace | Waiting], LoadPath, Acc,
                                               Reading)
                                     end, Loading, Dependencies));
        _ ->
            read_and_load(Namespace, Waiting, LoadPath, Loading, Reading)
    end.

%% A unit not held: found, read, checked against the modules it uses,
%% which are reached first, and loaded, and held from then on.
read_and_load(Namespace, Waiting, LoadPath, #loading{read = Read} = Given, Reading) ->
    #reading{reader = Reader, stdlib_hash = StdlibHash, say = Say, package = Package,
             takes = Takes} = Reading,
    ErlangModule = ern_namespace:erlang_module(Namespace),
    no_cycle(Namespace, Waiting, LoadPath),
    File = compiled_file(Namespace, Waiting, LoadPath, Reader, Package),
    %% report §11.2: a file the job read before is taken, and only its
    %% module's namespace held from then on
    Absolute = ern_job:absolute(File),
    Beam = read_once(File, maps:get(Absolute, Read, none)),
    Loading = case Read of
                  #{Absolute := _} -> Given#loading{read = Read#{Absolute => {taken, Namespace}}};
                  #{} -> Given
              end,
    #{deps := DependencyHashes} = Chunk = held_chunk(Namespace, File, Beam, Reader),
    same_build(File, Chunk),
    say_read(Say, Namespace, File),
    Loading1 = lists:foldl(fun({Dependency, _}, Acc) ->
                               reach(Dependency, [Namespace | Waiting], LoadPath, Acc, Reading)
                           end, Loading, DependencyHashes),
    %% report §11.2: a module compiled against another interface of a
    %% module it uses, or of the standard library, is refused, not run to
    %% fault where they differ
    GivenModule = lists:last([Namespace | Waiting]),
    Taking = fun() -> taken(Takes, GivenModule, LoadPath) end,
    lists:foreach(fun({Dependency, Hash}) ->
                      same_interface(Namespace, Dependency, Hash, LoadPath, Taking)
                  end, DependencyHashes),
    same_stdlib(Namespace, Chunk, StdlibHash),
    %% report §11.2: the modules its code calls that the host holds none of
    %% yet, for --verbose's lines; a file that does not say them is one the
    %% host will not load, whose refusal stands
    Absent = case ern_build:is_saying(Say) andalso ern_chunk:is_loadable(ErlangModule, Beam) of
                 true -> ern_code:absent_calls(Beam);
                 false -> []
             end,
    loaded_unit(ErlangModule, File, Beam, Chunk, {Reader, Waiting} =:= {program, []}),
    say_loaded(Say, Absent, LoadPath),
    #loading{held = Held} = Loading2 = reached_unit(ErlangModule, Loading1),
    Loading2#loading{held = Held#{ErlangModule => [Dependency
                                                   || {Dependency, _} <- DependencyHashes]}}.

reached_unit(Unit, #loading{units = Units, seen = Seen} = Loading) ->
    Loading#loading{units = [Unit | Units], seen = Seen#{Unit => []}}.

%% Report §11.2: a module loaded from its file, or taken as the host holds
%% it, and in the code table as it loads (§8.7), with the interface chunk
%% read as it was checked, which what reads the module's interface later
%% reads (ern_code:load/4). Report §11: a file whose code the host will not
%% load is no compiled module, the one the program was given refused as
%% §11 refuses one, and another as a chunk it cannot read is (held_chunk/4).
loaded_unit(ErlangModule, File, Beam, Chunk, IsGiven) ->
    case ern_code:load(ErlangModule, File, Beam, Chunk) of
        ok ->
            ok;
        {error, badfile} when IsGiven ->
            ern_job:fail(ern_job:shown(File) ++ " is not a compiled module");
        {error, badfile} ->
            ern_job:fail(ern_job:shown(File) ++ ": not a compiled module");
        {error, Error} ->
            ern_job:fail("cannot load " ++ ern_job:shown(File) ++ ": " ++ atom_to_list(Error))
    end.

%% Report §11.1, §4.1: a module whose load waits on its own load uses
%% itself through the modules between, a cycle, which no build holds and
%% which a build's files may hold all the same where each was compiled
%% against another form of the other; it is refused as `ern build`
%% refuses one, naming its modules and the `.erc` each was read from,
%% before anything runs.
no_cycle(Namespace, Waiting, LoadPath) ->
    case lists:member(Namespace, Waiting) of
        true ->
            {Between, _} = lists:splitwith(fun(User) -> User =/= Namespace end, Waiting),
            Cycle = [Namespace | Between],
            Taken = ern_build:taken_from(Cycle, LoadPath),
            Member = fun(Used) -> lists:keyfind(Used, #taken_form.namespace, Taken) end,
            ern_job:fail(ern_build:module_cycle(Cycle, Member, {none, LoadPath}));
        false ->
            ok
    end.

%% Report §11.2: --verbose's line of a module read, `read Main from
%% build/main.erc`, the standard library's aside, whose modules the host
%% holds for every run.
say_read(Say, Namespace, File) ->
    not ern_build:is_saying(Say)
        orelse filename:dirname(File) =:= ern_prelude:stdlib_directory()
        orelse Say(["read ", ern_namespace:text(Namespace), " from ", ern_job:shown(File)]).

%% Report §11.2, §12.3: --verbose's line of an Erlang module a `foreign fn`
%% of a unit names, `read foo from erl/foo/ebin/foo.beam`, once the unit's
%% load has had the host load it: of the modules the unit's code calls that
%% the host held none of before, Absent, each that it then loaded from a
%% directory of the load path. The host's own stand in none, and the
%% toolchain's libraries' directories, which end every load path, are left
%% out.
say_loaded(_Say, [], _LoadPath) ->
    ok;
say_loaded(Say, Absent, LoadPath) ->
    Directories = [ern_job:absolute(Directory)
                   || Directory <- ern_build:directories(LoadPath) -- ern_tree:libraries()],
    [Say(["read ", atom_to_list(ErlangModule), " from ", ern_job:shown(File)])
     || ErlangModule <- Absent,
        {file, Found} <- [code:is_loaded(ErlangModule)],
        File <- [ern_job:absolute(Found)],
        lists:member(filename:dirname(File), Directories)],
    ok.

%% Report §8.7: every compiled module on the load path loaded, as the
%% modules a program uses are, with the same checks, and none initialized,
%% each said by Say as it is read (§11.2, --verbose); report §11.9: a
%% named package's build provides no other namespace, and a module at a
%% package's namespace under another root is refused as it is found
%% (ern_build:compiled_on/1, compiled_file/5).
whole_build(LoadPath, Say) ->
    Namespaces = [placed(Root, File, Beam, Namespace)
                  || {Root, File} <- ern_build:compiled_on(LoadPath),
                     Beam <- [ern_job:read(File)],
                     {ok, #{interface := #interface{namespace = Namespace}}}
                         <- [ern_build:interface_chunk(Beam)]],
    Loaded = [ErlangModule || {ErlangModule, _} <- code:all_loaded()],
    Reading = #reading{reader = config_dir, stdlib_hash = ern_prelude:stdlib_hash(), say = Say,
                       takes = whole},
    lists:foldl(fun(Namespace, Acc) -> reach(Namespace, [], LoadPath, Acc, Reading) end,
                #loading{units = Loaded, seen = maps:from_keys(Loaded, [])}, Namespaces),
    %% report §4.2: the node takes its whole load path, the modules a run
    %% given its file loaded before among them
    taken_not_hiding(lists:uniq([ern_namespace:erlang_module(Namespace)
                                 || Namespace <- Namespaces]), LoadPath).

%% Report §8.7, §11.2: the shell of this build of `ern`, held by a node from
%% its start: each unit of the shell's own in `build/shell`, `Ernest.Shell`
%% and those under it (is_shells/1), loaded as the standard library's are,
%% from its `.erc` and into the code table (ern_code:ensure_loaded/1),
%% and none initialized. The build is on no load path, so no name resolves
%% to one of its units, a session's interfaces hold none (ern_shell), and
%% no --verbose line says one, as none says the standard library's. It is
%% read before the load path, so that a unit of the load path that holds
%% one of its identities is the later and answers a peer for it
%% (ern_code:answering/1). A tree whose shell is not built is refused, as
%% `ern shell` refuses it, since such a node would hold no shell.
shell_build() ->
    Build = ern_tree:build("shell"),
    Files = case filelib:is_dir(Build) of
                true -> [File || File <- ern_job:compiled_under(Build),
                                 is_shells(filename:split(ern_job:relative(File, Build)))];
                false -> []
            end,
    Files =/= [] orelse ern_job:fail(shell_not_built()),
    lists:foreach(fun(File) ->
                      Relative = filename:rootname(ern_job:relative(File, Build)),
                      Unit = ern_namespace:erlang_module(
                               ern_namespace:namespace(filename:split(Relative))),
                      case ern_code:ensure_loaded(Unit) of
                          {module, Unit} -> ok;
                          {error, _} -> ern_job:fail(shell_not_built())
                      end
                  end, Files).

%% Report §11.2, §4.2: a unit of the shell's own, `Ernest.Shell` or one
%% under it, by its path under the shell's build; the build holds `ern
%% unpack`'s Ernest beside them (§11.9), which no node holds.
is_shells(["ernest", "shell.erc"]) -> true;
is_shells(["ernest", "shell" | _]) -> true;
is_shells(_) -> false.

shell_not_built() ->
    "the shell is not built; run make".

%% Report §11.2: the namespace of a compiled module of the load path, which
%% stands at the path of its namespace under its root; one at another
%% module's path is refused as a program's load refuses it: a path that
%% breaks §11.1's shape by the component that breaks it, and one of the
%% shape naming the file and the module it holds (held_chunk/4), and not
%% as the module its namespace names, missing at its own path.
placed(Root, File, Beam, Namespace) ->
    case filename:join(Root, ern_namespace:module_path(Namespace) ++ ".erc") =:= File of
        true ->
            Namespace;
        false ->
            Relative = ern_job:relative(File, Root),
            shaped_under(File, Relative),
            Components = filename:split(filename:rootname(Relative)),
            _ = held_chunk(ern_namespace:namespace(Components), File, Beam, config_dir),
            Namespace
    end.

%% Report §11.2: a module's compiled form, found by its namespace on the
%% load path, and report §11.9: a named package's under its build, one found
%% under another root refused before it is read, as a file at a module's
%% path that holds another module is (held_chunk/4), the program's load and
%% the start under `--config-dir` alike (§8.7). One the path lacks is named
%% with the module that depends on it, `no module Util, which Main names, on the
%% load path`; report §8.7: and, for a node started with `--config-dir`,
%% with the rule that makes a module the program does not use its need,
%% after a semicolon; report §11.9: and last, the ending that says what
%% the installation's package holds at its namespace
%% (ern_build:installed_ending/2). The program's own load comes first, so
%% a module its reach lacks is refused with the program's text.
compiled_file(Namespace, Waiting, LoadPath, Reader, Package) ->
    Path = ern_namespace:module_path(Namespace),
    Relative = Path ++ ".erc",
    {none, Roots} = ern_build:looked_in(Path, none, LoadPath),
    case [{Dir, Found} || Dir <- Roots, Found <- [filename:join(Dir, Relative)],
                          filelib:is_regular(Found)] of
        [{Dir, Found} | _] ->
            case ern_build:found_out_of_place(Dir, Found, Namespace, LoadPath) of
                none -> Found;
                Refusal -> ern_job:fail(Refusal)
            end;
        [] ->
            ern_job:fail(["no module ", ern_namespace:text(Namespace), used_by(Waiting),
                          " on the load path",
                          nowhere_ending(Reader, Package, Namespace, LoadPath)])
    end.

used_by([]) -> "";
used_by([User | _]) -> [", which ", ern_namespace:text(User), " names,"].

%% Report §11.2: the ending of the refusal of the module Namespace found
%% nowhere: for a node started with `--config-dir`, its rule; for either
%% reader, report §11.9: the ending that says what the installation's
%% package or the project's holds at the module's namespace; else, for a
%% program, `--load-path` with the `build` of the root package, Package,
%% where the module's compiled form stands there. Report §11.7: the path is
%% a word a shell reads back, and the ending is left out where it holds a
%% character the job escapes (ern_job:command_clause/3).
nowhere_ending(config_dir, _Package, Namespace, LoadPath) ->
    ["; a node started with --config-dir reads every module of its load path",
     ern_build:installed_ending(ern_namespace:module_path(Namespace), LoadPath)];
nowhere_ending(program, Package, Namespace, LoadPath) ->
    Path = ern_namespace:module_path(Namespace),
    case ern_build:installed_ending(Path, LoadPath) of
        "" when Package =/= none ->
            Build = filename:join(Package, "build"),
            case filelib:is_regular(filename:join(Build, Path ++ ".erc")) of
                true ->
                    ern_job:command_clause("; --load-path ", ern_job:shown(Build),
                                           " finds " ++ ern_namespace:text(Namespace));
                false ->
                    ""
            end;
        Ending ->
            Ending
    end.

%% Report §11.2: the interface chunk of a module's compiled form; a file
%% found by a module's namespace that holds another is no module of that
%% name, refused with the advice of the program's load or, report §8.7, of
%% the start under `--config-dir`, whose load path holds it.
held_chunk(Namespace, File, Beam, Reader) ->
    Advice = case Reader of
                 program -> rebuild;
                 config_dir -> config_dir
             end,
    case ern_build:interface_chunk(Beam) of
        {ok, #{interface := #interface{namespace = Namespace}} = Chunk} ->
            Chunk;
        {ok, #{interface := #interface{namespace = Held}}} ->
            ern_job:fail(ern_build:held_another(File, Held, Namespace, Advice));
        {error, Error} ->
            chunk_refused(ern_job:shown(File), Beam, Error)
    end.

%% Report §11.2: a compiled form whose interface chunk does not read, named
%% as Named, refused as another build's naming the build it records where
%% it holds a chunk, of another format, of another shape or whose records
%% are not of their kinds (ern_build:interface_chunk/1,
%% ern_interface:recorded_build/1), and with the reader's Error where it
%% holds none.
-spec chunk_refused(file:filename(), binary(), string()) -> no_return().
chunk_refused(Named, Beam, Error) ->
    case ern_interface:recorded_build(Beam) of
        {ok, Recorded} -> ern_job:fail(ern_build:another_build(Named, Recorded));
        error -> ern_job:fail(Named ++ ": " ++ Error)
    end.

%% Report §11.2, §11.1: a compiled form another build of `ern` wrote,
%% another version or the same version's code changed, is refused, naming
%% the file, since `ern build` compiles it again (ern_build:current/5) and
%% a run cannot.
same_build(File, Chunk) ->
    Recorded = maps:get(compiler, Chunk, none),
    Recorded =:= ern_build:compiler_build()
        orelse ern_job:fail(ern_build:another_build(ern_job:shown(File), Recorded)).

%% Report §11.1, §11.2: a compiled form compiled against another standard
%% library than the run's is refused, naming the module, which a build
%% compiles again; one that records none is the standard library's own.
same_stdlib(Namespace, Chunk, StdlibHash) ->
    Name = ern_namespace:text(Namespace),
    lists:member(maps:get(stdlib, Chunk, none), [none, StdlibHash])
        orelse ern_job:fail(Name ++ " was compiled against another standard library"
                            ++ ern_build:compiles_again(Namespace)).

%% Report §11.2: the module of Namespace, compiled against another
%% interface of a module it uses, Dependency, than the form the run found,
%% is refused. Where that form hides a library's module on which a module
%% the run takes depends, which Taking gives, the refusal of a module that
%% hides a library's stands in its place, naming the form found
%% (ern_build:taken_hiding/5), since no build of the program mends it.
%%
%% The form found is the one loaded, its interface as the load read it
%% (ern_code:chunk/1). A unit of the toolchain's own that the host loaded
%% at its first call (ern_code:ensure_loaded/1), which a node's start under
%% `--config-dir` finds loaded and passes over (whole_build/2), has none
%% kept, and its file is read as every file a job reads is (report §11).
same_interface(Namespace, Dependency, Hash, LoadPath, Taking) ->
    Unit = ern_namespace:erlang_module(Dependency),
    Found = code:which(Unit),
    {ok, #{interface := Interface} = Chunk} = case ern_code:chunk(Unit) of
                                                  {ok, _} = Loaded -> Loaded;
                                                  none -> ern_interface:read(ern_job:read(Found))
                                              end,
    ern_interface:hash(Interface) =:= Hash
        orelse ern_job:fail(another_interface(Namespace, Dependency, Found, Chunk, LoadPath,
                                              Taking)).

another_interface(Namespace, Dependency, Found, Chunk, LoadPath, Taking) ->
    case ern_build:taken_hiding(Found, Chunk, ern_tree:libraries(), LoadPath, Taking) of
        none ->
            ern_namespace:text(Namespace) ++ " was compiled against another "
                ++ ern_namespace:text(Dependency) ++ ern_build:compiles_again(Namespace);
        Refusal ->
            Refusal
    end.

%% Report §4.2, §11.2: the compiled modules a job takes, read again where
%% it refuses a module compiled against another interface of one that may
%% hide a library's: the module it was given, GivenModule, and each it
%% depends on (ern_build:taken_from/2), or, a node started with
%% `--config-dir`, every module of its load path.
taken(given, GivenModule, LoadPath) ->
    ern_build:taken_from([GivenModule], LoadPath);
taken(whole, _GivenModule, LoadPath) ->
    ern_build:taken_from([Namespace
                          || {_, File} <- ern_build:compiled_on(LoadPath),
                             {ok, #{interface := #interface{namespace = Namespace}}}
                                 <- [ern_build:interface_chunk(ern_job:read(File))]],
                         LoadPath).

%% Report §11.2, §4.2: a module of the units a load took, Units, the latest
%% first, at the namespace of a library's module, refused before anything
%% runs as §11.1 refuses one, whatever its interface, where another module
%% the job takes depends on the library's module (taken_not_hiding/2). A
%% node started with `--config-dir` takes its whole load path, which its
%% start tests once it has read it (whole_build/2).
not_hiding(Units, LoadPath, #reading{takes = given}) ->
    taken_not_hiding(lists:reverse(Units), LoadPath);
not_hiding(_Units, _LoadPath, #reading{takes = whole}) ->
    ok.

%% The same, Units the units the job takes, in the order it loaded them:
%% the first that hides a library's module is refused, naming the file
%% found (ern_build:taken_hiding/5). The libraries' modules are listed
%% once, and what each unit depends on is read only where one stands at a
%% library module's namespace. A unit of the toolchain's own that the host
%% loaded at its first call keeps no interface chunk (same_interface/5),
%% and is none of them.
taken_not_hiding(Units, LoadPath) ->
    Libraries = ern_tree:libraries(),
    AtLibrary = #{ern_namespace:erlang_module(Namespace) => []
                  || Namespace := _ <- ern_build:library_modules(Libraries)},
    Taking = fun() ->
                 [#taken_form{namespace = Namespace, file = code:which(Unit),
                              uses = [Dependency || {Dependency, _} <- DependencyHashes]}
                  || Unit <- Units,
                     {ok, #{interface := #interface{namespace = Namespace},
                            deps := DependencyHashes}} <- [ern_code:chunk(Unit)]]
             end,
    lists:foreach(fun({Unit, Chunk}) ->
                      case ern_build:taken_hiding(code:which(Unit), Chunk, Libraries, LoadPath,
                                                  Taking) of
                          none -> ok;
                          Refusal -> ern_job:fail(Refusal)
                      end
                  end, [{Unit, Chunk} || Unit <- Units, is_map_key(Unit, AtLibrary),
                                         {ok, Chunk} <- [ern_code:chunk(Unit)]]).
