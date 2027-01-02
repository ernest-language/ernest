%% A module of a build (report §11.1): its namespace, its file, the path
%% from the source root, its declarations and the namespaces it depends on.
%% Report §4.2: once parsed, its declarations are those its names resolved
%% in (ern_resolve), beside its `use`s' targets, which its `.erc` records,
%% and which its compiled form is current with while each names a namespace
%% (report §11.1). A directory's module holds its targets and its
%% dependencies alone until its turn, which parses it again for the rest
%% (ern_build:parse_all/4). Report §11.2: a source of the shell's load
%% carries the bytes it was read as, which the load compiles without reading
%% the file again, none for any other (ern_build:source_module/4).
-record(build_module, {namespace, file, relative, declarations, dependencies = [], targets = [],
                       source = none}).

%% A named package as a job's load path holds it (report §11.9): its name,
%% `epx`, which is its namespace's path, the version its `VERSION` writes,
%% `-dev` with it, or its entry's where that holds none of its form, its
%% build and its `src`, absolute, the directories it puts on the load path,
%% those of its build and its `ebin` that are there, its build alone under
%% `ern build`, which makes it, the manifest that names it, which a refusal
%% names, and whether that manifest is the installation's package's, whose
%% refusals name the way out of it (ern_build:packages_namespace/3,
%% installed_ending/2).
%%
%% Under `ern build`, beside them: the named packages its own manifest
%% names, `uses`, by their names, whose builds its build's load path holds;
%% and the namespaces of its modules that the job's build of it failed or
%% left uncompiled, `failed`, which a module that uses one is not compiled
%% for (ern_build:compile/4), and of those the ones it left uncompiled,
%% `left_uncompiled`, which the line of such a module names so (§11.1); and,
%% where its own manifest's `ernest` names a release of an earlier major
%% than the running `ern`'s, the line the job says where a module of it does
%% not compile, `written_earlier`, and none otherwise.
-record(named_package, {name, version, build, src, roots = [], manifest, installation = false,
                        uses = [], failed = [], left_uncompiled = [], written_earlier = none}).

%% An entry of a manifest of its form (report §11.9): its name, its
%% version, and its `url` and its `sha256` where it has them, none where it
%% has not. `ern unpack` unpacks by them, and a refusal repeats a named
%% package's (ern_package, ern_unpack).
-record(package_entry, {name :: string(), version :: string(), url :: binary() | none,
                        sha256 :: binary() | none}).

%% A job's load path (report §11.1, §11.2, §11.9): its directories in
%% order, `roots`, which a node's start takes whole, the named packages,
%% `named`, in the manifest's order, each of whose namespaces is found
%% under its build alone, which provides no other,
%% the roots that a `--load-path` alone puts there, `given_alone`, which
%% a refusal of a module found out of its place names leaving out
%% (ern_build:found_out_of_place/4), and the root package's own `ebin`,
%% `root_ebin`, or none, whose application a named package's may be
%% (ern_build:gives_up_application/1), and the roots the job puts first,
%% `own`, a build's build root, a loaded module's root and a session's
%% source root (ern_build:with_root/2), whose modules are the program's own
%% and none that §11.1's test of a module that hides a library's names
%% (ern_build:dependents/5); and, where the root package the job read is a
%% project's, `versions_installed`, the function that gives the versions
%% at which the installation's package holds its packages, by their names,
%% or none, with which a module found nowhere is refused naming a package
%% the installation holds and the project neither names nor is
%% (ern_cli:versions_beside/1, ern_build:installed_ending/2), none
%% for any other job; and the source root of a build or of `ern doc`,
%% `stale_under`, to which a compiled module of its build root that is stale
%% is no module (ern_build:is_stale/3), or none; and `built_in`, the name of
%% a job that compiles sources, whether it was given a file or a directory,
%% and the directory of the project it read as its root package, `{Job,
%% file | directory, Dir}`, by which a refusal of one of that package's own
%% modules names the commands that build against it
%% (ern_build:against_package/3), or none; and `root_given`, false for a
%% build or an `ern doc` given no `--source-root`, whose refusal of a module
%% found nowhere may name one (ern_build:source_root_hinted/4), and true for
%% any other job; and `root_options`, the `--source-root` and the
%% `--build-root` the job was given, `{Option, Dir}` each, which the command
%% a refusal writes has too (ern_build:build_command/1). ern_build makes
%% and reads it (load_path/1, looked_in/3); no other module looks inside it.
-record(load_path, {roots = [], named = [], given_alone = [], root_ebin = none, own = [],
                    versions_installed = none, stale_under = none, built_in = none,
                    root_given = true, root_options = []}).

%% What the helps of a name, or of a `use`'s target, that names nothing read
%% of the job that refuses it (report §4.2, §11.5, ern_build:unknown_hinted/3):
%% the namespace of the module it is written in, `namespace`, `[]` at the
%% prompt; the `use`s it is read under, `uses`, by their last segments, and
%% the targets of them all, `targets`, a refused `use`'s among them; and
%% functions that answer the file the job took for a module at the root,
%% `took`; whether a segment names a namespace at the root, `at_root`; the
%% first segments a name may begin with there, `beginnings`; the modules
%% whose namespaces end in the segments given and have more, `ending_in`;
%% and what a module exports, `exports` (ern_build:exports/3).
-record(lookup, {namespace = [], uses = #{}, targets = [], took, at_root, beginnings, ending_in,
                 exports}).

%% A compiled module a job takes (report §11.1, §11.2): its namespace, its
%% file and the modules its compiled form records that it depends on, which
%% §11.1's test of a module that hides a library's reads where the module
%% stands under a root of the load path that is none of the job's own,
%% named by its build where that is a library's or a named package's
%% (ern_build:dependents/5), and a cycle's line reads
%% (ern_build:module_cycle/3).
-record(taken_form, {namespace, file, uses = []}).

%% The entry point a program is run from (report §8.1): the unit, the
%% function of it that holds the entry point, named by its number (report
%% §11.1), and the site its process is spawned at.
-record(entry_point, {erlang_module, function, site}).

%% What the runner loaded before the shell started (report §11.2): the load
%% path, the source root a module's source is found under, the interfaces
%% of the loaded modules each with its source's hash, the namespaces of
%% those found under the file's own root, the program's, and not a
%% library's, the #entry_point{} to spawn beside the prompt or none, the
%% startup file of the configuration directory `--config-dir` names, or
%% none, and the listed peer `--attach` names, or none.
-record(loaded, {load_path = #load_path{}, source_root = ".", interfaces = [], program = [],
                 entry = none, config_startup = none, attach = none}).

%% A doc example as `ern test` runs it (report §11.2, ern_examples): its
%% case, `{'Case', Name, Run}`, as a test's is, its run answering `'Passed'`,
%% `{'Failed', Text}`, for one that only compiles `'Compiled'`, or for one
%% refused as its last line promises `'Refused'`; the units its program
%% initializes, the top first (§8.5); and what writes a trace of its fault
%% with its frames named as its case is (Appendix E.21).
-record(example, {test_case, initialized = [], frames}).

%% A module's doc examples as the job runs them (report §11.2,
%% ern_examples:cases/6): those that run, each a #example{}, the count of
%% those `--case` passed over, and the units their compiling loaded.
-record(examples, {picked = [], passed_over = 0, units = []}).
