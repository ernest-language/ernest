%% The build of report §11.1, which `ern build` runs and every other job
%% reaches for a module's source or its interface: finding the modules
%% under a source root and giving each its namespace by the path shape,
%% ordering them by their dependencies, compiling each to its `.erc` when
%% it has changed, and removing what an earlier build, or `ern doc`, wrote
%% that no source now makes. What §11 says of every job, a refusal, a
%% path, a file read or written whole and a shell's source access, is
%% ern_job's. It shapes a `.erc`, so it is in the compiler's hash
%% (compiler_modules/0); ern_cli and the other jobs' modules shape none
%% and are not, so a change to them recompiles nothing.
-module(ern_build).

-export([compile/4, compile_in_memory/5, against_package/3, no_source_said/3, started_said/4,
         packages_built/4, held_another/4, verbose/2, unsaid/1, is_saying/1, saying/1,
         package_said/2, modules_of/4, hiding/6, hidden_library/3, library_modules/1, taken_from/2,
         form_hiding/5, taken_hiding/5, outside_package/3, form_out_of_place/3,
         found_out_of_place/4, installed_ending/2, library_name/1, compiled_in_order/3, module_of/2,
         module_of/3, placed_root/2, shape/2, parse_all/3, source_module/4, order/2,
         module_cycle/3, resolved_module/2, namespace_test/2, compiled_dependencies/1,
         source_root/3, build_root/2, doc_root/2, is_stdlib_root/1, taken_namespaces/0,
         compiled_against/1, is_standing/3, checked/4, checked/5, module_types/3, refused_once/1,
         unknown_hinted/3, elsewhere/3, compare_hinted/2, equality_hinted/2, lowercase_hinted/4,
         exports/3, interface_exports/1, beginnings/2, ending_in/3, module_taken/3,
         dependency_interfaces/6, changed_since/3, against_another/2, same_stdlib/2,
         compiles_again/1, changed_cause/2, gone_since/2, recorded_source/3, load_path/1,
         load_path_of/1, set_load_path/1, load_path/0, with_root/2, directories/1, package_builds/1,
         gives_up_application/1, looked_in/3, compiled_on/1, is_compiled_against/4,
         compiler_modules/0, compiler_build/0, another_build/2, same_build/2, unread_form/3,
         no_module/2, is_version/1, reading_once/1, interface_chunk/1, sweep_documents/5,
         compile_source/6]).

-include_lib("parser/include/ern_ast.hrl").
-include_lib("checker/include/ern_types.hrl").
-include_lib("checker/include/ern_canonical.hrl").
-include_lib("shared/include/ern_diagnostic.hrl").
-include_lib("builder/include/ern_build.hrl").

%% Report §11.1: the key of the process's dictionary that holds what a build
%% at work has read of the compiled forms, by their files, and the modules
%% it has listed, by the roots they stand under (reading_once/1).
-define(READ, '$ern_read_forms').

-type load_path() :: #load_path{}.
%% The job that reads a dependency's .erc: a build, by whether it was given
%% its source root, or the shell (dependency_interface/6).
-type reader() :: {build, boolean()} | shell.
%% What a shell's load has read of its sources, the names a qualified name
%% reaches in each by its file, and a source read for those names before
%% its turn, with its bytes (source_module/4).
-type declared() :: #{file:filename() => reached(),
                      {read, file:filename()} => binary()}.
%% The names a qualified name reaches in a module (names_in/4): its values,
%% its types' members and the names it declares a type, an alias or a
%% constructor, any where they cannot be read; and its types and aliases,
%% each with whether it is exported and its kind, which a `use` reaches
%% (report §4.2), and its constructors (type_kinds/1), any where they
%% cannot be read.
-type reached() :: {[atom()], [{atom(), atom()}], [atom()] | any,
                    ern_typecheck:module_types() | any}.
%% What may depend on a library's module that another hides (dependents/5):
%% a named package's build or a library's, or a compiled module of neither.
-type dependent() :: {package, #named_package{}} | {library, file:filename()}
                   | {module, [atom()]}.
%% What a build is given (given/3).
-type given() :: {directory, file:filename(), [ern_job:found()]} | {file, file:filename()}.
%% What a help reads of the job that refuses a name (unknown_hinted/3).
-type lookup() :: #lookup{}.
%% The names a module exports, by what a qualified name is looked for as:
%% "name", its values, "type", its types and aliases, and "constructor", the
%% constructors of its types that are not abstract (exports/3).
-type exports() :: #{string() => [atom()]}.
-export_type([load_path/0, given/0, lookup/0, exports/0]).

%% Report §11.1: the modules a path names compiled, each failure reported
%% as the job named Job reports it; 0 where every module compiled, else 1.
%% Report §11.9: in a root package each named package is built first, as a
%% directory is, and under `--emit-erl` as without it. The options may carry
%% `package_met`, what the walk of the directory given calls with a package
%% it meets (ern_job:sources/2), which refuses the build before anything is
%% compiled (report §11.1).
-spec compile(string(), [term()], file:filename(), io:device()) -> 0 | 1.
compile(Job, Options, Path, ErrorDevice) ->
    reading_once(fun() -> compile_given(Job, Options, Path, ErrorDevice) end).

compile_given(Job, Options, Path, ErrorDevice) ->
    Emit = case lists:member(emit_erl, Options) of
               true -> erl;
               false -> erc
           end,
    Kind = ern_job:path_kind(Path),
    Kind =:= regular orelse Kind =:= directory orelse ern_job:given_refused(Path, Kind),
    IsDirectory = Kind =:= directory,
    %% report §11.1: --verbose says each decision as it is made
    Say = verbose(Options, ErrorDevice),
    {SourceRoot, BuildRoot, _} = Roots = roots_of(Options, Path, IsDirectory),
    said_roots(SourceRoot, BuildRoot, Say),
    %% report §11.9: `ern build` refuses the file it is given, a name that
    %% is no module's or a path that breaks the rule of its shape, before it
    %% builds a named package, and then builds none
    IsDirectory orelse module_of(ern_job:absolute(Path), SourceRoot, file),
    Given = given(Path, IsDirectory, Options),
    %% report §11.1, §11.9: `ern build` says the root package after the
    %% build root, as `ern doc` does (started_said/4); then each named
    %% package's build, and the root package's modules are compiled against
    %% them as built
    package_said(Options, Say),
    {PackagesStatus, Built, _} = packages_built(Job, Options, ErrorDevice, Say),
    %% report §11.1: a directory under which the walk finds no source is
    %% said, with the flag or without, before the cleanup's lines
    case Given of
        {directory, _, []} -> no_source_said(Job, Path, ErrorDevice);
        _ -> ok
    end,
    %% report §11.9: the line said where a module of the root package does
    %% not compile and its manifest names a release of an earlier major
    {Status, _, _, _} = built_tree(Job, Given, Roots,
                                   built_in(Job, Given, Options,
                                            load_path(with_built(Options, Built))),
                                   Emit, proplists:get_value(written_earlier, Options, none),
                                   ErrorDevice, Say),
    max(PackagesStatus, Status).

%% Report §11.4: the same, writing nothing and removing nothing, for `ern
%% doc` to read its pages from, of what it is given, a directory it has
%% walked or a file (given/3), which it has found to be such: every module
%% is compiled but those Reading answers, each the compiled module `ern doc`
%% read from its .erc, which is not compiled again, and the compiled
%% modules, those read among them, are answered with the status. Reading is
%% given the --verbose Say once the roots and the root package are said, so
%% that each module read is said after them (§11.1).
-spec compile_in_memory(string(), [term()], given(), io:device(),
                        fun((fun((iodata()) -> ok)) -> #{[atom()] => binary()})) ->
          {0 | 1, #{[atom()] => binary()}}.
compile_in_memory(Job, Options, Given, ErrorDevice, Reading) ->
    reading_once(fun() ->
                     compile_given_in_memory(Job, Options, Given, ErrorDevice, Reading)
                 end).

compile_given_in_memory(Job, Options, Given, ErrorDevice, Reading) ->
    Say = verbose(Options, ErrorDevice),
    {Path, IsDirectory} = case Given of
                              {directory, Dir, _} -> {Dir, true};
                              {file, File} -> {File, false}
                          end,
    {SourceRoot, BuildRoot, _} = Roots = roots_of(Options, Path, IsDirectory),
    started_said(Options, SourceRoot, BuildRoot, Say),
    {Status, Compiled, _, _} = built_tree(Job, Given, Roots,
                                          built_in(Job, Given, Options, load_path(Options)),
                                          {memory, Reading(Say)},
                                          proplists:get_value(written_earlier, Options, none),
                                          ErrorDevice, Say),
    {Status, Compiled}.

%% The load path of the job Job, which compiles what it is given, a
%% directory's sources or a file, with the project it read as its root
%% package, where it read one (against_package/3).
built_in(Job, Given, Options, LoadPath) ->
    case proplists:get_value(root_package, Options, none) of
        none -> LoadPath;
        Dir -> LoadPath#load_path{built_in = {Job, element(1, Given), Dir}}
    end.

%% Report §11.1, §11.5: the commands that build Path, a source or a
%% directory of the package in the directory Dir that stands beside its
%% `src`, against the package's modules, the last for the job Job, `ern
%% build` or `ern doc`, each as it is given in Dir: `ern build src && ern
%% build --source-root examples --build-root examples/build --load-path
%% build examples/hello.ern`. The source root is the directory at the
%% package's top that Path is or stands under, and a file at the top has
%% none. None where Dir holds no `src`, where Path stands in none of the
%% package's own directories beside it, and where a path holds a character
%% the job escapes (ern_job:command_word/1).
-spec against_package(string(), file:filename(), file:filename()) -> string() | none.
against_package(Job, Path, Dir) ->
    Relative = ern_job:relative(ern_job:absolute(Path), Dir),
    IsBeside = Relative =/= outside andalso filelib:is_dir(filename:join(Dir, "src"))
        andalso not lists:member(hd(filename:split(Relative)), [".", "src", "build", "lib"]),
    case IsBeside of
        true ->
            Top = hd(filename:split(Relative)),
            Roots = case filelib:is_dir(filename:join(Dir, Top)) of
                        true -> [{"--source-root ", Top}, {"--build-root ", Top ++ "/build"}];
                        false -> []
                    end,
            Words = [{Option, ern_job:command_word(Given)}
                     || {Option, Given} <- Roots ++ [{"--load-path ", "build"}, {"", Relative}]],
            case lists:keymember(none, 2, Words) of
                true -> none;
                false -> lists:append(["ern build src && ", Job
                                       | [" " ++ Option ++ Word || {Option, Word} <- Words]])
            end;
        false ->
            none
    end.

%% Report §11.1: the source root and the build root of a build of Path, a
%% directory or a file, and whether an option gave the source root.
roots_of(Options, Path, IsDirectory) ->
    SourceRoot = source_root(Options, Path, case IsDirectory of
                                                true -> Path;
                                                false -> "."
                                            end),
    {SourceRoot, build_root(Options, SourceRoot), proplists:is_defined(source_root, Options)}.

%% Report §11.1: what a build is given, a directory with the sources its
%% walk finds under it (ern_job:sources/2), or a file.
-spec given(file:filename(), boolean(), [term()]) -> given().
given(Dir, true, Options) ->
    Sources = case proplists:get_value(package_met, Options) of
                  undefined -> ern_job:sources(Dir);
                  PackageMet -> ern_job:sources(Dir, PackageMet)
              end,
    {directory, Dir, Sources};
given(File, false, _Options) ->
    {file, File}.

%% Report §11.1, §11.4, §11.6: the line of the job named Job whose
%% directory, Dir, holds no source under it, which the job says with the
%% flag or without.
-spec no_source_said(string(), file:filename(), io:device()) -> ok.
no_source_said(Job, Dir, ErrorDevice) ->
    Say = saying(ErrorDevice),
    Say([Job, ": ", ern_job:shown(Dir), " holds no .ern"]).

%% Report §11.1: --verbose's lines of the source root and the build root a
%% build took.
said_roots(SourceRoot, BuildRoot, Say) ->
    Say(["source root ", ern_job:shown_in_place(SourceRoot)]),
    Say(["build root ", ern_job:shown_in_place(BuildRoot)]).

%% Report §11.4, §11.1, §11.9: --verbose's first lines of `ern doc` over a
%% source, the roots it took, the doc root after them where `--doc-root`
%% names one, and then the root package, in `ern build`'s order, which a
%% directory's job says also where it compiles nothing.
-spec started_said([term()], file:filename(), file:filename(), fun((iodata()) -> ok)) -> ok.
started_said(Options, SourceRoot, BuildRoot, Say) ->
    said_roots(SourceRoot, BuildRoot, Say),
    [Say(["doc root ", ern_job:shown(ern_job:absolute(DocRoot))])
     || {doc_root, DocRoot} <- Options],
    package_said(Options, Say).

%% Report §11.9: each named package built as a directory is (§11.1), its
%% `src` into its build, its cleanup with it, after the packages its
%% manifest names and otherwise in the root package's order, which the
%% job's options carry, `{package_order, Names}`. Its load path is the
%% standard library, the builds of the packages its own manifest names, as
%% built here, and the builds of the toolchain's libraries; no option's
%% directory and no other named package. A package with no `src` builds
%% nothing.
%%
%% The status, 1 where a package's module failed; each package as built,
%% by its name, with the namespaces of its modules that failed or were
%% left uncompiled, which a module that uses one is not compiled for, and
%% apart those left uncompiled, which its line names so (§11.1); and, in
%% build order, the packages one of whose modules failed itself, which
%% `ern install` and `ern uninstall` name in their last lines.
-spec packages_built(string(), [term()], io:device(), fun((iodata()) -> ok)) ->
          {0 | 1, #{string() => #named_package{}}, [string()]}.
packages_built(Job, Options, ErrorDevice, Say) ->
    reading_once(fun() -> each_package_built(Job, Options, ErrorDevice, Say) end).

each_package_built(Job, Options, ErrorDevice, Say) ->
    Named = [Package || {named_package, Package} <- Options],
    {Status, Built, Broken} =
        lists:foldl(fun(Name, {StatusAcc, BuiltAcc, BrokenAcc}) ->
                            #named_package{src = Src, build = Build, uses = Uses,
                                           written_earlier = Earlier} = Package =
                                lists:keyfind(Name, #named_package.name, Named),
                            case filelib:is_dir(Src) of
                                false ->
                                    {StatusAcc, BuiltAcc#{Name => Package}, BrokenAcc};
                                true ->
                                    LoadPath = load_path([{named_package, maps:get(Used, BuiltAcc)}
                                                          || Used <- Uses]),
                                    said_roots(Src, Build, Say),
                                    {PackageStatus, _, Failures, IsBroken} =
                                        built_tree(Job, {directory, Src, ern_job:sources(Src)},
                                                   {Src, Build, true}, LoadPath, erc, Earlier,
                                                   ErrorDevice, Say),
                                    Failed = [Namespace || {Namespace, _} <- Failures],
                                    Left = [Namespace || {Namespace, uncompiled} <- Failures],
                                    {max(StatusAcc, PackageStatus),
                                     BuiltAcc#{Name => Package#named_package{
                                                         failed = Failed,
                                                         left_uncompiled = Left}},
                                     [Name || IsBroken] ++ BrokenAcc}
                            end
                    end, {0, #{}, []}, [Name || {package_order, Names} <- Options, Name <- Names]),
    {Status, Built, lists:reverse(Broken)}.

%% Options with each named package as packages_built/4 built it, and one it
%% did not build, the installation's package's, as it stands (§11.9).
with_built(Options, Built) ->
    [case Option of
         {named_package, #named_package{name = Name} = Package} ->
             {named_package, maps:get(Name, Built, Package)};
         _ ->
             Option
     end || Option <- Options].

%% Report §11.1: one build, the modules Given names, a file or a directory
%% with its sources (given/3), from the source root into the build root,
%% Roots, which say whether the source root was given, over the load path
%% LoadPath, each failure reported as the job named Job reports it, and a
%% directory's cleanup made where every module compiled. The status, the
%% modules compiled in memory, the namespaces of the modules that failed or
%% were left uncompiled, each with which (failure_kind/1), and whether a
%% module failed that was not only left uncompiled.
%%
%% Report §11.9: where one did, and the package's manifest names a release
%% of an earlier major than the running `ern`'s, the line Earlier says so
%% after the errors and before the lines of the modules left uncompiled;
%% Earlier is none where it names none such.
%%
%% Report §11.1: a build that writes compiled modules, and in which every
%% module compiled, removes each stale one of its build root that it passed
%% over for a module it took from a later root of the load path, which a run
%% would find first.
built_tree(Job, Given, {SourceRoot, BuildRoot, IsRootGiven}, LoadPath, Emit, Earlier, ErrorDevice,
           Say) ->
    {Path, Files, Mode} = case Given of
                              {directory, Dir, Sources} -> {Dir, Sources, tree};
                              {file, File} -> {File, [File], file}
                          end,
    IsErc = Emit =:= erc,
    %% report §11.1: the roots a dependency is found under, the build root
    %% and then each root of the load path, and report §11.9: a named
    %% package's namespace under its build alone; a stale compiled module
    %% of the build root is none of them
    DependencyRoots = (with_root(BuildRoot, LoadPath))#load_path{stale_under = SourceRoot,
                                                                 root_given = IsRootGiven},
    %% report §11.1: a path that is no module's fails that file alone, and
    %% the rest are built; so does a module whose .erc holds another's
    {Found, Misnamed} = modules_of(Files, SourceRoot, Mode, DependencyRoots),
    {Modules, Held, Emitting} = case IsErc of
                                    true ->
                                        {Kept, Others, Forms} =
                                            kept_or_held(Found, BuildRoot, IsRootGiven),
                                        {Kept, Others, {erc, Forms}};
                                    false ->
                                        {Found, [], Emit}
                                end,
    SetAside = set_aside_installed_stdlib(SourceRoot),
    %% report §11.9: a build, which writes its modules, removes a stale
    %% compiled module it meets at a named package's namespace outside that
    %% package's build, saying so with the flag or without (§11.1); `ern
    %% doc` removes none
    Removed = case Emit of
                  {memory, _} -> none;
                  _ -> saying(ErrorDevice)
              end,
    try
        %% report §11.1: a module outside the source root is found under
        %% build-root, then under each --load-path root
        {Parsed, Refused, ParseFailed} =
            refused_hiding(Modules, parse_all(Modules, SourceRoot, DependencyRoots, Removed),
                           SourceRoot, DependencyRoots),
        Unparsed = Misnamed ++ Refused ++ Held ++ ParseFailed,
        %% report §11.1: the library's own modules depend on each other as
        %% ordinary modules do, and record no hash of it
        StdlibHash = case is_stdlib_root(SourceRoot) of
                         true -> none;
                         false -> ern_prelude:stdlib_hash()
                     end,
        %% report §11.1, §4.1: a cycle through the load path's modules is
        %% refused as one among the sources is; a module of the sources
        %% that failed before it was parsed is none of the load path's
        BuildNamespaces = [Namespace || #build_module{namespace = Namespace} <- Modules]
            ++ [Namespace || {Namespace, _, _} <- Misnamed, is_list(Namespace)],
        Outside = fun(Namespace) ->
                      case lists:member(Namespace, BuildNamespaces) of
                          true ->
                              [];
                          false ->
                              stale_removed(Namespace, DependencyRoots, Removed),
                              recorded_uses(Namespace, DependencyRoots, SourceRoot, Say)
                      end
                  end,
        {Ordered, Taken} = order(Parsed, {SourceRoot, DependencyRoots}, Outside),
        {Failed, Compiled} = built(Ordered, Unparsed,
                                   {SourceRoot, DependencyRoots, Emitting, StdlibHash,
                                    {build, IsRootGiven}}, Say),
        Failures = [{Namespace, failure_kind(Failure)}
                    || {Namespace, Failure, _} <- Failed, is_list(Namespace)],
        case [{Failure, Diagnostics} || {_, Failure, Diagnostics} <- Failed] of
            [] ->
                SaidRemoved = saying(ErrorDevice),
                Mode =:= tree andalso IsErc
                    andalso sweep(ern_job:absolute(Path), SourceRoot, BuildRoot,
                                  [compiled_file(Module, BuildRoot) || Module <- Modules],
                                  SaidRemoved),
                IsErc andalso [form_removed(File, SaidRemoved)
                               || Namespace <- Taken,
                                  {_, File} <- [stale_form(Namespace, DependencyRoots)],
                                  compiled_found(Namespace, DependencyRoots, SourceRoot)
                                      =/= none],
                {0, Compiled, Failures, false};
            Reported ->
                {Own, Skipped} = lists:partition(fun({Failure, _}) ->
                                                         failure_kind(Failure) =:= failed
                                                 end, Reported),
                [report_failure(Job, Failure, Diagnostics, ErrorDevice)
                 || {Failure, Diagnostics} <- Own],
                [io:format(ErrorDevice, "~s: ~ts~n", [Job, Earlier])
                 || Own =/= [], Earlier =/= none],
                [report_failure(Job, Failure, Diagnostics, ErrorDevice)
                 || {Failure, Diagnostics} <- Skipped],
                {1, Compiled, Failures, Own =/= []}
        end
    after
        put_back(SetAside)
    end.

%% Report §11.9, §11.1: the stale compiled module of Namespace a build meets
%% in its build root, outside the namespace's named package's build, before
%% the module is found (stale_form/2), removed and said by Removed, as the
%% cleanup removes and says one (form_removed/2). Removed is none for a job
%% that removes none.
stale_removed(_Namespace, _LoadPath, none) ->
    ok;
stale_removed(_Namespace, #load_path{named = []}, _Removed) ->
    ok;
stale_removed(Namespace, #load_path{named = Named} = LoadPath, Removed) ->
    case {package_at(ern_namespace:module_path(Namespace), Named),
          stale_form(Namespace, LoadPath)} of
        {#named_package{build = Build}, {Root, File}} when Root =/= Build ->
            form_removed(File, Removed);
        _ ->
            ok
    end.

%% Report §11.1: a compiled module a build removes, said by Say. A removal
%% the host refuses refuses the build with its reason (ern_job:delete/1).
form_removed(File, Say) ->
    ok = ern_job:delete(File),
    read_anew(File),
    Say(["removed ", ern_job:shown(File)]).

%% Report §11.1: whether a module's failure, as built/4 answers it, is its
%% own, `failed`, or that it was left `uncompiled` since a module it uses
%% did not compile.
failure_kind({skipped, _, _, _}) -> uncompiled;
failure_kind(_) -> failed.

%% Report §11.1: a .erc that holds another namespace than the build names
%% is not written over, as a build of a file under another source root
%% would write it: the file is another module's, and its module fails, by
%% its namespace, so that a module that uses it is not compiled either.
%% Where the build was given no source root, the refusal names the option
%% that names one, or the file's removal; where it was, the file is to be
%% removed (held_another/4). The modules the build compiles, those it
%% refuses so, and what each of the first is read as here, once, by its
%% namespace, where it may be current (current/5): the interface chunk of a
%% form this build of `ern` wrote whose code the host will load as the
%% module's unit (§11).
kept_or_held(Modules, BuildRoot, IsRootGiven) ->
    lists:foldr(fun(#build_module{namespace = Namespace} = Module, {Kept, Held, Forms}) ->
                        Erc = compiled_file(Module, BuildRoot),
                        {Beam, Read} = form_read(Erc),
                        case Read of
                            {ok, #{interface := #interface{namespace = Other}}}
                              when Other =/= Namespace ->
                                Advice = case IsRootGiven of
                                             false -> source_root;
                                             true -> kept
                                         end,
                                Refusal = held_another(Erc, Other, Namespace, Advice),
                                {Kept, [{Namespace, {refused, Refusal}, []} | Held], Forms};
                            {ok, Chunk} ->
                                Unit = ern_namespace:erlang_module(Namespace),
                                Forms1 = case is_this_build(Chunk)
                                             andalso ern_chunk:is_loadable(Unit, Beam) of
                                             true -> Forms#{Namespace => Chunk};
                                             false -> Forms
                                         end,
                                {[Module | Kept], Held, Forms1};
                            {error, _} ->
                                {[Module | Kept], Held, Forms}
                        end
                end, {[], [], #{}}, Modules).

%% Where a build writes the compiled form of a module.
compiled_file(#build_module{relative = Relative}, BuildRoot) ->
    filename:join(BuildRoot, filename:rootname(Relative)) ++ ".erc".

%% Report §11.1, §11.2: a file found by a module's namespace that holds
%% another module, Held, refused: it is no module of that name, the cause,
%% and the job's advice after a semicolon, one of four. Held holds no
%% character the job escapes (interface_chunk/1).
%%
%% `rebuild`, the refusal a run's reading and the shell's load give, where
%% the module goes once the file is gone.
%%
%% `source_root`, a build's given no source root, its own module's and a
%% dependency's, by the source root the file's path and Held give, the
%% root a word of the command (§11.7, ern_job:command_word/1), or the
%% removal alone where the path does not end in Held's segments or the
%% root holds a character the job escapes.
%%
%% `kept`, a build's given its source root, which writes over no other
%% module's file.
%%
%% `config_dir`, the start of a node given `--config-dir`, whose load path
%% holds the file, by a build root under the program's root where the path
%% ends in Held's segments, or the removal alone where it does not.
-spec held_another(file:filename(), [atom()], [atom()],
                   rebuild | source_root | kept | config_dir) -> string().
held_another(File, Held, Namespace, Advice) ->
    Name = ern_namespace:text(Namespace),
    lists:flatten([ern_job:shown(File), " holds ", ern_namespace:text(Held), ", not ", Name, "; ",
                   advice(Advice, File, Held, Name)]).

advice(rebuild, _File, _Held, Name) ->
    ["remove it, and build ", Name, " from its source root"];
advice(source_root, File, Held, _Name) ->
    case is_held_path(File, Held)
        andalso ern_job:command_word(
                  ern_job:shown(ern_job:root_of(ern_job:absolute(File), Held))) of
        Root when is_list(Root) ->
            ["build with --source-root ", Root, ", ", ern_namespace:text(Held),
             "'s source root, or remove ", ern_job:shown(File)];
        _ ->
            ["remove ", ern_job:shown(File)]
    end;
advice(kept, _File, _Held, Name) ->
    ["remove it to build ", Name, " there"];
advice(config_dir, File, Held, _Name) ->
    case is_held_path(File, Held) of
        true -> "remove it, or keep a build root outside the program's root";
        false -> "remove it"
    end.

%% Whether the path of File ends in the segments of the module it holds,
%% Held, as a build root under the program's root would write it.
is_held_path(File, Held) ->
    Absolute = ern_job:absolute(File),
    ern_job:relative(Absolute, ern_job:root_of(Absolute, Held))
        =:= ern_namespace:module_path(Held) ++ ".erc".

%% Report §11.1, §11.2: what --verbose writes with, a line on the job's
%% ErrorDevice for each decision as the job makes it, where Options hold
%% the flag, and nothing where they do not. A path it names is written as
%% ern_literal:control_free/1 writes it (§11).
-spec verbose([term()], io:device()) -> fun((iodata()) -> ok).
verbose(Options, ErrorDevice) ->
    case lists:member(verbose, Options) of
        true -> saying(ErrorDevice);
        false -> fun ?MODULE:unsaid/1
    end.

%% What a job says --verbose's lines with where the flag is not given.
-spec unsaid(iodata()) -> ok.
unsaid(_Line) ->
    ok.

%% Whether what a job says with, Say, writes the lines it is given
%% (verbose/2), by which the work a line alone needs is left out where it
%% is not said.
-spec is_saying(fun((iodata()) -> ok)) -> boolean().
is_saying(Say) ->
    Say =/= fun ?MODULE:unsaid/1.

%% Report §11.1, §11.4: what a job says with the flag or without, a file it
%% removed, as verbose/2 writes a line.
-spec saying(io:device()) -> fun((iodata()) -> ok).
saying(ErrorDevice) ->
    fun(Line) -> io:format(ErrorDevice, "~ts~n", [ern_literal:control_free(Line)]) end.

%% Report §11.1, §11.2, §11.4, §11.9: what --verbose says of the root
%% package the job read, its manifest and each named package, which Options
%% carry where the flag asks for it (ern_package:said/1).
-spec package_said([term()], fun((iodata()) -> ok)) -> ok.
package_said(Options, Say) ->
    lists:foreach(Say, [Line || {package_said, Line} <- Options]).

%% The modules the files are, and a failure for each file whose path is
%% none's, keyed by the file, since it has no namespace. Report §11,
%% §11.1: a file the walk found that reaches no regular file fails so too,
%% as a file the build cannot read, with the refusal its path alone earns
%% (module_of/3) and otherwise `is no regular file`, and is not opened. It
%% is keyed by its file and joins no module, since a module's source looked
%% for passes it over, so a module that uses its namespace finds it
%% elsewhere.
%%
%% A module at a taken namespace fails too, by its namespace (report §4.2),
%% and so, report §11.9, does one outside the named packages at a named
%% package's namespace that the package's build does not hold
%% (outside_package/3): each fails alone, and a module that uses it is
%% named as one left uncompiled. One at a namespace the package's build
%% holds fails by its file, since a module that uses the namespace takes it
%% from that build alone and is compiled against it, where no compiled
%% module elsewhere is refused in its place (found_out_of_place/4). A
%% module that hides a library's module is refused once the job's reach is
%% known (refused_hiding/4).
-spec modules_of([ern_job:found()], file:filename(), tree | file, load_path()) ->
          {[#build_module{}],
           [{{file, file:filename()} | [atom()], {refused, string()}, []}]}.
modules_of(Files, SourceRoot, Mode, LoadPath) ->
    lists:foldr(fun({unopened, Source}, {Modules, Misnamed}) ->
                        Refusal = try module_of(ern_job:absolute(Source), SourceRoot, Mode) of
                                      #build_module{} -> ern_job:refusal(Source, unopened)
                                  catch
                                      throw:{cli_error, PathRefusal} -> PathRefusal
                                  end,
                        {Modules, [{{file, Source}, {refused, Refusal}, []} | Misnamed]};
                   (Source, {Modules, Misnamed}) ->
                        try placed_module(ern_job:absolute(Source), SourceRoot, Mode) of
                            {taken, #build_module{namespace = Namespace}, Refusal} ->
                                {Modules, [{Namespace, {refused, Refusal}, []} | Misnamed]};
                            {ok, #build_module{namespace = Namespace, file = File} = Module} ->
                                case outside_package(File, Namespace, LoadPath) of
                                    none ->
                                        {[Module | Modules], Misnamed};
                                    Refusal ->
                                        Key = case is_package_held(Namespace, LoadPath) of
                                                  false -> Namespace;
                                                  true -> {file, Source}
                                              end,
                                        {Modules, [{Key, {refused, Refusal}, []} | Misnamed]}
                                end
                        catch
                            throw:{cli_error, Refusal} ->
                                {Modules, [{{file, Source}, {refused, Refusal}, []} | Misnamed]}
                        end
                end, {[], []}, Files).

%% Report §4.2, §11.1: the refusal of the module of Namespace that File
%% holds, a source or a compiled form, which hides a library's module of
%% that namespace, where its source, Source, lies outside that library's
%% source root and a module the job takes depends on the library's module:
%% a library's, a named package's, or one of the compiled modules the job
%% takes from another root of the load path, which Taking gives; none where
%% it is no library module's namespace, is that library's own module, or
%% nothing depends on the module.
%%
%% A dependent under File's own root was built with File, against it and
%% not the library's, and is passed over. Libraries are the builds of the
%% toolchain's libraries in the load path's order, found once by the job
%% (ern_tree:libraries/0), and the named packages are LoadPath's, whose
%% builds stand before them. A library's files are read only where
%% Namespace is a library module's, and its modules, the packages' and
%% Taking's only where the module hides it.
-spec hiding(file:filename(), [atom()], file:filename() | none, [file:filename()],
             load_path(), fun(() -> [#taken_form{}])) -> none | string().
hiding(File, Namespace, Source, Libraries, LoadPath, Taking) ->
    case hidden_library(Namespace, Source, Libraries) of
        none -> none;
        Library -> hides(File, Namespace, Library,
                         dependents(whole, Libraries, LoadPath, Taking(),
                                    form_root(File, Namespace)))
    end.

%% Report §4.2, §11.1: the build of the library whose module of Namespace
%% the module whose source is Source hides, where that source, or none,
%% lies outside the library's source root; none where Namespace is no
%% library module's or the module is the library's own.
-spec hidden_library([atom()], file:filename() | none, [file:filename()]) ->
          none | file:filename().
hidden_library(Namespace, Source, Libraries) ->
    case first_holding(ern_namespace:module_path(Namespace) ++ ".erc", Libraries) of
        none ->
            none;
        {Library, _} ->
            case Source =/= none
                andalso ern_job:relative(Source, library_root(Library)) =/= outside of
                true -> none;
                false -> Library
            end
    end.

%% Report §4.2, Appendix G: the namespace of each module of the libraries
%% whose builds are Libraries, beside the build that holds it, the first
%% where two do, so that a job that asks of every module it takes whether
%% it stands at a library module's namespace lists the builds once
%% (ern_cli).
-spec library_modules([file:filename()]) -> #{[atom()] => file:filename()}.
library_modules(Libraries) ->
    maps:from_list(lists:reverse(
                     [{ern_namespace:namespace(
                         filename:split(filename:rootname(ern_job:relative(Erc, Library)))),
                       Library}
                      || Library <- Libraries, Erc <- ern_job:compiled_under(Library)])).

%% Report §4.2, §11.1: the modules parsed, Parsed, and those that failed,
%% Failed, with each module of the build's that hides a library's module
%% refused where a compiled module the job takes depends on the hidden
%% module, naming the first such in the load path's order, by its build
%% where a library's or a named package's holds it (dependents/5);
%% its refusal is its only error, and it fails by its namespace, so that a
%% module that uses it is named as one left uncompiled. The compiled
%% modules the job takes are those the modules it is given, Modules,
%% depend on (reach/3), found only where a module of the build hides one.
%% The modules parsed, those refused so, and the rest that failed.
refused_hiding(Modules, {Parsed, Failed}, SourceRoot, DependencyRoots) ->
    Libraries = ern_tree:libraries(),
    case [{Namespace, File, Library}
          || #build_module{namespace = Namespace, file = File} <- Modules,
             Library <- [hidden_library(Namespace, File, Libraries)], Library =/= none] of
        [] ->
            {Parsed, [], Failed};
        Hiding ->
            Dependents = dependents(taken, Libraries, DependencyRoots,
                                    reach(Parsed, SourceRoot, DependencyRoots), none),
            Refused = [{Namespace, {refused, Refusal}, []}
                       || {Namespace, File, Library} <- Hiding,
                          Refusal <- [hides(File, Namespace, Library, Dependents)],
                          Refusal =/= none],
            IsRefused = fun(Namespace) -> lists:keymember(Namespace, 1, Refused) end,
            {[Module || #build_module{namespace = Namespace} = Module <- Parsed,
                        not IsRefused(Namespace)],
             Refused,
             [Failure || {Namespace, _, _} = Failure <- Failed, not IsRefused(Namespace)]}
    end.

%% Report §4.2: the job's reach past the build's own modules, Parsed: each
%% compiled module they depend on, directly or through another, found on
%% the load path as a build finds a dependency (compiled_found/3).
reach(Parsed, SourceRoot, DependencyRoots) ->
    Own = maps:from_list([{Namespace, Dependencies}
                          || #build_module{namespace = Namespace,
                                           dependencies = Dependencies} <- Parsed]),
    taken_forms(lists:append(maps:values(Own)), Own, {SourceRoot, DependencyRoots}, #{}).

%% Report §11.2, §4.2: the compiled modules a run takes for the modules of
%% Namespaces, those and each they depend on, directly or through another,
%% found on the load path LoadPath as a run finds them, with no source
%% root; read again where a run refuses a module compiled against another
%% interface of one that may hide a library's (ern_cli).
-spec taken_from([[atom()]], load_path()) -> [#taken_form{}].
taken_from(Namespaces, LoadPath) ->
    taken_forms(Namespaces, #{}, {none, LoadPath}, #{}).

%% The compiled modules found for Namespaces and each they depend on, each
%% once, with the modules its compiled form records that it depends on; a
%% module of Own, the build's own, or one met before, Seen, is passed
%% over, and one found nowhere is none.
taken_forms([], _Own, _Roots, Seen) ->
    [#taken_form{namespace = Namespace, file = Erc, uses = Uses}
     || Namespace := {Erc, Uses} <- Seen, Erc =/= none];
taken_forms([Namespace | Rest], Own, Roots, Seen)
  when is_map_key(Namespace, Own); is_map_key(Namespace, Seen) ->
    taken_forms(Rest, Own, Roots, Seen);
taken_forms([Namespace | Rest], Own, Roots, Seen) ->
    #taken_form{file = Erc, uses = Uses} = taken_form(Namespace, Roots),
    taken_forms(Uses ++ Rest, Own, Roots, Seen#{Namespace => {Erc, Uses}}).

%% The compiled module found for Namespace, with the modules its compiled
%% form records that it depends on; its file none where none is found.
taken_form(Namespace, {SourceRoot, LoadPath}) ->
    case compiled_found(Namespace, LoadPath, SourceRoot) of
        {_, Erc} ->
            Uses = case read_erc(Erc) of
                       {ok, #{deps := DependencyHashes}} ->
                           [Dependency || {Dependency, _} <- DependencyHashes];
                       _ ->
                           []
                   end,
            #taken_form{namespace = Namespace, file = Erc, uses = Uses};
        none ->
            #taken_form{namespace = Namespace, file = none}
    end.

build_root({library, Root}) -> Root;
build_root({package, #named_package{build = Build}}) -> Build.

%% Report §11.1, Appendix E.28: the refusal of a compiled form, File, that
%% hides a library's module, as hiding/6 gives a module's, by its interface
%% chunk, Chunk: a library's and a named package's build counted whole
%% beside the compiled modules Taking gives (dependents/5).
-spec form_hiding(file:filename(), ern_interface:chunk(), [file:filename()], load_path(),
                  fun(() -> [#taken_form{}])) -> none | string().
form_hiding(File, #{interface := #interface{namespace = Namespace}} = Chunk, Libraries,
            LoadPath, Taking) ->
    hiding(File, Namespace, form_source(File, Chunk, Namespace), Libraries, LoadPath, Taking).

%% Report §11.2, §11.1, §4.2: the refusal of a run, a test or a node's start
%% that takes the compiled form File, of Chunk, which hides a library's
%% module, where one of the compiled modules the job takes, which Taking
%% gives, depends on the library's module: File named as §11.1 names a
%% module that hides the library's, whatever its interface, with the first
%% such dependent in the load path's order (dependents/5), a
%% library's or a named package's counted only where the job takes it, and
%% one under File's own root passed over (hiding/6); none otherwise. What
%% the job takes is asked only where File hides one.
-spec taken_hiding(file:filename(), ern_interface:chunk(), [file:filename()], load_path(),
                   fun(() -> [#taken_form{}])) -> none | string().
taken_hiding(File, #{interface := #interface{namespace = Namespace}} = Chunk, Libraries,
             LoadPath, Taking) ->
    case hidden_library(Namespace, form_source(File, Chunk, Namespace), Libraries) of
        none ->
            none;
        Library ->
            hides(File, Namespace, Library,
                  dependents(taken, Libraries, LoadPath, Taking(), form_root(File, Namespace)))
    end.

%% The source a compiled form, File, records in its interface chunk, Chunk,
%% from the root its namespace descends from; none recorded is outside
%% every library's (hidden_library/3).
form_source(File, Chunk, Namespace) ->
    case Chunk of
        #{source_path := Recorded} ->
            recorded_path(form_root(File, Namespace), Recorded);
        #{} ->
            none
    end.

%% Report §11.1: the source a compiled form under the root Root records, its
%% path from there, Recorded, absolute.
recorded_path(Root, Recorded) ->
    ern_job:absolute(filename:join(Root, unicode:characters_to_list(Recorded))).

%% Report §11.1, §11.2: the dependents of a library's module in the load
%% path's order (in_order/2), each with the modules it uses: each of Taken,
%% the compiled modules the job takes, by the dependent it stands for
%% (standing/3), with those its compiled form records. Where Builds is
%% `whole`, each named package's build and each library's stands there too,
%% with `whole` for what it uses, since every module it holds counts
%% (is_dependent/2), in place of the modules of it that the job takes. A
%% module of the job's own is left out, and so is one under Beside, the root
%% of the module that hides the library's, or none for a build's, whose own
%% modules are under its own roots.
-spec dependents(whole | taken, [file:filename()], load_path(), [#taken_form{}],
                 file:filename() | none) -> [{dependent(), [[atom()]] | whole}].
dependents(Builds, Libraries, LoadPath, Taken, Beside) ->
    BuildRoots = build_roots(Libraries, LoadPath),
    Held = [{Root, Build, whole} || Builds =:= whole, {Root, Build} <- BuildRoots],
    Stood = [{Root, Dependent, Uses}
             || #taken_form{uses = Uses} = Form <- Taken,
                {Root, Dependent} <- [standing(Form, BuildRoots, LoadPath)],
                not lists:keymember(Root, 1, Held)],
    in_order([{Root, dependent_key(Dependent), {Dependent, Uses}}
              || {Root, Dependent, Uses} <- Held ++ Stood, Root =/= Beside],
             LoadPath).

%% The root a module's file, File, stands under, absolute.
form_root(File, Namespace) ->
    ern_job:root_of(ern_job:absolute(File), Namespace).

dependent_key({module, Namespace}) -> Namespace;
dependent_key(_) -> [].

%% The builds of each named package of LoadPath and of each library of
%% Libraries, each beside its root, absolute.
build_roots(Libraries, #load_path{named = Named}) ->
    [{ern_job:absolute(build_root(Build)), Build}
     || Build <- [{package, Package} || Package <- Named]
                     ++ [{library, Root} || Root <- Libraries]].

%% Report §11.1: the dependent the compiled module Taken stands for, beside
%% the root it stands under, the directory its namespace descends from: a
%% build of BuildRoots that is that root, a library's or a named package's,
%% or the module itself, `{module, Namespace}`, under any other root that is
%% none of the job's own (with_root/2); none under one of those, whose
%% modules are the program's.
standing(#taken_form{namespace = Namespace, file = File}, BuildRoots, #load_path{own = Own}) ->
    Root = form_root(File, Namespace),
    case lists:keyfind(Root, 1, BuildRoots) of
        {Root, Build} ->
            {Root, Build};
        false ->
            case lists:member(Root, Own) of
                true -> none;
                false -> {Root, {module, Namespace}}
            end
    end.

%% Report §11.1, §11.2: the items of Entries, each beside the root that
%% holds it and its key under that root, in the load path's order: by the
%% place of the root, its first where it stands twice, and under one root
%% by the key, a module's namespace; an item whose root the load path does
%% not hold stands after the rest, and items of one place and key stand in
%% the order given.
in_order(Entries, #load_path{roots = Roots}) ->
    Places = maps:from_list(lists:reverse([{ern_job:absolute(Root), Place}
                                           || {Place, Root} <- lists:enumerate(Roots)])),
    Last = length(Roots) + 1,
    [Item || {_, Item} <- lists:keysort(1, [{{maps:get(Root, Places, Last), Key}, Item}
                                            || {Root, Key, Item} <- Entries])].

%% Report §11.9: the refusal of a module outside the named packages, its
%% source File under no named package's `src`, at a named package's
%% namespace or under it, `src/leaf.ern: Leaf is the package leaf's, which
%% package.conf names; give leaf another name` (packages_namespace/3); none
%% for any other. A path is compared as it is resolved (§11), so a source
%% reached through a link under `lib` lies in the package's `src` by the
%% link's path alone.
-spec outside_package(file:filename(), [atom()], load_path()) -> none | string().
outside_package(_File, _Namespace, #load_path{named = []}) ->
    none;
outside_package(File, Namespace, #load_path{named = Named}) ->
    case package_at(ern_namespace:module_path(Namespace), Named) of
        none ->
            none;
        Package ->
            IsPackages = lists:any(fun(#named_package{src = Src}) ->
                                       ern_job:relative(File, Src) =/= outside
                                   end, Named),
            case IsPackages of
                true -> none;
                false -> packages_namespace(File, Namespace, Package)
            end
    end.

%% Report §11.9, §11.2, Appendix E.28: the refusal of a compiled form given
%% a run, a test or a load out of its place, File, which holds the module
%% of Namespace: at a named package's namespace or under it, outside that
%% package's build, in the words of a module found there,
%% `build/epx.erc: Epx is the package epx's, which package.conf names; give
%% epx another name` (packages_namespace/3), or in a named package's build
%% at any other namespace, `lib/epx/build/tool.erc holds Tool, and the
%% package epx provides Epx and what stands under it`; none for any other.
-spec form_out_of_place(file:filename(), [atom()], load_path()) -> none | string().
form_out_of_place(_File, _Namespace, #load_path{named = []}) ->
    none;
form_out_of_place(File, Namespace, #load_path{named = Named}) ->
    Absolute = ern_job:absolute(File),
    case package_at(ern_namespace:module_path(Namespace), Named) of
        #named_package{build = Build} = Package ->
            case ern_job:relative(Absolute, Build) of
                outside -> packages_namespace(File, Namespace, Package);
                _ -> none
            end;
        none ->
            case [Package || #named_package{build = Build} = Package <- Named,
                             ern_job:relative(Absolute, Build) =/= outside] of
                [#named_package{name = Name} | _] ->
                    {ok, Provided} = ern_namespace:segment(Name),
                    lists:flatten([ern_job:shown(File), " holds ", ern_namespace:text(Namespace),
                                   ", and the package ", Name, " provides ", Provided,
                                   " and what stands under it"]);
                [] ->
                    none
            end
    end.

%% Report §11.9, §8.7, Appendix E.28: the refusal of the compiled module
%% File, found by its namespace, Namespace, under the root Root of the load
%% path LoadPath (looked_in/3), where Namespace is a named package's or
%% under it and Root is not that package's build, in the words of the
%% build's refusal at the file found (packages_namespace/4), whether or not
%% the package's build holds the module too; none for any other. Where a
%% `--load-path` alone puts Root on the load path, the refusal first names
%% leaving that option out, which takes the root away; where anything else
%% puts it there too, leaving the option out would not, and it is not named.
-spec found_out_of_place(file:filename(), file:filename(), [atom()], load_path()) ->
          none | string().
found_out_of_place(_Root, _File, _Namespace, #load_path{named = []}) ->
    none;
found_out_of_place(Root, File, Namespace, #load_path{named = Named, given_alone = Alone}) ->
    case package_at(ern_namespace:module_path(Namespace), Named) of
        none -> none;
        #named_package{build = Root} -> none;
        Package -> packages_namespace(File, Namespace, Package, [Root || lists:member(Root, Alone)])
    end.

%% Report §11.9: the refusal of the module of Namespace at File, a source
%% or a compiled module, which stands at the named package Package's
%% namespace or under it and is not the package's, `src/leaf.ern: Leaf is
%% the package leaf's, which package.conf names; give leaf another name`,
%% the part of the path to rename named as §11.1 names a taken segment's
%% (placed_module/3): the first under its root, which is the package's
%% name, a file's or a directory's. Where the root package is the
%% installation's, the refusal names the other way out too, a root package
%% of the job's own.
packages_namespace(File, Namespace, Package) ->
    packages_namespace(File, Namespace, Package, []).

%% The same, where Given holds the root of the load path the module was
%% found under where a `--load-path` alone puts it there, whose leaving out
%% the refusal names first, the root a word of a command (report §11.7): `;
%% leave out --load-path /home/ada/src/leaf/build, or give leaf another
%% name`.
packages_namespace(File, Namespace, #named_package{name = Name, installation = Installed} =
                                        Package, Given) ->
    WaysOut = [Way || Root <- Given,
                      Way <- [ern_job:command_clause("leave out --load-path ",
                                                     ern_job:shown(Root), "")],
                      Way =/= ""]
        ++ [["give ", Name, " another name"]]
        ++ ["start the job in a directory that holds a package.conf" || Installed],
    lists:flatten([ern_job:shown(File), ": ", ern_namespace:text(Namespace), " is ",
                   packages_own(Package), "; ", ways_out(WaysOut)]).

%% Report §11.9: the ways out of a refusal in their order, the last after
%% `or`, `A, or B` and `A, B, or C`.
ways_out([Last]) -> Last;
ways_out([First, Last]) -> [First, ", or ", Last];
ways_out([First | Rest]) -> [First, ", ", ways_out(Rest)].

%% Report §11.9: whose a refused module's namespace is, `the package epx's,
%% which package.conf names`.
packages_own(#named_package{name = Name, manifest = Manifest}) ->
    ["the package ", Name, "'s, which ", ern_job:shown(Manifest), " names"].

%% Report §11.9: the named package whose namespace the module at the path
%% Path stands at or under, its first segment the package's name, `epx` and
%% `epx/window` for `epx`; none.
package_at(Path, Named) ->
    [First | _] = string:split(Path, "/"),
    case lists:keyfind(First, #named_package.name, Named) of
        false -> none;
        Package -> Package
    end.

%% Report §11.9: the ending of a refusal of a module found nowhere, §11.5's,
%% the shell's or a run's (§11.2), at the path Path, `epx` or `epx/window`,
%% that says what holds its namespace: where it stands at the namespace of a
%% named package whose build is not there, `; epx 0.3.0 is installed and not
%% built; ern install builds it` of the installation's package, and `; epx
%% 0.2.1 is under lib and not built; ern build builds it` of a project's;
%% where the root package is a project's, that of a package the installation
%% holds and the project neither names nor is (unnamed_installed/2); the
%% empty text for any other. A package whose build is not there and which
%% the job itself builds, its build on the load path all the same, has
%% none. The version is the one its `VERSION` writes, `-dev` with it.
-spec installed_ending(file:filename(), load_path()) -> string().
installed_ending(Path, #load_path{named = Named, versions_installed = VersionsInstalled}) ->
    case package_at(Path, Named) of
        #named_package{installation = Installed, name = Name, version = Version, build = Build,
                       roots = Roots} ->
            {Where, Job} = case Installed of
                               true -> {" is installed", "install"};
                               false -> {" is under lib", "build"}
                           end,
            case lists:member(Build, Roots) orelse filelib:is_dir(Build) of
                true -> "";
                false -> lists:flatten(["; ", Name, " ", Version, Where, " and not built; ern ",
                                        Job, " builds it"])
            end;
        none when VersionsInstalled =/= none ->
            unnamed_installed(Path, VersionsInstalled);
        none ->
            ""
    end.

%% Report §11.9: the ending of a refusal of a module found nowhere at the
%% path Path under a project's root package, where Path stands at the
%% namespace of a package the installation's package holds, `; matrix 0.4.0
%% is installed, and a package reads only what package.conf names`, the
%% version the one VersionsInstalled gives for the package's name and the
%% manifest's name written as the rule writes it, whatever the project's
%% manifest is reached by; none otherwise. The function is the job's
%% (ern_cli:packaged/5), since the reader of a manifest shapes no `.erc`
%% and stands outside the compiler's hash (compiler_modules/0), and it
%% reads the installation's manifest for the refusal alone.
unnamed_installed(Path, VersionsInstalled) ->
    [First | _] = string:split(Path, "/"),
    case maps:find(First, VersionsInstalled()) of
        error -> "";
        {ok, Version} -> lists:flatten(["; ", First, " ", Version, " is installed, and a"
                                        " package reads only what package.conf names"])
    end.

%% Report §11.9: LoadPath, its function of the versions the installation
%% holds answering the ones it read once, so that all of a module's
%% refusals take one read of the installation's manifest (checked/5).
installed_once(#load_path{versions_installed = none} = LoadPath) ->
    LoadPath;
installed_once(#load_path{versions_installed = VersionsInstalled} = LoadPath) ->
    LoadPath#load_path{versions_installed = fun() ->
                                                read_once(versions_installed, VersionsInstalled)
                                            end}.

%% Report §11.9: whether the build of the named package at whose namespace
%% Namespace stands holds its module.
is_package_held(Namespace, #load_path{named = Named}) ->
    Path = ern_namespace:module_path(Namespace),
    #named_package{build = Build} = package_at(Path, Named),
    filelib:is_regular(filename:join(Build, Path ++ ".erc")).

%% Report §11.1: the refusal of File's module of Namespace, which hides the
%% module of the library whose build is Library, naming the first of
%% Dependents, in the load path's order, that depends on the hidden module,
%% Library's own among them, by its library or its named package, and by
%% itself where it has neither, and the file's name to change, as a taken
%% segment's refusal names the part of the path to rename
%% (placed_module/3); none where none does.
hides(File, Namespace, Library, Dependents) ->
    case lists:search(fun(Dependent) -> is_dependent(Dependent, Namespace) end, Dependents) of
        {value, {Dependent, _}} ->
            lists:flatten([ern_job:shown(File), ": ", ern_namespace:text(Namespace),
                           " hides the library ", library_name(Library), ", which ",
                           dependent_text(Dependent), " names; give ",
                           filename:rootname(filename:basename(File)), " another name"]);
        false ->
            none
    end.

%% Whether a dependent uses the module of Namespace: by the modules it uses,
%% or, a build counted whole, where a module of it depends on that one, as
%% its compiled form records what it was compiled against; a form this
%% build of `ern` cannot read records nothing. Report §11.9: a
%% named package's modules are those of its build as the job finds it, at
%% the package's namespaces alone, which `ern build` builds first; a build
%% that is not there holds none.
is_dependent({{package, #named_package{build = Build} = Package}, whole}, Namespace) ->
    filelib:is_dir(Build)
        andalso lists:any(fun({_, Erc}) -> is_compiled_using(Erc, Namespace) end,
                          compiled_on(#load_path{roots = [Build], named = [Package]}));
is_dependent({{library, Root}, whole}, Namespace) ->
    lists:any(fun(Erc) -> is_compiled_using(Erc, Namespace) end, ern_job:compiled_under(Root));
is_dependent({_, Uses}, Namespace) ->
    lists:member(Namespace, Uses).

is_compiled_using(Erc, Namespace) ->
    case read_erc(Erc) of
        {ok, #{deps := DependencyHashes}} -> lists:keymember(Namespace, 1, DependencyHashes);
        _ -> false
    end.

dependent_text({package, #named_package{name = Name}}) ->
    ["the package ", Name];
dependent_text({library, Root}) ->
    ["the library ", library_name(Root)];
dependent_text({module, Namespace}) ->
    ["the module ", ern_namespace:text(Namespace)].

%% Report Appendix G: a library by its namespace, its directory's name read
%% as a module's file name is (§4.2): `Markdown` of `build/libs/markdown`.
-spec library_name(file:filename()) -> string().
library_name(Library) ->
    ern_namespace:text(ern_namespace:namespace([filename:basename(Library)])).

%% Report §11.1, §11.5: a module's failure, its errors or the refusal of
%% something it needs, as a refusal of the job is said, its text holding no
%% control character (§11, ern_literal:control_free/1).
report_failure(Job, {refused, Refusal}, [], ErrorDevice) ->
    io:format(ErrorDevice, "~s: ~ts~n", [Job, ern_literal:control_free(Refusal)]);
%% report §11.1: a module left uncompiled is named, with the module it uses
%% that failed, or that was itself left uncompiled
report_failure(Job, {skipped, Namespace, Dependency, Kind}, [], ErrorDevice) ->
    Which = case Kind of
                failed -> "which failed";
                uncompiled -> "which is not compiled"
            end,
    io:format(ErrorDevice, "~s: ~ts is not compiled, since it names ~ts, ~s~n",
              [Job, ern_namespace:text(Namespace), ern_namespace:text(Dependency), Which]);
report_failure(_Job, File, Diagnostics, ErrorDevice) ->
    report_errors(File, Diagnostics, ErrorDevice).

%% Report §11.1: the parsed modules Order compiled in memory in that order,
%% each after the modules it depends on, against the `.erc`s under
%% BuildRoot for any other: the modules that failed, as built/4 answers
%% them, and the compiled modules by namespace. A module's code is the
%% same whatever order its build checks the modules in, which a test of the
%% standard library's own build holds.
-spec compiled_in_order([#build_module{}], file:filename(), file:filename()) ->
          {[term()], #{[atom()] => binary()}}.
compiled_in_order(Order, SourceRoot, BuildRoot) ->
    StdlibHash = case is_stdlib_root(SourceRoot) of
                     true -> none;
                     false -> ern_prelude:stdlib_hash()
                 end,
    SetAside = set_aside_installed_stdlib(SourceRoot),
    try
        %% a build in memory writes nothing, and so says nothing
        built(Order, [], {SourceRoot, load_path_of([BuildRoot]), {memory, #{}}, StdlibHash,
                          {build, true}},
              fun ?MODULE:unsaid/1)
    after
        put_back(SetAside)
    end.

%% Report §11.1, §11.5: every module built, in order, but one that uses a
%% module that failed, whose errors would follow from that one's. A module
%% is checked in order, and emitted once every module of the build its
%% forms reference is checked, by the positions their interfaces give: a
%% module of the standard library's own build that names another by a
%% prelude name or an operator alone, `<>` on paths naming `Path.<>`, does
%% not depend on it (§11.1), and its code calls it all the same.
%%
%% The modules that failed, each with its file and its errors, with
%% `{refused, Refusal}` where something it needs was refused, or with
%% `{skipped, Namespace, Dependency, Kind}` where a module it uses, or a
%% module its forms reference, did not compile, Kind saying whether that
%% one failed or was itself left uncompiled (failure_kind/1); Unparsed
%% begins them. Beside them, the modules compiled in memory, by namespace.
%% Say says each module written (report §11.1, --verbose).
built(Order, Unparsed, {SourceRoot, DependencyRoots, Emit, StdlibHash, Reader}, Say) ->
    Namespaces = [Namespace || #build_module{namespace = Namespace} <- Order],
    %% report §11.1: what every module of the build is compiled against
    %% beside its dependencies, the standard library and the build of
    %% `ern`, as its .erc records them, found once for the build
    Against = #{stdlib => StdlibHash, compiler => compiler_build()},
    BuildModule = fun(Module, Interfaces) ->
                      build(Module, Interfaces, SourceRoot, DependencyRoots, Emit, Against,
                            Namespaces, Reader, Say)
                  end,
    %% report §11.9: a module of a named package that the job's build of
    %% the package failed, or left uncompiled, fails a module that uses it
    Elsewhere = [{Namespace, case lists:member(Namespace, Left) of
                                 true -> uncompiled;
                                 false -> failed
                             end}
                 || #named_package{failed = Failed, left_uncompiled = Left}
                        <- DependencyRoots#load_path.named,
                    Namespace <- Failed],
    {_, Failed, Compiled, Waiting} =
        lists:foldl(fun(Module, Acc) -> build_step(Module, Acc, BuildModule, Elsewhere) end,
                    {#{}, Unparsed, #{}, []}, Order),
    Skipped = [{Namespace, {skipped, Namespace, Waited, dependency_kind(Waited, Failed, [])}, []}
               || {Namespace, Waits, _} <- Waiting,
                  Waited <- [hd([Wait || Wait <- Waits, lists:keymember(Wait, 1, Failed)]
                                ++ Waits)]],
    {Failed ++ Skipped, Compiled}.

build_step(#build_module{namespace = Namespace, dependencies = Dependencies} = Module,
           {Interfaces, Failed, Compiled, Waiting}, BuildModule, Elsewhere) ->
    case [Dependency || Dependency <- Dependencies,
                        lists:keymember(Dependency, 1, Failed)
                            orelse lists:keymember(Dependency, 1, Elsewhere)] of
        [] ->
            try BuildModule(Module, Interfaces) of
                {Interfaces1, none} ->
                    emitted_ready({Interfaces1, Failed, Compiled, Waiting});
                {Interfaces1, Emitting} ->
                    emitted_ready({Interfaces1, Failed, Compiled, Waiting ++ [Emitting]})
            catch
                throw:{errors, _, _} = Thrown ->
                    {Interfaces, Failed ++ [failure(Namespace, Thrown)], Compiled, Waiting};
                throw:{cli_error, _} = Thrown ->
                    {Interfaces, Failed ++ [failure(Namespace, Thrown)], Compiled, Waiting}
            end;
        [Dependency | _] ->
            Skipped = {skipped, Namespace, Dependency,
                       dependency_kind(Dependency, Failed, Elsewhere)},
            {Interfaces, Failed ++ [{Namespace, Skipped, []}], Compiled, Waiting}
    end.

%% Report §11.1: whether a module that a module left uncompiled uses failed
%% or was itself left uncompiled, in this build, Failed, or in a named
%% package's, Elsewhere; one met in neither waits to be emitted, as the
%% module that names it does, and is left uncompiled with it (built/4).
dependency_kind(Dependency, Failed, Elsewhere) ->
    case {lists:keyfind(Dependency, 1, Failed), lists:keyfind(Dependency, 1, Elsewhere)} of
        {{_, Failure, _}, _} -> failure_kind(Failure);
        {false, {_, Kind}} -> Kind;
        {false, false} -> uncompiled
    end.

%% Each module checked that waits to be emitted, emitted where every module
%% of the build its forms reference is checked, with their interfaces.
emitted_ready({Interfaces, Failed, Compiled, Waiting}) ->
    {Ready, Waits} = lists:partition(fun({_, Referenced, _}) ->
                                         lists:all(fun(Wait) -> is_map_key(Wait, Interfaces) end,
                                                   Referenced)
                                     end, Waiting),
    lists:foldl(fun({Namespace, _, Emitting}, {InterfacesAcc, FailedAcc, CompiledAcc, WaitsAcc}) ->
                    try Emitting(InterfacesAcc) of
                        none -> {InterfacesAcc, FailedAcc, CompiledAcc, WaitsAcc};
                        Beam -> {InterfacesAcc, FailedAcc, CompiledAcc#{Namespace => Beam},
                                 WaitsAcc}
                    catch
                        throw:{cli_error, _} = Thrown ->
                            {InterfacesAcc, FailedAcc ++ [failure(Namespace, Thrown)],
                             CompiledAcc, WaitsAcc}
                    end
                end, {Interfaces, Failed, Compiled, Waits}, Ready).

%% A module's failure as built/4 answers it: its errors; and, report
%% §11.1, a dependency that is stale or not built, or a compiled file that
%% holds another module, which fails this module alone.
failure(Namespace, {errors, File, Diagnostics}) ->
    {Namespace, File, Diagnostics};
failure(Namespace, {cli_error, Refusal}) ->
    {Namespace, {refused, Refusal}, []}.

%% Report §11.5: each error as ern_diagnostic renders it, its first line
%% the one a tool reads; status 1. The file is named from the working
%% directory when it lies under it, and its source lined once for all its
%% errors.
-spec report_errors(file:filename(), [ern_diagnostic:diagnostic()], io:device()) -> 1.
report_errors(File, Diagnostics, ErrorDevice) ->
    Source = ern_diagnostic:lined(case ern_job:regular_bytes(File) of
                                      {ok, Bytes} -> Bytes;
                                      _ -> <<>>
                                  end),
    Shown = ern_job:path_text(File),
    lists:foreach(fun(Diagnostic) ->
                      io:format(ErrorDevice, "~ts~n",
                                [ern_diagnostic:format(Shown, Source, Diagnostic)])
                  end, Diagnostics),
    1.

%% A source file as a module: its namespace from its path under the root,
%% with the path shape rule of §11.1, a file of a tree.
-spec module_of(file:filename(), file:filename()) -> #build_module{}.
module_of(File, SourceRoot) ->
    module_of(File, SourceRoot, tree).

%% The same, of a tree's file or of a file built alone, whose source root
%% only it takes, so that a directory breaking the path shape is refused
%% with the root that leaves it out (report §11.1).
-spec module_of(file:filename(), file:filename(), file | tree) -> #build_module{}.
module_of(File, SourceRoot, Mode) ->
    case placed_module(File, SourceRoot, Mode) of
        {ok, Module} -> Module;
        {taken, _Module, Refusal} -> ern_job:fail(Refusal)
    end.

%% The same, a module at a taken namespace answered with its refusal, so
%% that a build files it by its namespace (modules_of/4).
placed_module(File, SourceRoot, Mode) ->
    %% report §11.5: a refusal names the file from the working directory
    Shown = ern_job:shown(File),
    Relative = ern_job:relative(File, SourceRoot),
    Relative =/= outside
        orelse ern_job:fail(Shown ++ " is not under the source root " ++ ern_job:shown(SourceRoot)
                            ++ "; --source-root names another"),
    own_root_only(Shown, File, SourceRoot),
    filename:extension(Relative) =:= ".ern" orelse ern_job:fail(Shown ++ " does not end in .ern"),
    Components = filename:split(filename:rootname(Relative)),
    shaped(Shown, Components, SourceRoot, Mode),
    Namespace = ern_namespace:namespace(Components),
    %% report §11.1: the host holds the module's Erlang name
    ErlangModule = ern_namespace:erlang_module_text(Namespace),
    length(ErlangModule) =< ern_namespace:host_name_limit()
        orelse ern_job:fail(Shown ++ ": " ++ ern_namespace:host_name_text(
                                                "the module's Erlang name, `ern@` and its path,",
                                                ErlangModule)),
    Module = #build_module{namespace = Namespace, file = File, relative = Relative},
    %% report §4.2, §11.1: the first segment of a module's namespace is no
    %% taken one, the prelude's, the standard library's or the toolchain's,
    %% but in the toolchain's own source root that provides it, and the
    %% shell's root provides `Ernest` alone; the refusal names the segment,
    %% whose it is, the prelude's where two take it, and the component of
    %% the path to rename, the one that makes the segment. `Prelude` is
    %% refused at any depth
    case provided(Namespace, SourceRoot) of
        provided ->
            {ok, Module};
        {taken, Segment, Taker} ->
            Name = atom_to_list(Segment),
            {ok, Component} = ern_namespace:component(Name),
            {taken, Module, lists:flatten([Shown, ": ", Taker, " has the name ", Name, "; give ",
                                           Component, " another name"])};
        not_ernest ->
            ern_job:fail(Shown ++ " is in the shell's source root, which provides Ernest alone")
    end.

%% Report §4.2: a file of the toolchain's own source roots, the standard
%% library's and the shell's, is compiled with that root only; the refusal
%% names whose root holds it.
own_root_only(Shown, File, SourceRoot) ->
    case [Whose || {Root, Whose} <- own_roots(), ern_job:absolute(SourceRoot) =/= Root,
                   ern_job:relative(File, Root) =/= outside] of
        [] -> ok;
        [Whose | _] ->
            ern_job:fail(Shown ++ " is in " ++ Whose ++ " source root; omit --source-root")
    end.

%% Report §11.1: every component of the path keeps the shape. A file built
%% alone has its own name checked first, and then the deepest directory
%% that breaks the shape is refused with the source root that leaves it
%% out of the namespace, a word of the command (§11.7, ern_job:command_clause/3).
shaped(Shown, Components, _, tree) ->
    lists:foreach(fun(Component) -> shape(Shown, Component) end, Components);
shaped(Shown, Components, SourceRoot, file) ->
    {Directories, [Name]} = lists:split(length(Components) - 1, Components),
    shape(Shown, Name),
    Broken = [Index || {Index, Directory} <- lists:enumerate(Directories),
                       not ern_namespace:is_component(Directory)],
    case lists:reverse(Broken) of
        [] ->
            ok;
        [Deepest | _] ->
            Root = ern_job:shown(filename:join([SourceRoot | lists:sublist(Directories, Deepest)])),
            shape(Shown, lists:nth(Deepest, Directories),
                  ern_job:command_clause("; --source-root ", Root,
                                         " leaves it out of the namespace"))
    end.

%% Report §11.2, Appendix E.28: the root that File, a `.erc` a job or a load
%% is given, stands under, by the namespace of the module it holds, which a
%% file elsewhere than at the path of its namespace is refused for. The path
%% shape of §11.1 holds for each directory between the root and the file and
%% for the file's name, refused as `ern build` refuses a source's, before
%% the path is held to the namespace.
-spec placed_root(file:filename(), [atom()]) -> file:filename().
placed_root(File, Namespace) ->
    Absolute = ern_job:absolute(File),
    Root = ern_job:root_of(Absolute, Namespace),
    Relative = ern_job:relative(Absolute, Root),
    Shown = ern_job:shown(File),
    lists:foreach(fun(Component) -> shape(Shown, Component) end,
                  filename:split(filename:rootname(Relative))),
    Placed = ern_namespace:module_path(Namespace) ++ ".erc",
    Relative =:= Placed
        orelse ern_job:fail([File, " is not at ", Placed, ", the path of its namespace ",
                             ern_namespace:text(Namespace)]),
    Root.

%% Report §11.1: each component of a file's path is words joined by single
%% `_`, a word a lowercase letter, then lowercase letters and digits
%% (ern_namespace). The refusal names the file.
-spec shape(file:filename(), string()) -> ok.
shape(File, Component) ->
    shape(File, Component, "").

shape(File, Component, Advice) ->
    case ern_namespace:is_component(Component) of
        true -> ok;
        false ->
            Named = File ++ ": path component `" ++ Component ++ "`",
            case lists:any(fun(Char) -> Char >= $A andalso Char =< $Z end, Component) of
                true -> ern_job:fail(Named ++ " must be lowercase" ++ Advice);
                false ->
                    ern_job:fail(Named ++ " must be words joined by `_`, each a lowercase letter,"
                                 " then lowercase letters and digits; a module of several words"
                                 " is `word_count.ern`" ++ Advice)
            end
    end.

%% Every module parsed, and each that does not parse with its errors, as a
%% build reports them (report §11.5). Every source is parsed before any
%% module's dependencies are found, so that a qualified name `M.T.f` reads
%% the names it reaches in a module of the build from what its parse gave,
%% and parses a source no more for each module that names it (names_in/4,
%% report §4.2). The shell's load parses each source as it finds it, and
%% reads the names a module reaches in a source it has not parsed yet from
%% the file, which it keeps for that source's turn (source_module/4, report
%% §11.2).
%%
%% Report §11.1: a module keeps none of its declarations, so that the
%% build holds one module's parse at a time and not the tree's: of its
%% parse it keeps the names others reach in it, what finding its own
%% dependencies reads, until they are found, and its `use`s' targets,
%% which its turn reads to say whether it is current; its turn parses it
%% again where it is not (build/9).
-spec parse_all([#build_module{}], file:filename(), load_path()) ->
          {[#build_module{}], [{[atom()], file:filename() | {refused, string()},
                                [ern_diagnostic:diagnostic()]}]}.
parse_all(Modules, SourceRoot, DependencyRoots) ->
    parse_all(Modules, SourceRoot, DependencyRoots, none).

%% The same, and report §11.9: each stale compiled module at a named
%% package's namespace that a name or a `use` of the modules writes removed
%% and said by Removed (stale_removed/3), none for a job that removes none.
parse_all(Modules, SourceRoot, DependencyRoots, Removed) ->
    Skip = skipped(SourceRoot),
    Read = [begin
                {Source, _} = source_parsed(Module),
                parse_resolved(Module, Source, Skip)
            end || Module <- Modules],
    [stale_removed(Namespace, DependencyRoots, Removed)
     || Namespace <- lists:usort([lists:sublist(Path, Length)
                                  || {_, _, {ok, #build_module{targets = Targets},
                                             {_, References, _}}} <- Read,
                                     Path <- [Path || {Path, _} <- References] ++ Targets,
                                     Length <- lists:seq(1, length(Path))])],
    Declared = maps:from_list([{File, Names} || {#build_module{file = File}, Names, _} <- Read,
                                                Names =/= none]),
    {Parsed, Failed} =
        lists:foldl(fun({_, _, Outcome}, {ParsedAcc, FailedAcc}) ->
                            case found_dependencies(Outcome, SourceRoot,
                                                    {DependencyRoots, Declared}) of
                                {{ok, Found}, _} -> {[Found | ParsedAcc], FailedAcc};
                                {{failed, Failure}, _} -> {ParsedAcc, [Failure | FailedAcc]}
                            end
                    end, {[], []}, Read),
    {lists:reverse(Parsed), lists:reverse(Failed)}.

%% Report §11.2: a source of the shell's load, Module, read once and
%% parsed, resolved and its parse let go as parse_all/3 does each of a
%% build's, with its dependencies found from the names a qualified name
%% reaches in a source read before it, which Declared holds by file, and
%% in any other as it stands (names_in/4); or its failure, as parse_all/3
%% gives it. Beside it Declared with the names reached in it. The module
%% carries the bytes it was read as, whose digest the load compares with a
%% compiled form's and which it compiles (compile_source/6).
%%
%% A source read for the names a qualified name reaches in it before the
%% load took it, `M.T.compare` read in M.T before M.T, is kept in Declared
%% with its bytes, under `{read, File}`, until its turn, which takes them
%% and reads it no more, so that a load reads each source once.
-spec source_module(#build_module{}, file:filename(), load_path(), declared()) ->
          {{ok, #build_module{}}
           | {failed, {[atom()], file:filename() | {refused, string()},
                       [ern_diagnostic:diagnostic()]}},
           declared()}.
source_module(#build_module{file = File} = Module, SourceRoot, LoadPath, Declared) ->
    {{Source, Bytes}, Unread} = case maps:take({read, File}, Declared) of
                                    {Read, Rest} -> {{ern_parser:parse_string(Read), Read}, Rest};
                                    error -> {source_parsed(Module), Declared}
                                end,
    {_, Names, Outcome} = parse_resolved(Module#build_module{source = Bytes}, Source,
                                         skipped(SourceRoot)),
    Declared1 = case Names of
                    none -> Unread;
                    _ -> Unread#{File => Names}
                end,
    found_dependencies(Outcome, SourceRoot, {LoadPath, Declared1}).

%% A module read, Outcome, with its dependencies found (with_dependencies/4),
%% or its failure: its read's, or report §11.1, a namespace that clashes;
%% beside it the Declared of Roots with the sources read to find them.
found_dependencies({failed, Failure}, _SourceRoot, {_, Declared}) ->
    {{failed, Failure}, Declared};
found_dependencies({ok, #build_module{namespace = Namespace} = Resolved, Naming}, SourceRoot,
                   {_, Declared} = Roots) ->
    try with_dependencies(Resolved, Naming, SourceRoot, Roots) of
        {Found, Declared1} -> {{ok, Found}, Declared1}
    catch
        throw:{errors, _, _} = Thrown -> {{failed, failure(Namespace, Thrown)}, Declared};
        throw:{cli_error, _} = Thrown -> {{failed, failure(Namespace, Thrown)}, Declared}
    end.

%% A module's parse, Source, resolved and let go: the names a qualified name
%% reaches in it, none where it does not parse; and the module with its
%% `use`s' targets and what finding its dependencies reads of its
%% declarations (naming/2), or its failure, its parse's errors, which
%% fails this module alone.
parse_resolved(#build_module{namespace = Namespace} = Module, Source, Skip) ->
    Names = case Source of
                {ok, Parsed} -> reached_names(Parsed);
                _ -> none
            end,
    Outcome = try resolved_source(Module, Source) of
                  #build_module{declarations = Declarations, targets = Targets} ->
                      {ok, Module#build_module{targets = Targets}, naming(Declarations, Skip)}
              catch
                  throw:{errors, _, _} = Thrown -> {failed, failure(Namespace, Thrown)};
                  throw:{cli_error, _} = Thrown -> {failed, failure(Namespace, Thrown)}
              end,
    {Module, Names, Outcome}.

%% The parsed modules in an order where each follows those it uses, and
%% otherwise keeps its place among them, the order of their paths; a cycle
%% is an error naming the modules in it (§11.1), Roots being the source root
%% and the load path their names resolve on. What a module of the load path
%% records that it uses is not read here: the shell, which orders what a
%% load compiles so, refuses a cycle through the load path as it places the
%% modules (ern_shell).
-spec order([#build_module{}], {file:filename(), load_path()}) -> [#build_module{}].
order(Parsed, Roots) ->
    {Order, _} = order(Parsed, Roots, fun(_) -> [] end),
    Order.

%% The same, the graph holding beside the parsed modules every module they
%% use outside them, directly or through another, with the modules Outside
%% answers that it uses, so that a cycle through those is found too; and
%% the namespaces of those outside.
order(Parsed, Roots, Outside) ->
    ByNamespace = maps:from_list([{Namespace, Module}
                                  || #build_module{namespace = Namespace} = Module <- Parsed]),
    %% the graph is tables of this process's, deleted whether or not the
    %% order is found
    Graph = digraph:new(),
    Order = try
                lists:foreach(fun(#build_module{namespace = Namespace}) ->
                                  digraph:add_vertex(Graph, Namespace)
                              end, Parsed),
                lists:foreach(fun(#build_module{namespace = Namespace,
                                                dependencies = Dependencies}) ->
                                  uses(Graph, Namespace, Dependencies)
                              end, Parsed),
                outside_uses(Graph, [Dependency
                                     || #build_module{dependencies = Dependencies} <- Parsed,
                                        Dependency <- Dependencies], Outside,
                             maps:map(fun(_, _) -> true end, ByNamespace)),
                acyclic(Graph, ByNamespace, Roots),
                ordered(Graph, [Namespace || #build_module{namespace = Namespace} <- Parsed])
            after
                digraph:delete(Graph)
            end,
    {[maps:get(Namespace, ByNamespace) || Namespace <- Order, is_map_key(Namespace, ByNamespace)],
     [Namespace || Namespace <- Order, not is_map_key(Namespace, ByNamespace)]}.

%% The edges from each module Namespace uses to it.
uses(Graph, Namespace, Dependencies) ->
    lists:foreach(fun(Dependency) ->
                      digraph:add_vertex(Graph, Dependency),
                      digraph:add_edge(Graph, Dependency, Namespace)
                  end, Dependencies).

%% Each module outside the parsed ones with what it uses, as Outside
%% answers it, and each of those in turn, once; Seen holds the parsed
%% modules and those done.
outside_uses(_Graph, [], _Outside, _Seen) ->
    ok;
outside_uses(Graph, [Namespace | Rest], Outside, Seen) when is_map_key(Namespace, Seen) ->
    outside_uses(Graph, Rest, Outside, Seen);
outside_uses(Graph, [Namespace | Rest], Outside, Seen) ->
    Dependencies = Outside(Namespace),
    uses(Graph, Namespace, Dependencies),
    outside_uses(Graph, Dependencies ++ Rest, Outside, Seen#{Namespace => true}).

%% Report §11.1, §4.1: a cycle among the graph's modules refused
%% (module_cycle/3), a module of the sources, ByNamespace, by its source and
%% any other by the compiled form the job takes; of several cycles, the
%% first by its modules' names, since the graph gives them in no order of
%% its own (ordered/2).
acyclic(Graph, ByNamespace, Roots) ->
    case digraph_utils:is_acyclic(Graph) of
        false ->
            Cycle = lists:min([lists:sort(Modules)
                               || Modules <- digraph_utils:cyclic_strong_components(Graph)]),
            Member = fun(Namespace) ->
                         case ByNamespace of
                             #{Namespace := Module} -> Module;
                             #{} -> taken_form(Namespace, Roots)
                         end
                     end,
            ern_job:fail(module_cycle(Cycle, Member, Roots));
        true ->
            ok
    end.

%% Each module of the acyclic Graph after the modules it uses, taken in
%% the order of Namespaces, and those a module uses in the order of their
%% namespaces, so that the order is the build's alone: the host's tables
%% behind the graph give their vertices in an order that follows its atom
%% table, which every job before the build has added to.
ordered(Graph, Namespaces) ->
    {Order, _} = lists:foldl(fun(Namespace, Acc) -> visited(Graph, Namespace, Acc) end,
                             {[], #{}}, Namespaces),
    lists:reverse(Order).

visited(_Graph, Namespace, {_, Seen} = Acc) when is_map_key(Namespace, Seen) ->
    Acc;
visited(Graph, Namespace, {Order, Seen}) ->
    {Order1, Seen1} = lists:foldl(fun(Used, Acc) -> visited(Graph, Used, Acc) end,
                                  {Order, Seen#{Namespace => true}},
                                  lists:sort(digraph:in_neighbours(Graph, Namespace))),
    {[Namespace | Order1], Seen1}.

%% Report §11.1: a cycle among modules as the build, the runner and the
%% shell report it: its modules in order, and for each the place where it
%% first names another of them. Member answers each of them, a source, whose
%% names resolve on Roots, or a compiled form, whose file alone is its place.
-spec module_cycle([[atom()]], fun(([atom()]) -> #build_module{} | #taken_form{}),
                   {file:filename() | none, load_path()}) -> string().
module_cycle(Cycle, Member, Roots) ->
    Modules = lists:sort(Cycle),
    Names = [ern_namespace:text(Namespace) || Namespace <- Modules],
    Places = [["; ", Place, " names ", ern_namespace:text(Named)]
              || Namespace <- Modules,
                 {Place, Named} <- first_named(Member(Namespace), Modules -- [Namespace], Roots)],
    lists:flatten(["module cycle: ", lists:join(", ", Names), Places]).

%% Where a module first names one of Others, and which: `other.ern:3:20`,
%% the first of its references that names one, its source parsed again for
%% their places, or a compiled form's file, with the first its records
%% hold; nothing where they hold none, as where a doc example compiled
%% inside the module names it and the module does not (§11.2).
first_named(#taken_form{file = File, uses = Uses}, Others, _Roots) ->
    [{ern_job:shown(File), Named}
     || {value, Named} <- [lists:search(fun(Used) -> lists:member(Used, Others) end, Uses)]];
first_named(#build_module{namespace = Namespace, file = File} = Module, Others,
            {SourceRoot, _} = Roots) ->
    #build_module{declarations = Declarations} = resolved_source(Module, reparsed(Module)),
    Named = fun({_, Naming}) ->
                {Modules, _} = named_by_source(Namespace, Naming, Roots, #{}),
                [Other || Other <- Modules, lists:member(Other, Others)]
            end,
    case first_with(Named, namings(Declarations, skipped(SourceRoot))) of
        {{{Line, Column, _}, _}, [Other | _]} ->
            [{[ern_job:shown(File), ":", integer_to_list(Line), ":", integer_to_list(Column)],
              Other}];
        none ->
            []
    end.

%% A module's source parsed again, from the bytes a shell's load read of it
%% where it holds them.
reparsed(#build_module{source = none} = Module) ->
    {Source, _} = source_parsed(Module),
    Source;
reparsed(#build_module{source = Bytes}) ->
    ern_parser:parse_string(Bytes).

%% What each reference of a module's declarations, and each name written
%% unqualified in a type that a `use` gives, names alone, as naming/2 gives
%% what they name together, by the span of its first and in the order of
%% those.
namings(Declarations, Skip) ->
    {Members, _, Reaching} = naming(Declarations, Skip),
    References = [{ern_diagnostic:span(Span), {Members, [{Path, Name}], []}}
                  || {Path, Name, Span} <- references(Declarations), is_looked_for(Path, Skip)],
    Reached = [{ern_diagnostic:span(Span), {Members, [], [Target]}}
               || Target <- Reaching, {Name, Span} <- plain_types(Declarations),
                  Name =:= lists:last(Target)],
    lists:sort(lists:ukeysort(2, lists:sort(References ++ Reached))).

%% The first of a list for which Answer answers a list that is not empty,
%% with that list; none.
first_with(_Answer, []) ->
    none;
first_with(Answer, [First | Rest]) ->
    case Answer(First) of
        [] -> first_with(Answer, Rest);
        Answered -> {First, Answered}
    end.

%% One module parsed alone, with its declarations, the names a qualified
%% name reaches in each module its qualified names name read as it stands
%% (names_in/4).
parse_module(Module, SourceRoot, DependencyRoots) ->
    {Source, _} = source_parsed(Module),
    #build_module{declarations = Declarations} = Resolved = resolved_source(Module, Source),
    {Found, _} = with_dependencies(Resolved, naming(Declarations, skipped(SourceRoot)),
                                   SourceRoot, {DependencyRoots, #{}}),
    Found.

%% A module's source parsed, as ern_parser answers, with the bytes it was
%% parsed from; or the refusal of a source that cannot be read, which fails
%% the module as resolved_source/2 throws it, with none.
source_parsed(#build_module{file = File}) ->
    try ern_job:source_bytes(File) of
        Bytes -> {ern_parser:parse_string(Bytes), Bytes}
    catch
        throw:{cli_error, _} = Refused -> {Refused, none}
    end.

%% Report §4.2: a module with its parse, Source, resolved
%% (resolved_module/2), before its dependencies are found by the names; a
%% parse that failed, or a source that could not be read, thrown as the
%% build fails the module.
resolved_source(#build_module{file = File} = Module, Source) ->
    case Source of
        {ok, Parsed} -> resolved_module(Module, Parsed);
        {error, Diagnostic} -> throw({errors, File, [Diagnostic]});
        {cli_error, _} = Refused -> throw(Refused)
    end.

%% A module with its dependencies, found from Naming, what its
%% declarations name (naming/2), the names a qualified name reaches in a
%% module its qualified names name read from Declared, which holds them by
%% file for the build's parsed modules, where the build parses it
%% (names_in/4); and Declared with each source read for them.
with_dependencies(#build_module{namespace = Namespace} = Module, Naming, SourceRoot,
                  {DependencyRoots, Declared}) ->
    {Dependencies, Declared1} = named_by_source(Namespace, Naming, {SourceRoot, DependencyRoots},
                                                Declared),
    {Module#build_module{dependencies = Dependencies}, Declared1}.

%% The modules a source names, Naming (named_modules/4), looked for under
%% the source root and on the load path.
named_by_source(Namespace, Naming, {SourceRoot, LoadPath}, Declared) ->
    Reached = fun(Named, Read) -> names_in(Named, SourceRoot, LoadPath, Read) end,
    IsModule = fun(Relative) -> is_module(Relative, SourceRoot, LoadPath) end,
    named_modules(Namespace, Naming, IsModule, {Reached, Declared}).

%% Report §4.2, §11.1: Module with Parsed, its declarations, each qualified
%% name resolved (ern_resolve:resolved/1), and its `use`s' targets, which
%% its `.erc` records.
-spec resolved_module(#build_module{}, [tuple()]) -> #build_module{}.
resolved_module(Module, Parsed) ->
    Module#build_module{declarations = ern_resolve:resolved(Parsed),
                        targets = [Target || #use{target = Target} <- Parsed]}.

%% Report §4.2: the function that answers whether a namespace, by its whole
%% name, holds a module: one of the prelude's or the standard library's, a
%% source under the source root, or a compiled module under a root of the
%% load path, LoadPath, at its path or in its directory at any depth, each
%% looked for where §11.9 says (looked_in/3), or a named package's module
%% that the job's build of it failed or left uncompiled; a doc example's
%% module has no source root, `none` (§11.2). A file at a namespace with a
%% segment `Prelude`, or under one the prelude or the standard library
%% takes, `fs/mine.ern`, is no module's (placed_module/3), and is not looked
%% for; the library's own source root provides the namespaces it takes.
-spec namespace_test(file:filename() | none, load_path()) -> ern_resolve:is_namespace().
namespace_test(GivenRoot, LoadPath) ->
    fun(Namespace) ->
        Path = ern_namespace:module_path(Namespace),
        {SourceRoot, DependencyRoots} = looked_in(Path, GivenRoot, LoadPath),
        Roots = [{SourceRoot, source} || SourceRoot =/= none]
            ++ [{Root, compiled} || Root <- DependencyRoots],
        IsHeld = fun() ->
                     lists:any(fun({Root, Kind}) -> holds_module(Root, Path, Kind, LoadPath) end,
                               Roots)
                         orelse lists:any(fun(Failed) -> lists:prefix(Namespace, Failed) end,
                                          failed_modules(Path, LoadPath))
                 end,
        lists:any(fun(Given) -> lists:prefix(Namespace, Given) end, given_modules())
            orelse (not lists:member('Prelude', Namespace)
                    andalso (is_given_root(GivenRoot)
                             orelse not lists:member(hd(Namespace), given_namespaces()))
                    andalso IsHeld())
    end.

%% Whether the source root, or none, is the standard library's, which
%% provides the namespaces no other root's module takes (provided/2).
is_given_root(none) -> false;
is_given_root(SourceRoot) -> is_stdlib_root(SourceRoot).

%% Whether a module's file stands under the root Root at the path Path, or
%% in the directory at that path at any depth: a source, read through a
%% shell's access where one is given (ern_job:read_through/2), or a compiled
%% module, a stale one being none (is_stale/3, report §11.1). A build walks
%% a directory of sources once (reading_once/1), and one of compiled modules
%% each time, since it writes them as it goes.
holds_module(Root, Path, source, _LoadPath) ->
    File = filename:join(Root, Path),
    ern_job:is_source(File ++ ".ern")
        orelse read_once({holds, File},
                         fun() -> holds_in(File, source, fun(_) -> true end) end);
holds_module(Root, Path, compiled, LoadPath) ->
    File = filename:join(Root, Path),
    is_compiled(Root, Path, LoadPath)
        orelse holds_in(File, compiled, fun(Erc) -> not is_stale(Erc, Root, LoadPath) end).

%% Whether the directory Dir holds a module's file of Kind, at any depth,
%% that IsModule answers is one, walked as a build walks its sources
%% (ern_job:entries/2, report §11.1).
holds_in(Dir, Kind, IsModule) ->
    lists:any(fun({Name, file}) ->
                      filename:extension(Name) =:= extension(Kind)
                          andalso IsModule(filename:join(Dir, Name));
                 ({Name, directory}) ->
                      holds_in(filename:join(Dir, Name), Kind, IsModule)
              end, ern_job:entries(Dir, Kind)).

extension(source) -> ".ern";
extension(compiled) -> ".erc".

%% Report §4.2, §11.2: the names a qualified name reaches in the module
%% Namespace, the names of its values, exported or kept private, its
%% exported types' members, each `{Type, Name}`, and the names it declares
%% a type, an alias or a constructor, exported or kept private, `any` where
%% its source does not parse or no form of it reads: as the build's parse gave
%% them where it is a module of the build, from its source under the source root
%% where it is there, and else from its compiled form on the load path,
%% LoadPath, found as a dependency is; none where no root holds it. Report
%% §11.9: a named package's module has no source here, and is read from its
%% build.
%%
%% Beside them Declared with the source read for them, under `{read, File}`,
%% and the names it gives, so that neither a later ask nor the source's
%% turn in a shell's load reads it again (source_module/4). A source that is
%% absent, reaches no regular file, which is not opened (report §11), or
%% does not parse gives its compiled form's names.
names_in(Namespace, SourceRoot, LoadPath, Declared) ->
    Path = ern_namespace:module_path(Namespace),
    case looked_in(Path, SourceRoot, LoadPath) of
        {none, _} ->
            {interface_names_in(Namespace, LoadPath, SourceRoot), Declared};
        _ ->
            File = ern_job:absolute(filename:join(SourceRoot, Path ++ ".ern")),
            Unparsed = fun() ->
                           {Values, Members, _, _} =
                               interface_names_in(Namespace, LoadPath, SourceRoot),
                           {Values, Members, any, any}
                       end,
            case Declared of
                #{File := Names} ->
                    {Names, Declared};
                #{{read, File} := _} ->
                    {Unparsed(), Declared};
                _ ->
                    case ern_job:source_read(File) of
                        {ok, Bytes} ->
                            Read = Declared#{{read, File} => Bytes},
                            case ern_parser:parse_string(Bytes) of
                                {ok, Declarations} ->
                                    Names = reached_names(Declarations),
                                    {Names, Read#{File => Names}};
                                {error, _} ->
                                    {Unparsed(), Read}
                            end;
                        {error, enoent} ->
                            {interface_names_in(Namespace, LoadPath, SourceRoot), Declared};
                        {error, _} ->
                            {Unparsed(), Declared}
                    end
            end
    end.

%% Report §3.5, §4.2: what a module's declarations export: each value, a
%% `fn`, a `foreign fn` or a top-level `let`, declared `export`, and each
%% member of an exported type declared `export`, a derived `compare` among
%% them.
exported_names(Declarations) ->
    Types = [{Name, Derives} || Declaration <- Declarations,
                                {true, Name, Derives} <- [type_declared(Declaration)]],
    Values = [Name || #fn_declaration{export = true, member_of = undefined, name = Name}
                          <- Declarations]
        ++ [Name || #foreign_fn_declaration{export = true, member_of = undefined, name = Name}
                        <- Declarations]
        ++ [Name || #let_declaration{export = true, name = Name} <- Declarations],
    Members = [{Type, compare} || {Type, {compare, _}} <- Types]
        ++ [{MemberOf, Name} || {MemberOf, Name} <- exported_members(Declarations),
                                lists:keymember(MemberOf, 1, Types)],
    {Values, Members}.

%% Report §4.2, §11.5: what a module's declarations give a qualified name
%% to reach: each value, exported or kept private, a private one being
%% refused as private in another module, each member exported_names/1
%% gives, and each type, alias and constructor, exported or kept private;
%% and its types and aliases by their kinds (type_kinds/1).
reached_names(Declarations) ->
    {_, Members} = exported_names(Declarations),
    Values = [Name || #fn_declaration{member_of = undefined, name = Name} <- Declarations]
        ++ [Name || #foreign_fn_declaration{member_of = undefined, name = Name}
                        <- Declarations]
        ++ [Name || #let_declaration{name = Name} <- Declarations],
    Types = [Name || Declaration <- Declarations, {_, Name, _} <- [type_declared(Declaration)],
                     Name =/= none]
        ++ [Name || #alias_declaration{name = Name} <- Declarations]
        ++ [Name || Declaration <- Declarations,
                    #type_declaration{constructors = Constructors}
                        <- [type_declaration(Declaration)],
                    #constructor{name = Name} <- Constructors],
    {Values, Members, Types, type_kinds(Declarations)}.

%% Report §4.2, §11.5: the types and aliases a module's declarations
%% declare, each by its name with whether it is exported and its kind,
%% `foreign` for a foreign type, which a `use` reaches where it is
%% exported and which a refusal names as private where it is not; and each
%% constructor, `{constructor, Name}`, with whether its type is exported and
%% the type, by which a `use` whose target names one is refused.
type_kinds(Declarations) ->
    maps:from_list([{Name, {case Export of
                                true -> exported;
                                false -> private
                            end, Kind}}
                    || Declaration <- Declarations,
                       {Export, Name, Kind} <- type_kind(Declaration)]).

type_kind(#type_declaration{export = Export, name = Name, constructors = Constructors}) ->
    [{Export, Name, type}
     | [{Export, {constructor, Constructor}, Name}
        || #constructor{name = Constructor} <- Constructors]];
type_kind(#abstract_declaration{export = Export, declaration = Declaration}) ->
    [{Export, Name, Kind} || {_, Name, Kind} <- type_kind(Declaration)];
type_kind(#foreign_type_declaration{export = Export, name = Name}) ->
    [{Export, Name, foreign}];
type_kind(#alias_declaration{export = Export, name = Name}) ->
    [{Export, Name, alias}];
type_kind(_) ->
    [].

%% The declaration of a type with constructors, an abstract one's among
%% them; none of any other.
type_declaration(#type_declaration{} = Declaration) -> Declaration;
type_declaration(#abstract_declaration{declaration = Declaration}) -> Declaration;
type_declaration(_) -> none.

%% A type declaration's export, its name and its `derives`; a declaration
%% of no type is no type exported.
type_declared(#type_declaration{export = Export, name = Name, derives = Derives}) ->
    {Export, Name, Derives};
type_declared(#abstract_declaration{export = Export,
                                    declaration = #type_declaration{name = Name,
                                                                    derives = Derives}}) ->
    {Export, Name, Derives};
type_declared(#foreign_type_declaration{export = Export, name = Name}) ->
    {Export, Name, undefined};
type_declared(_) ->
    {false, none, undefined}.

%% The members a module's declarations declare `export`, `T.name` as
%% {T, name}.
exported_members(Declarations) ->
    [{MemberOf, Name}
     || #fn_declaration{export = true, member_of = MemberOf, name = Name} <- Declarations,
        MemberOf =/= undefined]
        ++ [{MemberOf, Name}
            || #foreign_fn_declaration{export = true, member_of = MemberOf, name = Name}
                   <- Declarations,
               MemberOf =/= undefined].

%% Every member a module's declarations declare, `T.name` as {T, name}, a
%% derived `compare` among them.
members(Declarations) ->
    [{MemberOf, Name} || #fn_declaration{member_of = MemberOf, name = Name} <- Declarations,
                         MemberOf =/= undefined]
        ++ [{MemberOf, Name}
            || #foreign_fn_declaration{member_of = MemberOf, name = Name} <- Declarations,
               MemberOf =/= undefined]
        ++ [{Name, compare} || Declaration <- Declarations,
                               {_, Name, {compare, _}} <- [type_declared(Declaration)]].

%% The same, from the interface of the module's compiled form, each member
%% by its qualified name (Appendix H), the private values its
%% `private_values`, and its types, aliases and constructors with the
%% private ones its `private_names` holds; none, and `any` declared, where
%% no root holds it or it does not read.
-spec interface_names_in([atom()], load_path(), file:filename() | none) -> reached().
interface_names_in(Namespace, DependencyRoots, SourceRoot) ->
    case compiled_found(Namespace, DependencyRoots, SourceRoot) of
        {_, Erc} ->
            case read_erc(Erc) of
                {ok, #{interface := #interface{types = Types, values = Values,
                                               private_values = Private} = Interface}} ->
                    {Exported, Members} = interface_names(Namespace, maps:keys(Values), Types),
                    {PrivateNames, _} = interface_names(Namespace, maps:keys(Private), #{}),
                    {Exported ++ PrivateNames, Members, interface_declared(Namespace, Interface),
                     interface_kinds(Namespace, Interface)};
                {error, _} ->
                    {[], [], any, any}
            end;
        none ->
            {[], [], any, any}
    end.

%% The names of the types, aliases and constructors an interface of the
%% module Namespace holds, exported or kept private.
interface_declared(Namespace, #interface{types = Types, private_types = PrivateTypes,
                                         aliases = Aliases, private_names = PrivateNames}) ->
    Infos = maps:values(Types) ++ maps:values(PrivateTypes),
    Named = maps:keys(Types) ++ maps:keys(PrivateTypes) ++ maps:keys(Aliases)
        ++ [QualifiedName || {_, QualifiedName} <- maps:keys(PrivateNames)]
        ++ [QualifiedName || #type_info{constructors = Constructors} <- Infos,
                             #constructor_info{qualified_name = QualifiedName} <- Constructors],
    lists:usort([lists:last(QualifiedName) || QualifiedName <- Named,
                                              lists:droplast(QualifiedName) =:= Namespace]).

%% The types, the aliases and the constructors an interface of the module
%% Namespace holds, as type_kinds/1 gives them of a source: an exported one
%% where the interface carries it so, and else a private one, by the kind
%% its private names hold.
interface_kinds(Namespace, #interface{types = Types, private_types = PrivateTypes,
                                      aliases = Aliases, private_names = PrivateNames}) ->
    Kind = fun(#type_info{foreign = true}) -> foreign;
              (#type_info{}) -> type
           end,
    Own = fun(QualifiedName) -> lists:droplast(QualifiedName) =:= Namespace end,
    Constructed = fun(Export, Infos) ->
                      [{{constructor, Name}, {Export, lists:last(QualifiedName)}}
                       || QualifiedName := #type_info{constructors = Constructors} <- Infos,
                          Own(QualifiedName), #constructor_info{name = Name} <- Constructors]
                  end,
    maps:from_list([{{constructor, lists:last(QualifiedName)}, {private, lists:last(Type)}}
                    || {constructor, QualifiedName} := Type <- PrivateNames, Own(QualifiedName)]
                   ++ Constructed(private, PrivateTypes) ++ Constructed(exported, Types)
                   ++ [{lists:last(QualifiedName), {private, Private}}
                       || {type, QualifiedName} := Private <- PrivateNames, Own(QualifiedName)]
                   ++ [{lists:last(QualifiedName), {private, Kind(Info)}}
                       || QualifiedName := Info <- PrivateTypes, Own(QualifiedName)]
                   ++ [{lists:last(QualifiedName), {exported, alias}}
                       || QualifiedName := _ <- Aliases, Own(QualifiedName)]
                   ++ [{lists:last(QualifiedName), {exported, Kind(Info)}}
                       || QualifiedName := Info <- Types, Own(QualifiedName)]).

interface_names(Namespace, QualifiedNames, Types) ->
    Values = [lists:last(QualifiedName)
              || QualifiedName <- QualifiedNames, lists:droplast(QualifiedName) =:= Namespace,
                 ern_canonical:member_of(QualifiedName) =:= none],
    Members = [{lists:last(TypeQualifiedName), Member}
               || QualifiedName <- QualifiedNames,
                  {TypeQualifiedName, Member} <- [ern_canonical:member_of(QualifiedName)],
                  lists:droplast(TypeQualifiedName) =:= Namespace,
                  is_map_key(TypeQualifiedName, Types)],
    {Values, Members}.

%% The first segments under which a source of SourceRoot names no module
%% it depends on: the prelude's and the standard library's namespaces. In
%% the standard library's root its own namespaces are dependencies, and in
%% the shell's root `Ernest`'s; report §4.2: elsewhere a source names
%% nothing under `Ernest`, which the checker says, and no dependency is
%% looked for there. No module a help names stands under one of them either
%% (listed_anew/2), in a doc example's check among them, which has no source
%% root, none.
skipped(none) ->
    taken_namespaces();
skipped(SourceRoot) ->
    case {is_stdlib_root(SourceRoot), is_shell_root(SourceRoot)} of
        {true, _} -> ['Ernest'];
        {false, true} -> given_namespaces();
        {false, false} -> taken_namespaces()
    end.

%% Whether a module stands at the path Relative where it is looked for: its
%% source under the source root, or its compiled form under a root of the
%% load path, a stale one being none (report §11.1).
is_module(Relative, GivenRoot, LoadPath) ->
    {SourceRoot, Roots} = looked_in(Relative, GivenRoot, LoadPath),
    SourceRoot =/= none andalso ern_job:is_source(filename:join(SourceRoot, Relative ++ ".ern"))
        orelse lists:any(fun(Root) -> is_compiled(Root, Relative, LoadPath) end, Roots)
        orelse is_failed(Relative, LoadPath).

%% Report §11.9: whether the module at the path Relative is a named
%% package's that the job's build of the package failed or left
%% uncompiled, a module of the package all the same, which a module that
%% uses it is not compiled for (built/4).
is_failed(Relative, LoadPath) ->
    lists:any(fun(Namespace) -> ern_namespace:module_path(Namespace) =:= Relative end,
              failed_modules(Relative, LoadPath)).

%% The modules the job's build of the named package at the path Relative
%% failed or left uncompiled; none where no named package is there.
failed_modules(_Relative, #load_path{named = []}) ->
    [];
failed_modules(Relative, #load_path{named = Named}) ->
    case package_at(Relative, Named) of
        none -> [];
        #named_package{failed = Failed} -> Failed
    end.

%% Report §11.2: the function that answers the modules a doc example's
%% declarations name, as with_dependencies/4 finds a module's where there is no
%% source: a module is its compiled form under a root of LoadPath, and the
%% names it gives are read from its interface; the prelude's and the
%% standard library's namespaces aside, which every check is given, and
%% which are read once for every example it answers (ern_examples), and
%% `Ernest`, under which an example names nothing (report §4.2).
-spec compiled_dependencies(load_path()) -> fun(([atom()], [tuple()]) -> [[atom()]]).
compiled_dependencies(LoadPath) ->
    Skip = ['Ernest' | given_namespaces()],
    IsModule = fun(Relative) -> is_module(Relative, none, LoadPath) end,
    Reached = fun(Named, Read) -> {interface_names_in(Named, LoadPath, none), Read} end,
    fun(Namespace, Declarations) ->
        {Dependencies, _} = named_modules(Namespace, naming(Declarations, Skip), IsModule,
                                          {Reached, none}),
        Dependencies
    end.

%% What finding a module's dependencies reads of its declarations: every
%% member they declare (members/1), each qualified reference, its
%% namespace and its last name, whose first segment Skip does not hold, and
%% of its `use`s' targets, of which so, each whose last segment may name
%% what the `use` reaches (type_targets/2).
naming(Declarations, Skip) ->
    {members(Declarations),
     lists:usort([{Path, Name} || {Path, Name, _} <- references(Declarations),
                                  is_looked_for(Path, Skip)]),
     type_targets(lists:usort([Target || #use{target = Target} <- Declarations,
                                         is_looked_for(Target, Skip)]), Declarations)}.

%% Whether a reference's namespace may name a module a source depends on.
is_looked_for([], _Skip) -> false;
is_looked_for([First | _], Skip) -> not lists:member(First, Skip).

%% Report §4.2, §11.1: of a module's `use`s' Targets, each whose last
%% segment its Declarations write unqualified in a type, and declare no
%% type or alias of, where the segment names what the `use` reaches, if it
%% reaches anything; report §3.1: a type's one constructor among what is
%% written, which is refused where it is named as what the `use` reaches.
%% The declarations are walked only where a `use` stands.
type_targets([], _Declarations) ->
    [];
type_targets(Targets, Declarations) ->
    Written = plain_types(Declarations),
    Declared = type_kinds(Declarations),
    [Target || [_, _ | _] = Target <- Targets, Segment <- [lists:last(Target)],
               lists:keymember(Segment, 1, Written), not is_map_key(Segment, Declared)].

%% Each name written unqualified in a type, and each type's one constructor,
%% with its span.
plain_types(Declarations) ->
    ern_ast:walk(fun(#t_named{span = Span, namespace = [], name = Name}, Acc) ->
                         [{Name, Span} | Acc];
                    (#type_declaration{constructors = [#constructor{span = Span, name = Name}]},
                     Acc) ->
                         [{Name, Span} | Acc];
                    (_, Acc) ->
                         Acc
                 end, Declarations, []).

%% The modules a source refers to, the module Namespace whose declarations
%% name Naming (naming/2): each the longest prefix of a qualified name
%% whose path IsModule answers is a module's, a source under the source
%% root, or a compiled module under the build root or a --load-path root,
%% each looked for where §11.9 says (looked_in/3); a `use` alone names none
%% (report §11.1), and a module naming itself qualified (report §4.2)
%% depends on nothing by it.
%%
%% Report §11.1, §4.2: a prefix shorter than the name's namespace, the
%% module M of `M.T.f`, is named where Reached says the module declares the
%% segment after it, T, a type, an alias or a constructor, or its names
%% cannot be read; a name of neither names nothing, and no module, so a
%% misspelt one is refused as the unknown name it is.
%%
%% Report §4.2, §4.5: `M.T.f`, where the module M.T stands and f is a name
%% a member may have that an expression writes, `compare` or `negate`, is
%% M.T's f where Reached says M.T declares one, exported or private; else,
%% where T is a type of the module's own with that member, `T.f` or `M.T.f`
%% in M, it is the member's name and names no module; else, where M exports
%% a type T with that member, it is that member's name and names M. A
%% member's name stands in no expression, and the checker refuses it as the
%% member's.
%%
%% Report §11.1, §4.2: the module before a `use`'s last segment, where the
%% source writes the segment unqualified in a type (type_targets/2), is named
%% where Reached says it exports a type or an alias of the segment's name
%% and the prelude declares no type of it, or its names cannot be read:
%% the segment then names what the `use` reaches.
%%
%% Reached answers a module's names with Read, what it has read, which it
%% is given and gives again (names_in/4); beside the modules, Read as the
%% last ask gave it.
named_modules(Namespace, {Members, References, Reaching}, IsModule, {Reached, Read}) ->
    OwnMembers = [{Path, Name} || {Type, Name} <- Members, Path <- [[Type], Namespace ++ [Type]]],
    Found = maps:from_list([{Path, Module}
                            || Path <- lists:usort([Path || {Path, _} <- References]),
                               {true, Module} <- [module_prefix(Path, IsModule)]]),
    Shared = [{Path, Name} || {Path, Name} <- References, Name =:= compare orelse Name =:= negate,
                              maps:get(Path, Found, none) =:= Path],
    Declaring = [Module || Path := Module <- Found, Module =/= Path, Module =/= Namespace],
    Exporting = [{Module, lists:last(Target)}
                 || Target <- Reaching, Module <- [lists:droplast(Target)],
                    not ern_typecheck:is_prelude_type(lists:last(Target)),
                    IsModule(ern_namespace:module_path(Module))],
    Asked = lists:usort([Module || {Path, _} <- Shared, Module <- [Path | parent(Path)]]
                        ++ Declaring ++ [Module || {Module, _} <- Exporting]),
    {Answered, Read1} = lists:mapfoldl(fun(Module, Acc) ->
                                           {Names, Acc1} = Reached(Module, Acc),
                                           {{Module, Names}, Acc1}
                                       end, Read, Asked),
    Names = maps:from_list(Answered),
    Declares = fun(Module, Segment) ->
                       case maps:get(Module, Names) of
                           {_, _, any, _} -> true;
                           {_, _, Declared, _} -> lists:member(Segment, Declared)
                       end
               end,
    Exports = fun(Module, Segment) ->
                      case maps:get(Module, Names) of
                          {_, _, _, any} -> true;
                          {_, _, _, #{Segment := {exported, _}}} -> true;
                          {_, _, _, _} -> false
                      end
              end,
    {lists:usort([case lists:member({Path, Name}, Shared) of
                      true -> named_module(Path, Name, Names, OwnMembers);
                      false -> Module
                  end || {Path, Name} <- References, #{Path := Module} <- [Found],
                         Module =:= Path orelse Module =:= Namespace
                             orelse Declares(Module, lists:nth(length(Module) + 1, Path))]
                 ++ [Module || {Module, Segment} <- Exporting, Exports(Module, Segment)])
     -- [none, Namespace],
     Read1}.

%% The module `M.T.f` names where the module M.T stands (named_modules/4),
%% none where it is a member of the module's own type.
named_module(Path, Name, Names, OwnMembers) ->
    {Values, _, _, _} = maps:get(Path, Names),
    {_, ParentMembers, _, _} = maps:get(lists:droplast(Path), Names, {[], [], [], #{}}),
    case {lists:member(Name, Values), lists:member({Path, Name}, OwnMembers),
          parent(Path) =/= [] andalso lists:member({lists:last(Path), Name}, ParentMembers)} of
        {true, _, _} -> Path;
        {false, true, _} -> none;
        {false, false, true} -> lists:droplast(Path);
        {false, false, false} -> Path
    end.

parent([_]) -> [];
parent(Path) -> [lists:droplast(Path)].

%% Each qualified reference of a source, its namespace, its last name and its
%% span; only a value's lowercase name can name a type's member. A node's go
%% before Acc, those of the nodes after it, so that a long chain's are
%% gathered once.
references(Node) ->
    references(Node, []).

references(#e_var{span = Span, namespace = Namespace, name = Name}, Acc) ->
    [{Namespace, Name, Span} | Acc];
references(#e_constructor{span = Span, namespace = Namespace, name = Name, base = Base,
                          args = Args}, Acc) ->
    [{Namespace, Name, Span} | base_references(Base, references(Args, Acc))];
references(#p_constructor{span = Span, namespace = Namespace, name = Name, args = Args}, Acc) ->
    [{Namespace, Name, Span} | references(Args, Acc)];
references(#t_named{span = Span, namespace = Namespace, name = Name, args = Args}, Acc) ->
    [{Namespace, Name, Span} | references(Args, Acc)];
references(Node, Acc) when is_tuple(Node) -> references(tuple_to_list(Node), Acc);
references(Nodes, Acc) when is_list(Nodes) -> lists:foldr(fun references/2, Acc, Nodes);
references(_, Acc) -> Acc.

%% Report §5.6, §11.1: the name after `..` names a namespace where it is a
%% qualified name of type names alone, `..Net.Http`, whose path is the whole
%% name; any other base is an expression.
base_references(#e_constructor{span = Span, namespace = Namespace, name = Name, args = none,
                               base = undefined}, Acc) ->
    [{Namespace ++ [Name], Name, Span} | Acc];
base_references(Base, Acc) ->
    references(Base, Acc).

%% Report §11.1: the longest prefix of a qualified name that is a module,
%% as IsModule answers for the prefix's path, `a/b/c` for A.B.C.
module_prefix([], _IsModule) ->
    false;
module_prefix(Path, IsModule) ->
    case IsModule(ern_namespace:module_path(Path)) of
        true -> {true, Path};
        false -> module_prefix(lists:droplast(Path), IsModule)
    end.

%% Whether the root Root holds the compiled module at the path Relative,
%% one that is not stale (is_stale/3).
is_compiled(Root, Relative, LoadPath) ->
    Erc = filename:join(Root, Relative) ++ ".erc",
    filelib:is_regular(Erc) andalso not is_stale(Erc, Root, LoadPath).

%% Report §11.1, §11.9: the source root is --source-root; without it, the
%% standard library's or the shell's root for a path under it, the root
%% package's `src` for a path under that, which the job's options carry as
%% `{root_package, Dir}`, else Default.
-spec source_root([term()], file:filename(), file:filename()) -> file:filename().
source_root(Options, Path, Default) ->
    case proplists:get_value(source_root, Options) of
        undefined ->
            case [Root || {Root, _} <- own_roots(), ern_job:relative(Path, Root) =/= outside]
                 ++ [Src || {Src, _} <- package_roots(Options),
                            ern_job:relative(Path, Src) =/= outside] of
                [Root | _] -> Root;
                [] -> ern_job:absolute(Default)
            end;
        Option -> ern_job:absolute(Option)
    end.

%% Report §11.1, §11.9: the build directory is --build-root; without it, the
%% source root, and for the toolchain's own roots their builds beside it,
%% `build/stdlib` for the standard library's and `build/shell` for the
%% shell's, where the Makefile builds them, and the root package's `build`
%% where the source root is its `src`.
-spec build_root([term()], file:filename()) -> file:filename().
build_root(Options, SourceRoot) ->
    case proplists:get_value(build_root, Options) of
        undefined ->
            Packaged = [Build || {Src, Build} <- package_roots(Options),
                                 Src =:= ern_job:absolute(SourceRoot)],
            case {is_stdlib_root(SourceRoot), is_shell_root(SourceRoot), Packaged} of
                {true, _, _} -> ern_tree:build("stdlib");
                {false, true, _} -> ern_tree:build("shell");
                {false, false, [Build]} -> Build;
                {false, false, []} -> SourceRoot
            end;
        Option -> ern_job:absolute(Option)
    end.

%% Report §11.4: the root `ern doc` writes its documents or its pages under,
%% --doc-root, and BuildRoot without it.
-spec doc_root([term()], file:filename()) -> file:filename().
doc_root(Options, BuildRoot) ->
    case proplists:get_value(doc_root, Options) of
        undefined -> BuildRoot;
        Option -> ern_job:absolute(Option)
    end.

%% Report §11.9: the root package's `src` and `build`, absolute, where the
%% job read a root package; none otherwise.
package_roots(Options) ->
    [{filename:join(Dir, "src"), filename:join(Dir, "build")} || {root_package, Dir} <- Options].

%% Report §11.1: the standard library's own root takes its namespaces from
%% this build's .erc files, so its installed copy, which the checker reads
%% as the library and which a build of ern in another chunk format may have
%% written, is set aside while the library builds, and put back when the
%% build ends (put_back/1); the directory set aside, or kept where another
%% root builds.
set_aside_installed_stdlib(SourceRoot) ->
    case is_stdlib_root(SourceRoot) of
        true -> {set_aside, ern_prelude:set_stdlib_directory(none)};
        false -> kept
    end.

put_back({set_aside, Directory}) -> ern_prelude:set_stdlib_directory(Directory);
put_back(kept) -> kept.

-spec is_stdlib_root(file:filename()) -> boolean().
is_stdlib_root(SourceRoot) ->
    ern_job:absolute(SourceRoot) =:= stdlib_root().

is_shell_root(SourceRoot) ->
    ern_job:absolute(SourceRoot) =:= shell_root().

%% Report §4.2: the standard library's source root, `src/stdlib/` in the
%% toolchain's tree.
stdlib_root() ->
    filename:join([ern_tree:tree(), "src", "stdlib"]).

%% Report §4.2: the shell's source root, `src/shell/` in the toolchain's
%% tree, whose files provide `Ernest.Shell` and what stands under it.
shell_root() ->
    filename:join([ern_tree:tree(), "src", "shell"]).

%% Report §4.2, §11.1, Appendix G: a library's source root, `src/libs/<name>/`
%% in the toolchain's tree, by its build, `build/libs/<name>`.
library_root(Library) ->
    filename:join([ern_tree:tree(), "src", "libs", filename:basename(Library)]).

%% Report §4.2: the toolchain's own source roots, each with whose it is as
%% a refusal names it.
own_roots() ->
    [{stdlib_root(), "the standard library's"}, {shell_root(), "the shell's"}].

%% Report §4.2: whether a module's source root provides its namespace: the
%% standard library's provides the prelude's and its own, every one but
%% the toolchain's, `Ernest`; the shell's provides `Ernest` and what stands
%% under it alone; and any other root every namespace whose first segment,
%% First, is not taken, and that has no segment `Prelude`. A taken segment
%% is answered with who takes it, the prelude where two do.
provided([First | _] = Namespace, SourceRoot) ->
    case {is_stdlib_root(SourceRoot), is_shell_root(SourceRoot), First} of
        {true, _, 'Ernest'} -> {taken, First, "the toolchain"};
        {true, _, _} -> provided;
        {false, true, 'Ernest'} -> provided;
        {false, true, _} -> not_ernest;
        {false, false, _} ->
            case lists:member('Prelude', Namespace) of
                true -> {taken, 'Prelude', "the prelude"};
                false -> taken_by(First)
            end
    end.

taken_by(First) ->
    case {lists:member(First, prelude_namespaces()), lists:member(First, stdlib_namespaces()),
          First =:= 'Ernest'} of
        {true, _, _} -> {taken, First, "the prelude"};
        {false, true, _} -> {taken, First, "the standard library"};
        {false, false, true} -> {taken, First, "the toolchain"};
        {false, false, false} -> provided
    end.

%% Report §4.2, §11.9: every taken namespace, the prelude's, the standard
%% library's and the toolchain's own, which no package's name may make.
-spec taken_namespaces() -> [atom()].
taken_namespaces() ->
    lists:usort(['Ernest' | given_namespaces()]).

%% Report §4.2: the prelude's and the standard library's namespaces, which a
%% module may not take and every check is given, so that no dependency is
%% looked for under them. `Ernest`, the toolchain's, is taken too and given
%% to no check: the shell's modules are found under it as any module is,
%% and a program looks for none there (with_dependencies/4).
given_namespaces() ->
    lists:usort(prelude_namespaces() ++ stdlib_namespaces()).

%% Report §4.2: the namespaces of the modules every check is given: the
%% prelude's, each a module's as `Address` is, and the standard library's.
given_modules() ->
    [[Namespace] || Namespace <- prelude_namespaces()]
        ++ [Namespace || #interface{namespace = Namespace} <- ern_prelude:stdlib_interfaces()].

%% The prelude's own: `Prelude`, the name of the prelude itself, and each
%% of its types that has members; a prelude type without members takes no
%% namespace (report §4.2).
prelude_namespaces() ->
    lists:usort(['Prelude' | ern_prelude:member_types()]).

%% The standard library's modules at the top of the hierarchy.
stdlib_namespaces() ->
    lists:usort([hd(Interface#interface.namespace)
                 || Interface <- ern_prelude:stdlib_interfaces()]).

%% Type-check one module against its dependencies' interfaces, unless its
%% .erc is current (§11.1). Returns the interfaces with this module's added,
%% as its compiled form will hold it, its definitions' hashes and its
%% functions' positions among it; and none, or the module to emit, its
%% namespace, the modules of the build, of Namespaces, its forms reference,
%% and the emit, given the interfaces once those are checked, which answers
%% the compiled module where it is kept in memory and none where it is
%% written; the emit links through those and through the interface of each
%% module outside the build its forms name and its check was not given
%% (named_outside/4), read as a dependency's is. Against is what the build
%% is compiled against beside the module's dependencies, built/4's, Reader
%% the job that reads a dependency's .erc (dependency_interface/6), and Say
%% says the file written.
%%
%% report §11.4: a module `ern doc` read from its .erc is not compiled
%% again, and its interface is the one its .erc holds
build(#build_module{namespace = Namespace}, Interfaces, _SourceRoot, _DependencyRoots,
      {memory, Read}, _Against, _Namespaces, _Reader, _Say) when is_map_key(Namespace, Read) ->
    Beam = maps:get(Namespace, Read),
    {ok, #{interface := Interface}} = ern_interface:read(Beam),
    {Interfaces#{Namespace => Interface}, {Namespace, [], fun(_) -> Beam end}};
build(#build_module{namespace = Namespace, file = File, relative = Relative,
                    dependencies = Dependencies, targets = Targets} = Module,
      Interfaces, SourceRoot, #load_path{roots = [BuildRoot | _]} = DependencyRoots, Emit, Against,
      Namespaces, Reader, Say) ->
    DependencyInterfaces = dependency_interfaces(Namespace, Dependencies, Interfaces,
                                                 DependencyRoots, SourceRoot, Reader),
    {DependencyHashes, UsedInterfaces} = compiled_against(DependencyInterfaces),
    Source = ern_job:source_bytes(File),
    SourceHash = crypto:hash(sha256, Source),
    SourcePath = path_from(BuildRoot, File),
    OutputBase = filename:join(BuildRoot, filename:rootname(Relative)),
    Form = case Emit of
               {erc, #{Namespace := Chunk}} -> Chunk;
               _ -> none
           end,
    %% report §11.1: a source one of whose `use`s' targets names no
    %% namespace now is compiled again, and refused
    case is_standing(Targets, SourceRoot, DependencyRoots)
         andalso current(Form, {SourceHash, SourcePath}, DependencyHashes, Against,
                         UsedInterfaces) of
        {true, Interface} ->
            {Interfaces#{Namespace => Interface}, none};
        false ->
            %% report §11.1: the module parsed again at its turn, from the
            %% bytes its hash is of, and resolved anew
            #build_module{targets = Written} = Parsed =
                resolved_source(Module, ern_parser:parse_string(Source)),
            case checked(Parsed, UsedInterfaces, SourceRoot, DependencyRoots) of
                {ok, Typed, Interface, Env} ->
                    Standard = is_stdlib_root(SourceRoot),
                    Canonical = ern_canonical:module(Namespace, Typed, Env, Standard),
                    Compiled = compiled_from(Relative, SourceHash, DependencyHashes, Written),
                    Build = maps:merge(Against, Compiled#{source_path => SourcePath,
                                                          standard => Standard,
                                                          canonical => Canonical}),
                    Named = named_references(Canonical),
                    Referenced = referenced(Named, Namespace, Namespaces),
                    Outside = [UsedInterface
                               || Used <- named_outside(Named, Namespace, Namespaces, Env),
                                  {_, UsedInterface} <- [dependency_interface(Namespace, Used,
                                                                              Interfaces,
                                                                              DependencyRoots,
                                                                              SourceRoot,
                                                                              Reader)]],
                    Emitting = fun(Checked) ->
                                   Fresh = [maps:get(Used, Checked) || Used <- Referenced],
                                   Env1 = ern_typecheck:with_interfaces(Outside ++ Fresh, Env),
                                   emitted(Emit, Module, {Typed, Interface, Env1}, Build,
                                           OutputBase, Say)
                               end,
                    Emitted = ern_interface:written(ern_compile:interface(Namespace, Interface,
                                                                          Canonical, Env, Build)),
                    {Interfaces#{Namespace => Emitted}, {Namespace, Referenced, Emitting}};
                {error, Diagnostics} ->
                    throw({errors, File, Diagnostics})
            end
    end.

%% Report §11.1: what a module is compiled against, of the interfaces of
%% the modules it depends on, each beside its namespace: their hashes, in
%% the order its compiled form records them, and the interfaces alone.
-spec compiled_against([{[atom()], #interface{}}]) -> {[{[atom()], binary()}], [#interface{}]}.
compiled_against(DependencyInterfaces) ->
    {lists:sort([{Dependency, ern_interface:hash(Interface)}
                 || {Dependency, Interface} <- DependencyInterfaces]),
     [Interface || {_, Interface} <- DependencyInterfaces]}.

%% Report §11.1: what a build and the shell's load alike give the compiler
%% to record of a module at Relative under its source root: its file's
%% name, its source's hash, the hashes of the modules it depends on and
%% its `use`s' targets.
compiled_from(Relative, SourceHash, DependencyHashes, Targets) ->
    #{source => list_to_binary(filename:basename(Relative)), source_hash => SourceHash,
      deps => DependencyHashes, targets => Targets}.

%% Report §11.1, §11.2: whether each of a module's `use`s' targets, Targets,
%% names a namespace, which §4.2 asks of it: a `use` makes no dependency, so
%% that a build and the shell's reload find by this alone that a target is
%% gone.
-spec is_standing([[atom(), ...]], file:filename() | none, load_path()) -> boolean().
is_standing(Targets, SourceRoot, LoadPath) ->
    lists:all(namespace_test(SourceRoot, LoadPath), Targets).

%% Report §4.2, §11.5: a parsed module checked against the interfaces
%% Interfaces, its names resolved. A name unknown where a `use` hides a
%% module at the root, under SourceRoot or a root of LoadPath, is helped so
%% (ern_resolve:out_of_reach/3), a refusal that needs another module's type
%% to have an order or equality with the help that names its source
%% (compare_hinted/2, equality_hinted/2), and then as any job helps an
%% unknown name (unknown_hinted/3, lowercase_hinted/4), a module found
%% nowhere with none near refused once (refused_once/1). A `use`'s target
%% that no given interface holds names a namespace where the roots hold a
%% module at it or under it (namespace_test/2).
-spec checked(#build_module{}, [#interface{}], file:filename() | none, load_path()) ->
          {ok, [tuple()], #interface{}, ern_typecheck:env()}
          | {error, [ern_diagnostic:diagnostic()]}.
checked(Module, Interfaces, SourceRoot, LoadPath) ->
    checked(Module, Interfaces, ern_typecheck:held_prelude_env(), SourceRoot, LoadPath).

%% Report §11.2: a parsed module checked as checked/4 checks it against
%% the interfaces Interfaces, added to Env, the prelude's environment or one
%% seeded from it (ern_typecheck:check_resolved/5), as `ern test` checks a
%% module's doc examples.
%%
%% Report §4.2, §11.5: the check reads the types, the aliases and the
%% constructors of a module whose interface it is not given from its source
%% or its compiled form, as finding the dependencies reads them
%% (names_in/4): what a `use`'s target that names no namespace names,
%% whether a `use` reaches a type whose prelude type of its name makes the
%% segment an error, and the help or the refusal of an unknown type.
-spec checked(#build_module{}, [#interface{}], ern_typecheck:env(), file:filename() | none,
              load_path()) ->
          {ok, [tuple()], #interface{}, ern_typecheck:env()}
          | {error, [ern_diagnostic:diagnostic()]}.
checked(#build_module{namespace = Namespace, declarations = Declarations}, Interfaces, Env,
        SourceRoot, LoadPath) ->
    IsNamespace = namespace_test(SourceRoot, LoadPath),
    ModuleTypes = fun(Module) -> module_types(Module, SourceRoot, LoadPath) end,
    case ern_typecheck:check_resolved(Namespace, Declarations, Interfaces,
                                      ern_typecheck:with_module_types(ModuleTypes, Env),
                                      IsNamespace) of
        {error, Diagnostics} ->
            Uses = ern_resolve:uses(Declarations),
            Lookup = #lookup{namespace = Namespace, uses = Uses,
                             targets = [Target || #use{target = Target} <- Declarations],
                             took = fun(Root) -> module_taken(Root, SourceRoot, LoadPath) end,
                             at_root = fun(Segment) -> IsNamespace([Segment]) end,
                             beginnings = fun() ->
                                              maps:keys(Uses) ++ beginnings(SourceRoot, LoadPath)
                                          end,
                             ending_in = fun(Ending) -> ending_in(Ending, SourceRoot, LoadPath) end,
                             exports = fun(Module) -> exports(Module, SourceRoot, LoadPath) end},
            %% report §11.5, §11.9: the modules the job reaches, what one
            %% exports and the versions the installation holds are read
            %% where a help asks for them, once for all the module's refusals
            {error, reading_once(fun() ->
                                     refused_once([hinted(Diagnostic, Lookup, SourceRoot,
                                                          installed_once(LoadPath))
                                                   || Diagnostic <- Diagnostics])
                                 end)};
        Checked ->
            Checked
    end.

%% Report §4.2, §11.5: a diagnostic of a module with its help, as checked/4
%% says, from what the job reaches, Lookup.
hinted(Diagnostic, #lookup{namespace = Namespace, uses = Uses, took = Took,
                           beginnings = Beginnings} = Lookup, SourceRoot, LoadPath) ->
    OutOfReach = ern_resolve:out_of_reach(Diagnostic,
                                          fun(Target) -> elsewhere(Diagnostic, Target, Lookup) end,
                                          fun(_) -> module end),
    Helped = unknown_hinted(equality_hinted(compare_hinted(OutOfReach, Took), Took), Lookup,
                            LoadPath),
    Rooted = package_hinted(source_root_hinted(Helped, Namespace, SourceRoot, LoadPath),
                            Namespace, SourceRoot, LoadPath),
    stale_ended(lowercase_hinted(Rooted, Uses, Took, Beginnings), SourceRoot, LoadPath).

%% Report §4.2, §11.2, §11.5: the types, the aliases and the constructors of
%% the module Namespace, read from its source or its compiled form as
%% finding the dependencies reads them (names_in/4), or none where neither
%% reads.
-spec module_types([atom()], file:filename() | none, load_path()) ->
          ern_typecheck:module_types() | none.
module_types(Namespace, SourceRoot, LoadPath) ->
    case names_in(Namespace, SourceRoot, LoadPath, #{}) of
        {{_, _, _, any}, _} -> none;
        {{_, _, _, Kinds}, _} -> Kinds
    end.

%% Report §11.5: the diagnostics of a module, or of an input at the prompt,
%% in source order, without each refusal of a module found nowhere that is
%% refused once (ern_diagnostic.hrl's found_nowhere) and that an earlier one
%% already refused by its first segment, a type's use, a name's and a fill's
%% namespace of one segment alike, and without each further use in a
%% definition already refused whose segment is found (ern_diagnostic.hrl's
%% is_further).
-spec refused_once([ern_diagnostic:diagnostic()]) -> [ern_diagnostic:diagnostic()].
refused_once(Diagnostics) ->
    Kept = fun(#diagnostic{found_nowhere = undefined} = Diagnostic, {Acc, Refused}) ->
                   {[Diagnostic | Acc], Refused};
              (#diagnostic{found_nowhere = First} = Diagnostic, {Acc, Refused}) ->
                   case lists:member(First, Refused) of
                       true -> {Acc, Refused};
                       false -> {[Diagnostic | Acc], [First | Refused]}
                   end
           end,
    {Reversed, _} = lists:foldl(Kept, {[], []},
                                [Diagnostic || #diagnostic{is_further = IsFurther, code = Code}
                                                   = Diagnostic <- Diagnostics,
                                               not IsFurther orelse Code =:= 'unknown-module']),
    lists:reverse(Reversed).

%% Report §4.2, §11.5: Diagnostic, an unknown qualified name, or a `use`'s
%% target that names nothing, that no help of the job's own stands for, with
%% the helps the build and the prompt give alike, in their order, from what
%% the job reaches, Lookup: the name through a module that a namespace at the
%% root hides from it (root_hinted/2), the module that hides a library's
%% (library_hidden/2), the `use` of a module that ends in the target
%% (target_hinted/2), the module found nowhere, with what the load path
%% LoadPath says of its namespace (found_nowhere/3), and else the nearest
%% name its namespace exports (nearest_hinted/1); any other diagnostic as it
%% is.
-spec unknown_hinted(ern_diagnostic:diagnostic(), lookup(), load_path()) ->
          ern_diagnostic:diagnostic().
unknown_hinted(Diagnostic, #lookup{took = Took} = Lookup, LoadPath) ->
    Hidden = library_hidden(root_hinted(Diagnostic, Lookup), Took),
    nearest_hinted(found_nowhere(target_hinted(Hidden, Lookup), Lookup, LoadPath)).

%% Report §11.5: Diagnostic, a name unknown under a namespace at the root,
%% with the help that writes it through the closest module of two segments or
%% more that has that namespace's segment as its last and exports the name,
%% the module it is written in where it declares it (exported_through/3); any
%% other diagnostic as it is.
root_hinted(#diagnostic{unknown_namespace = [Segment], unknown_qualified_name = [Segment, _],
                        help = undefined} = Diagnostic, #lookup{at_root = AtRoot} = Lookup) ->
    case AtRoot(Segment) andalso exported_through(Diagnostic, declared, Lookup) of
        {through, Module, Code} ->
            Name = atom_to_list(Segment),
            Diagnostic#diagnostic{help = Name ++ " here is the root's " ++ Name ++ "; "
                                         ++ ern_resolve:through(Module, Code)};
        _ ->
            Diagnostic
    end;
root_hinted(Diagnostic, _Lookup) ->
    Diagnostic.

%% Report §4.2: what else the last segment of a `use`'s target, Target,
%% could mean where Diagnostic is a name unknown under it, for its help
%% (ern_resolve:out_of_reach/3): a namespace at the root, or another module
%% of that last segment that exports the name written.
-spec elsewhere(ern_diagnostic:diagnostic(), [atom(), ...], lookup()) -> ern_resolve:elsewhere().
elsewhere(#diagnostic{unknown_namespace = Unknown, unknown_qualified_name = QualifiedName}
              = Diagnostic, Target, #lookup{at_root = AtRoot} = Lookup) ->
    case AtRoot(lists:last(Target)) of
        true -> at_root;
        false when Unknown =:= Target, QualifiedName =/= Unknown ->
            exported_through(Diagnostic, exported, Lookup);
        false -> none
    end.

%% Report §4.2, §11.5: the closest module of the last segment of Diagnostic's
%% unknown namespace, another than that namespace, that exports the name
%% written as what it was looked for, with the name through it in its
%% shortest resolving form; none where none does. The module the name is
%% written in counts, where Own is `declared`, by a declaration it keeps
%% private too. One that no form reaches there, its first segment a `use`'s
%% last, is passed over, and what a module exports is read only until one is
%% found.
%%
%% Report §11.2's **Scope**: a name looked for as no one kind, `any`, one the
%% shell's `:doc` is given, is exported where anything is by that name.
exported_through(#diagnostic{unknown_kind = Kind, unknown_namespace = Unknown,
                             unknown_qualified_name = QualifiedName, written_forms = Forms},
                 Own, #lookup{namespace = Namespace, uses = Uses, ending_in = EndingIn,
                              exports = Exports}) ->
    Name = lists:last(QualifiedName),
    Code = fun(Module) ->
               Whole = Module ++ [Name],
               case {Forms, ern_resolve:reaching(Module, Uses)} of
                   {#{Whole := Form}, _} -> Form;
                   {_, {ok, Form}} -> Form ++ [Name];
                   {_, none} -> none
               end
           end,
    IsExported = fun(Module) ->
                     Own =:= declared andalso Module =:= Namespace
                         andalso is_map_key(Module ++ [Name], Forms)
                         orelse lists:member(Name, exported_as(Kind, Exports(Module)))
                 end,
    Modules = closest(EndingIn([lists:last(Unknown)]) -- [Unknown], Namespace),
    case lists:search(fun(Module) -> Code(Module) =/= none andalso IsExported(Module) end,
                      Modules) of
        {value, Module} -> {through, Module, Code(Module)};
        false -> none
    end.

%% The names among a module's exports, Exports, of the kind a qualified name
%% was looked for as (exports/3), or of every kind for `any`.
exported_as(any, Exports) -> lists:append(maps:values(Exports));
exported_as(Kind, Exports) -> maps:get(Kind, Exports, []).

%% Report §11.5: Modules, the closest to the module Namespace first: the one
%% whose namespace shares the most leading segments with it, and of two as
%% close the one whose namespace is first by code point.
closest(Modules, Namespace) ->
    [Module || {_, Module} <- lists:sort([{-shared(Module, Namespace), Module}
                                          || Module <- Modules])].

shared([Segment | Module], [Segment | Namespace]) -> 1 + shared(Module, Namespace);
shared(_Module, _Namespace) -> 0.

%% Report §11.5: Diagnostic, the refusal of a `use`'s target that names no
%% namespace and has no help, with the help that writes a `use` of the
%% closest module whose namespace ends in the target as written; none where
%% another `use` gives the target's last segment, beside which the one
%% written would be refused itself (§4.2); any other diagnostic as it is.
target_hinted(#diagnostic{code = 'unknown-module', unknown_namespace = Target,
                          help = undefined} = Diagnostic,
              #lookup{namespace = Namespace, targets = Targets, ending_in = EndingIn}) ->
    IsGiven = lists:any(fun(Other) ->
                            Other =/= Target andalso lists:last(Other) =:= lists:last(Target)
                        end, Targets),
    case not IsGiven andalso closest(EndingIn(Target), Namespace) of
        [Module | _] ->
            Diagnostic#diagnostic{help = "write `use " ++ ern_namespace:text(Module) ++ "`",
                                  use_targets = [Module]};
        _ ->
            Diagnostic
    end;
target_hinted(Diagnostic, _Lookup) ->
    Diagnostic.

%% Report §11.5: Diagnostic, a module found nowhere, of the module Namespace,
%% whose first segment names one under a directory `src` that the module's
%% source stands under, below the source root SourceRoot of a build or an
%% `ern doc` given no `--source-root`: with the help that names the deepest
%% such directory as the source root of as much of the namespace as stands
%% there, in place of any other, and refused once, since one build mends
%% each. The directory is a word of the command (§11.7,
%% ern_job:command_word/1), and where none holds it the help is as it was.
%% Any other diagnostic as it is.
source_root_hinted(#diagnostic{code = 'unknown-module',
                               unknown_namespace = [First | _] = Unknown} = Diagnostic,
                   Namespace, SourceRoot, #load_path{root_given = false} = LoadPath) ->
    Components = filename:split(ern_namespace:module_path(Namespace)),
    Directories = [lists:sublist(Components, Depth)
                   || Depth <- lists:seq(length(Components) - 1, 1, -1),
                      lists:nth(Depth, Components) =:= "src"],
    Taken = skipped(SourceRoot),
    IsUnder = fun(Dir, Asked) ->
                  is_free(Asked, Taken)
                      andalso holds_module(Dir, ern_namespace:module_path(Asked), source, LoadPath)
              end,
    case [Dir || Above <- Directories,
                 Dir <- [ern_job:absolute(filename:join([SourceRoot | Above]))],
                 IsUnder(Dir, [First])] of
        [Dir | _] ->
            {value, Standing} = lists:search(fun(Asked) -> IsUnder(Dir, Asked) end,
                                             [lists:sublist(Unknown, Length)
                                              || Length <- lists:seq(length(Unknown), 1, -1)]),
            case ern_job:command_word(ern_job:shown(Dir)) of
                none ->
                    Diagnostic;
                Word ->
                    Diagnostic#diagnostic{help = "build with --source-root " ++ Word ++ ", "
                                              ++ ern_namespace:text(Standing) ++ "'s source root",
                                          use_targets = [], found_nowhere = First}
            end;
        [] ->
            Diagnostic
    end;
source_root_hinted(Diagnostic, _Namespace, _SourceRoot, _LoadPath) ->
    Diagnostic.

%% Report §11.5: Diagnostic, of the module Namespace, a module found nowhere
%% that is the root package's own, where the module stands in the package
%% beside its `src`, with the help that gives the commands that build it
%% against the package (against_package/3), in place of a help that writes
%% the `use` of a module by its path from the package's directory, under
%% `Src`, which no build of the package compiles; refused once, since one
%% build mends each. The commands name the source where the job was given a
%% file or its source root is the package's directory, and otherwise the
%% directory it was given. Any other diagnostic as it is.
package_hinted(#diagnostic{code = 'unknown-module', unknown_namespace = [First | _] = Unknown,
                           use_targets = Targets} = Diagnostic,
               Namespace, SourceRoot, #load_path{built_in = {Job, Kind, Dir}} = LoadPath) ->
    IsAtPackage = ern_job:absolute(SourceRoot) =:= Dir,
    IsPackages = is_package_module(Unknown, Dir, LoadPath)
        orelse IsAtPackage andalso lists:any(fun([Top | _]) -> Top =:= 'Src' end, Targets),
    Given = case IsAtPackage orelse Kind =:= file of
                true -> source_file(Namespace, SourceRoot);
                false -> SourceRoot
            end,
    case IsPackages andalso against_package(Job, Given, Dir) of
        [_ | _] = Commands ->
            Diagnostic#diagnostic{help = "`" ++ Commands
                                      ++ "` builds it against the package's modules",
                                  use_targets = [], found_nowhere = First};
        _ ->
            Diagnostic
    end;
package_hinted(Diagnostic, _Namespace, _SourceRoot, _LoadPath) ->
    Diagnostic.

%% Whether the `src` of the package in the directory Dir holds a module at
%% Namespace or under it.
is_package_module(Namespace, Dir, LoadPath) ->
    holds_module(filename:join(Dir, "src"), ern_namespace:module_path(Namespace), source, LoadPath).

%% Report §11.5: Diagnostic, a refusal that needs an order of another
%% module's type that has none, with the help that names where to give it
%% one, `export fn` and in a foreign type's and a type with no
%% constructor's without `derives compare`, where the file Took names for
%% the module is its source, which the job or the session compiles; any
%% other diagnostic as it is.
-spec compare_hinted(ern_diagnostic:diagnostic(),
                     fun(([atom()]) -> {ok, file:filename()} | none)) ->
          ern_diagnostic:diagnostic().
compare_hinted(#diagnostic{uncompared = {Module, Name, Underivable}} = Diagnostic, Took) ->
    case Took(Module) of
        {ok, File} ->
            case filename:extension(File) of
                ".ern" ->
                    Text = atom_to_list(Name),
                    Diagnostic#diagnostic{help = "give " ++ Text ++ " a compare in "
                                                 ++ ern_job:path_text(File) ++ ", "
                                                 ++ ern_typecheck:compare_ways(Text, Underivable,
                                                                              "export fn")};
                _ ->
                    Diagnostic
            end;
        none ->
            Diagnostic
    end;
compare_hinted(Diagnostic, _Took) ->
    Diagnostic.

%% Report §11.5: Diagnostic, a refusal of `==` or of the equality
%% constraint that meets another module's abstract type that derives
%% neither `equality` nor `compare`, or of a `derives equality` over a field
%% that holds one, whose declaration may end in `derives equality`, with
%% the help that names the declaration to end, where the file Took names
%% for the module is its source, which the job or the session compiles;
%% any other diagnostic as it is.
-spec equality_hinted(ern_diagnostic:diagnostic(),
                      fun(([atom()]) -> {ok, file:filename()} | none)) ->
          ern_diagnostic:diagnostic().
equality_hinted(#diagnostic{unequal = {Module, Name}, help = undefined} = Diagnostic, Took) ->
    case Took(Module) of
        {ok, File} ->
            case filename:extension(File) of
                ".ern" ->
                    Diagnostic#diagnostic{help = "end " ++ atom_to_list(Name)
                                                 ++ "'s declaration in " ++ ern_job:path_text(File)
                                                 ++ " with `derives equality`"};
                _ ->
                    Diagnostic
            end;
        none ->
            Diagnostic
    end;
equality_hinted(Diagnostic, _Took) ->
    Diagnostic.

%% Report §11.5, §4.2: Diagnostic, an unknown name before a field's
%% selection, with the help that writes it with its first letter in
%% uppercase where it so names under Uses a module, whose file Took names:
%% the field qualified where the module exports it, and the module alone
%% where it does not; any other diagnostic as it is. The segment is one
%% Beginnings lists, so the text written makes no name.
-spec lowercase_hinted(ern_diagnostic:diagnostic(), ern_resolve:uses(),
                       fun(([atom()]) -> {ok, file:filename()} | none), fun(() -> [atom()])) ->
          ern_diagnostic:diagnostic().
lowercase_hinted(#diagnostic{lowercase_module = {Capital, Field}, help = undefined} = Diagnostic,
                 Uses, Took, Beginnings) ->
    Taken = [{Module, File}
             || Segment <- Beginnings(), atom_to_list(Segment) =:= Capital,
                Module <- [ern_resolve:whole([Segment], Uses)], {ok, File} <- [Took(Module)]],
    case Taken of
        [{Module, File} | _] ->
            IsExported = lists:member(Field, maps:get("name", file_exports(File, Module))),
            Diagnostic#diagnostic{help = ern_typecheck:uppercase_help(Capital, Field, IsExported)};
        [] ->
            Diagnostic
    end;
lowercase_hinted(Diagnostic, _Uses, _Took, _Beginnings) ->
    Diagnostic.

%% The declarations a source holds; none when it is absent, reaches no
%% regular file, which is not opened (report §11), or does not parse.
source_declarations(File) ->
    case ern_job:source_read(File) of
        {ok, Bytes} ->
            case ern_parser:parse_string(Bytes) of
                {ok, Declarations} -> {ok, Declarations};
                {error, _} -> none
            end;
        {error, _} ->
            none
    end.

%% Report §4.2, §11.5: what the module Module, looked for as the job looks
%% for one (module_taken/3), exports, from its source or its compiled form;
%% nothing where the job finds none.
-spec exports([atom(), ...], file:filename() | none, load_path()) -> exports().
exports(Module, SourceRoot, LoadPath) ->
    case module_taken(Module, SourceRoot, LoadPath) of
        {ok, File} -> file_exports(File, Module);
        none -> #{}
    end.

%% What the module Module, whose file is File, exports, read once for all of
%% a module's refusals (read_once/2).
file_exports(File, Module) ->
    read_once({exports, File}, fun() -> exports_read(filename:extension(File), File, Module) end).

exports_read(".ern", File, _Module) ->
    case source_declarations(File) of
        {ok, Declarations} -> source_exports(Declarations);
        none -> source_exports([])
    end;
exports_read(_, File, Module) ->
    case read_erc(File) of
        {ok, #{interface := Interface}} -> interface_exports(Interface);
        {error, _} -> interface_exports(#interface{namespace = Module})
    end.

source_exports(Declarations) ->
    {Values, _} = exported_names(Declarations),
    #{"name" => Values,
      "type" => exported_types(type_kinds(Declarations)),
      "constructor" => [Name || #type_declaration{export = true, constructors = Constructors}
                                    <- Declarations,
                                #constructor{name = Name} <- Constructors]}.

%% Report §4.2, §11.5: the same, of a module whose interface is given.
-spec interface_exports(#interface{}) -> exports().
interface_exports(#interface{namespace = Module, values = Named, types = Types} = Interface) ->
    {Values, _} = interface_names(Module, maps:keys(Named), Types),
    #{"name" => Values,
      "type" => exported_types(interface_kinds(Module, Interface)),
      "constructor" => [lists:last(QualifiedName)
                        || #type_info{abstract = false, constructors = Constructors}
                               <- maps:values(Types),
                           #constructor_info{qualified_name = QualifiedName} <- Constructors,
                           lists:droplast(QualifiedName) =:= Module]}.

%% The types and aliases among Kinds, as type_kinds/1 gives them, that the
%% module exports.
exported_types(Kinds) ->
    [Name || Name := {exported, _} <- Kinds, is_atom(Name)].

%% Report §4.2, §11.5: the first segments a qualified name may begin with
%% where no `use` gives it: the prelude's and the standard library's
%% namespaces, and each a module of the job has, a source under SourceRoot
%% or a compiled module under a root of the load path LoadPath (listed/2).
-spec beginnings(file:filename() | none, load_path()) -> [atom()].
beginnings(SourceRoot, LoadPath) ->
    lists:usort(given_namespaces() ++ [First || [First | _] <- listed(SourceRoot, LoadPath)]).

%% Report §11.5: the namespaces of the modules a job reaches that end in the
%% segments Ending and have more, each source under SourceRoot and each
%% compiled module under a root of the load path, a source read through a
%% shell's access where one is given, and each found where the job looks for
%% it (is_module/3), since a help writes no module that it would not find.
%% A build finds them once for all its modules, as it lists them (listed/2).
-spec ending_in([atom(), ...], file:filename() | none, load_path()) -> [[atom(), ...]].
ending_in(Ending, SourceRoot, #load_path{roots = Roots} = LoadPath) ->
    read_once({ending_in, Ending, SourceRoot, Roots},
              fun() ->
                  [Namespace || Namespace <- listed(SourceRoot, LoadPath), Namespace =/= Ending,
                                lists:suffix(Ending, Namespace),
                                is_module(ern_namespace:module_path(Namespace), SourceRoot,
                                          LoadPath)]
              end).

%% Report §11.5: the namespaces of the modules a job reaches, each source
%% under SourceRoot and each compiled module under a root of the load path
%% LoadPath, in order, once each: what the helps of a name that names nothing
%% read. A file that does not hold the module its path names is none, and
%% neither is one at a namespace no module takes (is_free/2). They are
%% listed once for all of a module's refusals (checked/5), and by a build
%% once for all its modules' (reading_once/1): each module it compiles has
%% its source under SourceRoot from the start.
listed(SourceRoot, #load_path{roots = Roots} = LoadPath) ->
    read_once({listed, SourceRoot, Roots}, fun() -> listed_anew(SourceRoot, LoadPath) end).

listed_anew(SourceRoot, #load_path{roots = Roots} = LoadPath) ->
    Bases = [{SourceRoot, source} || SourceRoot =/= none] ++ [{Root, compiled} || Root <- Roots],
    Taken = skipped(SourceRoot),
    lists:usort([Namespace || {Base, Kind} <- Bases,
                              {Namespace, File} <- modules_under(Base, Kind, []),
                              is_free(Namespace, Taken),
                              Kind =:= source
                                  orelse is_at_its_path(File, Base)
                                      andalso not is_stale(File, Base, LoadPath)]).

%% Report §4.2: whether a module may stand at Namespace, where Taken are the
%% first segments none does (skipped/1).
is_free([First | _] = Namespace, Taken) ->
    not lists:member(First, Taken) andalso not lists:member('Prelude', Namespace).

%% The namespaces of the modules under Dir, each below Above, each with its
%% file.
modules_under(Dir, Kind, Above) ->
    lists:append([case {Type, ern_namespace:segment(entry_component(Name, Kind))} of
                      {file, {ok, Segment}} ->
                          [{Above ++ [list_to_atom(Segment)], filename:join(Dir, Name)}
                           || filename:extension(Name) =:= extension(Kind)];
                      {directory, {ok, Segment}} ->
                          modules_under(filename:join(Dir, Name), Kind,
                                        Above ++ [list_to_atom(Segment)]);
                      {_, error} ->
                          []
                  end || {Name, Type} <- ern_job:entries(Dir, Kind)]).

%% The component a directory's entry names: a module's file without its
%% extension, and a directory's name.
entry_component(Name, Kind) ->
    case filename:extension(Name) =:= extension(Kind) of
        true -> filename:rootname(Name);
        false -> Name
    end.

%% Report §4.2, §11.5: Diagnostic, a qualified name unknown under a
%% namespace whose first segment's module at the root hides a library's
%% module, with a help naming the two, the module by the file the job took
%% for it, which Took answers, a source or a compiled form, or none where
%% the module is the library's own; any other diagnostic as it is.
-spec library_hidden(ern_diagnostic:diagnostic(),
                     fun(([atom()]) -> {ok, file:filename()} | none)) ->
          ern_diagnostic:diagnostic().
library_hidden(#diagnostic{unknown_namespace = [First | _], help = undefined} = Diagnostic,
               Took) ->
    Root = [First],
    Relative = ern_namespace:module_path(Root) ++ ".erc",
    case [Library || Library <- ern_tree:libraries(),
                     filelib:is_regular(filename:join(Library, Relative))] of
        [Library | _] ->
            case Took(Root) of
                {ok, File} ->
                    Segment = atom_to_list(First),
                    Diagnostic#diagnostic{help = Segment ++ " here is " ++ ern_job:path_text(File)
                                                 ++ ", which hides the library "
                                                 ++ library_name(Library)
                                                 ++ "; give it another name to reach the"
                                                 " library's"};
                none ->
                    Diagnostic
            end;
        [] ->
            Diagnostic
    end;
library_hidden(Diagnostic, _Took) ->
    Diagnostic.

%% Report §11.5, §4.2: Diagnostic, a qualified name unknown under a
%% namespace whose first segment names none at the root, as Lookup answers,
%% refused by naming the module, a `use`'s target whole
%% (ern_resolve:refused_use/3), and §11.9: with the ending that says what
%% the installation's package holds at its namespace, an installed package
%% not built or one the project's manifest does not name
%% (installed_ending/2); any other as it is. A target found nowhere is
%% refused first, alone, so the first segment of the namespace a name
%% resolved to is the one written wherever it is found nowhere.
%%
%% Report §11.5: where no help stands, the help is that of a module of that
%% last segment (last_segment_help/3), and else names the nearest of the
%% first segments a name may begin with, where one is near
%% (ern_typecheck:plain_nearest_help/2); where none is, the refusal is
%% marked with the segment, which its module or its input refuses once
%% (refused_once/1).
-spec found_nowhere(ern_diagnostic:diagnostic(), lookup(), load_path()) ->
          ern_diagnostic:diagnostic().
found_nowhere(#diagnostic{code = Code, unknown_namespace = [First | _] = Namespace,
                          help = Help, use_targets = Written} = Diagnostic,
              #lookup{at_root = AtRoot, beginnings = Beginnings} = Lookup, LoadPath) ->
    case AtRoot(First) of
        true ->
            Diagnostic;
        false ->
            %% report §11.5: the refusal of a `use`'s target names it
            %% whole, and is the only one of its code here
            IsTarget = Code =:= 'unknown-module',
            {Given, Targets} = case Help =:= undefined andalso not IsTarget of
                                   true -> last_segment_help(Diagnostic, First, Lookup);
                                   false -> {Help, Written}
                               end,
            Nearest = case Given of
                          undefined -> ern_typecheck:plain_nearest_help(First, Beginnings());
                          _ -> Given
                      end,
            Missing = case IsTarget of
                          true -> Namespace;
                          false -> [First]
                      end,
            Ending = installed_ending(ern_namespace:module_path([First]), LoadPath),
            Diagnostic#diagnostic{code = 'unknown-module',
                                  message = "no module " ++ ern_namespace:text(Missing)
                                            ++ " under the source root or on the load path"
                                            ++ Ending,
                                  help = Nearest, use_targets = Targets,
                                  found_nowhere = case Nearest of
                                                      undefined -> First;
                                                      _ -> undefined
                                                  end}
    end;
found_nowhere(Diagnostic, _Lookup, _LoadPath) ->
    Diagnostic.

%% Report §11.5: the help of Diagnostic, a qualified name or a fill's
%% namespace whose first segment, First, is found nowhere, where a module
%% has it as its last, with the targets of the `use`s it writes: where the
%% module is the one it is written in, the name alone that it declares, or
%% for a fill of that segment alone the module's own namespace (§5.6), in
%% its shortest resolving form; and else a `use` of each of the closest
%% three (ern_diagnostic:use_help/1); undefined where none has it.
last_segment_help(#diagnostic{unknown_namespace = Unknown, unknown_qualified_name = QualifiedName,
                              written_forms = Forms},
                  First, #lookup{namespace = Namespace, uses = Uses, ending_in = EndingIn}) ->
    IsOwn = Namespace =/= [] andalso lists:last(Namespace) =:= First,
    Own = case QualifiedName of
              [First, Name] when IsOwn -> {"", maps:find(Namespace ++ [Name], Forms)};
              undefined when IsOwn, Unknown =:= [First] ->
                  {"..", ern_resolve:reaching(Namespace, Uses)};
              _ -> none
          end,
    case {Own, lists:sublist(closest(EndingIn([First]), Namespace), 3)} of
        {{Before, {ok, Form}}, _} ->
            {"write `" ++ Before ++ ern_namespace:text(Form) ++ "`", []};
        {_, []} -> {undefined, []};
        {_, Targets} -> {ern_diagnostic:use_help(Targets), Targets}
    end.

%% Report §11.1: Diagnostic, an unknown qualified name, ending with the
%% stale compiled module at the name's namespace, or at the longest
%% beginning of it that has one, and not past a module that is there; any
%% other diagnostic as it is.
stale_ended(#diagnostic{unknown_namespace = [_ | _] = Unknown, message = Message} = Diagnostic,
            SourceRoot, #load_path{stale_under = StaleUnder} = LoadPath)
  when StaleUnder =/= none ->
    Asked = [lists:sublist(Unknown, Length) || Length <- lists:seq(length(Unknown), 1, -1)],
    IsThere = fun(Namespace) ->
                  is_module(ern_namespace:module_path(Namespace), SourceRoot, LoadPath)
              end,
    Ending = lists:search(fun(Namespace) ->
                              IsThere(Namespace) orelse stale_form(Namespace, LoadPath) =/= none
                          end, Asked),
    case Ending of
        {value, Namespace} ->
            case IsThere(Namespace) of
                true ->
                    Diagnostic;
                false ->
                    {Root, File} = stale_form(Namespace, LoadPath),
                    {ok, Chunk} = read_erc(File),
                    Diagnostic#diagnostic{message = Message ++ "; "
                                              ++ gone_since(File, gone(Chunk, Root, StaleUnder))}
            end;
        false ->
            Diagnostic
    end;
stale_ended(Diagnostic, _SourceRoot, _LoadPath) ->
    Diagnostic.

%% Report §11.5: Diagnostic with the help that names the nearest name its
%% namespace exports, where the checker found one near and no other help
%% stands; any other as it is.
-spec nearest_hinted(ern_diagnostic:diagnostic()) -> ern_diagnostic:diagnostic().
nearest_hinted(#diagnostic{help = undefined, nearest_help = NearestHelp} = Diagnostic) ->
    Diagnostic#diagnostic{help = NearestHelp};
nearest_hinted(Diagnostic) ->
    Diagnostic.

%% The file a build takes for the module Root at the root: its source under
%% the source root, or its compiled form on the load path as a dependency's
%% is found (compiled_found/3); none where it is a library's own, its
%% source in the library's root or its form in the library's build.
-spec module_taken([atom()], file:filename() | none, load_path()) ->
          {ok, file:filename()} | none.
module_taken(Root, none, LoadPath) ->
    compiled_taken(Root, LoadPath, none, ern_tree:libraries());
module_taken(Root, SourceRoot, LoadPath) ->
    Path = ern_namespace:module_path(Root),
    Libraries = ern_tree:libraries(),
    IsLibraryRoot = lists:member(ern_job:absolute(SourceRoot),
                                 [library_root(Library) || Library <- Libraries]),
    Source = filename:join(SourceRoot, Path ++ ".ern"),
    case {looked_in(Path, SourceRoot, LoadPath), IsLibraryRoot} of
        {{none, _}, _} -> compiled_taken(Root, LoadPath, SourceRoot, Libraries);
        {_, true} -> none;
        _ ->
            case ern_job:is_source(Source) of
                true -> {ok, Source};
                false -> compiled_taken(Root, LoadPath, SourceRoot, Libraries)
            end
    end.

compiled_taken(Root, LoadPath, SourceRoot, Libraries) ->
    case compiled_found(Root, LoadPath, SourceRoot) of
        {Dir, Erc} ->
            case lists:member(Dir, Libraries) of
                true -> none;
                false -> {ok, Erc}
            end;
        none ->
            none
    end.

%% Report §11.1: the qualified names a module's forms name by name, a
%% prelude name or an operator's resolution among them.
named_references(#{definitions := Definitions, foreign_schemes := ForeignSchemes}) ->
    Forms = [Form || #definition{form = Form} <- Definitions] ++ maps:values(ForeignSchemes),
    [QualifiedName || {named, QualifiedName} <- ern_compile:references(Forms)].

%% Report §11.1: the modules of the build, of Namespaces, that a module's
%% forms name by name, Named, each the longest namespace of the build a
%% name begins with; a module named by hash is one it depends on, and is
%% checked before it.
referenced(Named, Namespace, Namespaces) ->
    lists:usort([Module || QualifiedName <- Named,
                           Module <- longest_module(QualifiedName, Namespaces),
                           Module =/= Namespace]).

%% Report §2.5, §9.6, §11.1: the modules outside the build, of Namespaces,
%% whose names a module's forms hold, Named, and the environment its check
%% ended with, Env, does not place, each the name less its last segment,
%% in a module of the standard library's own source root built without
%% that module, the installed library set aside: a hole's `toString`,
%% which names its type's module where the source names none, and a
%% member supplied at a prelude type, `Int.compare` for `List.sortBy`'s
%% requirement, whose scheme the prelude gives and whose function only its
%% type's module holds. A primitive of the prelude's, which the runtime
%% gives, no module holds. A build whose forms name nothing its check was
%% not given reads none.
named_outside(Named, Namespace, Namespaces, Env) ->
    lists:usort([Module || [_, _ | _] = QualifiedName <- Named,
                           longest_module(QualifiedName, Namespaces) =:= [],
                           ern_typecheck:position(QualifiedName, Env) =:= undefined,
                           ern_emitter:primitive(QualifiedName) =:= none,
                           ern_typecheck:described_type(QualifiedName, Env) =:= undefined,
                           Module <- [lists:droplast(QualifiedName)],
                           Module =/= Namespace]).

longest_module(QualifiedName, Namespaces) ->
    case [Prefix || Length <- lists:seq(length(QualifiedName) - 1, 1, -1),
                    Prefix <- [lists:sublist(QualifiedName, Length)],
                    lists:member(Prefix, Namespaces)] of
        [Module | _] -> [Module];
        [] -> []
    end.

%% A checked module written as Erlang source, written as a .erc, or kept in
%% memory for `ern doc`, which writes no .erc (report §11.4): the compiled
%% module where it is kept, none where it is written. Erlang source holds
%% no interface, but a service's and a spawn's hashes as the compiled
%% module does (§8.7), so its dependents are compiled against its hashes
%% too, which its check gave them (build/9). Report §11.1: Say says each
%% file written, with the module and its source. The Erlang source's first
%% line names the source as §11.5 writes a path (ern_job:path_text/1), so
%% that no line feed in it ends the comment.
emitted(erl, #build_module{namespace = Namespace, file = File} = Module,
        {Typed, _Interface, Env}, Build, OutputBase, Say) ->
    Erl = OutputBase ++ ".erl",
    ok = ern_job:make_dirs(Erl),
    Source = ern_compile:erl_source(Namespace, Typed, Env, maps:with([standard, canonical], Build)),
    ok = ern_job:write_output(Erl, unicode:characters_to_binary(["%% Generated by ern build from ",
                                                                 ern_job:path_text(File), "\n",
                                                                 Source])),
    Say(compiled_line(Module, Erl)),
    none;
emitted({erc, _}, #build_module{namespace = Namespace} = Module, {Typed, Interface, Env},
        Build, OutputBase, Say) ->
    Erc = OutputBase ++ ".erc",
    ok = ern_job:make_dirs(Erc),
    {ok, _, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env, Build),
    ok = ern_job:write_output(Erc, Beam),
    read_anew(Erc),
    Say(compiled_line(Module, Erc)),
    none;
emitted({memory, _}, #build_module{namespace = Namespace, file = File},
        {Typed, Interface, Env}, Build, _OutputBase, Say) ->
    {ok, _, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env, Build),
    %% report §11.4: `ern doc` says a module it compiled to read its page
    Say(["compiled ", ern_namespace:text(Namespace), " from ", ern_job:shown(File)]),
    Beam.

%% Report §11.1: --verbose's line of a module compiled, `compiled Net.Http
%% from src/net/http.ern to build/net/http.erc`.
compiled_line(#build_module{namespace = Namespace, file = File}, Written) ->
    ["compiled ", ern_namespace:text(Namespace), " from ", ern_job:shown_in_place(File), " to ",
     ern_job:shown_in_place(Written)].

%% Report §11.1: the interfaces a module is checked against, which its
%% `.erc` records: those of the modules its source names, Dependencies, and of
%% each module that declares a type an interface among them names, closed
%% over. A module of the standard library is left out, every interface of
%% the library being given to every checker already (ern_typecheck), except
%% in the library's own source root, where they are ordinary modules. The
%% closure is taken here, once the dependencies are compiled, and not when
%% the source is parsed: an interface exists only once its module is
%% built, and the order of a build needs nothing more, since a type reaches
%% an interface only through a module whose declaration reached that
%% module's checker, which this rule had already put among its dependencies.
-spec dependency_interfaces([atom()], [[atom()]], #{[atom()] => #interface{}}, load_path(),
                            file:filename(), reader()) -> [{[atom()], #interface{}}].
dependency_interfaces(Namespace, Dependencies, Interfaces, DependencyRoots, SourceRoot, Reader) ->
    Skip = case is_stdlib_root(SourceRoot) of
               true -> [Namespace];
               false -> [Namespace | [[Name] || Name <- stdlib_namespaces()]]
           end,
    Found = fun(User, Dependency) ->
                dependency_interface(User, Dependency, Interfaces, DependencyRoots,
                                     SourceRoot, Reader)
            end,
    reached([Found(Namespace, Dependency) || Dependency <- lists:usort(Dependencies)], Skip,
            Found).

%% A module reached through an interface is looked up as one that
%% interface's module names, the first such in the walk's order, so that a
%% refusal names a module that names it: of the pairs that share a module
%% named, ukeysort keeps the first.
reached(Have, Skip, Found) ->
    Named = lists:ukeysort(1, [{Namespace, User} || {User, Interface} <- Have,
                                                    Namespace <- type_modules(Interface),
                                                    not lists:member(Namespace, Skip),
                                                    not lists:keymember(Namespace, 1, Have)]),
    case Named of
        [] -> Have;
        _ -> reached(Have ++ [Found(User, Namespace) || {Namespace, User} <- Named], Skip, Found)
    end.

%% The modules whose types an interface names, in its values' schemes and
%% its types' constructors: a type's qualified name less its last segment.
%% A type of one segment is the prelude's or a built-in, and no module's.
type_modules(#interface{} = Interface) ->
    lists:usort([lists:droplast(QualifiedName) || QualifiedName <- type_names(Interface, []),
                                                  length(QualifiedName) >= 2]).

type_names({tcon, QualifiedName, Args}, Acc) when is_list(QualifiedName) ->
    type_names(Args, [QualifiedName | Acc]);
type_names(Term, Acc) when is_tuple(Term) ->
    type_names(tuple_to_list(Term), Acc);
type_names(Term, Acc) when is_map(Term) ->
    type_names(maps:to_list(Term), Acc);
type_names([Head | Tail], Acc) ->
    type_names(Tail, type_names(Head, Acc));
type_names(_, Acc) ->
    Acc.

%% Report §11.1: a module outside the source root is found by its namespace
%% under the build directory, then under each --load-path root in order,
%% and one whose source the source root holds under the build directory
%% alone, and report §11.9: a named package's under its build, one found
%% under any other root refused as a .erc of another module is, with the
%% same effect (found_out_of_place/4). A stale .erc of the build root is no
%% module, and one that alone stands where an interface names a module is
%% refused as gone.
%% User is the module that names it, by its source or by its interface,
%% which a refusal names.
%%
%% Reader is the job that reads it: a build's, `{build, IsRootGiven}`,
%% refuses a .erc whose source the source root holds and has changed since
%% it was compiled, one another build of `ern` wrote, as one it cannot
%% read (is_this_build/1), and a .erc of another module with the advice of
%% a build given no source root where it was given none; the shell's,
%% `shell`, compiles such a source itself, and refuses a form another
%% build wrote as it places it, in `ern run`'s words (§11.2).
-spec dependency_interface([atom()], [atom()], #{[atom()] => #interface{}}, load_path(),
                           file:filename(), reader()) ->
          {[atom()], #interface{}}.
dependency_interface(User, Dependency, Interfaces,
                     DependencyRoots, SourceRoot, Reader) ->
    case Interfaces of
        #{Dependency := Interface} -> {Dependency, Interface};
        _ ->
            {Dir, Erc} = dependency_form(Dependency, DependencyRoots, SourceRoot),
            Name = ern_namespace:text(Dependency),
            Missing = ["no module ", Name, ", which ", ern_namespace:text(User), " names: "],
            %% report §11.5: the refusal of a .erc not read, the path from
            %% the working directory, and the module that names the one not
            %% compiled, with the build's advice alone, since the shell
            %% compiles a source itself (§11.1, §11.2); report §4.1: or the
            %% cycle compiling it first would meet
            Unread = fun(Error) ->
                         case source_cycle(User, Dependency, SourceRoot, DependencyRoots) of
                             none ->
                                 {Cause, Text} = Error,
                                 [Missing, ern_job:shown(Erc), ": ", Text,
                                  compile_advice(Reader, User, Dependency, SourceRoot,
                                                 DependencyRoots, Cause)];
                             Cycle ->
                                 module_cycle(Cycle, fun(Namespace) ->
                                                         module_of(source_file(Namespace,
                                                                               SourceRoot),
                                                                   SourceRoot)
                                                     end, {SourceRoot, DependencyRoots})
                         end
                     end,
            case read_erc(Erc) of
                %% report §11.1: a .erc of another module is none of this
                %% one's, stale or not
                {ok, #{interface := #interface{namespace = Held}}} when Held =/= Dependency ->
                    ern_job:fail(held_another(Erc, Held, Dependency, held_advice(Reader)));
                {ok, #{interface := Interface} = Chunk} ->
                    case {is_build_root(Dir, DependencyRoots)
                              andalso gone(Chunk, Dir, SourceRoot),
                          Reader =:= shell orelse is_this_build(Chunk)} of
                        {false, true} ->
                            case changed(Chunk, Dir, SourceRoot, Reader) of
                                false -> {Dependency, Interface};
                                Source -> ern_job:fail(changed_since(Erc, Source, Dependency))
                            end;
                        {false, false} ->
                            Recorded = maps:get(compiler, Chunk, none),
                            ern_job:fail(Unread({another_build, compiled_by(Recorded)}));
                        {Source, _} ->
                            ern_job:fail([Missing, gone_since(Erc, Source)])
                    end;
                {error, Error} ->
                    ern_job:fail(Unread(Error))
            end
    end.

%% The compiled form a dependency, Namespace, is read from, beside its
%% root, one outside its named package's build refused (report §11.9,
%% found_out_of_place/4): the first found, or else the stale one, or
%% else the place it would have under the build root, where there is none.
dependency_form(Namespace, #load_path{roots = [BuildRoot | _]} = LoadPath, SourceRoot) ->
    case compiled_found(Namespace, LoadPath, SourceRoot) of
        {Root, File} = Found ->
            case found_out_of_place(Root, File, Namespace, LoadPath) of
                none -> Found;
                Refusal -> ern_job:fail(Refusal)
            end;
        none ->
            case stale_form(Namespace, LoadPath) of
                none ->
                    Relative = ern_namespace:module_path(Namespace) ++ ".erc",
                    {BuildRoot, filename:join(BuildRoot, Relative)};
                Stale ->
                    Stale
            end
    end.

%% Report §11, §11.1: whether this build of `ern` wrote a compiled form, as
%% its chunk records the build; a build and `ern doc` refuse a dependency
%% another build wrote, as one whose interface they cannot read, since a
%% run would refuse it, and take none of the modules it records it uses.
is_this_build(Chunk) ->
    maps:get(compiler, Chunk, none) =:= compiler_build().

%% The advice for a dependency's .erc that another build wrote, or that is
%% not there or cannot be read, by the Cause (read_erc/1), which a build
%% gives and the shell does not (dependency_interface/6): for the last, the
%% source of the module to build and the command that builds it
%% (build_command/1), and nothing where the source root holds none, since
%% no command is known to make the form. Report §11.9: a module at a named
%% package's namespace is compiled by the build of the root package, and not
%% alone, by `ern install` where the root package is the installation's; and
%% a module of the root package's own that User, which stands beside the
%% package's `src`, names under `Src` is built by its own name alone
%% (own_advice/4).
compile_advice(shell, _User, _Dependency, _SourceRoot, _LoadPath, _Cause) ->
    "";
compile_advice({build, _}, User, Dependency, SourceRoot, #load_path{named = Named} = LoadPath,
               Cause) ->
    case {package_at(ern_namespace:module_path(Dependency), Named),
          own_advice(User, Dependency, SourceRoot, LoadPath)} of
        {none, [_ | _] = Advice} ->
            Advice;
        {none, none} when Cause =:= another_build ->
            %% report §11: the source is named, since the reader's own
            %% `ern build`, run again, mends nothing
            "; ern build of its source compiles " ++ ern_namespace:text(Dependency) ++ " again";
        {none, none} ->
            Source = source_file(Dependency, SourceRoot),
            ["; " ++ Command ++ " compiles " ++ ern_job:shown(Source)
             || ern_job:is_source(Source), Command <- build_command(LoadPath)];
        {#named_package{installation = true}, _} -> "; ern install builds it";
        {#named_package{}, _} -> "; ern build builds it"
    end.

%% Report §11.1, §11.7: `ern build` with the source root and the build root
%% that the job was given, each a word a shell reads back
%% (ern_job:command_word/1); none where one holds a character the job
%% escapes.
build_command(#load_path{root_options = Given}) ->
    Words = [{Option, ern_job:command_word(ern_job:shown(ern_job:absolute(Dir)))}
             || {Option, Dir} <- Given],
    [lists:append(["ern build" | [" " ++ Option ++ " " ++ Word || {Option, Word} <- Words]])
     || not lists:keymember(none, 2, Words)].

%% Report §11.1: the advice for `Src.Leaf`, which a module beside the
%% package's `src` names from the package's directory as its source root:
%% the name the package builds the module by, and the commands that build
%% User against it (against_package/3); none for any other module.
own_advice(User, ['Src' | [_ | _] = Own], SourceRoot,
           #load_path{built_in = {Job, _, Dir}} = LoadPath) ->
    case ern_job:absolute(SourceRoot) =:= Dir andalso is_package_module(Own, Dir, LoadPath)
        andalso against_package(Job, source_file(User, SourceRoot), Dir) of
        [_ | _] = Commands ->
            "; name it " ++ ern_namespace:text(Own) ++ ", and build with " ++ Commands;
        _ ->
            none
    end;
own_advice(_User, _Dependency, _SourceRoot, _LoadPath) ->
    none.

%% The advice for a dependency's .erc that holds another module, as the
%% job that reads it gives it (held_another/4).
held_advice({build, false}) -> source_root;
held_advice(_Reader) -> rebuild.

%% Report §11.1, §11.2: the refusal of a compiled module, Erc, whose source,
%% Source, has changed since it was compiled, and of one whose source is
%% gone, in one text in every job that refuses one.
-spec changed_since(file:filename(), file:filename(), [atom()]) -> string().
changed_since(Erc, Source, Namespace) ->
    changed_cause(Erc, Source) ++ compiles_again(Namespace).

%% Report §11.2: the refusal of the module Namespace, compiled against
%% another interface of a module it uses, or against another standard
%% library, which What names, and what mends it.
-spec against_another([atom()], string()) -> string().
against_another(Namespace, What) ->
    ern_namespace:text(Namespace) ++ " was compiled against another " ++ What
        ++ compiles_again(Namespace).

%% Report §11.1, §11.2, Appendix E.28: a compiled form compiled against
%% another standard library than this node's is refused, naming the module,
%% which a build compiles again; one that records none is the standard
%% library's own.
-spec same_stdlib([atom()], ern_interface:chunk()) -> true.
same_stdlib(Namespace, Chunk) ->
    lists:member(maps:get(stdlib, Chunk, none), [none, ern_prelude:stdlib_hash()])
        orelse ern_job:fail(against_another(Namespace, "standard library")).

%% Report §11, §11.1, §11.2: the ending that says what mends a compiled form
%% of the module Namespace that no job takes as it is, in every job.
-spec compiles_again([atom()]) -> string().
compiles_again(Namespace) ->
    "; ern build compiles " ++ ern_namespace:text(Namespace) ++ " again".

%% The cause alone, which a shell given a file writes at its start with
%% advice of its own (ern_shell:changed_at_start/1).
-spec changed_cause(file:filename(), file:filename()) -> string().
changed_cause(Erc, Source) ->
    lists:flatten([ern_job:shown(Erc), " was compiled from ", ern_job:shown(Source),
                   ", which has changed since"]).

%% Report §11, §11.1: a compiled form whose source is gone, each path in the
%% job's own escape, since a diagnostic's message, which the text ends
%% (stale_ended/3), is written as it stands.
-spec gone_since(file:filename(), file:filename()) -> string().
gone_since(Erc, Source) ->
    lists:flatten([ern_job:path_text(Erc), " was compiled from ", ern_job:path_text(Source),
                   ", which is not there"]).

%% Report §11.2: the source of the module Namespace that its compiled form,
%% Erc, records in its interface chunk, Chunk, for a job that compiles
%% nothing, `ern test` and the shell's `:load` and `:reload`: its bytes
%% where it is as it was compiled, `changed` where the chunk's hash of it
%% tells another, and `gone` where it is not there. A source that reaches
%% what is no regular file is not opened (§11.1), and is gone as a build
%% finds it gone (gone/3).
-spec recorded_source(file:filename(), [atom()], ern_interface:chunk()) ->
          {same, file:filename(), binary()} | {changed | gone, file:filename()}.
recorded_source(Erc, Namespace, #{source_path := SourcePath, source_hash := Hash}) ->
    File = recorded_path(form_root(Erc, Namespace), SourcePath),
    case ern_job:regular_bytes(File) of
        {ok, Source} ->
            case crypto:hash(sha256, Source) of
                Hash -> {same, File, Source};
                _ -> {changed, File}
            end;
        {error, _} ->
            {gone, File}
    end.

%% Report §11.1, §4.1: a module not compiled that User uses, Dependency,
%% whose source under the source root uses User again, itself or through
%% the sources between, is a cycle, which a build of one file reports as a
%% build of the directory does, and not as a module to compile first: the
%% modules of the cycle, or none. A source that cannot be read or parsed
%% uses nothing here; its build says why.
source_cycle(User, Dependency, SourceRoot, DependencyRoots) ->
    case cycle_through([Dependency], User, [], SourceRoot, DependencyRoots) of
        {cycle, Cycle} -> Cycle;
        {seen, _} -> none
    end.

cycle_through([Namespace | _] = Path, User, Seen, SourceRoot, DependencyRoots) ->
    Uses = source_uses(Namespace, SourceRoot, DependencyRoots),
    case lists:member(User, Uses) of
        true ->
            {cycle, [User | Path]};
        false ->
            lists:foldl(fun(Used, {seen, SeenAcc}) ->
                                case lists:member(Used, SeenAcc) orelse lists:member(Used, Path) of
                                    true -> {seen, SeenAcc};
                                    false -> cycle_through([Used | Path], User, [Used | SeenAcc],
                                                           SourceRoot, DependencyRoots)
                                end;
                           (_, Cycle) ->
                                Cycle
                        end, {seen, Seen}, Uses)
    end.

%% The modules the source of Namespace under the source root uses, none
%% where it has none there, it does not parse, or it is at a named
%% package's namespace, which has no source there (report §11.9).
source_uses(Namespace, SourceRoot, DependencyRoots) ->
    Path = ern_namespace:module_path(Namespace),
    File = source_file(Namespace, SourceRoot),
    {Looked, _} = looked_in(Path, SourceRoot, DependencyRoots),
    case Looked =/= none andalso ern_job:is_source(File) of
        false ->
            [];
        true ->
            try parse_module(module_of(File, SourceRoot), SourceRoot, DependencyRoots) of
                #build_module{dependencies = Dependencies} -> Dependencies
            catch
                throw:_ -> []
            end
    end.

%% Where the source of the module Namespace stands under the source root.
source_file(Namespace, SourceRoot) ->
    ern_job:absolute(filename:join(SourceRoot, ern_namespace:module_path(Namespace) ++ ".ern")).

%% Report §11.1, §4.2: the first root of the load path that holds a
%% module's compiled form, with the form's path under it, or none. A module
%% whose source the source root holds is the source root's, compiled or not,
%% and its compiled form is the build root's, the load path's first, alone;
%% a job with no source root, `none`, finds it under any of them. Report
%% §11.9: a named package's module is its build's, and no other module is;
%% one found under another root first is refused by the job that takes it
%% (looked_in/3, found_out_of_place/4).
compiled_found(Namespace, LoadPath, GivenRoot) ->
    Path = ern_namespace:module_path(Namespace),
    case lists:search(fun(Root) -> is_compiled(Root, Path, LoadPath) end,
                      form_roots(Path, LoadPath, GivenRoot)) of
        {value, Root} -> {Root, filename:join(Root, Path) ++ ".erc"};
        false -> none
    end.

%% The roots under which the compiled form of the module at the path Path
%% is looked for, as compiled_found/3 says.
form_roots(Path, LoadPath, GivenRoot) ->
    {SourceRoot, Roots} = looked_in(Path, GivenRoot, LoadPath),
    case SourceRoot =/= none
        andalso ern_job:is_source(filename:join(SourceRoot, Path ++ ".ern")) of
        true -> build_root_of(LoadPath);
        false -> Roots
    end.

%% Report §11.1: the stale compiled module of Namespace, with its root, the
%% build root; none where there is none, and for a job that passes over none.
stale_form(_Namespace, #load_path{stale_under = none}) ->
    none;
stale_form(Namespace, #load_path{roots = [BuildRoot | _],
                                 stale_under = SourceRoot} = LoadPath) ->
    Path = ern_namespace:module_path(Namespace),
    File = filename:join(BuildRoot, Path) ++ ".erc",
    case lists:member(BuildRoot, form_roots(Path, LoadPath, SourceRoot))
        andalso filelib:is_regular(File) andalso is_stale(File, BuildRoot, LoadPath) of
        true -> {BuildRoot, File};
        false -> none
    end.

%% Report §11.1: whether File, a file of the root Root, is a compiled
%% module that the job with the load path LoadPath passes over as stale
%% (gone/3), which only one of the build root is: what an option names is
%% read. One that holds the module of another path is no stale one, and is
%% refused as another module's.
is_stale(_File, _Root, #load_path{stale_under = none}) ->
    false;
is_stale(File, Root, #load_path{stale_under = SourceRoot} = LoadPath) ->
    is_build_root(Root, LoadPath) andalso is_sourceless(File, Root, SourceRoot)
        andalso is_at_its_path(File, Root).

%% Report §11.1: whether Root is the job's build root, the root it put first
%% (with_root/2), by whatever path an option names it too.
is_build_root(Root, #load_path{own = [BuildRoot | _]}) ->
    ern_job:absolute(Root) =:= BuildRoot;
is_build_root(_Root, #load_path{own = []}) ->
    false.

%% Report §11.1: whether File, a file of the root Root, is a compiled form
%% whose source is gone (gone/3), whatever path it stands at. One that does
%% not read as this compiler's records nothing, one whose records are not of
%% their kind among them (read_erc/1), and is none.
is_sourceless(File, Root, SourceRoot) ->
    case read_erc(File) of
        {ok, Chunk} -> gone(Chunk, Root, SourceRoot) =/= false;
        {error, _} -> false
    end.

%% Whether File, a file of the root Root, holds the module its path names.
is_at_its_path(File, Root) ->
    case read_erc(File) of
        {ok, #{interface := #interface{namespace = Namespace}}} ->
            filename:join(Root, ern_namespace:module_path(Namespace)) ++ ".erc" =:= File;
        {error, _} ->
            false
    end.

%% The build root, the load path's first root, where it provides a module
%% that is no named package's: none where it is a named package's build.
build_root_of(#load_path{roots = [BuildRoot | _], named = Named}) ->
    [BuildRoot || not is_build(BuildRoot, Named)];
build_root_of(#load_path{roots = []}) ->
    [].

%% The first root of Roots that holds a file at the path Relative, with the
%% file's path under it; none.
first_holding(Relative, Roots) ->
    case [{Dir, Candidate} || Dir <- Roots, Candidate <- [filename:join(Dir, Relative)],
                              filelib:is_regular(Candidate)] of
        [First | _] -> First;
        [] -> none
    end.

%% Report §11.1, §4.1: the modules a module outside the build uses, as its
%% compiled form records them, the form found as dependency_interface/6
%% finds it; none for a module whose form no root holds, does not read,
%% holds another module, was written by another build of `ern`
%% (is_this_build/1) or stands outside its named package's build (report
%% §11.9), which the build refuses where a module of its own uses it. A
%% build's order reads each such module here, first and once, so Say says it
%% here (report §11.1, --verbose), and says none it refuses.
recorded_uses(Namespace, DependencyRoots, SourceRoot, Say) ->
    case compiled_found(Namespace, DependencyRoots, SourceRoot) of
        {Dir, Erc} ->
            case found_out_of_place(Dir, Erc, Namespace, DependencyRoots) =:= none
                andalso read_erc(Erc) of
                {ok, #{interface := #interface{namespace = Namespace},
                       deps := DependencyHashes} = Chunk} ->
                    case is_this_build(Chunk) of
                        true ->
                            Say(["read ", ern_namespace:text(Namespace), " from ",
                                 ern_job:shown_in_place(Erc)]),
                            [Dependency || {Dependency, _} <- DependencyHashes];
                        false ->
                            []
                    end;
                _ ->
                    []
            end;
        none ->
            []
    end.

%% Report §11.1: a .erc under the build root, Dir, is stale when the source
%% it records, from Dir, lies under the source root and is not there; the
%% source is returned, and false for a .erc that is not.
gone(#{source_path := Recorded}, Dir, SourceRoot) ->
    Source = recorded_path(Dir, Recorded),
    case ern_job:relative(Source, SourceRoot) =/= outside andalso not ern_job:is_source(Source) of
        true -> Source;
        false -> false
    end;
gone(_, _, _) ->
    false.

%% Report §11.1: the source a build's dependency's .erc under the root Dir
%% was compiled from, where it lies under the source root and has changed
%% since, as the .erc's hash of it tells; false for any other, and for a
%% .erc another job reads (dependency_interface/6).
changed(#{source_path := Recorded, source_hash := Hash}, Dir, SourceRoot, {build, _}) ->
    Source = recorded_path(Dir, Recorded),
    case ern_job:relative(Source, SourceRoot) =/= outside andalso ern_job:source_read(Source) of
        {ok, Bytes} ->
            case crypto:hash(sha256, Bytes) of
                Hash -> false;
                _ -> Source
            end;
        _ ->
            false
    end;
changed(_, _, _, _) ->
    false.

%% Report §11.1, §11.2, §11.9: the load path past the roots a job puts
%% first: the directories the options add, in the order the options are
%% given, a `--load-path`'s and the `ebin` of each application under a
%% `--libs-dir`; after them the root package's own `ebin`, where the job
%% runs code (§11.9), which the options carry as `{root_ebin, Dir}`, and
%% the directories of the named packages of the root package the job read,
%% `{named_package, Package}`, each that an option adds too standing at the
%% option's place alone; and last the build of each library of the
%% toolchain's own (Appendix G), so that a program names none of them. A
%% named package's build provides its package's namespaces alone,
%% whichever place it stands at.
%%
%% The roots that a `--load-path` puts there and that no `--libs-dir`, the
%% root package's `ebin`, a named package or a library puts there too are
%% kept apart, since a refusal names leaving that option out
%% (found_out_of_place/4).
%%
%% An application that an option and a named package both hold is refused
%% (one_holder/3).
%%
%% Where the root package the job read is a project's, the options carry
%% `{versions_installed, Function}`, kept, since a refusal of a module found
%% nowhere says what the installation's package holds that the project does
%% not name (installed_ending/2). The `--source-root` and the `--build-root`
%% are kept as given, since a refusal writes a command with them
%% (build_command/1).
-spec load_path([term()]) -> load_path().
load_path(Options) ->
    Added = [{Key, Dir} || {Key, _} = Option <- Options, Dir <- added(Option)],
    AddedRoots = [Dir || {_, Dir} <- Added],
    Named = [Package || {named_package, Package} <- Options],
    RootEbin = proplists:get_value(root_ebin, Options, none),
    one_holder(Added, Named, RootEbin),
    Packaged = [RootEbin || RootEbin =/= none]
        ++ [Root || #named_package{roots = PackageRoots} <- Named, Root <- PackageRoots],
    Libraries = ern_tree:libraries(),
    Roots = AddedRoots ++ [Root || Root <- Packaged, not lists:member(Root, AddedRoots)]
        ++ Libraries,
    Others = [Dir || {libs_dir, Dir} <- Added] ++ Packaged ++ Libraries,
    #load_path{roots = Roots, named = Named,
               given_alone = [Dir || {load_path, Dir} <- Added, not lists:member(Dir, Others)],
               root_ebin = RootEbin,
               versions_installed = proplists:get_value(versions_installed, Options, none),
               root_options = [{Option, Dir}
                               || {Key, Option} <- [{source_root, "--source-root"},
                                                    {build_root, "--build-root"}],
                                  Dir <- [proplists:get_value(Key, Options)], Dir =/= undefined]}.

%% Report §11.9: an application that an option's directory, one of Added,
%% and a named package both hold is refused, where the host would load the
%% option's and say nothing: the first of them by the options' order, which
%% is Added's. A named package holds the application of its name where the
%% job put its `ebin` on the load path, which `ern build` and `ern doc` do
%% not. The package's own `ebin` that an option names too is one directory
%% of the load path, and the root package's own, RootEbin, holds no
%% application that a named package holds (gives_up_application/1). The
%% refusal ends in the way out, where one option alone adds the directory.
one_holder(Added, Named, RootEbin) ->
    case [{Option, Name, Installed, PackageEbin}
          || {_, Ebin} = Option <- Added, filename:basename(Ebin) =:= "ebin", Ebin =/= RootEbin,
             #named_package{name = Name, roots = Roots, installation = Installed} <- Named,
             Name =:= host_application(Ebin),
             PackageEbin <- Roots, filename:basename(PackageEbin) =:= "ebin",
             PackageEbin =/= Ebin] of
        [] ->
            ok;
        [{{_, Ebin} = Option, Name, Installed, PackageEbin} | _] ->
            Whose = case Installed of
                        true -> " and the installed package ";
                        false -> " and the named package "
                    end,
            WayOut = case [Dir || {_, Dir} <- Added, Dir =:= Ebin] of
                         [_] -> without_option(Option, Name);
                         _ -> ""
                     end,
            ern_job:fail([option_directory(Option), Whose,
                          ern_job:shown(filename:dirname(PackageEbin)),
                          " both hold the application ", Name, ", and the host loads one",
                          WayOut])
    end.

%% Report §11.9: what takes the application Name's directory off the load
%% path, where the option alone adds it, its directory a word of a command
%% (report §11.7). A `--libs-dir` may hold other applications the program
%% uses, so it has the second way too.
without_option({libs_dir, Ebin}, Name) ->
    ern_job:command_clause("; leave out --libs-dir ",
                           ern_job:shown(filename:dirname(filename:dirname(Ebin))),
                           ", or take " ++ Name ++ " out of it");
without_option({load_path, Ebin}, _Name) ->
    ern_job:command_clause("; leave out --load-path ", ern_job:shown(Ebin), "").

%% Report §11.9, §11.5: the directory of an application as the refusal
%% names it with the option that adds it.
option_directory({libs_dir, Ebin}) ->
    [ern_job:shown(filename:dirname(Ebin)), ", under --libs-dir,"];
option_directory({load_path, Ebin}) ->
    [ern_job:shown(Ebin), ", which --load-path names,"].

%% The load path of the directories Roots, in their order, which names no
%% package.
-spec load_path_of([file:filename()]) -> load_path().
load_path_of(Roots) ->
    #load_path{roots = Roots}.

%% Appendix E.28, report §11.2: the load path of the run in progress, put
%% as the job's program is loaded (ern_cli), where Code.load finds the
%% modules a module it loads uses.
-spec set_load_path(load_path()) -> ok.
set_load_path(LoadPath) ->
    persistent_term:put({?MODULE, load_path}, LoadPath).

%% Appendix E.28, report §11.2, §11.9: the load path of the run in
%% progress, its roots in order, the standard library aside, which every
%% run holds, and its named packages; none where no run of `ern` gave one,
%% as in a test that runs a program itself.
-spec load_path() -> load_path().
load_path() ->
    persistent_term:get({?MODULE, load_path}, load_path_of([])).

%% Report §11.1, §11.2: the load path with the root Root first, a build's
%% build root or a loaded module's root; a named package's build provides
%% no other namespace there either (§11.9, looked_in/3). A `--load-path`
%% that gives Root too no longer puts it there alone (found_out_of_place/4).
%% Root is one of the job's own, whose modules no refusal of a module that
%% hides a library's names (dependents/5).
-spec with_root(file:filename(), load_path()) -> load_path().
with_root(Root, #load_path{roots = Roots, given_alone = Alone, own = Own} = LoadPath) ->
    Absolute = ern_job:absolute(Root),
    LoadPath#load_path{roots = [Root | Roots],
                       given_alone = [Dir || Dir <- Alone, Dir =/= Absolute],
                       own = [Absolute | Own]}.

%% Report §11.2: the load path's directories in order.
-spec directories(load_path()) -> [file:filename()].
directories(#load_path{roots = Roots}) ->
    Roots.

%% Report §11.9: the build of each named package of the load path, with the
%% package's name: the one root that provides the package's namespaces.
-spec package_builds(load_path()) -> [{file:filename(), string()}].
package_builds(#load_path{named = Named}) ->
    [{Build, Name} || #named_package{name = Name, build = Build} <- Named].

%% Report §11.2, §11.9: whether a root of the load path gives up the
%% application of its name: one not named `ebin` to any `ebin` of the load
%% path, and the root package's own `ebin` to a named package's. The host is
%% given such a root in a form that names no application
%% (ern_code:without_application/1), and only there, since code:which/1
%% then answers a path that holds a `.`, from which a module that goes two
%% directories up to find its `priv` lands one too deep. The applications
%% the `ebin` roots hold are gathered once for the load path, so that its
%% roots are asked in time that grows with their count.
-spec gives_up_application(load_path()) -> fun((file:filename()) -> boolean()).
gives_up_application(#load_path{roots = Roots, root_ebin = RootEbin, named = Named}) ->
    Held = ebin_applications(Roots),
    NamedHeld = ebin_applications([Other || #named_package{roots = NamedRoots} <- Named,
                                            Other <- NamedRoots]),
    fun(Root) when Root =:= RootEbin ->
            sets:is_element(host_application(Root), NamedHeld);
       (Root) ->
            filename:basename(Root) =/= "ebin"
                andalso sets:is_element(host_application(Root), Held)
    end.

%% The applications Roots named `ebin` have.
ebin_applications(Roots) ->
    sets:from_list([host_application(Ebin) || Ebin <- Roots, filename:basename(Ebin) =:= "ebin"],
                   [{version, 2}]).

%% The application the host names by a directory of its code path.
host_application(Dir) ->
    application_name(case filename:basename(Dir) of
                         "ebin" -> filename:basename(filename:dirname(Dir));
                         Name -> Name
                     end).

%% Report §11.1, §11.2, §11.9, §4.2: where the module at the path Path,
%% `epx/window`, is looked for: the source root SourceRoot, or none, and the
%% roots of the load path in their order; a named package's module with no
%% source root, under every other root of the load path in its order and
%% then under that package's build, so that a compiled module found
%% elsewhere is found first, which the job refuses (found_out_of_place/4),
%% and any other module under the source root and the roots that are no
%% named package's build, wherever the build stands. Of each name this
%% asks whether its first segment is a named package's, and of each root
%% whether it is a named package's build, and neither question reads a
%% file; a load path that names no package asks neither.
-spec looked_in(string(), file:filename() | none, load_path()) ->
          {file:filename() | none, [file:filename()]}.
looked_in(_Path, SourceRoot, #load_path{roots = Roots, named = []}) ->
    {SourceRoot, Roots};
looked_in(Path, SourceRoot, #load_path{roots = Roots, named = Named}) ->
    case package_at(Path, Named) of
        none -> {SourceRoot, [Root || Root <- Roots, not is_build(Root, Named)]};
        #named_package{build = Build} -> {none, [Root || Root <- Roots, Root =/= Build] ++ [Build]}
    end.

%% Whether the root Root is a named package's build.
is_build(Root, Named) ->
    lists:keymember(Root, #named_package.build, Named).

%% Report §8.7, §11.9: each compiled module of the load path with its
%% root, in the load path's order, under the root that provides it: a
%% named package's build its package's namespaces alone, and any other root
%% every namespace but the named packages'; and a module at a named
%% package's namespace under any root, which a node's start finds as a
%% lookup does (looked_in/3) and refuses where it stands outside the
%% package's build (found_out_of_place/4). A node's start reads them so.
%%
%% Report §11.2: a `.erc` whose path from its root is no namespace's, such
%% as `old-tries/hello.erc`, is none of them, since no name finds it, and
%% is left out before anything reads it.
-spec compiled_on(load_path()) -> [{file:filename(), file:filename()}].
compiled_on(#load_path{roots = Roots, named = Named}) ->
    [{Root, File} || Root <- Roots, File <- ern_job:compiled_under(Root),
                     Path <- [filename:rootname(ern_job:relative(File, Root))],
                     is_namespace_path(Path), is_provided(Root, Path, Named)].

%% Report §4.2, §11.1: whether a path from a root, without its extension,
%% is a namespace's, each of its components of the path shape.
is_namespace_path(Path) ->
    lists:all(fun ern_namespace:is_component/1, filename:split(Path)).

is_provided(_Root, _Path, []) ->
    true;
is_provided(Root, Path, Named) ->
    package_at(Path, Named) =/= none orelse not is_build(Root, Named).

added({load_path, Dir}) -> [ern_job:absolute(Dir)];
added({libs_dir, Dir}) -> application_ebins(Dir);
added(_) -> [].

%% Report §11.2: each directory under Dir that holds `ebin` is an
%% application's, its `ebin` taken in the order of the directories' names;
%% two of one application's name are refused, where the host would take
%% the highest version (code_server's choose/3) and say nothing, and so is
%% a Dir under which none holds `ebin`, which would add nothing.
application_ebins(Dir) ->
    Names = case file:list_dir_all(Dir) of
                {ok, Found} -> lists:sort(Found);
                {error, Error} -> ern_job:refused(Dir, Error)
            end,
    Applications = [Name || Name <- Names, filelib:is_dir(filename:join([Dir, Name, "ebin"]))],
    Applications =/= [] orelse no_application(Dir),
    %% report §11: a name the host could not decode is refused, as a
    %% module's is (ern_job:sources/1)
    case [Name || Name <- Applications, is_binary(Name)] of
        [] -> ok;
        [Undecoded | _] ->
            ern_job:fail("a name that is not UTF-8: "
                         ++ ern_job:bytes_text(filename:join(Dir, Undecoded)))
    end,
    one_of_each_name(Dir, Applications),
    [ern_job:absolute(filename:join([Dir, Application, "ebin"])) || Application <- Applications].

%% Report §11.2: a `--libs-dir` under which no directory holds `ebin` is
%% refused, and where it holds `ebin` itself, an application's own
%% directory, with what to write after it, the directory above it written
%% as §11.7 writes a path into a command; the root has none above it.
-spec no_application(file:filename()) -> no_return().
no_application(Dir) ->
    Absolute = ern_job:absolute(Dir),
    Parent = filename:dirname(Absolute),
    Advice = case filelib:is_dir(filename:join(Dir, "ebin")) andalso Parent =/= Absolute of
                 true ->
                     ern_job:command_clause("; --libs-dir takes the directory that holds the"
                                            " application: --libs-dir ", ern_job:shown(Parent),
                                            "");
                 false ->
                     ""
             end,
    ern_job:fail(["no directory under ", Dir, " holds ebin, which --libs-dir names", Advice]).

%% Report §11.2: two directories of one application's name are refused,
%% naming every directory of that name, in the order of their names.
one_of_each_name(Dir, Applications) ->
    Add = fun(Application, Acc) ->
                  maps:update_with(application_name(Application),
                                   fun(Directories) -> [Application | Directories] end,
                                   [Application], Acc)
          end,
    ByName = lists:foldl(Add, #{}, Applications),
    case lists:sort([{Name, lists:sort(Directories)}
                     || Name := Directories <- ByName, length(Directories) > 1]) of
        [] ->
            ok;
        [{Name, Directories} | _] ->
            ern_job:fail([Dir, " holds more than one directory of the application ", Name, ", ",
                          lists:join(", ", lists:droplast(Directories)), " and ",
                          lists:last(Directories), ", which --libs-dir names"])
    end.

%% Report §11.2: an application's name, from its directory's, up to its
%% first `-`, as the host names it (code_server's discard_after_hyphen/1):
%% `foo-1.0` and `foo-bar` both hold `foo`.
application_name(Directory) ->
    hd(string:split(Directory, "-")).

%% Report §11.1: whether a module's compiled form is current, and its
%% interface where it is, by its interface chunk, Form, or none where the
%% module has no form this build of `ern` wrote whose code the host will load
%% (kept_or_held/3): current when the source and its path from the build
%% root, and the build of the compiler, which Against holds with the
%% standard library's hash, are those the form was built from, and it was
%% compiled against the dependencies' interfaces and the standard library
%% as they are.
current(#{interface := Interface, source_hash := SourceHash, source_path := SourcePath,
          compiler := CompilerBuild} = Form,
        {SourceHash, SourcePath}, DependencyHashes,
        #{stdlib := StdlibHash, compiler := CompilerBuild}, DependencyInterfaces) ->
    case is_compiled_against(Form, DependencyHashes, DependencyInterfaces, StdlibHash) of
        true -> {true, Interface};
        false -> false
    end;
current(_, _, _, _, _) ->
    false.

%% Report §11.1, §11.2: whether a compiled module, as its interface chunk
%% records it, was compiled against these interfaces of the modules it
%% uses, whose hashes DependencyHashes holds in order, and against this
%% standard library. Beside the hashes of the interfaces, the hash of each
%% other module's definition its forms reference is compared with the hash
%% that module's interface now holds, so that a change confined to a
%% dependency's bodies counts for a dependent whose forms name what
%% changed, and for no other.
-spec is_compiled_against(ern_interface:chunk(), [{[atom()], binary()}], [#interface{}],
                          binary() | none) -> boolean().
is_compiled_against(#{deps := RecordedHashes, references := References, stdlib := StdlibHash},
                    DependencyHashes, DependencyInterfaces, StdlibHash) ->
    Identities = lists:foldl(fun(Interface, Acc) ->
                                     maps:merge(Acc, ern_interface:identities(Interface))
                             end, #{}, DependencyInterfaces),
    lists:sort(RecordedHashes) =:= DependencyHashes
        andalso lists:all(fun({QualifiedName, Hash}) ->
                              maps:get(QualifiedName, Identities, undefined) =:= Hash
                          end, References);
is_compiled_against(_, _, _, _) ->
    false.

%% Report §11.1: the modules whose code shapes a .erc: those that compile,
%% and every module of the toolchain they call, which a test holds them to.
-spec compiler_modules() -> [module()].
compiler_modules() ->
    [ern_ast, ern_bitspec, ern_bound, ern_canonical, ern_char, ern_chunk, ern_compile,
     ern_descriptor, ern_diagnostic, ern_docs, ern_emitter, ern_exhaust, ern_format,
     ern_interface, ern_job, ern_lexer, ern_literal, ern_namespace, ern_parser, ern_prelude,
     ern_pretty, ern_private_dir, ern_resolve, ern_scope, ern_tree, ern_typecheck, ern_types,
     ern_build].

%% Report §11.1, §11.2: the build of ern, its version and a hash of the
%% modules that compile, so that a compiler changed under one version is
%% another; a .erc records the one that wrote it, which the build and the
%% shell's `:load` compare, and which `ern run`, `ern test` and Code.load
%% refuse where it is another (ern_cli, ern_code_load).
%%
%% It is found once, at the job's start (ern_cli:start/0), and kept for
%% the host's life, since no job replaces the compiler's files while a host
%% runs, and their digest, some milliseconds, would cost a Code.load more
%% than the load does (E.28); a persistent term is set at a launch and
%% never lazily, so that what a session counts of them holds.
-spec compiler_build() -> binary().
compiler_build() ->
    case persistent_term:get({?MODULE, compiler_build}, none) of
        none ->
            Hash = erlang:md5(term_to_binary([code_md5(ErlangModule)
                                              || ErlangModule <- compiler_modules()])),
            Build = <<(list_to_binary(?VERSION))/binary, $+,
                      (binary:encode_hex(Hash, lowercase))/binary>>,
            persistent_term:put({?MODULE, compiler_build}, Build),
            Build;
        Build ->
            Build
    end.

%% Report §11.2: the cause of a refusal of a compiled form another build of
%% `ern` wrote, naming the build it records, Recorded, in every job that
%% refuses one: its version and this build's where the two differ,
%% `compiled by ern 0.14.0, and this is ern 0.14.1`, its version alone
%% where they agree, the code having changed, and neither where it records
%% none of the form compiler_build/0 writes, or one whose version is not
%% three numbers (build_version/1). Both versions are the ones the builds
%% record, which the build compares.
compiled_by(Recorded) ->
    Running = build_version(compiler_build()),
    case build_version(Recorded) of
        none -> "compiled by another build of ern";
        Running -> "compiled by another build of ern " ++ Running;
        Version -> "compiled by ern " ++ Version ++ ", and this is ern " ++ Running
    end.

%% Report §11.2: the refusal of a compiled form another build of `ern`
%% wrote, the file named as Named, naming the build it records, Recorded
%% (compiled_by/1), and what mends it, in every job that refuses one and in
%% the shell's `:load`, in the same words.
-spec another_build(file:filename(), term()) -> string().
another_build(Named, Recorded) ->
    Named ++ ": " ++ compiled_by(Recorded) ++ "; ern build compiles it again".

%% Report §11.2, §11.1, Appendix E.28: a compiled form another build of
%% `ern` wrote, another version or the same version's code changed, is
%% refused, naming the file, since `ern build` compiles it again (current/5)
%% and what takes it here cannot.
-spec same_build(file:filename(), ern_interface:chunk()) -> true.
same_build(File, Chunk) ->
    Recorded = maps:get(compiler, Chunk, none),
    Recorded =:= compiler_build()
        orelse ern_job:fail(another_build(ern_job:shown(File), Recorded)).

%% Report §11.2: the refusal of a compiled form whose interface chunk does
%% not read, named as Named: another build's, naming the build it records,
%% where it holds a chunk, of another format, of another shape or whose
%% records are not of their kinds (interface_chunk/1,
%% ern_interface:recorded_build/1), and no compiled module where it holds
%% none (no_module/2).
-spec unread_form(file:filename(), binary(), given | used) -> string().
unread_form(Named, Beam, How) ->
    case ern_interface:recorded_build(Beam) of
        {ok, Recorded} -> another_build(Named, Recorded);
        error -> no_module(Named, How)
    end.

%% Report §11, §11.2: the refusal of a file that is no compiled module, the
%% one the job was given or one it uses.
-spec no_module(file:filename(), given | used) -> string().
no_module(Named, given) -> Named ++ " is not a compiled module";
no_module(Named, used) -> Named ++ ": not a compiled module".

%% Report §11.1, §11.2: the version of a build of `ern`, what stands before
%% the last `+` of its text, the digest of its code after it; none where
%% the text holds no `+`, or what stands before it is not three numbers as
%% a version is written (is_version/1), so that a refusal names no text a
%% form was crafted to hold.
build_version(Build) when is_binary(Build) ->
    case binary:matches(Build, <<"+">>) of
        [] ->
            none;
        Pluses ->
            Version = binary:part(Build, 0, element(1, lists:last(Pluses))),
            case is_version(Version) of
                true -> binary_to_list(Version);
                false -> none
            end
    end;
build_version(_) ->
    none.

%% Report §11.9, §11.7: a version, a package's and a release's: three
%% numbers joined by `.`, none written with a leading zero. The one test,
%% which the root package's reader, `ern install` and the build's record of
%% its own version (build_version/1) hold a version to.
-spec is_version(binary()) -> boolean().
is_version(Text) ->
    case binary:split(Text, <<".">>, [global]) of
        [_, _, _] = Numbers -> lists:all(fun is_numeral/1, Numbers);
        _ -> false
    end.

is_numeral(<<"0">>) -> true;
is_numeral(<<First, Rest/binary>>) when First >= $1, First =< $9 ->
    lists:all(fun(Digit) -> Digit >= $0 andalso Digit =< $9 end, binary_to_list(Rest));
is_numeral(_) -> false.

%% A module's code as the host digests it: as loaded, which is the code
%% that compiles, where the host has loaded the module; else as its file
%% holds it, which is what the host will load, so that a build that finds
%% every module current loads none of the compiler's code it does not run.
%% A file replaced between the digest and the load leaves the older code's
%% digest recorded, and a build in the next host compiles the module again.
code_md5(ErlangModule) ->
    case erlang:module_loaded(ErlangModule) of
        true ->
            ErlangModule:module_info(md5);
        false ->
            {ok, {ErlangModule, Md5}} = beam_lib:md5(code:which(ErlangModule)),
            Md5
    end.

%% The interface chunk of a compiled form's file, or why it does not read,
%% in words, and whether that is the build that wrote it, which the form
%% records, `another_build`, or another cause, `unreadable`.
-type read_form() :: {ok, ern_interface:chunk()}
                   | {error, {another_build | unreadable, string()}}.

%% Report §11.1: a compiled form's file read, or as the build at work read
%% it before (reading_once/1).
-spec read_erc(file:filename()) -> read_form().
read_erc(Erc) ->
    case get(?READ) of
        #{Erc := Read} ->
            Read;
        _ ->
            {_, Read} = form_read(Erc),
            Read
    end.

%% The same, read now, beside the file's bytes, none where it is not read.
-spec form_read(file:filename()) -> {binary() | none, read_form()}.
form_read(Erc) ->
    {Bytes, Read} = case ern_job:regular_bytes(Erc) of
                        {ok, Beam} ->
                            {Beam, case interface_chunk(Beam) of
                                       {error, Error} -> {error, unread_cause(Beam, Error)};
                                       Chunk -> Chunk
                                   end};
                        {error, Error} ->
                            {none, {error, {unreadable, ern_job:reason(Error)}}}
                    end,
    Before = get(?READ),
    Before =:= undefined orelse put(?READ, Before#{Erc => Read}),
    {Bytes, Read}.

%% Report §11.1: Work, a build's or that of the helps of a module's refusals
%% (checked/5), during which each compiled form is read once, however many
%% names are looked up in it (read_erc/1), and what a help reads is read once
%% (read_once/2); what was read goes with it. The shell runs an input's helps
%% as one such work.
-spec reading_once(fun(() -> Result)) -> Result.
reading_once(Work) ->
    case get(?READ) of
        undefined ->
            put(?READ, #{}),
            try
                Work()
            after
                erase(?READ)
            end;
        _ ->
            Work()
    end.

%% What Read answers, asked of it once during a work of reading_once/1 for
%% all that ask under Key.
read_once(Key, Read) ->
    case get(?READ) of
        #{Key := Answer} ->
            Answer;
        undefined ->
            Read();
        _ ->
            Answer = Read(),
            put(?READ, (get(?READ))#{Key => Answer}),
            Answer
    end.

%% A compiled form the build at work wrote or removed, which is read again
%% where it is asked for.
read_anew(Erc) ->
    case get(?READ) of
        undefined -> ok;
        Read -> put(?READ, maps:remove(Erc, Read)), ok
    end.

%% Report §11, §11.2: the interface chunk of a compiled form as every job
%% reads it, the build, `ern doc`, a run, a test and the shell's `:load`
%% (ern_cli, ern_shell): one whose records are not of the kinds a build
%% writes does not read, as one of another format does not, since it is
%% another build's, and a job takes it as it takes such a form.
-spec interface_chunk(binary()) -> {ok, ern_interface:chunk()} | {error, string()}.
interface_chunk(Beam) ->
    case ern_interface:read(Beam) of
        {ok, Chunk} = Read ->
            case is_of_kind(Chunk) of
                true -> Read;
                false -> {error, "compiled by another build of ern"}
            end;
        {error, _} = Unread ->
            Unread
    end.

%% Report §11: whether what a compiled form records, which a job reads, is
%% of the kinds a build of `ern` writes: its source's path, a text; that
%% source's hash, bytes; the modules it uses, each a namespace and a hash;
%% the definitions of theirs its forms reference, each a qualified name
%% and a hash; and its `use`s' targets, each a namespace. One whose records
%% are not, or that lacks one, is a form no job can read, another build's,
%% since a .erc may come from anywhere; so is one whose interface is not
%% (ern_interface:read/1).
is_of_kind(#{source_path := SourcePath, source_hash := SourceHash, deps := Dependencies,
             references := References, targets := Targets}) ->
    is_text(SourcePath) andalso is_binary(SourceHash) andalso is_named_hashes(Dependencies)
        andalso is_named_hashes(References) andalso are_names(Targets);
is_of_kind(_) ->
    false.

is_text(Text) ->
    is_binary(Text) andalso is_list(unicode:characters_to_list(Text)).

%% A list of pairs, each a name in segments and a hash.
is_named_hashes([{Name, Hash} | Rest]) ->
    ern_namespace:is_name(Name) andalso is_binary(Hash) andalso is_named_hashes(Rest);
is_named_hashes(Rest) ->
    Rest =:= [].

are_names([Name | Rest]) -> ern_namespace:is_name(Name) andalso are_names(Rest);
are_names(Rest) -> Rest =:= [].

%% Report §11.2: why a compiled form's interface chunk does not read, a
%% chunk of another format or of another shape naming the build it records
%% (compiled_by/1), and a file without one in the reader's Error.
unread_cause(Bytes, Error) ->
    case ern_interface:recorded_build(Bytes) of
        {ok, Recorded} -> {another_build, compiled_by(Recorded)};
        error -> {unreadable, Error}
    end.

%% Report §11.1: remove, under the mirror of the compiled subtree, every
%% .erc whose source is gone, one that holds the module of another path
%% among them (is_sourceless/3), each said by Say, with the flag or without,
%% and each directory of the subtree the removals leave empty. Own are the
%% files of the modules the build compiled, whose sources it has read.
sweep(Dir, SourceRoot, BuildRoot, Own, Say) ->
    Mirror = ern_job:absolute(filename:join(BuildRoot, ern_job:relative(Dir, SourceRoot))),
    IsOwn = maps:from_keys(Own, true),
    lists:foreach(fun(Erc) ->
                      form_removed(Erc, Say),
                      remove_emptied(filename:dirname(Erc), Mirror, BuildRoot)
                  end, [Erc || Erc <- ern_job:outputs(Mirror, ".erc"), not is_map_key(Erc, IsOwn),
                               is_sourceless(Erc, BuildRoot, SourceRoot)]).

%% Report §11.4: remove every document `ern doc` wrote in the mirror of the
%% documented subtree, Dir, under DocRoot whose module is not among Kept,
%% with --man or without, each said by Say, with --verbose or without, and
%% each directory the removals leave empty. A doc root holds the documents
%% of one source root, so a document of another's module goes too. A
%% document names its module in its title and stands at the module's place;
%% a file that does not is no document of `ern doc`'s, and is kept.
%%
%% No manual page is removed: `man3` is a directory many writers share, the
%% standard library's pages and another project's among them, and a page
%% records its source from the directory the run stood in, which tells no
%% project's page from another's (the log's No Run Removes a Page).
-spec sweep_documents(file:filename(), file:filename(), file:filename(), [[atom()]],
                      fun((iodata()) -> ok)) -> ok.
sweep_documents(Dir, SourceRoot, DocRoot, Kept, Say) ->
    Mirror = ern_job:absolute(filename:join(DocRoot, ern_job:relative(Dir, SourceRoot))),
    Names = [[atom_to_list(Segment) || Segment <- Namespace] || Namespace <- Kept],
    lists:foreach(fun(Document) ->
                      ok = ern_job:delete(Document),
                      Say(["removed ", ern_job:shown(Document)]),
                      remove_emptied(filename:dirname(Document), Mirror, DocRoot)
                  end, [Document || Document <- ern_job:outputs(Mirror, ".md"),
                                    {ok, Segments} <- [document_of(Document, DocRoot)],
                                    not lists:member(Segments, Names)]).

%% The segments of the module a document documents, by its title, where
%% the document stands at that module's place in the mirror of the source,
%% `net/http.md`. A title is no module's name until the place agrees, so it
%% is read as text.
document_of(Document, DocRoot) ->
    Title = case binary:split(ern_job:read(Document), <<"\n">>, [global]) of
                [<<"# Ernest module ", NamespaceText/binary>> | _] -> title(NamespaceText);
                _ -> none
            end,
    case Title of
        none -> none;
        _ ->
            Segments = string:split(Title, ".", all),
            case ern_job:relative(Document, DocRoot) =:= ern_namespace:path(Segments) ++ ".md" of
                true -> {ok, Segments};
                false -> none
            end
    end.

title(Text) ->
    case unicode:characters_to_list(Text) of
        Title when is_list(Title) -> Title;
        _ -> none
    end.

%% A directory the sweep emptied, and each above it that it empties in turn,
%% up to the top of the swept subtree and never the root, Root; del_dir
%% removes a directory only when it is empty.
remove_emptied(Dir, Mirror, Root) ->
    case Dir =/= Root andalso ern_job:relative(Dir, Mirror) =/= outside andalso file:del_dir(Dir) of
        ok -> remove_emptied(filename:dirname(Dir), Mirror, Root);
        _ -> ok
    end.

%% Report §11.2: a source of the shell's load compiled in memory, as `ern
%% build` would compile it but writing nothing, since `:load` and
%% `:reload` write nothing: Module as the load found it
%% (source_module/4), with the modules it uses and the bytes it was read
%% as, which are parsed again and compiled, and whose digest its compiled
%% form records, the file not read again.
%%
%% SourceRoot is the source root and LoadPath the load path, the roots a
%% dependency outside the source root is found under by its namespace, in
%% order (§11.1). A dependency the
%% session has loaded is compiled against as Interfaces holds it, since it
%% has no `.erc` or one older than it. Units names the unit of each
%% namespace whose unit is not its module's Erlang name, the module's own
%% among them, where a reload brought a version as a unit of its own
%% (§11.2). Its spawn sites name its declarations under SiteNamespace, a
%% reload's version's, `Counter$2` (§11.2), or under the module's own
%% namespace where it is `own`. A refusal is a sentence, and diagnostics
%% come with the file they are in.
-spec compile_source(#build_module{}, file:filename(), load_path(),
                     #{[atom()] => #interface{}}, #{[atom()] => atom()}, own | [atom()]) ->
          {ok, [atom()], binary(), binary()} | {refused, string()}
          | {error, file:filename(), [ern_diagnostic:diagnostic()]}.
compile_source(#build_module{namespace = Namespace, file = File, relative = Relative,
                             dependencies = Dependencies, source = Bytes} = Module,
               SourceRoot, LoadPath, Interfaces, Units, SiteNamespace) ->
    try
        %% report §11.1: the module parsed again, from the bytes its hash
        %% is of, and resolved anew, as a build's turn parses it
        #build_module{targets = Targets} = Parsed =
            resolved_source(Module, ern_parser:parse_string(Bytes)),
        DependencyInterfaces = dependency_interfaces(Namespace, Dependencies, Interfaces,
                                                     LoadPath, SourceRoot, shell),
        {DependencyHashes, UsedInterfaces} = compiled_against(DependencyInterfaces),
        Hash = crypto:hash(sha256, Bytes),
        case checked(Parsed, UsedInterfaces, SourceRoot, LoadPath) of
            {ok, Typed, Interface, Env} ->
                %% the dependencies are recorded as `ern build` records them, so
                %% the shell loads them before the module, and the `use`s'
                %% targets, by which a reload finds one gone (report §11.2,
                %% §11.1)
                Build = compiled_from(Relative, Hash, DependencyHashes, Targets),
                Sites = case SiteNamespace of
                            own -> #{};
                            _ -> #{site_namespace => SiteNamespace}
                        end,
                {ok, _, Beam} = ern_compile:compile(Namespace, Typed, Interface, Env,
                                                    maps:merge(Build#{units => Units}, Sites)),
                {ok, Namespace, Beam, Hash};
            {error, Diagnostics} ->
                {error, File, Diagnostics}
        end
    catch
        throw:{cli_error, Message} -> {refused, Message};
        %% a source that does not lex or parse is refused as one that does
        %% not check is, its diagnostics given back and not raised
        throw:{errors, FailedFile, ParseDiagnostics} -> {error, FailedFile, ParseDiagnostics}
    end.

%%
%% Paths
%%

%% The path from the directory Base to Path, a `..` for each segment of Base
%% the two do not share, as the ErnI chunk records it; `.` where the two
%% are one, which no build writes, its build root being the file.
path_from(Base, Path) ->
    unicode:characters_to_binary(unshared(filename:split(ern_job:absolute(Base)),
                                          filename:split(ern_job:absolute(Path)))).

unshared([], []) -> ".";
unshared([Segment | Base], [Segment | Path]) -> unshared(Base, Path);
unshared(Base, Path) -> filename:join([".." || _ <- Base] ++ Path).
