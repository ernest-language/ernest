%% The installation and the release archive, each made by make, and the
%% toolchain run where they put it (docs/design/install.md). Run from
%% this directory by its Makefile, never beside ern_manual_tests: make
%% writes the manual pages under ../build/stdlib, which those tests write
%% too. The helpers that run a command are ern_helpers'.
-module(ern_install_tests).

-include_lib("eunit/include/eunit.hrl").

%% The paths install.sh installs every tracked file of, as its `documents`
%% names them, a directory with a slash after it.
-define(DOCUMENTS, ["report/", "guide/", "tour/", "examples/", "editors/emacs/README.md"]).

%% A file of examples/ the repository does not track, which install/0
%% writes before the installation and removes after it, whatever its end.
-define(UNTRACKED, "../examples/ern_install_tests_untracked.txt").

%% docs/design/install.md: the installation and the archive, each made by
%% make, one after the other, since two makes at once would each write the
%% built trees. Each make here
%% builds before it installs, and a test that runs beside other areas runs
%% at their load, so no time is known before the first part has run: the
%% first part is timed, and each part after it is given that time for each
%% make it runs and once more for the rest of its work, since none of its
%% makes does more than the first part's, which builds, stages and
%% installs, and none of the parts runs more of the toolchain than the
%% first part runs. Written after the test took 190 to 350 s
%% under the full run's load against its one limit of 300 s.
installation_test_() ->
    {setup, fun timed_install/0, fun(_) -> ok end, fun parts/1}.

%% The first part, install/0, and its time in milliseconds.
timed_install() ->
    Started = erlang:monotonic_time(millisecond),
    Base = install(),
    {Base, erlang:monotonic_time(millisecond) - Started}.

%% The parts after the first, in order, each bounded by the makes it runs:
%% the archive's own make install, which compiles its two C sources and
%% installs, is counted as a make.
parts({Base, Ms}) ->
    Bound = fun(Makes) -> ceil((Makes + 1) * Ms / 1000) end,
    {inorder, [{timeout, Bound(1), {"staged under a DESTDIR", fun() -> staged(Base) end}},
               {timeout, Bound(2), {"a bin/ern of a person's own", fun() -> own(Base) end}},
               {timeout, Bound(1), {"a prefix that cannot be written",
                                    fun() -> closed(Base) end}},
               {timeout, Bound(2), {"the packages kept by a new installation",
                                    fun() -> kept(Base) end}},
               {timeout, Bound(2), {"the release archive", fun release/0}}]}.

%% docs/design/install.md: make install writes the tree under a
%% prefix, bin/ern a relative link to its launcher; the prefix moved to
%% another place runs there, `ern`, the shell, a program that runs another
%% through the helper, and `ern doc --man`, and `man` finds ern(1), a
%% module's page and a library's through the path alone. make uninstall
%% removes what was installed and leaves a page of the user's, and refuses
%% where nothing is installed. No installed module carries the host's debug
%% information. Written with the code.
%%
%% The checks of the installed documents were not written with the code:
%% the README is the release's, every link of a document names a file
%% installed beside it, and the guide's link to an example leads into the
%% repository on main. A regression test, written after the README was
%% found installed with its image and seven of its links naming nothing,
%% and the guide with fourteen; it does not follow a link into the
%% repository.
%%
%% That the directories of the installation's own go with it is a
%% regression test too, written after the report's directory
%% was found left behind, and the documents' with it; and so is that no
%% module compiled from an application's tests is installed, written after
%% the runtime's test helper `ern_waits` was found shipped; and so is that
%% no source of the standard library is installed, written when the log's
%% *The Layout Completed* stopped installing it.
%%
%% Another regression test is that every `.md` under report/, guide/ and
%% tour/ is installed where it stands, and nothing else of the checkout's
%% documents but the README's, ACKNOWLEDGMENTS.md and CHANGES.md, and that
%% the link check reads each document at its depth from its own directory,
%% the deployment guide's among them: written after guide/deployment.md
%% was found not installed, and the check found reading the top directory
%% alone since the report and the guide moved below it. A document two
%% directories down, which the checkout does not hold, is not covered.
%%
%% Another is that the installed standard library is one file for each of
%% its modules, its `.erc`, and the shell's build one for each of the
%% shell's: written when the copies of each under its Erlang
%% name, which the host's loader read from the code path, went, and `ern`
%% came to load each module from its `.erc`; it does not cover a library's
%% build under build/libs.
%%
%% Another is that every file the repository tracks under examples/, and
%% editors/emacs/README.md, is installed where it stands and no file it
%% does not track, one written for the test among them; that each link of
%% the guide's to either stays the one the guide writes and names a file
%% installed, as no link to them into the repository remains; and that the
%% installed examples build with the installed `ern` and its libraries:
%% written after the code that installs them, when the guide
%% was found linking seven programs and the note that turns the Emacs mode
%% on that no installation held. The examples are built as one directory,
%% not each as its doc block builds it, and none is run here; nor is a
%% checkout staged by another user than its owner, root among them, or a
%% tree git does not hold.
%%
%% Answers the directory the parts after it work in.
install() ->
    Version = version(),
    Base = filename:absname("build/install"),
    ok = ern_helpers:del(Base),
    ok = filelib:ensure_path(Base ++ "/work"),
    ok = filelib:ensure_path(Base ++ "/home"),
    ok = file:write_file(?UNTRACKED, <<>>),
    try ern_helpers:succeed("make -s -C .. install PREFIX=" ++ Base ++ "/a")
    after ok = file:delete(?UNTRACKED)
    end,
    ?assertEqual({ok, "../lib/ernest/bin/ern"}, file:read_link(Base ++ "/a/bin/ern")),
    ?assertEqual([], debug_information(Base ++ "/a")),
    ?assertEqual([], forms_missing(Base ++ "/a")),
    ?assertEqual([], unread(Base ++ "/a")),
    Code = filelib:wildcard("**", Base ++ "/a/lib/ernest"),
    [?assert(lists:member(File, Code))
     || File <- ["build/toolchain/cli/ebin/ern_cli.beam", "build/shared/ebin/ern_tree.beam",
                 "build/nodes/ebin/ern_node.beam", "build/runtime/ebin/ern_rt.beam",
                 "build/runtime/priv/ern_exec", "build/runtime/priv/ern_fs_open.so",
                 "build/shell/ebin/ern_shell.beam", "build/libs/json/ern_json.beam"]],
    ?assertEqual([], under_a_test_directory(Code)),
    ?assertNot(filelib:is_dir(Base ++ "/a/lib/ernest/src")),
    ?assertEqual(compiled("../src/stdlib"), installed(Base ++ "/a/lib/ernest/build/stdlib")),
    ?assertEqual(["ebin/ern_download.beam", "ebin/ern_installation.beam", "ebin/ern_shell.beam",
                  "ebin/ern_unpack.beam" | compiled("../src/shell")],
                 installed(Base ++ "/a/lib/ernest/build/shell")),
    Documents = Base ++ "/a/share/doc/ernest/",
    {ok, Installed} = file:read_file(Documents ++ "README.md"),
    ?assertMatch({_, _}, binary:match(Installed, <<"</picture>\n\n# Ernest ", Version/binary,
                                                    "\n">>)),
    ?assertEqual(lists:sort(["ACKNOWLEDGMENTS.md", "CHANGES.md", "README.md"
                             | [File || File <- tracked(), filename:extension(File) =:= ".md"]]),
                 lists:sort(filelib:wildcard("**/*.md", Documents))),
    ?assertEqual(tracked(), [File || File <- installed(Documents),
                                     lists:any(fun(Path) -> lists:prefix(Path, File) end,
                                               ?DOCUMENTS)]),
    ?assertNot(filelib:is_file(Documents ++ "examples/" ++ filename:basename(?UNTRACKED))),
    ?assertEqual([], dead_links(Documents)),
    kept_links(Documents),
    ?assert(links_to(Documents ++ "guide/language.md", "/blob/main/docs/module_doc_template.md")),
    ok = file:rename(Base ++ "/a", Base ++ "/b"),
    Ern = Base ++ "/b/bin/ern",
    Examples = Base ++ "/b/share/doc/ernest/examples",
    _ = ern_helpers:succeed(Ern ++ " build --build-root " ++ Base ++ "/work/examples .",
                                      [{cd, Examples}]),
    ?assertEqual(compiled(Examples), installed(Base ++ "/work/examples")),
    %% report §12.5: an installation of the repository's build is no release,
    %% which its version text marks
    ?assertEqual({0, <<"ern ", Version/binary, "-dev\n">>}, in_work(Base, Ern ++ " --version")),
    ok = file:write_file(Base ++ "/work/hi.ern", runs_echo()),
    _ = ern_helpers:succeed(Ern ++ " build hi.ern", [{cd, Base ++ "/work"}]),
    ?assertEqual({0, <<"hi\n">>}, in_work(Base, Ern ++ " run hi.erc")),
    ok = file:write_file(Base ++ "/work/shim.ern", calls_a_shim()),
    _ = ern_helpers:succeed(Ern ++ " build shim.ern", [{cd, Base ++ "/work"}]),
    ?assertEqual({0, <<"1\n">>}, in_work(Base, Ern ++ " run shim.erc")),
    {0, ShellOutput} = in_work(Base, "printf '1 + 1\\n' | HOME=" ++ Base ++ "/home " ++ Ern
                                     ++ " shell"),
    ?assertMatch({_, _}, binary:match(ShellOutput, <<"> 2 : Int\n">>)),
    ?assertMatch(<<".\\\" Generated by ern ", _/binary>>,
                 ern_helpers:succeed(Ern ++ " doc --man hi.ern",
                                               [{cd, Base ++ "/work"}])),
    case os:find_executable("man") of
        false ->
            io:format(user, "  man not installed; the installed pages were not looked up.~n", []);
        _ ->
            ManPath = Base ++ "/b/share/man/",
            ?assertEqual({0, iolist_to_binary([ManPath, "man1/ern.1\n", ManPath,
                                               "man3/Ernest.List.3ern\n", ManPath,
                                               "man3/Ernest.Markdown.3ern\n"])},
                         ern_helpers:sh("env -u MANPATH PATH=" ++ Base
                                                  ++ "/b/bin:/usr/bin:/bin "
                                                  "man -w ern Ernest.List Ernest.Markdown"))
    end,
    ok = file:write_file(Base ++ "/b/share/man/man3/Mine.3", <<"mine\n">>),
    _ = ern_helpers:succeed("make -s -C .. uninstall PREFIX=" ++ Base ++ "/b"),
    ?assertEqual([Base ++ "/b/share/man/man3/Mine.3"],
                 [File || File <- filelib:wildcard(Base ++ "/b/**/*"), not filelib:is_dir(File)]),
    %% the directories of the installation's own go with it
    ?assertNot(filelib:is_dir(Base ++ "/b/share/doc/ernest")),
    ?assertMatch({2, _},
                 ern_helpers:sh("make -s -C .. uninstall PREFIX=" ++ Base ++ "/b")),
    Base.

%% docs/design/install.md: a DESTDIR stages the same tree, which
%% runs where it is staged, and make uninstall with it removes every file.
%% Written with the code. make install runs under a CDPATH that holds a
%% directory with a `bin` and a `tools` of its own as under none, a
%% regression test: the launcher's `cd` entered it, and nothing was
%% installed.
staged(Base) ->
    Version = version(),
    Stage = Base ++ "/stage",
    [ok = filelib:ensure_path(Base ++ "/decoy/" ++ Part) || Part <- ["bin", "tools"]],
    _ = ern_helpers:succeed("env CDPATH=" ++ Base ++ "/decoy make -s -C .. install"
                                      " DESTDIR=" ++ Stage ++ " PREFIX=/opt/ernest"),
    ?assertEqual({0, <<"ern ", Version/binary, "-dev\n">>},
                 in_work(Base, Stage ++ "/opt/ernest/bin/ern --version")),
    _ = ern_helpers:succeed("make -s -C .. uninstall DESTDIR=" ++ Stage
                                      ++ " PREFIX=/opt/ernest"),
    ?assertEqual([],
                 [File || File <- filelib:wildcard(Stage ++ "/**/*"), not filelib:is_dir(File)]).

%% docs/design/install.md: a `bin/ern` that is no longer the
%% installation's link is a person's own: install refuses it before it
%% touches the installation there, and uninstall leaves it, a regression
%% test of both, which removed it.
own(Base) ->
    Own = Base ++ "/c",
    _ = ern_helpers:succeed("make -s -C .. install PREFIX=" ++ Own),
    ok = file:delete(Own ++ "/bin/ern"),
    ok = file:write_file(Own ++ "/bin/ern", <<"mine\n">>),
    {2, NotOurs} = ern_helpers:sh("make -s -C .. install PREFIX=" ++ Own),
    ?assertMatch({_, _}, binary:match(NotOurs, <<"bin/ern is there already and is not Ernest's">>)),
    ?assert(filelib:is_regular(Own ++ "/lib/ernest/installed")),
    _ = ern_helpers:succeed("make -s -C .. uninstall PREFIX=" ++ Own),
    ?assertEqual({ok, <<"mine\n">>}, file:read_file(Own ++ "/bin/ern")),
    ?assertNot(filelib:is_dir(Own ++ "/lib/ernest")).

%% docs/design/install.md: a prefix that cannot be written is
%% refused with nothing written. Written with the code.
closed(Base) ->
    case ern_helpers:sh("id -u") of
        {0, <<"0\n">>} ->
            io:format(user, "  run as root; a prefix that cannot be written was not tried.~n", []);
        _ ->
            ok = file:make_dir(Base ++ "/closed"),
            ok = file:change_mode(Base ++ "/closed", 8#555),
            {2, Refused} = ern_helpers:sh("make -s -C .. install PREFIX=" ++ Base
                                                    ++ "/closed/x"),
            ?assertMatch({_, _}, binary:match(Refused, <<"cannot be written">>)),
            ?assertEqual({ok, []}, file:list_dir(Base ++ "/closed")),
            ok = file:change_mode(Base ++ "/closed", 8#755)
    end.

%% docs/design/install.md, report §11.9: make install over an installation
%% keeps the installation's package, the package's directory, its source
%% and its entry in the manifest, and removes its build alone, naming the
%% package on a line of standard output, which an install with no package
%% writes none of; a program outside any project over the package is then
%% refused with the way out, and builds and runs once `ern install` with
%% no argument has built it and named it; make uninstall takes the package
%% with the tree, and its manual page, which make install kept, and leaves
%% a page of the user's whose name begins as the package's namespace does
%% (report §11.9). Written with the code.
kept(Base) ->
    Prefix = Base ++ "/k",
    Work = Base ++ "/k-work",
    Make = fun(Job) ->
               ern_helpers:succeed("make -s -C .. " ++ Job ++ " PREFIX=" ++ Prefix
                                             ++ " 2>" ++ Base ++ "/k-make.err")
           end,
    ?assertEqual([], [Line || Line <- lines(Make("install")), lists:prefix("kept:", Line)]),
    Leaf = Work ++ "/leaf",
    ok = filelib:ensure_path(Leaf ++ "/src"),
    ok = file:write_file(Leaf ++ "/package.conf",
                         ["{\"ernest\": \"", version(), "\", \"packages\": []}\n"]),
    ok = file:write_file(Leaf ++ "/VERSION", <<"1.0.0\n">>),
    ok = file:write_file(Leaf ++ "/src/leaf.ern", <<"export fn one() : Int =\n    1\n">>),
    ok = file:write_file(Work ++ "/main.ern", <<"export fn main() : Unit =\n"
                                                "    Io.println(Int.toString(Leaf.one()))\n">>),
    Ern = Prefix ++ "/bin/ern",
    InWork = fun(Command) -> ern_helpers:sh(Ern ++ " " ++ Command, [{cd, Work}]) end,
    ?assertEqual({0, <<>>}, InWork("install leaf")),
    Package = Prefix ++ "/lib/ernest/build/package",
    ?assert(filelib:is_regular(Package ++ "/lib/leaf/build/leaf.erc")),
    {ok, Manifest} = file:read_file(Package ++ "/package.conf"),
    ?assertMatch({_, _}, binary:match(Manifest, <<"\"name\": \"leaf\"">>)),
    ?assert(lists:member("kept: leaf 1.0.0; ern install builds them", lines(Make("install")))),
    ?assertEqual({ok, Manifest}, file:read_file(Package ++ "/package.conf")),
    ?assert(filelib:is_regular(Package ++ "/lib/leaf/src/leaf.ern")),
    ?assert(filelib:is_regular(Package ++ "/lib/leaf/VERSION")),
    ?assertNot(filelib:is_dir(Package ++ "/lib/leaf/build")),
    {1, Refused} = InWork("build main.ern"),
    ?assertEqual("main.ern:2:29: [unknown-module] no module Leaf under the source root or on the"
                 " load path; leaf 1.0.0 is installed and not built; ern install builds it",
                 hd(lines(Refused))),
    ?assertEqual({0, <<"ern install: leaf 1.0.0 is installed\n">>}, InWork("install")),
    ?assertEqual({0, <<>>}, InWork("build main.ern")),
    ?assertEqual({0, <<"1\n">>}, InWork("run main.erc")),
    Man3 = Prefix ++ "/share/man/man3",
    ?assert(filelib:is_regular(Man3 ++ "/Ernest.Leaf.3ern")),
    ok = file:write_file(Man3 ++ "/Ernest.Leafy.3ern", <<"mine\n">>),
    _ = Make("uninstall"),
    ?assertNot(filelib:is_dir(Prefix ++ "/lib/ernest")),
    ?assertEqual([Man3 ++ "/Ernest.Leafy.3ern"],
                 [File || File <- filelib:wildcard(Prefix ++ "/**/*"), not filelib:is_dir(File)]).

%% tools/install.sh, docs/design/install.md: install over an installation
%% names each package it keeps by its name and its VERSION's first line,
%% and by its name alone where it has none, and removes each one's build
%% alone. The script is run over a staged tree of its own making, which
%% builds nothing. Written after the code
kept_without_version_test() ->
    ern_helpers:tmp("ern_install_kept_",
                    fun(Base) ->
                        {Install, Root} = staged_install(Base),
                        ?assertEqual({0, <<>>}, Install()),
                        Package = Root ++ "/lib/ernest/build/package",
                        packaged(Package, "leaf", <<"1.0.0\n">>),
                        packaged(Package, "tree", none),
                        ?assertEqual({0, <<"kept: leaf 1.0.0, tree; ern install builds them\n">>},
                                     Install()),
                        ?assertEqual([Package ++ "/lib/leaf/VERSION",
                                      Package ++ "/lib/leaf/src/leaf.ern",
                                      Package ++ "/lib/tree/src/tree.ern",
                                      Package ++ "/package.conf"],
                                     lists:sort([File || File <- filelib:wildcard(Package
                                                                                  ++ "/**/*"),
                                                         not filelib:is_dir(File)]))
                    end).

%% tools/install.sh: install where the tree of an installation was removed
%% by hand and its link and a page were not writes the installation whole,
%% and refuses a `bin/ern` that is no link of its own. The script is run
%% over a staged tree of its own making, which builds nothing. A regression
%% test: `ln` failed on the link, with the tree half installed
link_left_behind_test() ->
    ern_helpers:tmp("ern_install_link_",
                    fun(Base) ->
                        {Install, Root} = staged_install(Base),
                        ?assertEqual({0, <<>>}, Install()),
                        Files = lists:sort(filelib:wildcard(Root ++ "/**/*")),
                        ok = file:del_dir_r(Root ++ "/lib/ernest"),
                        ?assertEqual({0, <<>>}, Install()),
                        ?assertEqual(Files, lists:sort(filelib:wildcard(Root ++ "/**/*"))),
                        ?assertEqual({ok, "../lib/ernest/bin/ern"},
                                     file:read_link(Root ++ "/bin/ern")),
                        ok = file:del_dir_r(Root ++ "/lib/ernest"),
                        ok = file:delete(Root ++ "/bin/ern"),
                        ok = file:make_symlink("../lib/other/ern", Root ++ "/bin/ern"),
                        ?assertEqual({1, iolist_to_binary(["make install: ", Root,
                                                           "/bin/ern is there already and is not"
                                                           " Ernest's\n"])},
                                     Install()),
                        ?assertEqual({ok, "../lib/other/ern"},
                                     file:read_link(Root ++ "/bin/ern")),
                        ?assertNot(filelib:is_file(Root ++ "/lib/ernest"))
                    end).

%% docs/design/install.md: the checkout's make and the archive's each stop,
%% before they compile the library in C, with a line that names `erl` where
%% the PATH holds none, and one that names Debian's package where its
%% Erlang/OTP has no header. The `erl` without one is a script that names a
%% root that is not there. The host prints a warning before all else where it
%% finds no libsctp, as on a Debian whose packages came without those they
%% recommend, so the headers are where the last line says: a regression test,
%% with a script that prints the warning and a compiler that prints its words
library_not_built_test_() ->
    [{atom_to_list(Kind), {timeout, 60, fun() -> library_not_built(Kind) end}}
     || Kind <- [checkout, archive]].

library_not_built(Kind) ->
    ern_helpers:tmp("ern_install_make_", fun(Dir) ->
        Bin = Dir ++ "/bin",
        ok = filelib:ensure_path(Bin),
        [ok = file:make_symlink(os:find_executable(Name), Bin ++ "/" ++ Name)
         || Name <- ["cat", "dirname", "mkdir", "sed", "sh", "uname"]],
        Library = Dir ++ "/ern_fs_open.so",
        Command = "env -u MAKEFLAGS -u MAKELEVEL PATH=" ++ Bin ++ " " ++ os:find_executable("make")
                      ++ " -s FS_OPEN=" ++ Library ++ " " ++ Library,
        Make = fun() ->
                   {2, Printed} = ern_helpers:sh(Command, [{cd, made_in(Kind, Dir)}]),
                   hd(lines(Printed))
               end,
        ?assertEqual("make: erl, of Erlang/OTP 29, is not on the path", Make()),
        _ = ern_helpers:write(Dir, "bin/erl", "#!/bin/sh\necho /none/usr/include\n"),
        ok = file:change_mode(Bin ++ "/erl", 8#755),
        ?assertEqual("make: this Erlang/OTP has no erl_nif.h, which Debian and Ubuntu keep in the"
                     " package erlang-dev",
                     Make()),
        Headers = Dir ++ "/usr/include",
        ok = filelib:ensure_path(Headers),
        _ = ern_helpers:write(Dir, "usr/include/erl_nif.h", ""),
        _ = ern_helpers:write(Dir, "bin/erl",
                              "#!/bin/sh\necho '=ESOCK WARNING MSG===='\n"
                              "echo '[UNIX-ESSIO] Failed open sctp dynamic library: libsctp.so.1'\n"
                              "echo " ++ Headers ++ "\n"),
        {0, Compiled} = ern_helpers:sh(Command ++ " CC=echo", [{cd, made_in(Kind, Dir)}]),
        ?assertNotEqual(nomatch, string:find(Compiled, " -isystem " ++ Headers ++ " "))
    end).

%% Where the make of the checkout or of the archive runs, the archive's
%% directory made in Dir of its Makefile and the library's source.
made_in(checkout, _) ->
    "..";
made_in(archive, Dir) ->
    {ok, _} = file:copy("../release/Makefile", Dir ++ "/Makefile"),
    {ok, _} = file:copy("../src/runtime/c_src/ern_fs_open.c", Dir ++ "/ern_fs_open.c"),
    Dir.

%% report §11: the archive's `make` leaves a library in C that does not
%% load as it stands, and `make -B`, which `ern` then names, builds it. A
%% regression test: `ern` named `make` alone
library_built_again_test_() ->
    {timeout, 60, fun library_built_again/0}.

library_built_again() ->
    ern_helpers:tmp("ern_install_again_", fun(Dir) ->
        Archive = made_in(archive, Dir),
        %% written after its source, or make would build it for its age
        Library = ern_helpers:write(Dir, "ern_fs_open.so", "no library"),
        Make = fun(Options) ->
                   _ = ern_helpers:succeed("env -u MAKEFLAGS -u MAKELEVEL make -s " ++ Options
                                           ++ "FS_OPEN=" ++ Library ++ " " ++ Library,
                                           [{cd, Archive}]),
                   {ok, Built} = file:read_file(Library),
                   Built =:= <<"no library">>
               end,
        ?assertEqual({true, false}, {Make(""), Make("-B ")})
    end).

%% tools/install.sh: install over an installation whose package's directory
%% cannot be written, so that its build could not be removed, is refused,
%% and nothing is changed (the script's first comment). The script is run
%% over a staged tree of its own making, which builds nothing. Written after
%% the code
unwritable_package_test() ->
    case ern_helpers:sh("id -u") of
        {0, <<"0\n">>} ->
            io:format(user, "  run as root; a package that cannot be written was not tried.~n",
                      []);
        _ ->
            ern_helpers:tmp("ern_install_closed_",
                            fun(Base) -> unwritable_package(Base) end)
    end.

unwritable_package(Base) ->
    {Install, Root} = staged_install(Base),
    ?assertEqual({0, <<>>}, Install()),
    Leaf = Root ++ "/lib/ernest/build/package/lib/leaf",
    packaged(Root ++ "/lib/ernest/build/package", "leaf", <<"1.0.0\n">>),
    Before = lists:sort(filelib:wildcard(Root ++ "/**/*")),
    ok = file:change_mode(Leaf, 8#555),
    try
        ?assertEqual({1, iolist_to_binary(["make install: ", Leaf, " cannot be written; run make"
                                           " install as a user who can write there, or give"
                                           " another PREFIX\n"])},
                     Install()),
        ?assertEqual(Before, lists:sort(filelib:wildcard(Root ++ "/**/*")))
    after
        file:change_mode(Leaf, 8#755)
    end.

%% tools/install.sh, docs/design/install.md: every directory an
%% installation makes is open to every user to read and its files are
%% readable, under the mask 077 too. The script is run over a staged tree
%% of its own making, which builds nothing. A regression test:
%% the directories were made under the caller's mask, and a closed one
%% hid the installation from every other user.
masked_install_test() ->
    ern_helpers:tmp("ern_install_masked_", fun masked_install/1).

masked_install(Base) ->
    {_, Root} = staged_install(Base),
    Stage = Base ++ "/stage",
    ok = filelib:ensure_path(Stage ++ "/share/doc/ernest"),
    ok = file:write_file(Stage ++ "/share/doc/ernest/README.md", <<"# Ernest\n">>),
    ok = file:write_file(Stage ++ "/lib/ernest/installed",
                         <<"bin/ern\nshare/doc/ernest/README.md\nshare/doc/ernest/\n">>),
    ?assertEqual({0, <<>>},
                 ern_helpers:sh("sh -c 'umask 077 && sh ../tools/install.sh install "
                                          ++ Stage ++ " \"\" " ++ Root ++ "'")),
    Mode = fun(Path) ->
               {ok, Info} = file:read_file_info(Root ++ "/" ++ Path),
               element(8, Info) band 8#777
           end,
    ?assertEqual([{Dir, 8#755} || Dir <- ["bin", "lib", "lib/ernest", "share", "share/doc",
                                          "share/doc/ernest"]],
                 [{Dir, Mode(Dir)} || Dir <- ["bin", "lib", "lib/ernest", "share", "share/doc",
                                              "share/doc/ernest"]]),
    ?assertEqual(8#644, Mode("share/doc/ernest/README.md")).

%% A tree staged under Base as install.sh's install takes one, its helper
%% and its library in C empty files and its launcher a script that does nothing, `installed`
%% listing bin/ern alone; and a run of the script's install of it under the
%% prefix Base/root, with that prefix.
staged_install(Base) ->
    Tree = Base ++ "/stage/lib/ernest",
    ok = filelib:ensure_path(Tree ++ "/build/runtime/priv"),
    ok = filelib:ensure_path(Tree ++ "/bin"),
    ok = file:write_file(Tree ++ "/build/runtime/priv/ern_exec", <<>>),
    ok = file:change_mode(Tree ++ "/build/runtime/priv/ern_exec", 8#755),
    ok = file:write_file(Tree ++ "/build/runtime/priv/ern_fs_open.so", <<>>),
    ok = file:write_file(Tree ++ "/bin/ern", <<"#!/bin/sh\n">>),
    ok = file:change_mode(Tree ++ "/bin/ern", 8#755),
    ok = file:write_file(Tree ++ "/installed", <<"bin/ern\n">>),
    Root = Base ++ "/root",
    {fun() ->
         ern_helpers:sh("sh ../tools/install.sh install " ++ Base ++ "/stage '' " ++ Root)
     end,
     Root}.

%% A package Name in the installation's Package, as `ern install` leaves
%% it: its source, its build and its manifest's entry, and its VERSION
%% where Version is not none.
packaged(Package, Name, Version) ->
    Dir = Package ++ "/lib/" ++ Name,
    ok = filelib:ensure_path(Dir ++ "/src"),
    ok = filelib:ensure_path(Dir ++ "/build"),
    ok = file:write_file(Dir ++ "/src/" ++ Name ++ ".ern", <<"export fn one() : Int =\n    1\n">>),
    ok = file:write_file(Dir ++ "/build/" ++ Name ++ ".erc", <<>>),
    ok = file:write_file(Package ++ "/package.conf", <<"{\"packages\": []}\n">>),
    case Version of
        none -> ok;
        _ -> ok = file:write_file(Dir ++ "/VERSION", Version)
    end.

%% docs/design/install.md's *What git tracks*: a tracked link, and a
%% tracked name with a space, a `;` or a line feed, are each refused by
%% tools/tracked.sh over the index and over a revision, and by each of its
%% callers, install.sh's stage and release, version.sh, the Makefile's
%% `format`, an Emacs test and `site`, with the script's line; nothing is
%% staged, archived or exported, VERSION stands as it was, no recipe's
%% command runs, and no part of a name runs as one. Once the entry has
%% left the index, the index passes and the revision is still refused, so
%% that `site` reads its TAG.
%%
%% Each is run over a checkout of the test's own making (checkout/1). A
%% regression test of the script and of each caller. `make install` and
%% `make release` are not run whole, which build the toolchain first; that
%% install runs the stage is installation_test_'s, and neither is run as
%% root over another user's checkout.
tracked_refused_test_() ->
    [{Kind, {timeout, 60, fun() -> refused(Entry) end}}
     || {Kind, Entry} <- [{"a link", link}, {"a space", space}, {"a semicolon", semicolon},
                          {"a line feed", line_feed}]].

refused(Entry) ->
    ern_helpers:tmp("ern_install_refused_",
                    fun(Base) ->
                        Root = checkout(Base),
                        {Path, Fault} = refused_entry(Entry, Base, Root),
                        Git = fun(Command) -> git(Root, Command) end,
                        _ = Git("add -A"),
                        _ = Git("commit -q -m entry"),
                        built(Root),
                        Line = fun(Holder) -> ["tracked.sh: ", Holder, " ", Fault, "\n"] end,
                        Tracked = iolist_to_binary(Line("git tracks")),
                        AtHead = iolist_to_binary(Line("HEAD holds")),
                        ?assertEqual({1, Tracked}, in(Root, "sh tools/tracked.sh")),
                        ?assertEqual({1, Tracked}, in(Root, "sh tools/install.sh stage stage")),
                        ?assertEqual({1, Tracked},
                                     in(Root, "sh tools/install.sh release archive 1.0.0")),
                        ?assertEqual({1, Tracked}, in(Root, "sh tools/version.sh 1.0.1")),
                        ?assertEqual({ok, <<"1.0.0\n">>}, file:read_file(Root ++ "/VERSION")),
                        [begin
                             {2, Output} = in(Root, Make),
                             ?assertMatch({Make, {0, _}}, {Make, binary:match(Output, Tracked)})
                         end || Make <- [make("format"), make("emacs-test-lint")]],
                        _ = Git("rm -q --cached -- " ++ ern_helpers:quoted(Path)),
                        ?assertEqual({0, <<>>}, in(Root, "sh tools/tracked.sh")),
                        ?assertEqual({1, AtHead}, in(Root, "sh tools/tracked.sh HEAD")),
                        {2, Site} = in(Root, make("site TAG=HEAD")),
                        ?assertMatch({0, _}, binary:match(Site, AtHead)),
                        ?assertEqual([], [Made || Made <- ["stage", "archive", "given", "ran",
                                                           "editors/emacs/given",
                                                           "editors/emacs/ran",
                                                           "build/site-source"],
                                                  filelib:is_file(Root ++ "/" ++ Made)])
                    end).

%% An entry the rule refuses, written in the checkout at Root: its path,
%% and what the script says of it. The link, and the name with a space, by
%% its second word, each name a file outside the checkout.
refused_entry(Entry, Base, Root) ->
    Outside = Base ++ "/outside.ern",
    ok = file:write_file(Outside, <<"outside\n">>),
    Path = case Entry of
               link -> "examples/link.ern";
               space -> "examples/plain " ++ Outside;
               semicolon -> "examples/a;touch ran;b.ern";
               line_feed -> "examples/a\nb.ern"
           end,
    case Entry of
        link -> ok = file:make_symlink(Outside, Root ++ "/" ++ Path);
        _ -> written(Root, Path, <<>>)
    end,
    Shown = ["'", string:replace(Path, "\n", "?"), "'"],
    case Entry of
        link -> {Path, [Shown, ", a symbolic link; each entry must be a regular file"]};
        _ -> {Path, [Shown, "; a path may hold only ASCII letters, digits and _ . / @ + -"]}
    end.

%% docs/design/install.md's *What git tracks*: a checkout of plain names,
%% each kind of character the rule allows among them, passes the script and
%% each of its callers but version.sh, whose run past the rule is
%% ern_docs_tests' version_test's. Its files are staged, and `format`, an
%% Emacs test and `site` go on to give their program what git tracks. A
%% regression test, that the rule refuses no more than it says. The
%% programs are stand-ins (checkout/1), so what each does with a source is
%% not tested here, and the release past its stage is release/0's.
tracked_plain_test_() ->
    {timeout, 60, fun() -> ern_helpers:tmp("ern_install_plain_", fun plain/1) end}.

plain(Base) ->
    Root = checkout(Base),
    built(Root),
    ?assertEqual({0, <<>>}, in(Root, "sh tools/tracked.sh")),
    ?assertEqual({0, <<>>}, in(Root, "sh tools/tracked.sh HEAD")),
    ?assertEqual({0, <<>>}, in(Root, "sh tools/install.sh stage stage")),
    ?assertEqual(["Az_09@+-.ern", "plain"],
                 installed(Root ++ "/stage/share/doc/ernest/examples")),
    ?assertEqual({0, <<>>}, in(Root, make("format"))),
    ?assertEqual({ok, <<"format\nexamples/Az_09@+-.ern\n">>}, file:read_file(Root ++ "/given")),
    ?assertEqual({0, <<>>}, in(Root, make("emacs-test-lint"))),
    ?assertEqual({ok, <<"-Q\n-batch\n-l\ntest/lint.el\n../../examples/Az_09@+-.ern\n">>},
                 file:read_file(Root ++ "/editors/emacs/given")),
    ?assertEqual({0, <<>>}, in(Root, make("site TAG=HEAD"))),
    ?assert(filelib:is_regular(Root ++ "/build/site-source/examples/plain")).

%% docs/design/install.md's *What git tracks*: tools/tracked.sh refuses a
%% submodule, a path that begins with `-` and one that holds a backslash,
%% writes a line for each fault, two for an entry with two, and prints a
%% path's control characters and its bytes past ASCII as `?`. A revision
%% git does not know is refused, so that git's failure is no pass, and so
%% is a checkout of which no entry was read, its index a file that is not
%% there or its `tr` one that fails. A regression test; a git that fails
%% after it has written some entries is not covered, and the backslash
%% passed under busybox's awk alone.
tracked_faults_test() ->
    ern_helpers:tmp("ern_install_faults_",
                    fun(Base) ->
                        Root = checkout(Base),
                        written(Root, "-dash", <<>>),
                        written(Root, "a\\b", <<>>),
                        written(Root, <<"examples/\e[31m", 16#C3, 16#A9>>, <<>>),
                        _ = git(Root, "add -A"),
                        Commit = string:trim(git(Root, "rev-parse HEAD")),
                        _ = git(Root, "update-index --add --cacheinfo 160000,"
                                      ++ binary_to_list(Commit) ++ ",'a b'"),
                        Only = "; a path may hold only ASCII letters, digits and _ . / @ + -\n",
                        ?assertEqual({1, iolist_to_binary(
                                           ["tracked.sh: git tracks '-dash'; a path may not"
                                            " begin with -\n",
                                            "tracked.sh: git tracks 'a b', a submodule; each"
                                            " entry must be a regular file\n",
                                            "tracked.sh: git tracks 'a b'", Only,
                                            "tracked.sh: git tracks 'a\\b'", Only,
                                            "tracked.sh: git tracks 'examples/?[31m??'", Only])},
                                     in(Root, "sh tools/tracked.sh")),
                        {0, Directory} = in(Root, "pwd -P"),
                        Unread = <<"tracked.sh: git cannot list the files of ", Directory/binary>>,
                        {1, Unknown} = in(Root, "sh tools/tracked.sh unknown"),
                        ?assertEqual(string:trim(binary_to_list(Unread)),
                                     lists:last(lines(Unknown))),
                        ?assertEqual({1, Unread},
                                     in(Root, "env GIT_INDEX_FILE=none sh tools/tracked.sh")),
                        written(Base, "failing/tr", <<"#!/bin/sh\ncat > /dev/null\nexit 1\n">>),
                        ok = file:change_mode(Base ++ "/failing/tr", 8#755),
                        ?assertEqual({1, Unread}, in(Root, "env PATH=" ++ Base ++ "/failing:$PATH"
                                                           " sh tools/tracked.sh"))
                    end).

%% A checkout under Base whose names are all plain, committed: the
%% repository's Makefile and the scripts tools/tracked.sh is run by and
%% runs, and beside them the least that install.sh's stage and the
%% Makefile's recipes read. bin/ern writes the arguments it is given to
%% `given` in its working directory, and stands for Emacs too. The commit's
%% own Makefile makes a `doc` that does nothing, so that `make site` runs
%% to its end over the export.
checkout(Base) ->
    Root = Base ++ "/checkout",
    [written(Root, File, Text)
     || {File, Text} <- [{"bin/ern", <<"#!/bin/sh\nprintf '%s\\n' \"$@\" > given\n">>},
                         {"tools/strip.escript", <<"#!/usr/bin/env escript\nmain(_) -> ok.\n">>},
                         {"Makefile", <<"doc:\n">>}, {"test/Makefile", <<"format:\n\t@:\n">>},
                         {"VERSION", <<"1.0.0\n">>}, {"site/templates/base.html", <<>>},
                         {"release/README.md", <<>>}, {"editors/emacs/ernest-mode.el", <<>>},
                         {"examples/plain", <<>>}, {"examples/Az_09@+-.ern", <<>>}
                         | [{File, <<>>} || File <- ["LICENSE", "THIRD_PARTY_LICENSES",
                                                     "ACKNOWLEDGMENTS.md", "CHANGES.md",
                                                     "assets/ernest-combined-light.svg",
                                                     "assets/ernest-combined-dark.svg"]]]],
    ok = file:change_mode(Root ++ "/bin/ern", 8#755),
    [copied(Root, File) || File <- ["tools/install.sh", "tools/tracked.sh", "tools/version.sh",
                                    "tools/code_path.sh", "test/run.mk"]],
    _ = git(Root, "init -q"),
    _ = git(Root, "add -A"),
    _ = git(Root, "commit -q -m plain"),
    copied(Root, "Makefile"),
    Root.

%% What a build leaves in the checkout at Root for install.sh's stage, each
%% an empty file, written once git has read the rest.
built(Root) ->
    [written(Root, "build/" ++ File, <<>>)
     || File <- ["toolchain/cli/ebin/a.beam", "shared/ebin/a.beam", "nodes/ebin/a.beam",
                 "runtime/ebin/a.beam", "runtime/priv/ern_exec",
                 "runtime/priv/ern_fs_open.so", "shell/ebin/a.beam",
                 "libs/a/a.beam", "libs/a/a.erc", "stdlib/a.erc", "man/ern.1",
                 "stdlib/man3/A.3ern", "libs/a/man3/B.3ern"]].

%% The file at Path in the checkout at Root, with those directories above
%% it that are not there.
written(Root, Path, Text) ->
    File = filename:join(Root, Path),
    ok = filelib:ensure_dir(File),
    ok = file:write_file(File, Text).

%% The repository's own File, in the checkout at Root.
copied(Root, File) ->
    {ok, Text} = file:read_file("../" ++ File),
    written(Root, File, Text).

%% The output of a git command that must succeed over the checkout at Root,
%% by an author of its own and unsigned, whoever runs the test.
git(Root, Command) ->
    ern_helpers:succeed("git -c user.name=test -c user.email=test@localhost"
                        " -c commit.gpgsign=false " ++ Command, [{cd, Root}]).

%% A command run in the checkout at Root: its status and output.
in(Root, Command) ->
    ern_helpers:sh(Command, [{cd, Root}]).

%% A make of Target with the toolchain taken as built and bin/ern for
%% Emacs, apart from the make that runs the tests.
make(Target) ->
    "env -u MAKEFLAGS -u MAKELEVEL make -s -o all EMACS=../../bin/ern " ++ Target.

%% The lines of a command's output.
lines(Output) ->
    string:lexemes(binary_to_list(Output), "\n").

%% A command run in the work directory under Base: its status and output.
in_work(Base, Command) ->
    ern_helpers:sh(Command, [{cd, Base ++ "/work"}]).

%% The checkout's version, as VERSION gives it.
version() ->
    {ok, Text} = file:read_file("../VERSION"),
    string:trim(Text).

%% docs/design/install.md: make release writes the archive, the staged tree
%% with the helper and the library Fs opens a file through as their C
%% sources, a Makefile and a README; its make compiles them, and its make
%% install installs under a prefix, where a program that runs another
%% through the helper runs, and its make uninstall removes it. Written with
%% the code.
%%
%% The README the archive carries is the one it installs, and the installed
%% guide's link to the log leads into the repository at the release's tag,
%% as its links to the examples and the Emacs README stay its own: a
%% regression test, as install/0's is. The logo the README shows stands
%% beside it in the archive, as under the prefix. The installed `ern` is a
%% release, whose version text is VERSION's alone, as the repository's
%% build is not (report §12.5): a regression test, written after the code
%% (the log's *MVP 3.1 Read*). The archive holds no module compiled from
%% an application's tests, as the installation does not.
%%
%% Every member's owner and group are 0, whoever made the archive: a
%% regression test, since each had the maker's own numbers. That root's tar
%% then gives the files to root is not tried, which only root could.
%%
%% An archive made from a checkout that does not stand at the release's
%% tag says the commit after the version, and `.dirty` where the tree had
%% uncommitted changes, its links going to that commit (report §11.7):
%% written with the code, and read from the checkout as it stands, since a
%% test run is at the tag only on a release's day. The checkout is read
%% before the archive is made and after, and the archive may say either
%% reading, since a commit or an edit while the tests run moves the
%% checkout between the two.
release() ->
    Base = filename:absname("build/release"),
    ok = ern_helpers:del(Base),
    ok = filelib:ensure_path(Base ++ "/work"),
    {ok, Version} = file:read_file("../VERSION"),
    Tag = "v" ++ string:trim(binary_to_list(Version)),
    Before = made_from(Tag),
    _ = ern_helpers:succeed("make -s -C .. release"),
    After = made_from(Tag),
    Name = "ern-" ++ string:trim(binary_to_list(Version)),
    Archive = "../build/release/" ++ Name ++ ".tar.gz",
    {0, Listing} = ern_helpers:sh("tar -tzf " ++ Archive),
    Entries = binary:split(Listing, <<"\n">>, [global, trim]),
    [?assert(lists:member(list_to_binary(Name ++ "/" ++ File), Entries))
     || File <- ["Makefile", "README.md", "install.sh", "ern_exec.c", "ern_fs_open.c", "bin/ern",
                 "lib/ernest/bin/ern", "lib/ernest/installed", "share/man/man1/ern.1"]],
    ?assert(lists:member(list_to_binary(Name ++ "/lib/ernest/build/runtime/ebin/ern_rt.beam"),
                         Entries)),
    ?assertEqual([], [Entry || Entry <- Entries,
                               binary:match(Entry, <<"/build/runtime/priv/ern_">>) =/= nomatch]),
    ?assertEqual([], under_a_test_directory([binary_to_list(Entry) || Entry <- Entries])),
    {0, Verbose} = ern_helpers:sh("tar --numeric-owner -tvzf " ++ Archive),
    Members = lines(Verbose),
    ?assertEqual(length(Entries), length(Members)),
    ?assertEqual([], [Member || Member <- Members,
                                lists:nth(2, string:lexemes(Member, " ")) =/= "0/0"]),
    _ = ern_helpers:succeed("tar -xzf " ++ filename:absname(Archive), [{cd, Base}]),
    Unpacked = Base ++ "/" ++ Name,
    _ = ern_helpers:succeed("make -s install PREFIX=" ++ Base ++ "/p", [{cd, Unpacked}]),
    ?assertEqual([], debug_information(Base ++ "/p")),
    Documents = Base ++ "/p/share/doc/ernest/",
    {ok, Readme} = file:read_file(Unpacked ++ "/README.md"),
    ?assertEqual({ok, Readme}, file:read_file(Documents ++ "README.md")),
    ?assertEqual([], dead_links(Documents)),
    %% the README beside the archive shows the logo it carries there
    ?assertEqual([], dead_links(Unpacked ++ "/")),
    kept_links(Documents),
    Ern = Base ++ "/p/bin/ern",
    %% report §11.7, §12.5: a release's version text is VERSION's alone,
    %% and an archive made elsewhere says its commit, its links going to
    %% the ref of the same reading
    {0, VersionText} = ern_helpers:sh(Ern ++ " --version", [{cd, Base ++ "/work"}]),
    Made = [Linked || {Mark, Linked} <- lists:usort([Before, After]),
                      VersionText =:= iolist_to_binary(["ern ", string:trim(Version), Mark, "\n"])],
    ?assertMatch({[_], _}, {Made, VersionText}),
    [Ref] = Made,
    %% report §11.4: each module page's footer, and ern(1)'s, names the
    %% version text of the ern that wrote it, the release's, a hyphen
    %% escaped as roff writes one. A regression test: the archive's pages
    %% had named the checkout's build, `-dev`
    "ern " ++ Text = string:trim(binary_to_list(VersionText)),
    Footer = fun(Section) ->
                 iolist_to_binary(["\"", Section, "\" \"\" \"Ernest ",
                                   string:replace(Text, "-", "\\-", all), "\""])
             end,
    Pages = filelib:wildcard(Base ++ "/p/share/man/man3/*.3ern"),
    ?assert(length(Pages) > 25),
    ?assertEqual([], [Page || Page <- Pages,
                              {ok, Bytes} <- [file:read_file(Page)],
                              binary:match(Bytes, Footer("3ern")) =:= nomatch]),
    {ok, Manual} = file:read_file(Base ++ "/p/share/man/man1/ern.1"),
    ?assertMatch({_, _}, binary:match(Manual, Footer("1"))),
    ?assert(links_to(Documents ++ "guide/language.md",
                     "/blob/" ++ Ref ++ "/docs/module_doc_template.md")),
    ok = file:write_file(Base ++ "/work/hi.ern", runs_echo()),
    _ = ern_helpers:succeed(Ern ++ " build hi.ern", [{cd, Base ++ "/work"}]),
    ?assertEqual({0, <<"hi\n">>},
                 ern_helpers:sh(Ern ++ " run hi.erc", [{cd, Base ++ "/work"}])),
    ok = file:write_file(Base ++ "/work/shim.ern", calls_a_shim()),
    _ = ern_helpers:succeed(Ern ++ " build shim.ern", [{cd, Base ++ "/work"}]),
    ?assertEqual({0, <<"1\n">>},
                 ern_helpers:sh(Ern ++ " run shim.erc", [{cd, Base ++ "/work"}])),
    _ = ern_helpers:succeed("make -s uninstall PREFIX=" ++ Base ++ "/p",
                                      [{cd, Unpacked}]),
    ?assertEqual([],
                 [File || File <- filelib:wildcard(Base ++ "/p/**/*"), not filelib:is_dir(File)]).

%% What an archive made from the checkout as it stands says it was made
%% from: the version's mark and the ref its links go to, the tag where the
%% checkout stands at it with no uncommitted change, else the commit.
made_from(Tag) ->
    {0, Head} = ern_helpers:sh("git -C .. rev-parse --short=8 HEAD"),
    {0, Tags} = ern_helpers:sh("git -C .. tag --points-at HEAD"),
    {0, Changes} = ern_helpers:sh("git -C .. status --porcelain --untracked-files=no"),
    Commit = string:trim(binary_to_list(Head)),
    AtTag = lists:member(list_to_binary(Tag), binary:split(Tags, <<"\n">>, [global, trim])),
    case {AtTag, string:trim(Changes) =:= <<>>} of
        {true, true} -> {"", Tag};
        {_, true} -> {"+" ++ Commit, Commit};
        {_, false} -> {"+" ++ Commit ++ ".dirty", Commit}
    end.

%% Those of Files under a directory named test, which no installation holds:
%% a test's modules build there, and the documents' `editors/emacs/test` is
%% not installed.
under_a_test_directory(Files) ->
    [File || File <- Files, lists:member("test", filename:split(filename:dirname(File)))].

%% The files the repository tracks under the paths install.sh installs, as
%% it asks git for them, each by its path in the checkout.
tracked() ->
    Paths = lists:append(lists:join(" ", ?DOCUMENTS)),
    lists:sort(string:lexemes(os:cmd("git -C .. ls-files -- " ++ Paths), "\n")).

%% The guide's links to a file of examples/ or editors/, each read from the
%% checkout's guide, are in the installed guide as the checkout's writes
%% them and name a file installed; and no link of the installed guide's
%% leads to either in the repository. The checkout's guide is the
%% documents git tracks there, so that an editor's files beside them, a
%% lock that names no file among them, are not read: a regression test,
%% written when an editor's lock of guide/language.md failed the reading.
kept_links(Documents) ->
    Kept = [{Guide, Target} || Guide <- tracked(), filename:dirname(Guide) =:= "guide",
                               filename:extension(Guide) =:= ".md",
                               Target <- link_targets("../" ++ Guide),
                               lists:prefix("../examples/", Target)
                                   orelse lists:prefix("../editors/", Target)],
    ?assert(lists:member({"guide/language.md", "../editors/emacs/README.md"}, Kept)),
    ?assert(lists:any(fun({_, Target}) -> lists:prefix("../examples/", Target) end, Kept)),
    ?assertEqual([], [Link || {Guide, Target} = Link <- Kept,
                              not lists:member(Target, link_targets(Documents ++ Guide))]),
    ?assertEqual([], [Link || {Guide, Target} = Link <- Kept,
                              not filelib:is_regular(filename:join(
                                                       filename:dirname(Documents ++ Guide),
                                                       Target))]),
    ?assertEqual([], [Guide || Guide <- filelib:wildcard("guide/*.md", Documents),
                               begin
                                   {ok, Text} = file:read_file(Documents ++ Guide),
                                   Pattern = "\\]\\([^)]*/blob/[^/)]+/(examples|editors)/",
                                   re:run(Text, Pattern) =/= nomatch
                               end]).

%% The links of the documents under a directory, at any depth, that name
%% nothing: a link's target and an image's source, a `<picture>`'s `srcset`
%% among them, each read from the document's own directory, an address with
%% a scheme, `https:` or `mailto:`, and an anchor of the document's own aside; a target with a
%% slash after it names a directory, and any other a file. Each is given
%% by the document's path under the directory. The `srcset` is read since
%% the logo's files were renamed: a regression test, which reads a `srcset`
%% of one address and no other. A directory is read since the installation
%% came to hold examples/README.md, which links `upgrade/`.
dead_links(Directory) ->
    [{lists:nthtail(length(Directory), Document), Target}
     || Document <- filelib:wildcard(Directory ++ "**/*.md"),
        Target <- link_targets(Document),
        not names(filename:join(filename:dirname(Document), Target), lists:last(Target))].

names(Path, $/) -> filelib:is_dir(Path);
names(Path, _) -> filelib:is_regular(Path).

link_targets(Document) ->
    {ok, Text} = file:read_file(Document),
    Pattern = "\\]\\(([^)#]+)[^)]*\\)|(?:src|srcset)=\"([^\"]+)\"",
    case re:run(Text, Pattern, [global, {capture, all_but_first, list}]) of
        {match, Matches} ->
            [Target || Match <- Matches, Target <- Match,
                       Target =/= [], re:run(Target, "^[A-Za-z][A-Za-z0-9+.-]*:") =:= nomatch];
        nomatch ->
            []
    end.

%% Whether a document holds a link whose address ends as given.
links_to(Document, AddressEnd) ->
    {ok, Text} = file:read_file(Document),
    binary:match(Text, list_to_binary(AddressEnd ++ ")")) =/= nomatch.

%% A program whose library calls its shim (report §11.2), which no other
%% program here does: the shim stands beside the library's `.erc`.
calls_a_shim() ->
    "export fn main() : Unit = Io.print(Json.format(Json.Integer(1)))\n".

%% A program that runs another through the runtime's helper (Appendix E.23).
runs_echo() ->
    "export fn main() : Unit = match Os.run(Os.command(\"echo\", [\"hi\"]), 5000) {\n"
    "    Right(Os.Finished(stdout = out)) -> Io.print(Option.withDefault(\n"
    "        String.fromUtf8(out), \"\"))\n"
    "  | Left(e) -> Io.println(Io.show(e))\n"
    "}\n".

%% Report §12.7: the compiled Ernest modules under a directory that lack
%% their canonical forms, ErnC, which a node ships to a peer that lacks a
%% definition and which the strip must keep. A regression test, written
%% after the strip dropped them.
forms_missing(Dir) ->
    [File || File <- filelib:wildcard(Dir ++ "/**/*.erc"),
             begin
                 {ok, Beam} = file:read_file(File),
                 {ok, _, Chunks} = beam_lib:all_chunks(Beam),
                 not lists:keymember("ErnC", 1, Chunks)
             end].

%% The `.erc` each module of a source root compiles to, by its path, an
%% editor's file left out.
compiled(SourceRoot) ->
    lists:sort([filename:rootname(Source) ++ ".erc"
                || Source <- filelib:wildcard("**/*.ern", SourceRoot),
                   not ern_repository:is_editors(Source)]).

%% Every file under a directory, by its path.
installed(Dir) ->
    lists:sort([File || File <- filelib:wildcard("**/*", Dir),
                        not filelib:is_dir(filename:join(Dir, File))]).

%% Report §11.1: the modules under a directory that are not written as the
%% host's compiler writes one, which no job reads.
unread(Dir) ->
    [File || File <- filelib:wildcard(Dir ++ "/**/*.{beam,erc}"),
             begin
                 {ok, Beam} = file:read_file(File),
                 ern_chunk:md5(Beam) =:= error
             end].

%% The modules under a directory that carry the host's debug information.
debug_information(Dir) ->
    [File || File <- filelib:wildcard(Dir ++ "/**/*.{beam,erc}"),
             begin
                 {ok, Beam} = file:read_file(File),
                 {ok, _, Chunks} = beam_lib:all_chunks(Beam),
                 lists:keymember("Dbgi", 1, Chunks)
             end].
