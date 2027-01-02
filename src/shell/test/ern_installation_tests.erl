%% `ern install` and `ern uninstall` (report §11.9): the two jobs run whole,
%% `Ernest.Install` over its host half `src/shell/ern_installation.erl`, by
%% the launcher of an installation of Ernest made in a moment under the
%% test's directory (ern_helpers:installation/2), as a person runs it, over
%% packages and archives the tests write themselves. No test writes the
%% repository's own `build/package`, which holds no package.
-module(ern_installation_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").

%%
%% Entering a package
%%

%% report §11.9, §11.7, §11.1: a package entered from its directory into an
%% installation that holds no package: the job makes the installation's
%% package, copies `package.conf`, `VERSION`, `src`, `ebin` and `priv`, and
%% no other directory, under the package's name, writes its entry, the name and
%% the version alone, into a manifest in `ern config`'s layout whose
%% `ernest` is the running release, and builds it; under `--verbose` it
%% says what `ern build` says of the build, the manual page it wrote, and
%% the package by where it stands, each path outside the working directory
%% written whole; it leaves `lib/.unpack` and nothing beside the package.
%% Then the other jobs read what it wrote: a program outside a project
%% builds and runs over it
installs_test_() ->
    {timeout, 120, fun installs/0}.

installs() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "ebin/ern_leaf_own.beam", <<"beam">>),
    write(Leaf, "priv/data.txt", <<"data">>),
    write(Leaf, "docs/README.md", <<"not copied">>),
    Lib = lib(Tree),
    ?assertEqual({0, "", said_lines(["manifest " ++ manifest(Tree),
                                "package leaf 1.0.0 at " ++ Lib ++ "/leaf",
                                "source root " ++ Lib ++ "/leaf/src",
                                "build root " ++ Lib ++ "/leaf/build",
                                "compiled Leaf from " ++ Lib ++ "/leaf/src/leaf.ern to " ++ Lib
                                ++ "/leaf/build/leaf.erc",
                                "wrote " ++ man3(Tree) ++ "/Ernest.Leaf.3ern",
                                "installed leaf 1.0.0 as " ++ Lib ++ "/leaf"])},
                 ern(Tree, Work, "install --verbose leaf")),
    ?assertEqual(["VERSION", "build", "build/leaf.erc", "ebin", "ebin/ern_leaf_own.beam",
                  "package.conf", "priv", "priv/data.txt", "src", "src/leaf.ern"],
                 every_name(Lib ++ "/leaf")),
    ?assertEqual([".unpack", "leaf"], names(Lib)),
    ?assertEqual(iolist_to_binary(["{\n  \"ernest\": \"", release(), "\",\n  \"packages\": [{\n"
                                   "      \"name\": \"leaf\",\n      \"version\": \"1.0.0\"\n"
                                   "    }]\n}\n"]),
                 read(manifest(Tree))),
    write(Work, "main.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Leaf.one()))\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "build main.ern")),
    ?assertEqual({0, "1\n", ""}, ern(Tree, Work, "run main.erc")).

%% report §11.9: the modes of what the jobs write hold whatever the host's
%% mask: under a mask of 077 the installation's package, its `lib`, the
%% lock, the manifest, the package's directories and files, a file its
%% owner may run, the build's directory and its compiled module, an archive
%% copied in, and `share/man/man3` made with its parents and a manual page
%% written there
modes_test_() ->
    {timeout, 120, fun modes/0}.

modes() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "priv/run.sh", <<"#!/bin/sh\n">>),
    ok = file:change_mode(Leaf ++ "/priv/run.sh", 8#744),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf", "umask 077")),
    Package = Tree ++ "/build/package",
    ?assertEqual([{Package, 8#755}, {Package ++ "/lib", 8#755}, {Package ++ "/lib/.unpack", 8#644},
                  {Package ++ "/package.conf", 8#644}],
                 [{Path, mode(Path)} || Path <- [Package, Package ++ "/lib",
                                                 Package ++ "/lib/.unpack",
                                                 Package ++ "/package.conf"]]),
    ?assertEqual([{"", 8#755}, {"VERSION", 8#644}, {"build", 8#755}, {"build/leaf.erc", 8#644},
                  {"package.conf", 8#644}, {"priv", 8#755}, {"priv/run.sh", 8#755},
                  {"src", 8#755}, {"src/leaf.ern", 8#644}],
                 [{Name, mode(filename:join(lib(Tree) ++ "/leaf", Name))}
                  || Name <- ["" | every_name(lib(Tree) ++ "/leaf")]]),
    Share = prefix(Tree) ++ "/share",
    ?assertEqual([8#755, 8#755, 8#755, 8#644],
                 [mode(Path) || Path <- [Share, Share ++ "/man", Share ++ "/man/man3",
                                         Share ++ "/man/man3/Ernest.Leaf.3ern"]]),
    archive(Work, "tip", "1.0.0", "export fn two() : Int =\n    2\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install tip-1.0.0.tar.gz", "umask 077")),
    ?assertEqual([8#644, 8#755, 8#644],
                 [mode(lib(Tree) ++ Path) || Path <- ["/tip-1.0.0.tar.gz", "/tip/src",
                                                      "/tip/build/tip.erc"]]).

%% report §11.9: of a member's mode `ern install` reads whether its owner
%% may run it, and nothing else of it reaches the disk, though the host
%% gives each file it extracts its member's mode: from an archive, under a
%% mask of 077, members of mode 4755, 0777 and 0000 are written 0755, 0755
%% and 0644, and nothing stands beside the package and its archive. Written
%% with the code, which sets each mode where no other user may reach the
%% file
member_modes_test_() ->
    {timeout, 120, fun member_modes/0}.

member_modes() ->
    Tree = installation(),
    Work = tmp(),
    write(Work, "tip-1.0.0.tar.gz",
          ern_unpack_tests:archive(
            [{<<"tip-1.0.0/package.conf">>, $0, 8#644, manifest_text([])},
             {<<"tip-1.0.0/VERSION">>, $0, 8#644, <<"1.0.0\n">>},
             {<<"tip-1.0.0/src/tip.ern">>, $0, 8#644, <<"export fn two() : Int =\n    2\n">>},
             {<<"tip-1.0.0/priv/setuid">>, $0, 8#4755, <<"s">>},
             {<<"tip-1.0.0/priv/open">>, $0, 8#777, <<"o">>},
             {<<"tip-1.0.0/priv/shut">>, $0, 8#0, <<"n">>}])),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install tip-1.0.0.tar.gz", "umask 077")),
    ?assertEqual([8#755, 8#755, 8#755, 8#644],
                 [mode(lib(Tree) ++ "/tip/priv" ++ Name) || Name <- ["", "/setuid", "/open",
                                                                    "/shut"]]),
    ?assertEqual([".unpack", "tip", "tip-1.0.0.tar.gz"], names(lib(Tree))).

%% report §11.9, §11.1: where the host refuses to change a mode, each
%% directory and file the jobs write keeps the one the host's mask gave it,
%% and the jobs say nothing of it: a package entered, one that uses it, a
%% later version of the first, over which the second is compiled again, and
%% the second taken out. Where the host refuses to close the directory a
%% package is written in to other users, the job is refused, and the
%% installation stands as it stood
refused_modes_test_() ->
    {timeout, 120, fun refused_modes/0}.

refused_modes() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    package(Work, "leaf-later", "leaf", "1.1.0", [], "export fn one() : Int =\n    3\n"),
    package(Work, "mid", "0.1.0", [{"leaf", "1.0.0"}],
            "export fn two() : Int =\n    Leaf.one() + 1\n"),
    Refused = fun(Which) ->
                  "umask 027 && export " ++ ern_unpack_tests:modes_refused(Work, Which)
              end,
    [?assertEqual({Words, {0, "", lines(Lines)}},
                  {Words, ern(Tree, Work, Words, Refused(all_but_private))})
     || {Words, Lines} <- [{"install leaf", []}, {"install mid", []},
                           {"install leaf-later", ["leaf 1.1.0 is installed in place of 1.0.0"]},
                           {"uninstall mid", []}]],
    ?assertEqual([{"leaf", 8#750}, {"leaf/VERSION", 8#640}, {"leaf/build", 8#750},
                  {"leaf/build/leaf.erc", 8#640}, {"leaf/package.conf", 8#640},
                  {"leaf/src", 8#750}, {"leaf/src/leaf.ern", 8#640}],
                 [{Name, mode(filename:join(lib(Tree), Name))}
                  || Name <- every_name(lib(Tree)), Name =/= ".unpack"]),
    ?assertEqual({8#640, [8#640]}, {mode(manifest(Tree)), [mode(Page) || Page <- pages(Tree)]}),
    ?assertEqual({1, "", lines([lib(Tree) ++ "/.leaf-1.0.0.private: permission denied"])},
                 ern(Tree, Work, "install leaf", Refused(all))),
    ?assertEqual({0, "", lines(["leaf 1.1.0 is installed"])}, ern(Tree, Work, "install")).

%% report §11.9: `ern install` copies a package's directory a file at a
%% time, and holds no file whole: a package whose `priv` holds a file of
%% 100 MB is installed while the most the host holds resident grows by less
%% than 32 MB over an install of the package whose file is empty, which
%% varies by some 10 MB from run to run. A regression test, written after
%% the code, which read each file whole and grew by 100 MB
big_file_test_() ->
    {timeout, 120, fun big_file/0}.

big_file() ->
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "priv/big", <<>>),
    {0, Resting} = peak(installation(), Work, "install leaf"),
    Tree = installation(),
    {ok, Big} = file:open(Leaf ++ "/priv/big", [write, raw, binary]),
    Size = 100 bsl 20,
    Megabyte = binary:copy(<<0>>, 1 bsl 20),
    try
        [ok = file:write(Big, Megabyte) || _ <- lists:seq(1, Size bsr 20)],
        ok = file:close(Big),
        {0, Most} = peak(Tree, Work, "install leaf"),
        ?assertEqual(Size, filelib:file_size(lib(Tree) ++ "/leaf/priv/big")),
        ?assert(Most - Resting < 32 bsl 20)
    after
        file:delete(Leaf ++ "/priv/big"),
        file:delete(lib(Tree) ++ "/leaf/priv/big")
    end.

%% report §11.9, §11.1: an install of another version of a package
%% replaces it, entry and directory, and compiles again the package that
%% uses it, which a program over both then runs; what was kept aside is
%% gone once the build has passed
replaces_test_() ->
    {timeout, 120, fun replaces/0}.

replaces() ->
    {Tree, Work} = leaf_and_mid(),
    package(Work, "leaf2", "leaf", "1.1.0", [], "export fn one() : Int =\n    10\n"),
    {0, "", Said} = ern(Tree, Work, "install --verbose leaf2"),
    Lib = lib(Tree),
    ?assert(lists:member("compiled Mid from " ++ Lib ++ "/mid/src/mid.ern to " ++ Lib
                         ++ "/mid/build/mid.erc", string:split(Said, "\n", all))),
    ?assertEqual(<<"1.1.0\n">>, read(Lib ++ "/leaf/VERSION")),
    ?assertEqual([".unpack", "leaf", "mid"], names(Lib)),
    ?assertMatch({match, _}, re:run(read(manifest(Tree)), "\"version\": \"1.1.0\"")),
    ?assertEqual({0, "11\n", ""}, ern(Tree, Work, "run main.erc")).

%% report §11.9: an install of another version says as its last line the
%% version it replaced, the later one of the two or not, from a directory
%% and from an archive, and where a package that does not use it does not
%% build too; a first install, and one of the package that stood, say
%% nothing. Written before the code, which said nothing of it
replaced_version_test_() ->
    {timeout, 120, fun replaced_version/0}.

replaced_version() ->
    Tree = installation(),
    Work = tmp(),
    One = "export fn one() : Int =\n    1\n",
    package(Work, "leaf", "1.0.0", [], One),
    package(Work, "later", "leaf", "1.10.0", [], One),
    archive(Work, "leaf", "1.2.0", One),
    [?assertEqual({Given, {0, "", lines(Lines)}}, {Given, ern(Tree, Work, "install " ++ Given)})
     || {Given, Lines} <- [{"leaf", []}, {"leaf", []},
                           {"later", ["leaf 1.10.0 is installed in place of 1.0.0"]},
                           {"leaf-1.2.0.tar.gz", ["leaf 1.2.0 is installed in place of 1.10.0"]},
                           {"leaf-1.2.0.tar.gz", []}]],
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    {1, "", Said} = ern(Tree, Work, "install leaf"),
    ?assertEqual(lines(["bar 0.2.0 does not build; ern uninstall bar, or ern install a version"
                        " that does",
                        "leaf 1.0.0 is installed in place of 1.2.0"]),
                 last_lines(Said, 2)).

%% report §11.9: an install of a package at the version that stands says
%% that it replaced another where the package's files are not the same: a
%% file's bytes of one size, a file that came, one that went and a
%% directory in a file's place, from a directory and from an archive; and
%% nothing where they are the same, however its `build` stands, or where
%% the package's directory was removed. Written with the code
replaced_files_test_() ->
    {timeout, 120, fun replaced_files/0}.

replaced_files() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    archive(Work, "leaf", "1.0.0", "export fn one() : Int =\n    3\n"),
    Other = lines(["leaf 1.0.0 is installed in place of another 1.0.0"]),
    Installs = fun(Given, Lines) ->
                   ?assertEqual({0, "", Lines}, ern(Tree, Work, "install " ++ Given)),
                   ?assertEqual({0, "", ""}, ern(Tree, Work, "install " ++ Given))
               end,
    Installs("leaf", ""),
    write(Leaf, "src/leaf.ern", "export fn one() : Int =\n    2\n"),
    Installs("leaf", Other),
    write(Leaf, "priv/words", "to be\n"),
    Installs("leaf", Other),
    ok = file:delete(Leaf ++ "/priv/words"),
    write(Leaf, "priv/words/first", "to be\n"),
    Installs("leaf", Other),
    ok = file:del_dir_r(Leaf ++ "/priv"),
    Installs("leaf", Other),
    Installs("leaf-1.0.0.tar.gz", Other),
    ok = file:del_dir_r(lib(Tree) ++ "/leaf"),
    Installs("leaf", "").

%% report §11.9, §11.4: a package's `VERSION` may add `-dev` to its
%% version. Its entry names the numbers alone, and every line that names
%% the package by what its `VERSION` holds writes it whole: `--verbose`,
%% the last line, a version replaced, the line of `ern install` with no
%% argument, a page's footer and `ern uninstall`'s line. So do the build's
%% lines: a package installed too early for the one entered, which that line
%% names whole too, a package written for an earlier release whose module
%% does not compile, and a package installed and not built. A package that
%% needs it from its numbers builds over it, and an archive that holds
%% `-dev` is refused. Written before the code
dev_version_test_() ->
    {timeout, 120, fun dev_version/0}.

dev_version() ->
    Tree = installation(),
    Work = tmp(),
    Lib = lib(Tree),
    One = "export fn one() : Int =\n    1\n",
    package(Work, "leaf", "1.0.0-dev", [], One),
    {0, "", Said} = ern(Tree, Work, "install --verbose leaf"),
    Verbose = string:split(Said, "\n", all),
    ?assert(lists:member("package leaf 1.0.0-dev at " ++ Lib ++ "/leaf", Verbose)),
    ?assert(lists:member("installed leaf 1.0.0-dev as " ++ Lib ++ "/leaf", Verbose)),
    ?assertMatch({match, _}, re:run(read(manifest(Tree)), "\"version\": \"1.0.0\"\n")),
    ?assertEqual(".TH \"Ernest.Leaf\" \"3ern\" \"\" \"leaf 1.0.0\\-dev\" \"Ernest Manual\"",
                 title_line(man3(Tree) ++ "/Ernest.Leaf.3ern")),
    ?assertEqual({0, "", lines(["leaf 1.0.0-dev is installed"])}, ern(Tree, Work, "install")),
    dev_version_lines(Tree, Work),
    package(Work, "mid", "0.1.0", [{"leaf", "1.0.0"}],
            "export fn two() : Int =\n    Leaf.one() + 1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install mid")),
    package(Work, "release", "leaf", "1.0.0", [], One),
    ?assertEqual({0, "", lines(["leaf 1.0.0 is installed in place of 1.0.0-dev"])},
                 ern(Tree, Work, "install release")),
    ?assertEqual({0, "", lines(["leaf 1.0.0-dev is installed in place of 1.0.0"])},
                 ern(Tree, Work, "install leaf")),
    ?assertEqual({0, "", lines(["leaf 1.0.0-dev and mid 0.1.0 are installed"])},
                 ern(Tree, Work, "install")),
    package(Work, "broken", "leaf", "1.1.0", [], "export fn one() : Int =\n    \"one\"\n"),
    {1, "", Unbuilt} = ern(Tree, Work, "install broken"),
    ?assertEqual(lines(["leaf 1.1.0 does not build, and the installed leaf 1.0.0-dev stays"]),
                 last_lines(Unbuilt, 1)),
    tar(filename:join(Work, "leaf-1.0.0.tar.gz"),
        [{"leaf-1.0.0/package.conf", manifest_text([])},
         {"leaf-1.0.0/VERSION", <<"1.0.0-dev\n">>},
         {"leaf-1.0.0/src/leaf.ern", One}]),
    ?assertEqual({1, "", lines(["leaf-1.0.0.tar.gz: holds leaf 1.0.0-dev, and its name says"
                                " 1.0.0"])},
                 ern(Tree, Work, "install leaf-1.0.0.tar.gz")),
    package(Work, "rc", "leaf", "1.0.0-rc1", [], One),
    ?assertEqual({1, "", lines(["rc/VERSION is not one line that holds a version"])},
                 ern(Tree, Work, "install rc")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall mid")),
    {0, "", Gone} = ern(Tree, Work, "uninstall --verbose leaf"),
    ?assertEqual("uninstalled leaf 1.0.0-dev\n", last_lines(Gone, 1)).

%% The build's lines of dev_version/0, over the installation Tree that
%% holds leaf at 1.0.0-dev and nothing else, and leaves it so.
dev_version_lines(Tree, Work) ->
    package(Work, "early", "0.1.0-dev", [{"leaf", "1.1.0"}],
            "export fn two() : Int =\n    Leaf.one() + 1\n"),
    ?assertEqual({1, "", lines(["early 0.1.0-dev needs leaf from 1.1.0, and leaf 1.0.0-dev is"
                                " installed; ern install puts a later one there"])},
                 ern(Tree, Work, "install early")),
    Old = package(Work, "old", "2.0.0-dev", [], "export fn one() : Int =\n    \"one\"\n"),
    write(Old, "package.conf", earlier_manifest_text()),
    {1, "", Unbuilt} = ern(Tree, Work, "install old"),
    ?assertEqual(lines(["old 2.0.0-dev is written for ern " ++ earlier() ++ ", and this is ern "
                        ++ ern_release:version_text() ++ "; install a later release of old",
                        "old 2.0.0-dev does not build, and no old is installed"]),
                 last_lines(Unbuilt, 2)),
    write(Work, "uses.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Leaf.one()))\n"),
    ok = file:del_dir_r(lib(Tree) ++ "/leaf/build"),
    {1, "", Nowhere} = ern(Tree, Work, "build uses.ern"),
    ?assertNotEqual(nomatch, string:find(Nowhere, "; leaf 1.0.0-dev is installed and not built;"
                                                  " ern install builds it\n")),
    {0, "", _} = ern(Tree, Work, "install").

%% report §11.9: an install removes first what a run left beside the
%% package's name, a directory, an unpacking's private one and a link, which
%% is not followed, and nothing beside another name
leftovers_test_() ->
    {timeout, 120, fun leftovers/0}.

leftovers() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Work, "target/kept", <<"kept">>),
    write(lib(Tree), ".leaf-0.9.0/half/written", <<"x">>),
    write(lib(Tree), ".leaf-1.0.0.private/leaf-1.0.0/src/gone.ern", <<"x">>),
    ok = file:make_symlink(filename:join(Work, "target"), lib(Tree) ++ "/.leaf-old"),
    write(lib(Tree), ".leafy-1.0.0", <<"another's">>),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    ?assertEqual([".leafy-1.0.0", ".unpack", "leaf"], names(lib(Tree))),
    ?assertEqual(["leaf.ern"], names(lib(Tree) ++ "/leaf/src")),
    ?assertEqual(["kept"], names(filename:join(Work, "target"))).

%% report §11.9: where the installation's manifest cannot be kept aside
%% whole, here past the size the host lets the job write a file at, the
%% change is put back and the installation stands as it stood, its manifest
%% as it was and nothing beside it: of an uninstall and of an install of
%% another version. The next job then reads the manifest. An archive that
%% cannot be copied whole beside the package is left there neither
kept_manifest_test_() ->
    {timeout, 120, fun kept_manifest/0}.

kept_manifest() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    package(Work, "leaf", "1.1.0", [], "export fn one() : Int =\n    2\n"),
    Manifest = <<(read(manifest(Tree)))/binary, (binary:copy(<<"\n">>, 1 bsl 16))/binary>>,
    ok = file:write_file(manifest(Tree), Manifest),
    Refusal = [lib(Tree) ++ "/.leaf-package.conf: file too large"],
    %% 64 blocks of 512 bytes, and the signal a write past them sends let be,
    %% so that the write answers its error
    Bounded = "trap '' XFSZ && ulimit -f 64",
    [begin
         ?assertEqual({1, "", lines_of(Job, Refusal)}, ern(Tree, Work, Job ++ " leaf", Bounded)),
         ?assertEqual(Manifest, read(manifest(Tree))),
         ?assertEqual([".unpack", "leaf"], names(lib(Tree))),
         ?assertEqual(<<"1.0.0\n">>, read(lib(Tree) ++ "/leaf/VERSION"))
     end || Job <- ["uninstall", "install"]],
    tar(Work ++ "/leaf-1.2.0.tar.gz",
        [{"leaf-1.2.0/package.conf", manifest_text([])}, {"leaf-1.2.0/VERSION", <<"1.2.0\n">>},
         {"leaf-1.2.0/src/leaf.ern", <<"export fn one() : Int =\n    1\n">>}
         | [{"leaf-1.2.0/priv/" ++ Name, crypto:strong_rand_bytes(20 bsl 10)}
            || Name <- ["a", "b", "c"]]]),
    ?assertEqual({1, "", lines([lib(Tree) ++ "/.leaf-1.2.0.tar.gz: file too large"])},
                 ern(Tree, Work, "install leaf-1.2.0.tar.gz", Bounded)),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))),
    ?assertEqual({0, "", lines(["leaf 1.0.0 is installed"])}, ern(Tree, Work, "install")).

%% report §11.9, §11.1: a version a package that uses it does not build
%% over: the build's error at that package's source, then the last line,
%% what stays and the way out; the old version put back and built again,
%% the manifest and `lib` as they stood, and a program over both runs as
%% before
dependent_fails_test_() ->
    {timeout, 120, fun dependent_fails/0}.

dependent_fails() ->
    {Tree, Work} = leaf_and_mid(),
    package(Work, "leaf2", "leaf", "2.0.0", [], "export fn one() : String =\n    \"one\"\n"),
    Manifest = read(manifest(Tree)),
    {1, "", Said} = ern(Tree, Work, "install leaf2"),
    Lib = lib(Tree),
    ?assert(lists:prefix(Lib ++ "/mid/src/mid.ern:2:", Said)),
    ?assertEqual("ern install: mid 0.1.0 does not build over leaf 2.0.0, and the installed"
                 " leaf 1.0.0 stays; ern uninstall mid first", last_line(Said)),
    ?assertEqual(<<"1.0.0\n">>, read(Lib ++ "/leaf/VERSION")),
    ?assertEqual(Manifest, read(manifest(Tree))),
    ?assertEqual([".unpack", "leaf", "mid"], names(Lib)),
    ?assertEqual({0, "2\n", ""}, ern(Tree, Work, "run main.erc")).

%% report §11.9: a package that does not compile is not installed, and the
%% last line says what stays: the version that stood, or, where none
%% stood, that none is installed, the installation's package then holding
%% no manifest, as it stood; no manual page is written or removed, nor
%% `share/man/man3` made
itself_fails_test_() ->
    {timeout, 120, fun itself_fails/0}.

itself_fails() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    \"one\"\n"),
    {1, "", First} = ern(Tree, Work, "install leaf"),
    ?assertEqual("ern install: leaf 1.0.0 does not build, and no leaf is installed",
                 last_line(First)),
    ?assertEqual([".unpack"], names(lib(Tree))),
    ?assertNot(filelib:is_file(manifest(Tree))),
    ?assertNot(filelib:is_dir(prefix(Tree) ++ "/share")),
    leaf_with_inner(Work),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Pages = [{Page, read(Page), modified(Page)} || Page <- pages(Tree)],
    package(Work, "leaf2", "leaf", "1.1.0", [], "export fn one() : Int =\n    \"one\"\n"),
    {1, "", Second} = ern(Tree, Work, "install leaf2"),
    ?assertEqual("ern install: leaf 1.1.0 does not build, and the installed leaf 1.0.0 stays",
                 last_line(Second)),
    ?assertEqual(<<"1.0.0\n">>, read(lib(Tree) ++ "/leaf/VERSION")),
    ?assertEqual(Pages, [{Page, read(Page), modified(Page)} || Page <- pages(Tree)]).

%% report §11.9, §11.5: an error of the source of a package entered from its
%% directory, and a fault of its manifest, name the file under the
%% directory given, from the working directory where it lies under it and
%% whole where it does not, for the package's own directory given as `.`
%% too: a diagnostic, a refusal of a module's place, and a manifest that is
%% not JSON and one with a field no manifest has. The lines of `--verbose`
%% name the copy, which is what is compiled. Written before the code: each
%% named the copy, which the job then removes
given_file_named_test_() ->
    {timeout, 120, fun given_file_named/0}.

given_file_named() ->
    Tree = installation(),
    Work = tmp(),
    Copy = lib(Tree) ++ "/leaf",
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    \"one\"\n"),
    write(Leaf, "src/leaf/inner.ern", "export fn two() : Int =\n    2\n"),
    First = fun({1, "", Said}) -> hd(string:split(Said, "\n")) end,
    Place = fun(Line) -> hd(string:split(Line, " ")) end,
    [?assertEqual(Shown, Place(First(ern(Tree, Dir, "install " ++ Given))))
     || {Dir, Given, Shown} <- [{Work, "leaf", "leaf/src/leaf.ern:2:5:"},
                                {Leaf, ".", "src/leaf.ern:2:5:"},
                                {Leaf ++ "/src/leaf", "../../../leaf",
                                 Leaf ++ "/src/leaf.ern:2:5:"}]],
    {1, "", Verbose} = ern(Tree, Work, "install --verbose leaf"),
    {Decided, [Error | _]} = lists:split(5, string:split(Verbose, "\n", all)),
    ?assertEqual(["manifest " ++ manifest(Tree),
                  "package leaf 1.0.0 at " ++ Copy,
                  "source root " ++ Copy ++ "/src",
                  "build root " ++ Copy ++ "/build",
                  "compiled Leaf.Inner from " ++ Copy ++ "/src/leaf/inner.ern to " ++ Copy
                  ++ "/build/leaf/inner.erc"],
                 Decided),
    ?assertEqual("leaf/src/leaf.ern:2:5:", Place(Error)),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "src/leaf/Two.ern", "export fn two() : Int =\n    2\n"),
    ?assertEqual("ern install: leaf/src/leaf/Two.ern: path component `Two` must be lowercase",
                 First(ern(Tree, Work, "install leaf"))),
    ok = file:delete(Leaf ++ "/src/leaf/Two.ern"),
    Undecoded = <<(list_to_binary(Leaf))/binary, "/src/leaf/l", 16#FF, "f.ern">>,
    ok = file:write_file(Undecoded, "export fn two() : Int =\n    2\n"),
    ?assertEqual("ern install: a name that is not UTF-8: leaf/src/leaf/l\\xFFf.ern",
                 First(ern(Tree, Work, "install leaf"))),
    ok = file:delete(Undecoded),
    write(Leaf, "package.conf", "{\"packages\": [],}\n"),
    ?assertEqual({1, "", lines(["leaf/package.conf:1:17: is not JSON"])},
                 ern(Tree, Work, "install leaf")),
    ?assertEqual({1, "", lines(["package.conf:1:17: is not JSON"])}, ern(Tree, Leaf, "install .")),
    write(Leaf, "package.conf", "{\"ernest\": \"" ++ release() ++ "\", \"package\": []}\n"),
    ?assertMatch("ern install: leaf/package.conf: " ++ _, First(ern(Tree, Work, "install leaf"))),
    ?assertEqual([".unpack"], names(lib(Tree))).

%% report §11.9: an installed package that does not build and does not use
%% the package entered or taken out leaves the change standing, with status
%% 1: its line is the one `ern install` with no argument says, and the last
%% line says the change was made; `ern install` of a package over it
%% installs the package; `ern install` with no argument says after the
%% build's error that it does not build and then names every installed
%% package, it among them, with status 1, under `--verbose` too, the names
%% last; and `ern uninstall` of the package takes it out
other_fails_test_() ->
    {timeout, 120, fun other_fails/0}.

other_fails() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    Unbuilt = "bar 0.2.0 does not build; ern uninstall bar, or ern install a version that does",
    {1, "", Installed} = ern(Tree, Work, "install leaf"),
    ?assertEqual(lines([Unbuilt, "leaf 1.0.0 is installed"]), last_lines(Installed, 2)),
    ?assertEqual([".unpack", "bar", "leaf"], names(lib(Tree))),
    Named = lines([Unbuilt, "bar 0.2.0 and leaf 1.0.0 are installed"]),
    {1, "", Rebuilt} = ern(Tree, Work, "install"),
    %% the diagnostic ends in a blank line, and what follows it is compared
    %% whole
    [Diagnostic, After] = string:split(Rebuilt, "\n\n"),
    ?assert(lists:prefix(lib(Tree) ++ "/bar/src/bar.ern:2:", Diagnostic)),
    ?assertEqual(Named, After),
    {1, "", Verbose} = ern(Tree, Work, "install --verbose"),
    ?assertEqual(Named, last_lines(Verbose, 2)),
    {1, "", Uninstalled} = ern(Tree, Work, "uninstall leaf"),
    ?assertEqual(lines_of("uninstall", [Unbuilt, "leaf 1.0.0 is uninstalled"]),
                 last_lines(Uninstalled, 2)),
    ?assertEqual([".unpack", "bar"], names(lib(Tree))),
    ?assertEqual(nomatch, binary:match(read(manifest(Tree)), <<"leaf">>)).

%% report §11.9: two installed packages that do not use each other, one of
%% which, written for an earlier release, no longer builds: `ern uninstall`
%% of the other takes it out and removes its pages, saying after the
%% build's errors that the broken one is written for an earlier release,
%% with a later one to install, and does not build, then that the package
%% is uninstalled, with status 1;
%% `ern install` of it again installs it and writes its pages, under
%% `--verbose` each page and the package's line before the broken
%% package's line and the last. The broken package and its page stay. A
%% regression test, written before the code, which put the package back
earlier_other_test_() ->
    {timeout, 120, fun earlier_other/0}.

earlier_other() ->
    Tree = installation(),
    Work = tmp(),
    leaf_with_inner(Work),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    package(Work, "bar", "0.1.0", [], "export fn three() : Int =\n    3\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    write(lib(Tree), "bar/package.conf", earlier_manifest_text()),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    Man3 = man3(Tree),
    Unbuilt = "bar 0.1.0 does not build; ern uninstall bar, or ern install a version that does",
    {1, "", Uninstalled} = ern(Tree, Work, "uninstall leaf"),
    %% the diagnostic ends in a blank line, and what follows it is compared
    %% whole
    [Diagnostic, After] = string:split(Uninstalled, "\n\n"),
    ?assert(lists:prefix(lib(Tree) ++ "/bar/src/bar.ern:2:5: ", Diagnostic)),
    ?assertEqual(lines_of("uninstall", ["bar 0.1.0 is written for ern " ++ earlier()
                                        ++ ", and this is ern " ++ ern_release:version_text()
                                        ++ "; install a later release of bar",
                                        Unbuilt, "leaf 1.0.0 is uninstalled"]),
                 After),
    ?assertEqual([".unpack", "bar"], names(lib(Tree))),
    ?assertEqual([Man3 ++ "/Ernest.Bar.3ern"], pages(Tree)),
    {1, "", Installed} = ern(Tree, Work, "install --verbose leaf"),
    ?assert(lists:suffix(said_lines(["wrote " ++ Man3 ++ "/Ernest.Leaf.3ern",
                                     "wrote " ++ Man3 ++ "/Ernest.Leaf.Inner.3ern",
                                     "installed leaf 1.0.0 as " ++ lib(Tree) ++ "/leaf"])
                         ++ lines([Unbuilt, "leaf 1.0.0 is installed"]),
                         Installed)),
    ?assertEqual([".unpack", "bar", "leaf"], names(lib(Tree))),
    ?assertEqual([Man3 ++ "/Ernest.Bar.3ern", Man3 ++ "/Ernest.Leaf.3ern",
                  Man3 ++ "/Ernest.Leaf.Inner.3ern"],
                 pages(Tree)).

%% report §11.9, §11.1: a package entered over an installed one it uses
%% that does not build: its modules are left uncompiled for that one's,
%% and the change is put back as where its module fails, the other's line
%% the one `ern install` with no argument says and then the entered
%% package's, what stays; the installed version, the manifest and the pages
%% stand as they stood. Written before the code, which let the change stand
uncompiled_entered_test_() ->
    {timeout, 120, fun uncompiled_entered/0}.

uncompiled_entered() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    package(Work, "leaf", "1.0.0", [{"bar", "0.2.0"}],
            "export fn one() : Int =\n    Bar.three() + 1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    Manifest = read(manifest(Tree)),
    Pages = [{Page, read(Page)} || Page <- pages(Tree)],
    package(Work, "leaf", "1.1.0", [{"bar", "0.2.0"}],
            "export fn one() : Int =\n    Bar.three() + 10\n"),
    {1, "", Said} = ern(Tree, Work, "install leaf"),
    ?assertEqual(lines(["bar 0.2.0 does not build; ern uninstall bar, or ern install a version"
                        " that does",
                        "leaf 1.1.0 does not build, and the installed leaf 1.0.0 stays"]),
                 last_lines(Said, 2)),
    ?assertEqual(<<"1.0.0\n">>, read(lib(Tree) ++ "/leaf/VERSION")),
    ?assertEqual(Manifest, read(manifest(Tree))),
    ?assertEqual([".unpack", "bar", "leaf"], names(lib(Tree))),
    ?assertEqual(Pages, [{Page, read(Page)} || Page <- pages(Tree)]).

%% report §11.9, §11.1: a package entered that uses an installed package
%% that does not build, beside another installed package that does not
%% build and does not use it, built after the one used and before the
%% package entered: the change is put back, and the last lines are in the
%% order the build took the packages, the package entered's, left
%% uncompiled, last. Written before the code, which said the package
%% entered's line directly after the line of the package it uses
uncompiled_entered_order_test_() ->
    {timeout, 120, fun uncompiled_entered_order/0}.

uncompiled_entered_order() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    package(Work, "zed", "0.1.0", [], "export fn five() : Int =\n    5\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install zed")),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    write(lib(Tree), "zed/src/zed.ern", "export fn five() : Int =\n    \"five\"\n"),
    package(Work, "leaf", "1.0.0", [{"bar", "0.2.0"}],
            "export fn one() : Int =\n    Bar.three() + 1\n"),
    {1, "", Said} = ern(Tree, Work, "install leaf"),
    ?assertEqual(lines(["bar 0.2.0 does not build; ern uninstall bar, or ern install a version"
                        " that does",
                        "zed 0.1.0 does not build; ern uninstall zed, or ern install a version"
                        " that does",
                        "leaf 1.0.0 does not build, and no leaf is installed"]),
                 last_lines(Said, 3)),
    ?assertEqual([".unpack", "bar", "zed"], names(lib(Tree))).

%% report §11.9, §11.1: a version entered over a package the manifest
%% names first, which newly uses two installed packages that do not build:
%% the build takes the two before it, in the manifest's order, and the
%% last lines follow, the package entered's last
first_entered_order_test_() ->
    {timeout, 120, fun first_entered_order/0}.

first_entered_order() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "top", "1.0.0", [], "export fn zero() : Int =\n    0\n"),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    [?assertEqual({0, "", ""}, ern(Tree, Work, "install " ++ Name))
     || Name <- ["top", "leaf", "bar"]],
    write(lib(Tree), "leaf/src/leaf.ern", "export fn one() : Int =\n    \"one\"\n"),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    package(Work, "top", "2.0.0", [{"bar", "0.2.0"}, {"leaf", "1.0.0"}],
            "export fn zero() : Int =\n    Bar.three() - Leaf.one()\n"),
    {1, "", Said} = ern(Tree, Work, "install top"),
    ?assertEqual(lines(["leaf 1.0.0 does not build; ern uninstall leaf, or ern install a version"
                        " that does",
                        "bar 0.2.0 does not build; ern uninstall bar, or ern install a version"
                        " that does",
                        "top 2.0.0 does not build, and the installed top 1.0.0 stays"]),
                 last_lines(Said, 3)),
    ?assertEqual(<<"1.0.0\n">>, read(lib(Tree) ++ "/top/VERSION")).

%% report §11.9, §11.1: a version that newly uses an installed package
%% that does not build, entered over one that built and used none: its
%% modules are left uncompiled, the change is put back, and the installed
%% version still builds and a program over it runs. Written before the
%% code, which let the change stand, so that the package that built before
%% the job was left uncompiled after it
newly_uses_broken_test_() ->
    {timeout, 120, fun newly_uses_broken/0}.

newly_uses_broken() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    write(Work, "main.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Leaf.one()))\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "build main.ern")),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    package(Work, "leaf", "1.1.0", [{"bar", "0.2.0"}],
            "export fn one() : Int =\n    Bar.three() + 10\n"),
    {1, "", Said} = ern(Tree, Work, "install leaf"),
    ?assertEqual("ern install: leaf 1.1.0 does not build, and the installed leaf 1.0.0 stays",
                 last_line(Said)),
    ?assertEqual(<<"1.0.0\n">>, read(lib(Tree) ++ "/leaf/VERSION")),
    ?assert(filelib:is_regular(lib(Tree) ++ "/leaf/build/leaf.erc")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "build main.ern")),
    ?assertEqual({0, "1\n", ""}, ern(Tree, Work, "run main.erc")).

%% report §11.9: the package entered does not build, and an installed
%% package that does not use it does not build either: the change is put
%% back, the entered package's line says what stays and the other's is the
%% line `ern install` with no argument says
entered_and_other_fail_test_() ->
    {timeout, 120, fun entered_and_other_fail/0}.

entered_and_other_fail() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    Manifest = read(manifest(Tree)),
    package(Work, "leaf", "1.1.0", [], "export fn one() : Int =\n    \"one\"\n"),
    {1, "", Said} = ern(Tree, Work, "install leaf"),
    ?assertEqual(lines(["bar 0.2.0 does not build; ern uninstall bar, or ern install a version"
                        " that does",
                        "leaf 1.1.0 does not build, and the installed leaf 1.0.0 stays"]),
                 last_lines(Said, 2)),
    ?assertEqual(<<"1.0.0\n">>, read(lib(Tree) ++ "/leaf/VERSION")),
    ?assertEqual(Manifest, read(manifest(Tree))),
    ?assertEqual([".unpack", "bar", "leaf"], names(lib(Tree))).

%% report §11.9: a version a package that uses it does not build over,
%% where an installed package that does not use it does not build either:
%% the change is put back, the user's line says what stays and its way out,
%% and the other's is the line `ern install` with no argument says
user_and_other_fail_test_() ->
    {timeout, 120, fun user_and_other_fail/0}.

user_and_other_fail() ->
    {Tree, Work} = leaf_and_mid(),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    write(lib(Tree), "bar/src/bar.ern", "export fn three() : Int =\n    \"three\"\n"),
    Manifest = read(manifest(Tree)),
    package(Work, "leaf2", "leaf", "2.0.0", [], "export fn one() : String =\n    \"one\"\n"),
    {1, "", Said} = ern(Tree, Work, "install leaf2"),
    ?assertEqual(lines(["mid 0.1.0 does not build over leaf 2.0.0, and the installed leaf 1.0.0"
                        " stays; ern uninstall mid first",
                        "bar 0.2.0 does not build; ern uninstall bar, or ern install a version"
                        " that does"]),
                 last_lines(Said, 2)),
    ?assertEqual(<<"1.0.0\n">>, read(lib(Tree) ++ "/leaf/VERSION")),
    ?assertEqual(Manifest, read(manifest(Tree))),
    ?assertEqual({0, "2\n", ""}, ern(Tree, Work, "run main.erc")).

%% report §11.9: the build's rules in the two jobs' words, which name no
%% manifest and speak of what is installed: a package that needs one not
%% installed, and one that needs a later version than is installed, each
%% refused with the way out, and the installation left as it stood
needs_test_() ->
    {timeout, 120, fun needs/0}.

needs() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "mid", "0.1.0", [{"leaf", "1.0.0"}], "export fn two() : Int =\n    2\n"),
    ?assertEqual({1, "", "ern install: mid 0.1.0 needs leaf from 1.0.0, and no leaf is installed;"
                         " ern install puts it there\n"},
                 ern(Tree, Work, "install mid")),
    ?assertEqual([".unpack"], names(lib(Tree))),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Manifest = read(manifest(Tree)),
    package(Work, "mid", "0.1.0", [{"leaf", "1.2.0"}], "export fn two() : Int =\n    2\n"),
    ?assertEqual({1, "", "ern install: mid 0.1.0 needs leaf from 1.2.0, and leaf 1.0.0 is"
                         " installed; ern install puts a later one there\n"},
                 ern(Tree, Work, "install mid")),
    ?assertEqual(Manifest, read(manifest(Tree))),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))).

%% report §11.9: where the entry of the package that needs another has a
%% `url`, the line ends with what to download in place of `ern install`
%% alone, for a package not installed and for one too early, each line with
%% its own entry's `url`: two installed packages whose manifests, changed by
%% hand, each need `leaf` at 1.2.0 from another place. The line that says
%% what stays gives no `url`
needs_url_test_() ->
    {timeout, 120, fun needs_url/0}.

needs_url() ->
    Tree = installation(),
    Work = tmp(),
    Needing = fun(Least, Url) ->
                  binary:replace(manifest_text([{"leaf", Least}]), <<"\"}]">>,
                                 iolist_to_binary(["\", \"url\": \"", Url, "\"}]"]))
              end,
    Near = "https://example.org/near/leaf.tar.gz",
    Far = "https://example.org/far/leaf.tar.gz",
    Mid = package(Work, "mid", "0.1.0", [], "export fn two() : Int =\n    2\n"),
    write(Mid, "package.conf", Needing("1.0.0", Near)),
    ?assertEqual({1, "", lines(["mid 0.1.0 needs leaf from 1.0.0, and no leaf is installed;"
                                " download " ++ Near ++ ", and ern install puts it there"])},
                 ern(Tree, Work, "install mid")),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    package(Work, "top", "0.1.0", [], "export fn three() : Int =\n    3\n"),
    [?assertEqual({0, "", ""}, ern(Tree, Work, "install " ++ Name))
     || Name <- ["leaf", "mid", "top"]],
    package(Work, "leaf", "0.9.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({1, "", lines(["mid 0.1.0 needs leaf from 1.0.0, and the installed leaf 1.0.0"
                                " stays"])},
                 ern(Tree, Work, "install leaf")),
    write(lib(Tree), "mid/package.conf", Needing("1.2.0", Near)),
    write(lib(Tree), "top/package.conf", Needing("1.2.0", Far)),
    ?assertEqual({1, "", lines([Name ++ " 0.1.0 needs leaf from 1.2.0, and leaf 1.0.0 is"
                                " installed; download " ++ Url ++ ", and ern install puts it there"
                                || {Name, Url} <- [{"mid", Near}, {"top", Far}]])},
                 ern(Tree, Work, "install")).

%% report §11.9: a package of the installation that is not under its `lib` is
%% refused by `ern install` and `ern uninstall` in the two jobs' words, with
%% no manifest and with the command that takes its entry out; that command
%% does so though the package is not there, and `ern install` of the
%% package's directory puts it back. A regression test: the line named the
%% manifest, and `ern install`, the job that had refused, as the way out
not_under_lib_test_() ->
    {timeout, 120, fun not_under_lib/0}.

not_under_lib() ->
    Tree = installation(),
    Work = tmp(),
    [begin
         package(Work, Name, "0.3.0", [], "export fn one() : Int =\n    1\n"),
         ?assertEqual({0, "", ""}, ern(Tree, Work, "install " ++ Name))
     end || Name <- ["leaf", "zeta"]],
    Moved = fun() ->
                ok = file:rename(lib(Tree) ++ "/zeta", filename:join(tmp(), "zeta")),
                [?assertEqual({1, "", "ern install: zeta 0.3.0 is not under " ++ lib(Tree)
                                      ++ "; ern uninstall zeta\n"},
                              ern(Tree, Work, Words)) || Words <- ["install", "install leaf"]]
            end,
    Moved(),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install zeta")),
    ?assertEqual({0, "", lines(["leaf 0.3.0 and zeta 0.3.0 are installed"])},
                 ern(Tree, Work, "install")),
    Moved(),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall zeta")),
    ?assertEqual({0, "", lines(["leaf 0.3.0 is installed"])}, ern(Tree, Work, "install")).

%% report §11.9, a regression test: a version of an installed package
%% earlier than the one an installed package needs is refused by one line,
%% which says what stays and not that the version refused is installed, and
%% the installation left as it stood, so that its packages build, which
%% `ern install` with no argument says by naming them
needs_later_than_entered_test_() ->
    {timeout, 120, fun needs_later_than_entered/0}.

needs_later_than_entered() ->
    {Tree, Work} = leaf_and_mid(),
    Manifest = read(manifest(Tree)),
    Names = names(lib(Tree)),
    package(Work, "leaf", "0.9.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({1, "", "ern install: mid 0.1.0 needs leaf from 1.0.0, and the installed leaf"
                         " 1.0.0 stays\n"},
                 ern(Tree, Work, "install leaf")),
    ?assertEqual(Manifest, read(manifest(Tree))),
    ?assertEqual(Names, names(lib(Tree))),
    ?assertEqual({0, "", lines(["leaf 1.0.0 and mid 0.1.0 are installed"])},
                 ern(Tree, Work, "install")).

%% report §11.9: a package whose `ernest` names a release of an earlier
%% major than the running `ern`'s and whose module does not compile,
%% entered over the installed one of its version: after the build's errors
%% the line that says so, naming the package and the version text whole
%% and ending with installing a later release of it, then the last line,
%% what stays, the installed package as it stood
earlier_package_test_() ->
    {timeout, 120, fun earlier_package/0}.

earlier_package() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    \"one\"\n"),
    write(Leaf, "package.conf", earlier_manifest_text()),
    {1, "", Said} = ern(Tree, Work, "install leaf"),
    %% the diagnostic ends in a blank line, and what follows it is compared
    %% whole
    [Diagnostic, After] = string:split(Said, "\n\n"),
    ?assert(lists:prefix("leaf/src/leaf.ern:2:5: ", Diagnostic)),
    ?assertEqual(lines(["leaf 1.0.0 is written for ern " ++ earlier() ++ ", and this is ern "
                        ++ ern_release:version_text() ++ "; install a later release of leaf",
                        "leaf 1.0.0 does not build, and the installed leaf 1.0.0 stays"]),
                 After),
    ?assertEqual(<<"export fn one() : Int =\n    1\n">>, read(lib(Tree) ++ "/leaf/src/leaf.ern")).

%% report §11.9: a package whose own `ernest` names a later release than
%% the running `ern`'s is refused by the build in the two jobs' words, and
%% the installation left as it stood; the package refused is the one
%% entered, whose change the refusal puts back, so its line names no `ern
%% uninstall`
later_package_test_() ->
    {timeout, 120, fun later_package/0}.

later_package() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "package.conf", later_manifest_text()),
    ?assertEqual({1, "", lines(["leaf 1.0.0 is written for ern from " ++ later() ++ ", and this"
                                " is ern " ++ ern_release:version_text()])},
                 ern(Tree, Work, "install leaf")),
    ?assertEqual([".unpack"], names(lib(Tree))).

%% report §11.9: `ern install` over an installation whose build refuses
%% two of its packages puts its change back, since the package it entered
%% was never compiled: the build's refusals are its last lines, with status
%% 1, each of a package other than the one entered, written for a later
%% release, ending with the command that removes it, and a new package is
%% not installed, and a version of an installed package leaves the
%% installed one standing, the manifest, `lib` and the pages as they stood
install_refused_test_() ->
    {timeout, 120, fun install_refused/0}.

install_refused() ->
    {Tree, Work} = later_leaf_and_bar(),
    Manifest = read(manifest(Tree)),
    Pages = [{Page, read(Page)} || Page <- pages(Tree)],
    package(Work, "tip", "1.0.0", [], "export fn four() : Int =\n    4\n"),
    ?assertEqual({1, "", lines([written_later("leaf 1.0.0"), written_later("bar 0.2.0")])},
                 ern(Tree, Work, "install tip")),
    package(Work, "bar", "0.3.0", [], "export fn three() : Int =\n    3\n"),
    ?assertEqual({1, "", lines([written_later("leaf 1.0.0")])}, ern(Tree, Work, "install bar")),
    ?assertEqual(<<"0.2.0\n">>, read(lib(Tree) ++ "/bar/VERSION")),
    ?assertEqual(later_manifest_text(), read(lib(Tree) ++ "/bar/package.conf")),
    ?assertEqual(Manifest, read(manifest(Tree))),
    ?assertEqual([".unpack", "bar", "leaf", "mid"], names(lib(Tree))),
    ?assertEqual(Pages, [{Page, read(Page)} || Page <- pages(Tree)]).

%%
%% An archive
%%

%% report §11.9: a package entered from its archive, named as `ern unpack`
%% reads one: the archive copied into `lib`, the package unpacked there,
%% and the entry holding the archive's SHA-256; an archive not so named,
%% one that holds no manifest, one whose `VERSION` says another version than
%% its name, one that holds nothing of the package's directory, in one line,
%% and one that holds a name longer than 4,096 bytes are refused, naming the
%% archive given, and the archive path that names nothing as §11
%% refuses it
archive_test_() ->
    {timeout, 120, fun archive_form/0}.

archive_form() ->
    Tree = installation(),
    Work = tmp(),
    Bytes = archive(Work, "leaf", "1.0.0", "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", "installed leaf 1.0.0 as " ++ lib(Tree) ++ "/leaf\n"},
                 last_said(ern(Tree, Work, "install --verbose leaf-1.0.0.tar.gz"))),
    ?assertEqual(Bytes, read(lib(Tree) ++ "/leaf-1.0.0.tar.gz")),
    ?assertEqual([man3(Tree) ++ "/Ernest.Leaf.3ern"], pages(Tree)),
    ?assertEqual([".unpack", "leaf", "leaf-1.0.0.tar.gz"], names(lib(Tree))),
    ?assertMatch({match, _},
                 re:run(read(manifest(Tree)), "\"sha256\": \"" ++ digest(Bytes) ++ "\"")),
    ok = file:rename(Work ++ "/leaf-1.0.0.tar.gz", Work ++ "/leaf.tgz"),
    ?assertEqual({1, "", "ern install: leaf.tgz is not named name-version.tar.gz, as a package's"
                         " archive is\n"},
                 ern(Tree, Work, "install leaf.tgz")),
    ?assertEqual({1, "", "ern install: nosuch-1.0.0.tar.gz: no such file or directory\n"},
                 ern(Tree, Work, "install nosuch-1.0.0.tar.gz")),
    tar(Work ++ "/tip-1.0.0.tar.gz",
        [{"tip-1.0.0/VERSION", <<"1.1.0\n">>},
         {"tip-1.0.0/src/tip.ern", <<"export fn two() : Int =\n    2\n">>}]),
    ?assertEqual({1, "", lines(["tip-1.0.0.tar.gz: holds no package.conf",
                                "tip-1.0.0.tar.gz: holds tip 1.1.0, and its name says 1.0.0"])},
                 ern(Tree, Work, "install tip-1.0.0.tar.gz")),
    tar(Work ++ "/tag-1.0.0.tar.gz",
        [{"ernest-tag-1.0.0/package.conf", manifest_text([])},
         {"ernest-tag-1.0.0/VERSION", <<"1.0.0\n">>}]),
    ?assertEqual({1, "", "ern install: tag-1.0.0.tar.gz: holds ernest-tag-1.0.0, and no"
                         " tag-1.0.0\n"},
                 ern(Tree, Work, "install tag-1.0.0.tar.gz")),
    tar(Work ++ "/long-1.0.0.tar.gz",
        [{"long-1.0.0/package.conf", manifest_text([])},
         {"long-1.0.0/VERSION", <<"1.0.0\n">>},
         {"long-1.0.0/src/long.ern", <<"export fn two() : Int =\n    2\n">>},
         {"long-1.0.0/build/" ++ lists:duplicate(4097 - 17, $x), <<"x">>}]),
    ?assertEqual({1, "", "ern install: long-1.0.0.tar.gz: file name too long\n"},
                 ern(Tree, Work, "install long-1.0.0.tar.gz")),
    ?assertEqual([".unpack", "leaf", "leaf-1.0.0.tar.gz"], names(lib(Tree))).

%% report §11.9: `ern install` given an archive unpacks it by `ern
%% unpack`'s rules, and so no member under its directory's `build`: the
%% installed package's `build` holds what its build compiled from `src`
%% alone, and a program over it runs the source's code. Written before the
%% code, which unpacked them and left the archive's `.beam` in the build
archive_build_test_() ->
    {timeout, 120, fun archive_build/0}.

archive_build() ->
    Tree = installation(),
    Work = tmp(),
    tar(Work ++ "/leaf-1.0.0.tar.gz",
        [{"leaf-1.0.0/package.conf", manifest_text([])},
         {"leaf-1.0.0/VERSION", <<"1.0.0\n">>},
         {"leaf-1.0.0/src/leaf.ern", <<"export fn one() : Int =\n    1\n">>},
         {"leaf-1.0.0/build/leaf.erc", <<"shipped">>},
         {"leaf-1.0.0/build/util.beam", <<"beam">>}]),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf-1.0.0.tar.gz")),
    ?assertEqual(["leaf.erc"], names(lib(Tree) ++ "/leaf/build")),
    ?assertNotEqual(<<"shipped">>, read(lib(Tree) ++ "/leaf/build/leaf.erc")),
    write(Work, "main.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Leaf.one()))\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "build main.ern")),
    ?assertEqual({0, "1\n", ""}, ern(Tree, Work, "run main.erc")).

%% report §11.9, §11.2: an archive's `ebin` is held to `ern unpack`'s tests
%% against every other installed package's, and to the host's modules and
%% the units' names, a line each that names the archive given, and nothing
%% of it is installed
archive_ebin_test_() ->
    {timeout, 120, fun archive_ebin/0}.

archive_ebin() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "ebin/ern_shared_util.beam", <<"beam">>),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    tar(Work ++ "/mid-0.1.0.tar.gz",
        [{"mid-0.1.0/package.conf", manifest_text([])},
         {"mid-0.1.0/VERSION", <<"0.1.0\n">>},
         {"mid-0.1.0/src/mid.ern", <<"export fn two() : Int =\n    2\n">>}
         | [{"mid-0.1.0/ebin/" ++ Name, <<"beam">>}
            || Name <- ["lists.beam", "ern@mid.beam", "ern_shared_util.beam"]]]),
    Archive = "mid-0.1.0.tar.gz: ",
    ?assertEqual({1, "", lines([Archive ++ "lists.beam is the host's own module, which is found"
                                " first",
                                Archive ++ "ern@mid.beam is named as a unit is",
                                Archive ++ "ern_shared_util.beam is leaf's too, and the host"
                                " loads one"])},
                 ern(Tree, Work, "install mid-0.1.0.tar.gz")),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))).

%%
%% A directory's refusals
%%

%% report §11.9, §11: a package's directory held to its three files, its
%% `VERSION`'s form, one namespace at the top of its `src`, a name no entry
%% may give, and a copy of directories and regular files alone, a link and
%% a named pipe refused; every refusal a line, each path outside the
%% working directory written whole, and no package or manifest written; an
%% address, `https://` or `http://`, refused as it was given before the
%% installation's package is made, and `./https:` taken as a path
directory_refusals_test_() ->
    {timeout, 120, fun directory_refusals/0}.

directory_refusals() ->
    Tree = installation(),
    Work = tmp(),
    [?assertEqual({1, "", lines([address_refusal(Address)])},
                  ern(Tree, Work, "install " ++ Address))
     || Address <- ["https://example.org/epx/epx-0.3.0.tar.gz",
                    "http://example.org/epx/epx-0.3.0.tar.gz"]],
    ?assertNot(filelib:is_dir(Tree ++ "/build/package")),
    write(Work ++ "/https:", "package.conf", manifest_text([])),
    ?assertEqual({1, "", lines(["https:: holds no VERSION", "https:: holds no src"])},
                 ern(Tree, Work, "install ./https:")),
    Bare = Work ++ "/bare",
    write(Bare, "package.conf", manifest_text([])),
    ?assertEqual({1, "", lines(["bare: holds no VERSION", "bare: holds no src"])},
                 ern(Tree, Work, "install bare")),
    Two = package(Work, "two", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Two, "VERSION", "1.0\n"),
    write(Two, "src/util.ern", "export fn u() : Int =\n    1\n"),
    ?assertEqual({1, "", lines(["two/VERSION is not one line that holds a version",
                                "two/src holds Two and Util at its top, and a package provides one"
                                " namespace and what stands under it"])},
                 ern(Tree, Work, "install two")),
    Empty = package(Work, "empty", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ok = file:delete(Empty ++ "/src/empty.ern"),
    ?assertEqual({1, "", lines(["empty/src holds no module"])}, ern(Tree, Work, "install empty")),
    package(Work, "json", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({1, "", lines(["json/src: the package json names Json, which a library of the"
                                " toolchain's own provides"])},
                 ern(Tree, Work, "install json")),
    Linked = package(Work, "linked", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Linked, "priv/real.so", <<"so">>),
    ok = file:make_symlink("real.so", Linked ++ "/priv/libx.so"),
    "" = os:cmd("mkfifo '" ++ Linked ++ "/priv/fifo'"),
    ?assertEqual({1, "", lines(["linked/priv/fifo is neither a directory nor a regular file",
                                "linked/priv/libx.so is neither a directory nor a regular file"])},
                 ern(Tree, Work, "install linked")),
    Outside = tmp(),
    ?assertEqual({1, "", lines([Work ++ "/bare: holds no VERSION", Work ++ "/bare: holds no src"])},
                 ern(Tree, Outside, "install " ++ Work ++ "/bare")),
    ?assertEqual([".unpack"], names(lib(Tree))),
    ?assertNot(filelib:is_file(manifest(Tree))).

%% report §11, §11.9: an empty path names nothing and is refused so, as
%% every job refuses one, though the working directory holds a package,
%% which is not installed
empty_path_test_() ->
    {timeout, 120, fun empty_path/0}.

empty_path() ->
    Tree = installation(),
    Leaf = package(tmp(), "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({1, "", "ern install: : no such file or directory\n"},
                 ern(Tree, Leaf, "install ''")),
    ?assertEqual([".unpack"], names(lib(Tree))),
    ?assertEqual({0, "", lines(["no package is installed; ern install dir installs one"])},
                 ern(Tree, Leaf, "install")).

%% report §11.9: the job reads at most 4 KiB of a `VERSION`, a longer one
%% not of its form, of a package's directory and of its archive, and
%% refuses a manifest larger than 1 MiB as `ern build` does, in its own
%% name: the installation's, which `ern uninstall` reads too, and a
%% package's, which its build reads, each read no further
bounded_reads_test_() ->
    {timeout, 120, fun bounded_reads/0}.

bounded_reads() ->
    Tree = installation(),
    Work = tmp(),
    Long = ["1", lists:duplicate(4097 - 6, $0), ".0.0\n"],
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "VERSION", Long),
    ?assertEqual({1, "", lines(["leaf/VERSION is not one line that holds a version"])},
                 ern(Tree, Work, "install leaf")),
    tar(Work ++ "/tip-1.0.0.tar.gz",
        [{"tip-1.0.0/package.conf", manifest_text([])},
         {"tip-1.0.0/VERSION", Long},
         {"tip-1.0.0/src/tip.ern", <<"export fn two() : Int =\n    2\n">>}]),
    ?assertEqual({1, "", lines(["tip-1.0.0.tar.gz: tip-1.0.0/VERSION is not one line that holds a"
                                " version"])},
                 ern(Tree, Work, "install tip-1.0.0.tar.gz")),
    Large = [binary:copy(<<" ">>, 1 bsl 20), manifest_text([])],
    Big = package(Work, "big", "1.0.0", [], "export fn three() : Int =\n    3\n"),
    write(Big, "package.conf", Large),
    ?assertEqual({1, "", lines(["big/package.conf: larger than 1 MiB"])},
                 ern(Tree, Work, "install big")),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    write(Tree ++ "/build/package", "package.conf", Large),
    Refused = manifest(Tree) ++ ": larger than 1 MiB",
    ?assertEqual({1, "", lines([Refused])}, ern(Tree, Work, "install leaf")),
    ?assertEqual({1, "", lines_of("uninstall", [Refused])}, ern(Tree, Work, "uninstall leaf")).

%% report §11.9: the copy of a package's directory passes over a name that
%% begins with a dot, at every depth, a file, a directory or a link alike,
%% an editor's lock link among them, and says nothing of it; a link of any
%% other name is refused as the job lists it
dot_names_test_() ->
    {timeout, 120, fun dot_names/0}.

dot_names() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ok = file:make_symlink("user@host.123:456", Leaf ++ "/src/.#lockp.ern"),
    write(Leaf, "src/.cache/notes.txt", <<"notes">>),
    write(Leaf, "priv/.keep", <<>>),
    write(Leaf, "priv/real.so", <<"so">>),
    ok = file:make_symlink("real.so", Leaf ++ "/priv/libx.so"),
    ok = file:make_symlink("real.so", Leaf ++ "/priv/.libx.so"),
    ?assertEqual({1, "", lines(["leaf/priv/libx.so is neither a directory nor a regular file"])},
                 ern(Tree, Work, "install leaf")),
    ok = file:delete(Leaf ++ "/priv/libx.so"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    ?assertEqual(["VERSION", "build", "build/leaf.erc", "package.conf", "priv", "priv/real.so",
                  "src", "src/leaf.ern"],
                 every_name(lib(Tree) ++ "/leaf")).

%% report §11.9, §11: the copy of a package's directory takes every
%% regular file at its top beside `src`, its license and its notices among
%% them, and passes over a name that begins with a dot, a link, a file
%% named `build` in any case of its letters, and a directory other than
%% `src`, `ebin` and `priv` there, saying nothing of them; the install of
%% the package's archive installs the same files, the license and the
%% notices among them and no `BUILD`; a `package.conf` that is a link is
%% refused as the job lists it, one that is a directory before anything is
%% copied, as §11 refuses a path to read that is no regular file, and a
%% `VERSION` that is a directory as one that holds no version
top_files_test_() ->
    {timeout, 120, fun top_files/0}.

top_files() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    Notices = [{"LICENSE", <<"MIT\n">>}, {"THIRD_PARTY_LICENSES", <<"ISC\n">>}],
    [write(Leaf, Name, Bytes) || {Name, Bytes} <- Notices],
    write(Leaf, "README.md", <<"# leaf\n">>),
    write(Leaf, "Makefile", <<"all:\n">>),
    [write(Leaf, Name, <<"ern_package()\n">>) || Name <- ["BUILD", "Build"]],
    write(Leaf, ".gitignore", <<"build\n">>),
    write(Leaf, "docs/guide.md", <<"guide\n">>),
    ok = file:make_symlink("LICENSE", Leaf ++ "/COPYING"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Installed = lib(Tree) ++ "/leaf",
    Names = every_name(Installed),
    ?assertEqual(["LICENSE", "Makefile", "README.md", "THIRD_PARTY_LICENSES", "VERSION", "build",
                  "build/leaf.erc", "package.conf", "src", "src/leaf.ern"],
                 Names),
    ?assertEqual(Notices, [{Name, read(Installed ++ "/" ++ Name)} || {Name, _} <- Notices]),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall leaf")),
    tar(Work ++ "/leaf-1.0.0.tar.gz",
        [{"leaf-1.0.0/" ++ Name, read(Leaf ++ "/" ++ Name)}
         || Name <- ["package.conf", "VERSION", "src/leaf.ern", "LICENSE", "THIRD_PARTY_LICENSES",
                     "README.md", "Makefile", "BUILD", "Build"]]),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf-1.0.0.tar.gz")),
    ?assertEqual(Names, every_name(Installed)),
    ?assertEqual(Notices, [{Name, read(Installed ++ "/" ++ Name)} || {Name, _} <- Notices]),
    Linked = package(Work, "linked", "1.0.0", [], "export fn two() : Int =\n    2\n"),
    ok = file:rename(Linked ++ "/package.conf", Linked ++ "/real.conf"),
    ok = file:make_symlink("real.conf", Linked ++ "/package.conf"),
    ?assertEqual({1, "", lines(["linked/package.conf is neither a directory nor a regular file"])},
                 ern(Tree, Work, "install linked")),
    Conf = package(Work, "conf", "1.0.0", [], "export fn three() : Int =\n    3\n"),
    ok = file:delete(Conf ++ "/package.conf"),
    write(Conf, "package.conf/inner.conf", manifest_text([])),
    ?assertEqual({1, "", lines(["conf/package.conf: is no regular file"])},
                 ern(Tree, Work, "install conf")),
    Outside = tmp(),
    ?assertEqual({1, "", lines([Conf ++ "/package.conf: is no regular file"])},
                 ern(Tree, Outside, "install " ++ Conf)),
    Version = package(Work, "version", "1.0.0", [], "export fn four() : Int =\n    4\n"),
    ok = file:delete(Version ++ "/VERSION"),
    write(Version, "VERSION/inner", <<"1.0.0\n">>),
    ?assertEqual({1, "", lines(["version/VERSION is not one line that holds a version"])},
                 ern(Tree, Work, "install version")),
    ?assertEqual([".unpack", "leaf", "leaf-1.0.0.tar.gz"], names(lib(Tree))).

%% report §11.9: a `package.conf` or a `VERSION` that is neither a
%% directory nor a regular file, a named pipe or a link to nothing, is
%% refused in one line, the kind's, and one the job cannot read with the
%% host's reason alone. A regression test: such a `VERSION` was said
%% first to be not of its form
top_files_unreadable_test_() ->
    {timeout, 120, fun top_files_unreadable/0}.

top_files_unreadable() ->
    Tree = installation(),
    Work = tmp(),
    Kinds = [{"fifo", fun(Path) -> "" = os:cmd("mkfifo '" ++ Path ++ "'") end},
             {"dangling", fun(Path) -> ok = file:make_symlink("nothing", Path) end}],
    [begin
         Package = package(Work, Kind, "1.0.0", [], "export fn one() : Int =\n    1\n"),
         Path = Package ++ "/" ++ Name,
         ok = file:delete(Path),
         Make(Path),
         ?assertEqual({1, "", lines([Kind ++ "/" ++ Name
                                     ++ " is neither a directory nor a regular file"])},
                      ern(Tree, Work, "install " ++ Kind))
     end || {Kind, Make} <- Kinds, Name <- ["package.conf", "VERSION"]],
    [begin
         Package = package(Work, "closed", "1.0.0", [], "export fn one() : Int =\n    1\n"),
         ok = file:change_mode(Package ++ "/" ++ Name, 8#000),
         ?assertEqual({1, "", lines(["closed/" ++ Name ++ ": permission denied"])},
                      ern(Tree, Work, "install closed"))
     end || Name <- ["package.conf", "VERSION"]],
    ?assertEqual([".unpack"], names(lib(Tree))).

%% report §11.9: the copy of a package's directory leaves out a file at its
%% top that some user may not read, so that the installation makes none
%% readable that was not, and names it, and passes over, saying nothing, one
%% named `build`, where the installation builds the package, and one whose
%% name begins with a dot; `package.conf` and `VERSION` are copied whatever
%% their modes. A `src`, an `ebin` or a `priv` at the
%% top that is no directory is refused, a line each: a link, a named pipe
%% or a regular file. A regression test: a private file was installed
%% 0644, a file named `build` failed the install naming the installation's
%% path, and an `ebin` or a `priv` that is a regular file was installed.
%% That a file left out is named is one too
top_files_unread_test_() ->
    {timeout, 120, fun top_files_unread/0}.

top_files_unread() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    Modes = [{"LICENSE", 8#644}, {"NOTICE", 8#444}, {"key.pem", 8#600}, {"group.txt", 8#640},
             {"build", 8#700}, {".private", 8#600}],
    [ok = file:change_mode(write(Leaf, Name, <<"x\n">>), Mode) || {Name, Mode} <- Modes],
    [ok = file:change_mode(Leaf ++ Name, 8#600) || Name <- ["/package.conf", "/VERSION"]],
    LeftOut = ["leaf/group.txt is left out, since not every user may read it",
               "leaf/key.pem is left out, since not every user may read it"],
    ?assertEqual({0, "", lines(LeftOut)}, ern(Tree, Work, "install leaf")),
    write(Leaf, "VERSION", "1.0.1\n"),
    ?assertEqual({0, "", lines(LeftOut ++ ["leaf 1.0.1 is installed in place of 1.0.0"])},
                 ern(Tree, Work, "install leaf")),
    ?assertEqual(["LICENSE", "NOTICE", "VERSION", "build", "build/leaf.erc", "package.conf", "src",
                  "src/leaf.ern"],
                 every_name(lib(Tree) ++ "/leaf")),
    Linked = package(Work, "linked", "1.0.0", [], "export fn two() : Int =\n    2\n"),
    ok = file:rename(Linked ++ "/src", Linked ++ "/source"),
    ok = file:make_symlink("source", Linked ++ "/src"),
    ok = file:make_symlink("source", Linked ++ "/priv"),
    "" = os:cmd("mkfifo '" ++ Linked ++ "/ebin'"),
    ?assertEqual({1, "", lines(["linked/ebin is neither a directory nor a regular file",
                                "linked/priv is neither a directory nor a regular file",
                                "linked/src is neither a directory nor a regular file"])},
                 ern(Tree, Work, "install linked")),
    Flat = package(Work, "flat", "1.0.0", [], "export fn three() : Int =\n    3\n"),
    write(Flat, "ebin", <<"beam">>),
    write(Flat, "priv", <<"so">>),
    ?assertEqual({1, "", lines(["flat/ebin: not a directory", "flat/priv: not a directory"])},
                 ern(Tree, Work, "install flat")),
    Plain = package(Work, "plain", "1.0.0", [], "export fn four() : Int =\n    4\n"),
    ok = file:del_dir_r(Plain ++ "/src"),
    write(Plain, "src", <<"source">>),
    ?assertEqual({1, "", lines(["plain/src: not a directory"])},
                 ern(Tree, Work, "install plain")),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))).

%% report §11.9: a directory the copy of a package's directory takes that
%% not every user may read and enter, `ebin` at the top among them, and a
%% file beneath the top that not every user may read are refused, a line
%% each in the order the job lists them, a directory's before what it
%% holds, a directory's in its own words, and nothing is written; after
%% them a line names the command that opens them, which is run here, and
%% the package is then installed. A regression test: a private file beneath
%% the top was installed for every user to read, a directory was refused in
%% a file's words, and no line named the command
unread_below_test_() ->
    {timeout, 120, fun unread_below/0}.

unread_below() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    [write(Leaf, Name, <<"x\n">>)
     || Name <- ["priv/key.pem", "priv/group.txt", "priv/inner/open.txt"]],
    [ok = filelib:ensure_path(Leaf ++ Name) || Name <- ["/ebin", "/priv/listed", "/priv/entered"]],
    Files = [{"priv/key.pem", 8#600}, {"priv/group.txt", 8#640}, {"src/leaf.ern", 8#600}],
    Directories = [{"ebin", 8#700}, {"priv/inner", 8#750}, {"priv/listed", 8#751},
                   {"priv/entered", 8#754}],
    [ok = file:change_mode(Leaf ++ "/" ++ Name, Mode) || {Name, Mode} <- Files ++ Directories],
    ?assertEqual({1, "", lines(["leaf/ebin may not be read and entered by every user",
                                "leaf/priv/entered may not be read and entered by every user",
                                "leaf/priv/group.txt may not be read by every user",
                                "leaf/priv/inner may not be read and entered by every user",
                                "leaf/priv/key.pem may not be read by every user",
                                "leaf/priv/listed may not be read and entered by every user",
                                "leaf/src/leaf.ern may not be read by every user",
                                "chmod -R go+rX leaf/ebin leaf/priv leaf/src lets every user"
                                " read everything there"])},
                 ern(Tree, Work, "install leaf")),
    ?assertEqual([".unpack"], names(lib(Tree))),
    ?assertNot(filelib:is_file(manifest(Tree))),
    "" = os:cmd("cd '" ++ Work ++ "' && chmod -R go+rX leaf/ebin leaf/priv leaf/src"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    ?assertEqual(["VERSION", "build", "build/leaf.erc", "ebin", "package.conf", "priv",
                  "priv/entered", "priv/group.txt", "priv/inner", "priv/inner/open.txt",
                  "priv/key.pem", "priv/listed", "src", "src/leaf.ern"],
                 every_name(lib(Tree) ++ "/leaf")).

%% report §11.7, §11.9: the command that opens a directory's files writes
%% each path as a word of it, between single quotes where a shell would read
%% it otherwise and with `./` before one that begins with `-`, and is left
%% out where the job escapes a character of one; the first, run, opens the
%% files, and the package is installed. A regression test: a path with a
%% space named other files, and one with `$(` ran what stood in it
opening_quoted_test_() ->
    {timeout, 120, fun opening_quoted/0}.

opening_quoted() ->
    Tree = installation(),
    Work = tmp(),
    Refused = fun(Name) ->
                  Leaf = package(Work, Name, "leaf", "1.0.0", [],
                                 "export fn one() : Int =\n    1\n"),
                  ok = filelib:ensure_path(Leaf ++ "/priv"),
                  ok = file:change_mode(Leaf ++ "/priv", 8#700),
                  {1, "", Error} = ern(Tree, Work, "install './" ++ Name ++ "'"),
                  Error
              end,
    Closed = " may not be read and entered by every user",
    [?assertEqual(lines([Named ++ "/priv" ++ Closed,
                         "chmod -R go+rX " ++ Word ++ " lets every user read everything there"]),
                  Refused(Name))
     || {Name, Named, Word} <- [{"my leaf", "my leaf", "'my leaf/priv'"},
                                {"$(touch pwned)", "$(touch pwned)", "'$(touch pwned)/priv'"},
                                {"-leaf", "-leaf", "./-leaf/priv"}]],
    ?assertEqual(lines(["a\\x1Bb/priv" ++ Closed]), Refused("a\eb")),
    "" = os:cmd("cd '" ++ Work ++ "' && chmod -R go+rX '$(touch pwned)/priv'"),
    ?assertNot(filelib:is_file(Work ++ "/pwned")).

%% report §11.9, §11.2: a package's `ebin` is held to `ern unpack`'s tests
%% against every other installed package's, and to the host's modules and
%% the units' names, a line each. A package that is installed, given
%% without its `src` or with two namespaces there, has no name to tell it
%% from the others by, and is refused for that alone, a regression test:
%% its own `.beam` was said to be another's
ebin_test_() ->
    {timeout, 120, fun ebin/0}.

ebin() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "ebin/ern_shared_util.beam", <<"beam">>),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Mid = package(Work, "mid", "0.1.0", [], "export fn two() : Int =\n    2\n"),
    write(Mid, "ebin/ern_shared_util.beam", <<"beam">>),
    write(Mid, "ebin/lists.beam", <<"beam">>),
    write(Mid, "ebin/ern@mid.beam", <<"beam">>),
    ?assertEqual({1, "", lines(["mid: ern@mid.beam is named as a unit is",
                                "mid: lists.beam is the host's own module, which is found first",
                                "mid: ern_shared_util.beam is leaf's too, and the host loads"
                                " one"])},
                 ern(Tree, Work, "install mid")),
    write(Leaf, "src/other.ern", "export fn three() : Int =\n    3\n"),
    ?assertEqual({1, "", lines(["leaf/src holds Leaf and Other at its top, and a package provides"
                                " one namespace and what stands under it"])},
                 ern(Tree, Work, "install leaf")),
    ok = file:del_dir_r(Leaf ++ "/src"),
    ?assertEqual({1, "", lines(["leaf: holds no src"])}, ern(Tree, Work, "install leaf")),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))).

%% report §11.9: an application that an installed package and an option
%% both hold is refused with the package named as an installed one, since
%% the program names none, and with the way out. A regression test: it was
%% called the named package
installed_application_test_() ->
    {timeout, 120, fun installed_application/0}.

installed_application() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "ebin/ern_installed_leaf.beam", <<"beam">>),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    write(Work, "main.ern",
          "export fn main() : Unit =\n    Io.println(Int.toString(Leaf.one()))\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "build main.ern")),
    ok = filelib:ensure_path(Work ++ "/erl/leaf/ebin"),
    ?assertEqual({1, "", "ern run: erl/leaf, under --libs-dir, and the installed package "
                         ++ lib(Tree) ++ "/leaf both hold the application leaf, and the host loads"
                         " one; leave out --libs-dir erl, or take leaf out of it\n"},
                 ern(Tree, Work, "run --libs-dir erl main.erc")).

%%
%% C that is not built
%%

%% report §11.9, §11.7: a package's directory that holds `c_src`, and no
%% `priv` or an empty one, is installed with its `c_src`, a name there that
%% begins with a dot left out, and the job says that its C is not built, with
%% the path in the installation, a word of the command between quotes where
%% it holds a blank. `ern install` with no argument says it before the line
%% that names the packages. The command, run as it is said, builds the C,
%% after which the job says nothing of it. An install over that package says
%% it before its last line, and `ern uninstall` never
c_not_built_test_() ->
    {timeout, 120, fun c_not_built/0}.

c_not_built() ->
    Tree = ern_helpers:installation(filename:join(tmp(), "my prefix"), none),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "c_src/Makefile", makefile()),
    write(Leaf, "c_src/leaf.c", <<"int one;\n">>),
    write(Leaf, "c_src/.hidden", <<"x">>),
    Installed = lib(Tree) ++ "/leaf",
    Command = "make -C '" ++ Installed ++ "/c_src'",
    Said = Installed ++ " holds C that is not built; " ++ Command ++ " builds it",
    Held = ["VERSION", "build", "build/leaf.erc", "c_src", "c_src/Makefile", "c_src/leaf.c",
            "package.conf"],
    ?assertEqual({0, "", lines([Said])}, ern(Tree, Work, "install leaf")),
    ?assertEqual(Held ++ ["src", "src/leaf.ern"], every_name(Installed)),
    write(Leaf, "VERSION", "1.1.0\n"),
    ok = file:make_dir(Leaf ++ "/priv"),
    ok = file:change_mode(Leaf ++ "/priv", 8#755),
    ?assertEqual({0, "", lines([Said, "leaf 1.1.0 is installed in place of 1.0.0"])},
                 ern(Tree, Work, "install leaf")),
    ?assertEqual(Held ++ ["priv", "src", "src/leaf.ern"], every_name(Installed)),
    ?assertEqual({0, "", lines([Said, "leaf 1.1.0 is installed"])}, ern(Tree, Work, "install")),
    os:cmd(Command),
    ?assertEqual(["nif.so"], names(Installed ++ "/priv")),
    ?assertEqual({0, "", lines(["leaf 1.1.0 is installed"])}, ern(Tree, Work, "install")),
    ?assertEqual({0, "", lines([Said, "leaf 1.1.0 is installed in place of another 1.1.0"])},
                 ern(Tree, Work, "install leaf")),
    package(Work, "mid", "0.1.0", [], "export fn two() : Int =\n    2\n"),
    ?assertEqual({0, "", lines([Said])}, ern(Tree, Work, "install mid")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall mid")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall leaf")).

%% report §11.9: where the job escapes a character of the path, no command
%% can be typed from its line, and the line names none
c_not_built_escaped_test_() ->
    {timeout, 120, fun c_not_built_escaped/0}.

c_not_built_escaped() ->
    Tree = ern_helpers:installation(filename:join(tmp(), "a\eb"), none),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "c_src/Makefile", makefile()),
    Shown = string:replace(lib(Tree), "\e", "\\x1B"),
    ?assertEqual({0, "", lines([[Shown, "/leaf holds C that is not built"]])},
                 ern(Tree, Work, "install leaf")).

%% report §11.9: `ern install` says each installed package whose C is not
%% built, in order by name and not by the manifest's, entered from an
%% archive too: after the line of a package that does not build, after the
%% refusal of a page, and before its last line, with an argument and with
%% none, and where it may not write the installation, with status 0
c_not_built_lines_test_() ->
    {timeout, 120, fun c_not_built_lines/0}.

c_not_built_lines() ->
    Tree = installation(),
    Work = tmp(),
    tar(Work ++ "/leaf-1.0.0.tar.gz",
        [{"leaf-1.0.0/package.conf", manifest_text([])},
         {"leaf-1.0.0/VERSION", <<"1.0.0\n">>},
         {"leaf-1.0.0/src/leaf.ern", <<"export fn one() : Int =\n    1\n">>},
         {"leaf-1.0.0/c_src/Makefile", makefile()}]),
    Bar = package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    write(Bar, "c_src/Makefile", makefile()),
    OnLeaf = not_built(Tree, "leaf"),
    OnC = [not_built(Tree, "bar"), OnLeaf],
    ?assertEqual({0, "", lines([OnLeaf])}, ern(Tree, Work, "install leaf-1.0.0.tar.gz")),
    ?assertEqual({0, "", lines(OnC)}, ern(Tree, Work, "install bar")),
    Named = {0, "", lines(OnC ++ ["bar 0.2.0 and leaf 1.0.0 are installed"])},
    ?assertEqual(Named, ern(Tree, Work, "install")),
    Package = Tree ++ "/build/package",
    ok = file:change_mode(Package, 8#555),
    try
        ?assertEqual(Named, ern(Tree, Work, "install"))
    after
        ok = file:change_mode(Package, 8#755)
    end,
    Page = man3(Tree) ++ "/Ernest.Bar.3ern",
    ok = file:delete(Page),
    ok = filelib:ensure_path(Page),
    Unwritten = Page ++ ": the wrong kind of file",
    ?assertEqual({1, "", lines([Unwritten | OnC] ++ ["bar 0.2.0 and leaf 1.0.0 are installed"])},
                 ern(Tree, Work, "install")),
    ?assertEqual({1, "", lines([Unwritten | OnC] ++ ["bar 0.2.0 is installed; ern install writes"
                                                     " its pages"])},
                 ern(Tree, Work, "install bar")),
    ok = file:del_dir(Page),
    write(lib(Tree), "leaf/src/leaf.ern", "export fn one() : Int =\n    \"one\"\n"),
    Unbuilt = "leaf 1.0.0 does not build; ern uninstall leaf, or ern install a version that does",
    {1, "", All} = ern(Tree, Work, "install"),
    ?assertEqual(lines([Unbuilt | OnC] ++ ["bar 0.2.0 and leaf 1.0.0 are installed"]),
                 last_lines(All, 4)),
    write(Bar, "VERSION", "0.3.0\n"),
    {1, "", Given} = ern(Tree, Work, "install bar"),
    ?assertEqual(lines([Unbuilt | OnC] ++ ["bar 0.3.0 is installed in place of 0.2.0"]),
                 last_lines(Given, 4)).

%% report §11.9: `ern install` says nothing of C that is not built where its
%% change does not stand, the package entered's or an installed one's, and
%% where the build refuses, with an argument and with none
c_not_built_unsaid_test_() ->
    {timeout, 120, fun c_not_built_unsaid/0}.

c_not_built_unsaid() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "c_src/Makefile", makefile()),
    ?assertEqual({0, "", lines([not_built(Tree, "leaf")])}, ern(Tree, Work, "install leaf")),
    Bar = package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    \"three\"\n"),
    write(Bar, "c_src/Makefile", makefile()),
    {1, "", Said} = ern(Tree, Work, "install bar"),
    ?assertEqual("ern install: bar 0.2.0 does not build, and no bar is installed",
                 last_line(Said)),
    ?assertEqual(nomatch, string:find(Said, "holds C")),
    write(lib(Tree), "leaf/package.conf", later_manifest_text()),
    Refused = {1, "", lines([written_later("leaf 1.0.0")])},
    ?assertEqual(Refused, ern(Tree, Work, "install")),
    write(Bar, "src/bar.ern", "export fn three() : Int =\n    3\n"),
    ?assertEqual(Refused, ern(Tree, Work, "install bar")).

%% report §11.9: a `c_src` that the job copies is held to the rules of an
%% `ebin` and a `priv`: one that holds a link, a link itself or a regular
%% file is refused, and one that not every user may read, with the command
%% that opens it. Where a `priv` holds a file, no `c_src` is copied and
%% nothing of it is refused, and a regular file of that name is copied as
%% any at the top is
c_src_copied_test_() ->
    {timeout, 120, fun c_src_copied/0}.

c_src_copied() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    Source = Leaf ++ "/c_src",
    Refuses = fun(Lines) ->
                  ?assertEqual({1, "", lines(Lines)}, ern(Tree, Work, "install leaf")),
                  ?assertEqual([".unpack"], names(lib(Tree)))
              end,
    Kind = " is neither a directory nor a regular file",
    write(Leaf, "c_src/Makefile", makefile()),
    ok = file:make_symlink("Makefile", Source ++ "/GNUmakefile"),
    Refuses(["leaf/c_src/GNUmakefile" ++ Kind]),
    write(Leaf, "priv/nif.so", <<"so">>),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    ?assertEqual(["VERSION", "build", "package.conf", "priv", "src"],
                 names(lib(Tree) ++ "/leaf")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall leaf")),
    ok = file:del_dir_r(Leaf ++ "/priv"),
    ok = file:delete(Source ++ "/GNUmakefile"),
    ok = file:change_mode(Source ++ "/Makefile", 8#600),
    Refuses(["leaf/c_src/Makefile may not be read by every user",
             "chmod -R go+rX leaf/c_src lets every user read everything there"]),
    ok = file:rename(Source, Leaf ++ "/native"),
    ok = file:make_symlink("native", Source),
    Refuses(["leaf/c_src" ++ Kind]),
    ok = file:delete(Source),
    write(Leaf, "c_src", <<"text">>),
    Refuses(["leaf/c_src: not a directory"]),
    write(Leaf, "priv/nif.so", <<"so">>),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    ?assertEqual(["VERSION", "build", "c_src", "package.conf", "priv", "src"],
                 names(lib(Tree) ++ "/leaf")).

%%
%% With no argument
%%

%% report §11.9: `ern install` with no argument builds the installation's
%% packages, a package whose build is not there among them, and names
%% them, under `--verbose` last; where the installation holds none, with no
%% package at all or a manifest that names none, it does nothing, makes
%% nothing and says so, with `--verbose` or without, with status 0
no_argument_test_() ->
    {timeout, 120, fun no_argument/0}.

no_argument() ->
    Bare = installation(),
    Work = tmp(),
    None = "ern install: no package is installed; ern install dir installs one\n",
    ?assertEqual({0, "", None}, ern(Bare, Work, "install")),
    ?assertEqual({0, "", None}, ern(Bare, Work, "install --verbose")),
    ?assertNot(filelib:is_dir(Bare ++ "/build/package")),
    Emptied = installation(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", ""}, ern(Emptied, Work, "install leaf")),
    ?assertEqual({0, "", ""}, ern(Emptied, Work, "uninstall leaf")),
    ?assertEqual({0, "", None}, ern(Emptied, Work, "install")),
    ?assertEqual({0, "", None}, ern(Emptied, Work, "install --verbose")),
    ?assertEqual([".unpack"], names(lib(Emptied))),
    {Tree, _} = leaf_and_mid(),
    Named = "ern install: leaf 1.0.0 and mid 0.1.0 are installed",
    ok = file:del_dir_r(lib(Tree) ++ "/leaf/build"),
    ?assertEqual({0, "", Named ++ "\n"}, ern(Tree, Work, "install")),
    ?assert(filelib:is_regular(lib(Tree) ++ "/leaf/build/leaf.erc")),
    ok = file:del_dir_r(lib(Tree) ++ "/leaf/build"),
    ok = file:del_dir_r(lib(Tree) ++ "/mid/build"),
    {0, "", Said} = ern(Tree, Work, "install --verbose"),
    ?assertEqual(["manifest " ++ manifest(Tree)], lists:sublist(string:split(Said, "\n", all), 1)),
    ?assertEqual(Named, last_line(Said)),
    ?assert(filelib:is_regular(lib(Tree) ++ "/leaf/build/leaf.erc")),
    ?assert(filelib:is_regular(lib(Tree) ++ "/mid/build/mid.erc")).

%% report §11.9: `ern install` with no argument names each installed
%% package with its version, in order by name and not by the manifest's,
%% one as `is installed`, two joined by `and`, three by a comma and then
%% `and`, with status 0
named_test_() ->
    {timeout, 120, fun named/0}.

named() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    package(Work, "mid", "0.1.0", [{"leaf", "1.0.0"}],
            "export fn two() : Int =\n    Leaf.one() + 1\n"),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    ?assertEqual({0, "", lines(["leaf 1.0.0 is installed"])}, ern(Tree, Work, "install")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install mid")),
    ?assertEqual({0, "", lines(["leaf 1.0.0 and mid 0.1.0 are installed"])},
                 ern(Tree, Work, "install")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install bar")),
    ?assertEqual({0, "", lines(["bar 0.2.0, leaf 1.0.0 and mid 0.1.0 are installed"])},
                 ern(Tree, Work, "install")).

%% report §11.9: where the job may not write the installation's package, or
%% `share/man/man3`, `ern install` with no argument names the packages, with
%% `--verbose` or without, with status 0, where each has its `build`, one
%% whose source has changed since among them: nothing is compiled, no lock
%% held and no file written. Where one has no `build` the job is refused as
%% a job given a word is. Passed over where the host lets the test write
%% what it may not, as it lets root. Written before the code: it was refused
%% whatever the packages had
unwritable_no_argument_test_() ->
    {timeout, 120, fun unwritable_no_argument/0}.

unwritable_no_argument() ->
    {Tree, Work} = leaf_and_mid(),
    Package = Tree ++ "/build/package",
    Man3 = man3(Tree),
    Refusal = fun(Directory) ->
                  {1, "", lines([Directory ++ ": permission denied; run ern install as a user who"
                                 " may write there"])}
              end,
    Named = {0, "", lines(["leaf 1.0.0 and mid 0.1.0 are installed"])},
    write(lib(Tree), "leaf/src/leaf.ern", "export fn one() : Int =\n    \"one\"\n"),
    [begin
         ok = file:change_mode(Closed, 8#555),
         try
             case file:read_file_info(Closed) of
                 {ok, #file_info{access = read}} ->
                     Times = fun() -> [{Name, modified(filename:join(Package, Name))}
                                       || Name <- every_name(Package)]
                             end,
                     %% a lock the job cannot open, so that one it tried to
                     %% hold would refuse it
                     Lock = lib(Tree) ++ "/.unpack",
                     ok = file:change_mode(Lock, 0),
                     Before = Times(),
                     ?assertEqual({Closed, Named}, {Closed, ern(Tree, Work, "install")}),
                     ?assertEqual(Named, ern(Tree, Work, "install --verbose")),
                     ?assertEqual(Before, Times()),
                     ok = file:change_mode(Lock, 8#644),
                     ?assertEqual(Refusal(Closed), ern(Tree, Work, "install leaf")),
                     Aside = Work ++ "/aside",
                     ok = file:rename(lib(Tree) ++ "/mid/build", Aside),
                     ?assertEqual(Refusal(Closed), ern(Tree, Work, "install")),
                     ok = file:rename(Aside, lib(Tree) ++ "/mid/build");
                 _ ->
                     ok
             end
         after
             ok = file:change_mode(Closed, 8#755)
         end
     end || Closed <- [Package, Man3]].

%% report §11.9: `ern install` with no argument whose build refuses says
%% the build's refusals as its last lines and names no package, with
%% status 1
no_argument_refused_test_() ->
    {timeout, 120, fun no_argument_refused/0}.

no_argument_refused() ->
    {Tree, Work} = later_leaf_and_bar(),
    ?assertEqual({1, "", lines([written_later("leaf 1.0.0"), written_later("bar 0.2.0")])},
                 ern(Tree, Work, "install")).

%% report §11.9: the installation's package is held to no test of the
%% running `ern` against its `ernest`: where the installation's manifest
%% names a later release, as after an earlier release is installed over a
%% later one, a job started outside a project, `ern run` and `ern doc`, takes
%% the installed packages, `ern install` with no argument builds them, and
%% `ern uninstall` takes one out
later_installation_test_() ->
    {timeout, 120, fun later_installation/0}.

later_installation() ->
    {Tree, Work} = leaf_and_mid(),
    Manifest = manifest(Tree),
    ok = file:write_file(Manifest, binary:replace(read(Manifest), list_to_binary(release()),
                                                  list_to_binary(later()))),
    ?assertNotEqual(nomatch, binary:match(read(Manifest), list_to_binary(later()))),
    ?assertEqual({0, "2\n", ""}, ern(Tree, Work, "run main.erc")),
    {0, Page, ""} = ern(Tree, Work, "doc main.ern"),
    ?assertNotEqual(nomatch, string:find(Page, "# Ernest module Main\n")),
    ok = file:del_dir_r(lib(Tree) ++ "/leaf/build"),
    ?assertEqual({0, "", lines(["leaf 1.0.0 and mid 0.1.0 are installed"])},
                 ern(Tree, Work, "install")),
    ?assert(filelib:is_regular(lib(Tree) ++ "/leaf/build/leaf.erc")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall mid")),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))).

%% report §11.9: the installation's package is held to no named package's
%% `ernest`: where the installation's manifest names a release earlier than
%% its installed packages', `ern install` with no argument builds them and
%% `ern uninstall` takes one out
earlier_installation_test_() ->
    {timeout, 120, fun earlier_installation/0}.

earlier_installation() ->
    {Tree, Work} = leaf_and_mid(),
    Manifest = manifest(Tree),
    ok = file:write_file(Manifest, binary:replace(read(Manifest), list_to_binary(release()),
                                                  list_to_binary(earlier()))),
    ?assertNotEqual(nomatch, binary:match(read(Manifest), list_to_binary(earlier()))),
    ok = file:del_dir_r(lib(Tree) ++ "/leaf/build"),
    ?assertEqual({0, "", lines(["leaf 1.0.0 and mid 0.1.0 are installed"])},
                 ern(Tree, Work, "install")),
    ?assert(filelib:is_regular(lib(Tree) ++ "/leaf/build/leaf.erc")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall mid")),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))).

%%
%% Uninstalling
%%

%% report §11.9, §11.7: `ern uninstall` refuses a name the installation
%% does not name, where it holds no package and where it holds one, and a
%% package another installed package needs, a line for each, before
%% anything is removed; then takes the package out, its directory, its
%% archive and its entry, and under `--verbose` says it
uninstall_test_() ->
    {timeout, 120, fun uninstall/0}.

uninstall() ->
    Bare = installation(),
    Work = tmp(),
    ?assertEqual({1, "", "ern uninstall: no leaf is installed\n"},
                 ern(Bare, Work, "uninstall leaf")),
    ?assertNot(filelib:is_dir(Bare ++ "/build/package")),
    Tree = installation(),
    archive(Work, "leaf", "1.0.0", "export fn one() : Int =\n    1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf-1.0.0.tar.gz")),
    package(Work, "mid", "0.1.0", [{"leaf", "1.0.0"}], "export fn two() : Int =\n    2\n"),
    package(Work, "top", "0.1.0", [{"leaf", "1.0.0"}], "export fn three() : Int =\n    3\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install mid")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install top")),
    ?assertEqual({1, "", "ern uninstall: no nope is installed\n"},
                 ern(Tree, Work, "uninstall nope")),
    ?assertEqual({1, "", lines_of("uninstall", ["mid 0.1.0 needs leaf; ern uninstall mid first",
                                                "top 0.1.0 needs leaf; ern uninstall top first"])},
                 ern(Tree, Work, "uninstall leaf")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall mid")),
    ?assertEqual({0, "", "uninstalled top 0.1.0\n"},
                 last_said(ern(Tree, Work, "uninstall --verbose top"))),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall leaf")),
    ?assertEqual([".unpack"], names(lib(Tree))),
    ?assertEqual(iolist_to_binary(["{\n  \"ernest\": \"", release(),
                                   "\",\n  \"packages\": []\n}\n"]),
                 read(manifest(Tree))).

%% report §11.9: `ern uninstall` over an installation whose build refuses
%% two of its packages keeps the package out, as where a module fails:
%% each of the three uninstalled in turn, the job removes its pages and,
%% under `--verbose`, says each and the package's line, then the build's
%% refusals and last that the package is uninstalled, with status 1; once
%% no package is refused, it says nothing. The installation then holds
%% none of them and no page of theirs. Written before the code, which put
%% the package back, so that no package could be uninstalled
uninstall_refused_test_() ->
    {timeout, 120, fun uninstall_refused/0}.

uninstall_refused() ->
    {Tree, Work} = later_leaf_and_bar(),
    Man3 = man3(Tree),
    ?assertEqual({1, "", said_lines(["removed " ++ Man3 ++ "/Ernest.Mid.3ern",
                                     "uninstalled mid 0.1.0"])
                         ++ lines_of("uninstall", [written_later("leaf 1.0.0"),
                                                   written_later("bar 0.2.0"),
                                                   "mid 0.1.0 is uninstalled"])},
                 ern(Tree, Work, "uninstall --verbose mid")),
    ?assertEqual([".unpack", "bar", "leaf"], names(lib(Tree))),
    ?assertEqual([Man3 ++ "/Ernest.Bar.3ern", Man3 ++ "/Ernest.Leaf.3ern"], pages(Tree)),
    ?assertEqual({1, "", lines_of("uninstall", [written_later("leaf 1.0.0"),
                                                "bar 0.2.0 is uninstalled"])},
                 ern(Tree, Work, "uninstall bar")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "uninstall leaf")),
    ?assertEqual([".unpack"], names(lib(Tree))),
    ?assertEqual([], pages(Tree)),
    ?assertEqual(iolist_to_binary(["{\n  \"ernest\": \"", release(),
                                   "\",\n  \"packages\": []\n}\n"]),
                 read(manifest(Tree))).

%%
%% Manual pages
%%

%% report §11.9, §11.4: a package installed from its directory has the
%% manual page of each of its modules written into `share/man/man3`
%% beneath the prefix, named as `ern doc --man` names one, each naming its
%% module's source from the package's directory in the line that ends a
%% document, a comment at the head of its source, a module's `since`
%% line with the package's name before the version, and the footer the
%% package and the version installed (§11.4)
written_pages_test_() ->
    {timeout, 120, fun written_pages/0}.

written_pages() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = leaf_with_inner(Work),
    write(Leaf, "src/leaf/inner.ern",
          "//! Two.\n//!\n//! since 0.1.0\n\nexport fn two() : Int =\n    2\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Man3 = man3(Tree),
    ?assertEqual([Man3 ++ "/Ernest.Leaf.3ern", Man3 ++ "/Ernest.Leaf.Inner.3ern"], pages(Tree)),
    ?assertEqual([generated("src/leaf.ern"), generated("src/leaf/inner.ern")],
                 [generated_line(Page) || Page <- pages(Tree)]),
    ?assertMatch({_, _}, binary:match(read(Man3 ++ "/Ernest.Leaf.Inner.3ern"),
                                      <<"\\fISince leaf 0.1.0.\\fR">>)),
    ?assertEqual([".TH \"Ernest.Leaf\" \"3ern\" \"\" \"leaf 1.0.0\" \"Ernest Manual\"",
                  ".TH \"Ernest.Leaf.Inner\" \"3ern\" \"\" \"leaf 1.0.0\" \"Ernest Manual\""],
                 [title_line(Page) || Page <- pages(Tree)]).

%% report §11.9: where `share/man/man3` is not there, the job tests the
%% nearest directory above it that is, and above the bare name it is
%% named by from `share`, where `man` is not there, that is the working
%% directory: started there, the job installs and writes the page. A
%% regression test, written with the code, before which the job refused
%% `man` with no such file or directory
nearest_directory_test_() ->
    {timeout, 120, fun nearest_directory/0}.

nearest_directory() ->
    Tree = installation(),
    Work = tmp(),
    Leaf = package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    Share = prefix(Tree) ++ "/share",
    ok = filelib:ensure_path(Share),
    ?assertNot(filelib:is_dir(Share ++ "/man")),
    ?assertEqual({0, "", ""}, ern(Tree, Share, "install " ++ Leaf)),
    ?assertEqual([man3(Tree) ++ "/Ernest.Leaf.3ern"], pages(Tree)).

%% report §11.9: an install of another version writes each page that is
%% not current, the other package's that the build compiled again among
%% them, and removes the page of a module the new version no longer holds,
%% at the package's namespace alone: a page of the user's whose name begins
%% as the namespace does stays. Under `--verbose` each page written or
%% removed is a line, after the build's and before the package's, and the
%% version replaced is the last. The package's page names the new version in its footer (§11.4)
replaced_pages_test_() ->
    {timeout, 120, fun replaced_pages/0}.

replaced_pages() ->
    Tree = installation(),
    Work = tmp(),
    leaf_with_inner(Work),
    package(Work, "mid", "0.1.0", [{"leaf", "1.0.0"}],
            "export fn two() : Int =\n    Leaf.one() + 1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install mid")),
    Man3 = man3(Tree),
    write(Man3, "Ernest.Leafy.3ern", <<"mine\n">>),
    %% each page older than what it is made from, so that the job writes it
    %% whatever second the jobs before it ran in
    [aged(Page, {{2000, 1, 1}, {0, 0, 0}}) || Page <- pages(Tree)],
    package(Work, "leaf2", "leaf", "1.1.0", [], "export fn one() : Int =\n    10\n"),
    {0, "", Said} = ern(Tree, Work, "install --verbose leaf2"),
    Lines = string:split(string:trim(Said, trailing, "\n"), "\n", all),
    {Built, Last} = lists:split(length(Lines) - 5, Lines),
    ?assertEqual("compiled Mid from " ++ lib(Tree) ++ "/mid/src/mid.ern to " ++ lib(Tree)
                 ++ "/mid/build/mid.erc", lists:last(Built)),
    ?assertEqual(["wrote " ++ Man3 ++ "/Ernest.Leaf.3ern", "wrote " ++ Man3 ++ "/Ernest.Mid.3ern",
                  "removed " ++ Man3 ++ "/Ernest.Leaf.Inner.3ern",
                  "installed leaf 1.1.0 as " ++ lib(Tree) ++ "/leaf",
                  "ern install: leaf 1.1.0 is installed in place of 1.0.0"],
                 Last),
    ?assertEqual([Man3 ++ "/Ernest.Leaf.3ern", Man3 ++ "/Ernest.Leafy.3ern",
                  Man3 ++ "/Ernest.Mid.3ern"],
                 pages(Tree)),
    ?assertEqual(<<"mine\n">>, read(Man3 ++ "/Ernest.Leafy.3ern")),
    ?assertEqual(".TH \"Ernest.Leaf\" \"3ern\" \"\" \"leaf 1.1.0\" \"Ernest Manual\"",
                 title_line(Man3 ++ "/Ernest.Leaf.3ern")).

%% report §11.9, §11.4: a package whose directory holds no `src`, an
%% archive of an `ebin` alone, has no module and so no page: it installs
%% with status 0, writes no page, and the other package's pages stay
no_source_pages_test_() ->
    {timeout, 120, fun no_source_pages/0}.

no_source_pages() ->
    Tree = installation(),
    Work = tmp(),
    leaf_with_inner(Work),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Pages = [{Page, read(Page)} || Page <- pages(Tree)],
    tar(Work ++ "/shim-1.0.0.tar.gz",
        [{"shim-1.0.0/package.conf", manifest_text([])},
         {"shim-1.0.0/VERSION", <<"1.0.0\n">>},
         {"shim-1.0.0/ebin/ern_shim_own.beam", <<"beam">>}]),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install shim-1.0.0.tar.gz")),
    ?assertEqual([".unpack", "leaf", "shim", "shim-1.0.0.tar.gz"], names(lib(Tree))),
    ?assertEqual(Pages, [{Page, read(Page)} || Page <- pages(Tree)]).

%% report §11.9, §11.1, §11.4: a package that no change reaches is
%% current, and an install of another package, and one with no argument,
%% leave its build as it stands, the times of its directories and its
%% compiled modules among them, and its pages, as new as what they are
%% made from, as they are: under `--verbose` no line says one of them
%% written. A regression test, written with the code, before which each
%% job gave every file of the build the second it ran in, and so wrote the
%% pages again in any later second than theirs
current_build_test_() ->
    {timeout, 120, fun current_build/0}.

current_build() ->
    Tree = installation(),
    Work = tmp(),
    leaf_with_inner(Work),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Build = lib(Tree) ++ "/leaf/build",
    Built = [Build | [filename:join(Build, Name) || Name <- every_name(Build)]],
    [aged(Path, {{2000, 1, 1}, {0, 0, 0}}) || Path <- Built],
    Pages = pages(Tree),
    Times = [modified(Path) || Path <- Built ++ Pages],
    archive(Work, "tip", "1.0.0", "export fn two() : Int =\n    2\n"),
    {0, "", Entered} = ern(Tree, Work, "install --verbose tip-1.0.0.tar.gz"),
    ?assertEqual(["wrote " ++ man3(Tree) ++ "/Ernest.Tip.3ern"], wrote_lines(Entered)),
    ?assertEqual(Times, [modified(Path) || Path <- Built ++ Pages]),
    {0, "", Rebuilt} = ern(Tree, Work, "install --verbose"),
    ?assertEqual([], wrote_lines(Rebuilt)),
    ?assertEqual(Times, [modified(Path) || Path <- Built ++ Pages]).

%% report §11.9: `ern uninstall` removes every page at the package's
%% namespace or under it, one the job did not write among them, each a
%% line under `--verbose` in the order of their names, and leaves Ernest's
%% own and a file of the user's
uninstalled_pages_test_() ->
    {timeout, 120, fun uninstalled_pages/0}.

uninstalled_pages() ->
    Tree = installation(),
    Work = tmp(),
    leaf_with_inner(Work),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Man3 = man3(Tree),
    write(Man3, "Ernest.List.3ern", <<"Ernest's own\n">>),
    write(Man3, "Ernest.Leaf.Gone.3ern", <<"left\n">>),
    write(Man3, "Mine.3", <<"mine\n">>),
    {0, "", Said} = ern(Tree, Work, "uninstall --verbose leaf"),
    ?assertEqual(["removed " ++ Man3 ++ "/Ernest.Leaf.3ern",
                  "removed " ++ Man3 ++ "/Ernest.Leaf.Gone.3ern",
                  "removed " ++ Man3 ++ "/Ernest.Leaf.Inner.3ern", "uninstalled leaf 1.0.0"],
                 lists:nthtail(1, string:split(string:trim(Said, trailing, "\n"), "\n", all))),
    ?assertEqual(["Ernest.List.3ern", "Mine.3"], names(Man3)),
    ?assertEqual(<<"Ernest's own\n">>, read(Man3 ++ "/Ernest.List.3ern")).

%% report §11.9, §11.4: `ern install` with no argument writes a page that
%% is not there and one older than what it is made from, and leaves a
%% current page as it is, its time unchanged
current_pages_test_() ->
    {timeout, 120, fun current_pages/0}.

current_pages() ->
    Tree = installation(),
    Work = tmp(),
    leaf_with_inner(Work),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    [Page, Inner] = pages(Tree),
    Later = erlang:system_time(second) + 3600,
    ok = file:write_file_info(Page, #file_info{mtime = Later, atime = Later}, [{time, posix}]),
    ok = file:delete(Inner),
    Named = lines(["leaf 1.0.0 is installed"]),
    ?assertEqual({0, "", Named}, ern(Tree, Work, "install")),
    ?assertEqual(Later, modified(Page)),
    ?assertEqual(generated("src/leaf/inner.ern"), generated_line(Inner)),
    aged(Page, {{2000, 1, 1}, {0, 0, 0}}),
    ?assertEqual({0, "", Named}, ern(Tree, Work, "install")),
    ?assert(modified(Page) > Later - 7200).

%% report §11.9, §11.4: `ern install` with no argument whose build fails
%% writes no page of a module that failed or of one that uses it, though
%% that one's `.erc` stands from an earlier build: `leaf`'s installed
%% source broken and the pages gone, neither `Leaf`'s page nor `Mid`'s is
%% written
failed_use_pages_test_() ->
    {timeout, 120, fun failed_use_pages/0}.

failed_use_pages() ->
    {Tree, Work} = leaf_and_mid(),
    [ok = file:delete(Page) || Page <- pages(Tree)],
    write(lib(Tree), "leaf/src/leaf.ern", "export fn one() : Int =\n    \"one\"\n"),
    ?assertMatch({1, "", _}, ern(Tree, Work, "install")),
    ?assert(filelib:is_regular(lib(Tree) ++ "/mid/build/mid.erc")),
    ?assertEqual([], pages(Tree)).

%% report §11.9: a page the job cannot write once its build has passed is
%% refused with its path and the reason, and the package it entered stays,
%% which the job says after the refusal, with status 1, naming the version
%% it replaced: a directory stands at the page's place, `the wrong kind of
%% file` as `Io.errorText` says of `NotAFile` (Appendix E.1). The job
%% writes the pages before it, removes the page of a module the new version
%% no longer holds and, under `--verbose`, says each and the package's line,
%% all before the refusal; once the directory is gone, `ern install` writes
%% the page. Written before the code, which said the refusal alone and
%% removed no page, and then the host's words, `illegal operation on a
%% directory`
unwritten_page_test_() ->
    {timeout, 120, fun unwritten_page/0}.

unwritten_page() ->
    Tree = installation(),
    Work = tmp(),
    leaf_with_inner(Work),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    %% each page older than what it is made from, so that the job writes it
    %% whatever second the job before it ran in
    [aged(Page, {{2000, 1, 1}, {0, 0, 0}}) || Page <- pages(Tree)],
    Leaf = package(Work, "leaf", "1.0.1", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "src/leaf/extra.ern", "export fn three() : Int =\n    3\n"),
    Man3 = man3(Tree),
    Page = Man3 ++ "/Ernest.Leaf.Extra.3ern",
    ok = filelib:ensure_path(Page),
    Refused = fun(Installed) ->
                  lines([Page ++ ": the wrong kind of file",
                         Installed ++ "; ern install writes its pages"])
              end,
    {1, "", Said} = ern(Tree, Work, "install --verbose leaf"),
    ?assert(lists:suffix(said_lines(["wrote " ++ Man3 ++ "/Ernest.Leaf.3ern",
                                     "removed " ++ Man3 ++ "/Ernest.Leaf.Inner.3ern",
                                     "installed leaf 1.0.1 as " ++ lib(Tree) ++ "/leaf"])
                         ++ Refused("leaf 1.0.1 is installed in place of 1.0.0"),
                         Said)),
    ?assertEqual({1, "", Refused("leaf 1.0.1 is installed")}, ern(Tree, Work, "install leaf")),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))),
    ?assertNotEqual(nomatch, binary:match(read(manifest(Tree)), <<"\"version\": \"1.0.1\"">>)),
    ?assertEqual([Man3 ++ "/Ernest.Leaf.3ern", Page], pages(Tree)),
    ok = file:del_dir(Page),
    ?assertEqual({0, "", lines(["leaf 1.0.1 is installed"])}, ern(Tree, Work, "install")),
    ?assert(filelib:is_regular(Page)).

%% report §11.9: `ern install` with no argument whose build passes and
%% whose page cannot be written says the refusal and then names the
%% installed packages, its last line plain, with status 1: a directory
%% stands at the page's place
no_argument_unwritten_page_test_() ->
    {timeout, 120, fun no_argument_unwritten_page/0}.

no_argument_unwritten_page() ->
    Tree = installation(),
    Work = tmp(),
    leaf_with_inner(Work),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Page = man3(Tree) ++ "/Ernest.Leaf.Inner.3ern",
    ok = file:delete(Page),
    ok = filelib:ensure_path(Page),
    ?assertEqual({1, "", lines([Page ++ ": the wrong kind of file",
                                "leaf 1.0.0 is installed"])},
                 ern(Tree, Work, "install")).

%% report §11.9: `ern uninstall` whose page of another package cannot be
%% written once its build has passed removes the package's pages all the
%% same and, under `--verbose`, says each and the package's line before
%% the refusal, and after it that the package is uninstalled, its status 1,
%% and the package stays out. Written before the code, which said the
%% refusal alone and removed no page
uninstall_unwritten_page_test_() ->
    {timeout, 120, fun uninstall_unwritten_page/0}.

uninstall_unwritten_page() ->
    {Tree, Work} = leaf_and_mid(),
    package(Work, "tip", "1.0.0", [], "export fn four() : Int =\n    4\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install tip")),
    Man3 = man3(Tree),
    Page = Man3 ++ "/Ernest.Tip.3ern",
    ok = file:delete(Page),
    ok = filelib:ensure_path(Page),
    {1, "", Said} = ern(Tree, Work, "uninstall --verbose mid"),
    ?assert(lists:suffix(said_lines(["removed " ++ Man3 ++ "/Ernest.Mid.3ern",
                                     "uninstalled mid 0.1.0"])
                         ++ lines_of("uninstall",
                                     [Page ++ ": the wrong kind of file",
                                      "mid 0.1.0 is uninstalled; ern install writes the pages"]),
                         Said)),
    ?assertEqual([".unpack", "leaf", "tip"], names(lib(Tree))),
    ?assertEqual([Man3 ++ "/Ernest.Leaf.3ern", Page], pages(Tree)).

%%
%% Before the work
%%

%% report §11.9, §11: the repository's own build refuses `ern install`, in
%% each of its forms, and writes nothing, but an address, which it refuses
%% as an installation does, before it looks at the installation, its scheme
%% in either case; `ern uninstall` there is told no package is installed.
%% Written with the scheme in uppercase, which was resolved as a path and
%% lost a slash
checkout_test() ->
    Work = tmp(),
    Ern = filename:join(ern_tree:tree(), "bin/ern"),
    Refused = "ern install: this ern runs from its checkout, which holds no package; make install"
        " PREFIX=dir installs one that does\n",
    ?assertEqual({1, "", Refused}, run(Ern, Work, "install")),
    ?assertEqual({1, "", Refused}, run(Ern, Work, "install leaf")),
    [?assertEqual({1, "", lines([address_refusal(Address)])},
                  run(Ern, Work, "install " ++ Address))
     || Address <- ["https://example.org/epx/epx-0.3.0.tar.gz",
                    "HTTPS://example.org/epx/epx-0.3.0.tar.gz",
                    "Http://example.org/epx/epx-0.3.0.tar.gz"]],
    ?assertEqual({1, "", "ern uninstall: no leaf is installed\n"},
                 run(Ern, Work, "uninstall leaf")),
    ?assertNot(filelib:is_dir(ern_tree:build("package"))).

%% report §11.9: a job refuses an installation's package it cannot write,
%% or, where there is none, the directory it would make it in, and a
%% `share/man/man3` it cannot write, with the host's reason and who may,
%% before it writes anything, and an address before it looks whether it may
%% write. Passed over where the host lets the test write what it may not,
%% as it lets root
write_refusal_test_() ->
    {timeout, 120, fun write_refusal/0}.

write_refusal() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    Build = Tree ++ "/build",
    ok = file:change_mode(Build, 8#555),
    try
        case file:read_file_info(Build) of
            {ok, #file_info{access = read}} ->
                ?assertEqual({1, "", "ern install: " ++ Build ++ ": permission denied; run ern"
                                     " install as a user who may write there\n"},
                             ern(Tree, Work, "install leaf")),
                Address = "https://example.org/epx/epx-0.3.0.tar.gz",
                ?assertEqual({1, "", lines([address_refusal(Address)])},
                             ern(Tree, Work, "install " ++ Address)),
                ?assertNot(filelib:is_dir(Build ++ "/package"));
            _ ->
                ok
        end
    after
        ok = file:change_mode(Build, 8#755)
    end,
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    Package = Build ++ "/package",
    ok = file:change_mode(Package, 8#555),
    try
        case file:read_file_info(Package) of
            {ok, #file_info{access = read}} ->
                ?assertEqual({1, "", "ern uninstall: " ++ Package ++ ": permission denied; run ern"
                                     " uninstall as a user who may write there\n"},
                             ern(Tree, Work, "uninstall leaf"));
            _ ->
                ok
        end
    after
        ok = file:change_mode(Package, 8#755)
    end,
    Man3 = man3(Tree),
    ok = file:change_mode(Man3, 8#555),
    Manifest = read(manifest(Tree)),
    try
        case file:read_file_info(Man3) of
            {ok, #file_info{access = read}} ->
                ?assertEqual({1, "", "ern uninstall: " ++ Man3 ++ ": permission denied; run ern"
                                     " uninstall as a user who may write there\n"},
                             ern(Tree, Work, "uninstall leaf")),
                ?assertEqual(Manifest, read(manifest(Tree))),
                ?assertEqual([".unpack", "leaf"], names(lib(Tree)));
            _ ->
                ok
        end
    after
        ok = file:change_mode(Man3, 8#755)
    end.

%% report §11.9: where there is no `share/man/man3` beneath the prefix,
%% the job refuses the nearest directory above it that is there and that
%% it cannot write, with the host's reason and who may, before it writes
%% anything: the prefix, which holds no `share`. Passed over where the
%% host lets the test write what it may not, as it lets root
man_parent_refusal_test_() ->
    {timeout, 120, fun man_parent_refusal/0}.

man_parent_refusal() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    Prefix = prefix(Tree),
    ok = file:change_mode(Prefix, 8#555),
    try
        case file:read_file_info(Prefix) of
            {ok, #file_info{access = read}} ->
                ?assertEqual({1, "", "ern install: " ++ Prefix ++ ": permission denied; run ern"
                                     " install as a user who may write there\n"},
                             ern(Tree, Work, "install leaf")),
                ?assertNot(filelib:is_dir(Tree ++ "/build/package"));
            _ ->
                ok
        end
    after
        ok = file:change_mode(Prefix, 8#755)
    end.

%% report §11.9: on a file system mounted read-only the job's refusal is
%% the host's reason alone, `read-only file system`, before it writes
%% anything: the installation's `build`, mounted read-only over itself in
%% a user and mount namespace of the job's own, as `unshare` makes one
%% without root. Passed over where the host makes no such namespace. A
%% regression test, written with the code, before which the job said
%% `permission denied` and who may write there
read_only_test_() ->
    {timeout, 120, fun read_only/0}.

read_only() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    Build = Tree ++ "/build",
    Mounted = ["--user --map-root-user --mount sh -c \"mount --bind '", Build, "' '", Build,
               "' && mount -o remount,bind,ro '", Build, "' && exec '", Tree,
               "/bin/ern' install leaf\""],
    case run("unshare", Work, "--user --map-root-user --mount true") of
        {0, "", ""} ->
            ?assertEqual({1, "", "ern install: " ++ Build ++ ": read-only file system\n"},
                         run("unshare", Work, Mounted)),
            ?assertNot(filelib:is_dir(Build ++ "/package"));
        _ ->
            ok
    end.

%% report §11.9: an install started while another job holds the
%% installation's `lib/.unpack` ends once the other lets it go, and
%% installs. The holder lets go once the host shows the install waiting,
%% which only Linux shows (ern_waits:lock_awaited/2): elsewhere the test
%% cannot say that the install waited, only that it had not ended
lock_test_() ->
    {timeout, 120, fun lock/0}.

lock() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    ok = filelib:ensure_path(lib(Tree)),
    Self = self(),
    Holder = spawn(fun() ->
                       Self ! {held, ern_os:job_locked(lib(Tree) ++ "/.unpack")},
                       receive stop -> ok end
                   end),
    ?assertEqual(locked, receive {held, Held} -> Held end),
    spawn(fun() -> Self ! {run, ern(Tree, Work, "install leaf")} end),
    ?assertEqual(waiting, ern_waits:lock_awaited(lib(Tree) ++ "/.unpack", run)),
    Holder ! stop,
    ?assertEqual({0, "", ""}, receive {run, Said} -> Said end),
    ?assertEqual([".unpack", "leaf"], names(lib(Tree))).

%% report §11, §11.7: `ern install` takes one path or none and `ern
%% uninstall` one name, each count refused with what it takes and the
%% help, before anything is read, two addresses among them; an address
%% refused is written in the job's escape; `--verbose` and `--help` are
%% their options, and `ern --help` names both jobs, `ern install`'s line
%% saying that it builds and names the installed packages (§11.9)
command_line_test() ->
    Help = fun(Job, Text) -> {1, iolist_to_binary(["ern ", Job, ": ", Text, "; ern ", Job,
                                                   " --help describes the job\n"])}
           end,
    ?assertEqual(Help("install", "one directory or archive, or none is taken, and 2 were given"),
                 said(["install", "a", "b"])),
    ?assertEqual(Help("install", "one directory or archive, or none is taken, and 2 were given"),
                 said(["install", "https://a", "https://b"])),
    ?assertEqual({1, list_to_binary(lines([address_refusal("https://a\\x1B")]))},
                 said(["install", "https://a\e"])),
    ?assertEqual(Help("uninstall", "a package's name is required"), said(["uninstall"])),
    ?assertEqual(Help("uninstall", "one package's name is taken, and 2 were given"),
                 said(["uninstall", "a", "b"])),
    ?assertEqual({1, <<"ern install: --load-path is not an option of ern install; ern build, ern"
                       " doc, ern run, ern test and ern shell take it\n">>},
                 said(["install", "--load-path", "x"])),
    Usage = os:cmd(ern_helpers:launcher() ++ " --help"),
    ?assertNotEqual(nomatch, string:find(Usage, "\n  install    enter a package into the"
                                                " installation, or build the installed packages"
                                                " and list them\n")),
    ?assertNotEqual(nomatch, string:find(Usage, "\n  uninstall  take a package out")),
    InstallHelp = os:cmd(ern_helpers:launcher() ++ " install --help"),
    ?assert(lists:prefix("Usage: ern install [--verbose] [dir | name-version.tar.gz]\n",
                         InstallHelp)).

%%
%% The installation and its packages
%%

%% An installation of Ernest under a fresh directory that holds no
%% installation's package (ern_helpers:installation/2): its tree.
installation() ->
    ern_helpers:installation(tmp(), none).

%% An installation whose packages are `leaf` 1.0.0, whose `one()` gives 1,
%% and `mid` 0.1.0, which needs it and whose `two()` gives one more, and a
%% working directory beside it that holds `main.erc`, built over both,
%% which prints `Mid.two()`.
leaf_and_mid() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    package(Work, "mid", "0.1.0", [{"leaf", "1.0.0"}],
            "export fn two() : Int =\n    Leaf.one() + 1\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install leaf")),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "install mid")),
    write(Work, "main.ern", "export fn main() : Unit =\n    Io.println(Int.toString(Mid.two()))\n"),
    ?assertEqual({0, "", ""}, ern(Tree, Work, "build main.ern")),
    {Tree, Work}.

%% An installation whose packages are `leaf` 1.0.0, `bar` 0.2.0 and `mid`
%% 0.1.0, which needs `leaf`, each with its page, whose `leaf`'s and
%% `bar`'s manifests are then written for a later release than the running
%% `ern`'s, as where an earlier Ernest is installed over the installation,
%% so that the build refuses them; and a working directory beside it.
later_leaf_and_bar() ->
    Tree = installation(),
    Work = tmp(),
    package(Work, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    package(Work, "bar", "0.2.0", [], "export fn three() : Int =\n    3\n"),
    package(Work, "mid", "0.1.0", [{"leaf", "1.0.0"}],
            "export fn two() : Int =\n    Leaf.one() + 1\n"),
    [?assertEqual({0, "", ""}, ern(Tree, Work, "install " ++ Name))
     || Name <- ["leaf", "bar", "mid"]],
    [write(lib(Tree), Name ++ "/package.conf", later_manifest_text()) || Name <- ["leaf", "bar"]],
    {Tree, Work}.

%% The build's refusal of an installed package, Package, `leaf 1.0.0`,
%% whose manifest is written for the release after the running one, and
%% which is not the package the job entered: the line ends with the
%% command that removes it.
written_later(Package) ->
    [Name, _Version] = string:split(Package, " "),
    Package ++ " is written for ern from " ++ later() ++ ", and this is ern "
        ++ ern_release:version_text() ++ "; ern uninstall " ++ Name.

%% A package's Makefile in `c_src` that builds `priv/nif.so` of no C; and
%% what `ern install` says of the package Name of the installation's tree
%% Tree, whose C is not built.
makefile() ->
    <<"all:\n\tmkdir -p ../priv && touch ../priv/nif.so\n">>.

not_built(Tree, Name) ->
    Package = lib(Tree) ++ "/" ++ Name,
    Package ++ " holds C that is not built; make -C " ++ Package ++ "/c_src builds it".

%% The package `leaf` 1.0.0 under Dir, which needs none, its modules
%% `Leaf`, whose `one()` gives 1, and `Leaf.Inner`.
leaf_with_inner(Dir) ->
    Leaf = package(Dir, "leaf", "1.0.0", [], "export fn one() : Int =\n    1\n"),
    write(Leaf, "src/leaf/inner.ern", "export fn two() : Int =\n    2\n"),
    Leaf.

%% The directory Dir/Name of the package Name at Version, its manifest
%% naming Needs, each a name and the least version, and its one module
%% `src/<name>.ern`, Source; a directory there before is replaced. The
%% five-argument form names the directory Directory and the package Name.
package(Dir, Name, Version, Needs, Source) ->
    package(Dir, Name, Name, Version, Needs, Source).

package(Dir, Directory, Name, Version, Needs, Source) ->
    Package = filename:join(Dir, Directory),
    _ = file:del_dir_r(Package),
    write(Package, "package.conf", manifest_text(Needs)),
    write(Package, "VERSION", [Version, "\n"]),
    write(Package, "src/" ++ Name ++ ".ern", Source),
    Package.

%% The archive Dir/Name-Version.tar.gz of the package Name at Version, its
%% manifest naming none and its one module Source: its bytes.
archive(Dir, Name, Version, Source) ->
    Top = Name ++ "-" ++ Version,
    Path = filename:join(Dir, Top ++ ".tar.gz"),
    tar(Path, [{Top ++ "/package.conf", manifest_text([])},
               {Top ++ "/VERSION", list_to_binary([Version, "\n"])},
               {Top ++ "/src/" ++ Name ++ ".ern", list_to_binary(Source)}]),
    read(Path).

%% A tar archive compressed by gzip at Path, of Files, each its name and
%% its bytes, as the host's `erl_tar` writes one.
tar(Path, Files) ->
    ok = erl_tar:create(Path, [{Name, iolist_to_binary(Bytes)} || {Name, Bytes} <- Files],
                        [compressed]).

%% A manifest naming Needs, each a name and a version, written for the
%% running release.
manifest_text(Needs) ->
    iolist_to_binary(["{\"ernest\": \"", release(), "\", \"packages\": [",
                      lists:join(", ", [["{\"name\": \"", Name, "\", \"version\": \"", Version,
                                         "\"}"] || {Name, Version} <- Needs]),
                      "]}\n"]).

%% The running release, the three numbers of the version text.
release() ->
    lists:takewhile(fun(Char) -> Char =/= $- andalso Char =/= $+ end,
                    ern_release:version_text()).

%% The release after the running one, which the running `ern` is not of,
%% and a manifest naming no package written for it.
later() ->
    {Major, Minor, _} = ern_release:release(release()),
    lists:flatten(io_lib:format("~B.~B.0", [Major, Minor + 1])).

later_manifest_text() ->
    iolist_to_binary(["{\"ernest\": \"", later(), "\", \"packages\": []}\n"]).

%% A release of the major before the running one, and a manifest naming
%% no package written for it.
earlier() ->
    {Major, _, _} = ern_release:release(release()),
    lists:flatten(io_lib:format("~B.0.0", [Major - 1])).

earlier_manifest_text() ->
    iolist_to_binary(["{\"ernest\": \"", earlier(), "\", \"packages\": []}\n"]).

%% Report §11.9: an archive's SHA-256 as a manifest writes one.
digest(Bytes) ->
    binary_to_list(binary:encode_hex(crypto:hash(sha256, Bytes), lowercase)).

%% The installation's package's `lib` and its manifest, of the tree Tree.
lib(Tree) ->
    Tree ++ "/build/package/lib".

manifest(Tree) ->
    Tree ++ "/build/package/package.conf".

%% The prefix the installation of the tree Tree stands under, two
%% directories above it, its `share/man/man3`, and the manual pages there,
%% in order.
prefix(Tree) ->
    filename:dirname(filename:dirname(Tree)).

man3(Tree) ->
    prefix(Tree) ++ "/share/man/man3".

pages(Tree) ->
    lists:sort(filelib:wildcard(man3(Tree) ++ "/*.3ern")).

%% Report §11.4: the line that ends a document, which a manual page holds
%% as a comment at the head of its source, naming the toolchain's version
%% text and the module's source, Source; and that line of the page at
%% Path, which its file holds first.
generated(Source) ->
    ".\\\" Generated by ern " ++ ern_release:version_text() ++ " from " ++ Source ++ ".".

generated_line(Path) ->
    hd(string:split(binary_to_list(read(Path)), "\n")).

%% Report §11.4: the `.TH` line of the manual page at Path, its second,
%% which names the page, its footer and its manual.
title_line(Path) ->
    lists:nth(2, string:split(binary_to_list(read(Path)), "\n", all)).

%%
%% What a run says and leaves
%%

%% The launcher of the installation's tree Tree run in the working
%% directory Dir with the words Words, after the shell's command Before
%% where it is given: its status, what it wrote on standard output and what
%% it wrote on standard error.
ern(Tree, Dir, Words) ->
    ern(Tree, Dir, Words, "true").

ern(Tree, Dir, Words, Before) ->
    run(Tree ++ "/bin/ern", Dir, Words, Before).

run(Ern, Dir, Words) ->
    run(Ern, Dir, Words, "true").

run(Ern, Dir, Words, Before) ->
    Err = filename:join(tmp(), "err"),
    Said = os:cmd(lists:flatten(["cd '", Dir, "' && ", Before, " && ",
                                 ern_helpers:quoted(Ern), " ", Words, " < /dev/null 2> '",
                                 Err, "'; echo \"status:$?\""])),
    [Out, Status] = string:split(Said, "status:", trailing),
    {list_to_integer(string:trim(Status)), Out, binary_to_list(read(Err))}.

%% The launcher of the installation's tree Tree run in the working
%% directory Dir with the words Words, as ern/3 runs it: its status, and the
%% most the host held resident as it ran, in bytes, which the system counts
%% of a child that was waited for (getrusage(2)), read through python3,
%% which the tests need.
peak(Tree, Dir, Words) ->
    Count = "import resource, subprocess, sys; "
            "status = subprocess.call(sys.argv[1:], stdin=subprocess.DEVNULL); "
            "print(status, resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss)",
    Said = os:cmd(lists:flatten(["cd '", Dir, "' && python3 -c '", Count, "' '", Tree,
                                 "/bin/ern' ", Words, " 2>&1"])),
    [Status, Kilobytes] = string:lexemes(last_line(Said), " "),
    {list_to_integer(Status), 1024 * list_to_integer(Kilobytes)}.

%% A job run in this host by its words, ern_cli:ern/2: its status, and what
%% it wrote on standard error.
said(Args) ->
    Device = ern_helpers:device(),
    Status = ern_cli:ern(Args, Device),
    {Status, ern_helpers:device_bytes(Device)}.

%% A run's answer with only the last line it wrote on standard error.
last_said({Status, Out, Err}) ->
    {Status, Out, last_line(Err) ++ "\n"}.

last_line(Text) ->
    lists:last(string:split(string:trim(Text, trailing, "\n"), "\n", all)).

%% The last Count lines of Text, each with its line feed.
last_lines(Text, Count) ->
    Lines = string:split(string:trim(Text, trailing, "\n"), "\n", all),
    lists:flatten([[Line, "\n"] || Line <- lists:nthtail(length(Lines) - Count, Lines)]).

%% Refusals as `ern install` writes them, each after its name; and as the
%% job Job writes them.
lines(Lines) ->
    lines_of("install", Lines).

lines_of(Job, Lines) ->
    lists:flatten([["ern ", Job, ": ", Line, "\n"] || Line <- Lines]).

%% What `ern install` says of the address Address.
address_refusal(Address) ->
    Address ++ ": ern install reads no network; download the archive and name the file".

%% Lines as `--verbose` writes them; and the lines of what a job wrote on
%% standard error that say a page written.
said_lines(Lines) ->
    lists:flatten([[Line, "\n"] || Line <- Lines]).

wrote_lines(Said) ->
    [Line || Line <- string:split(Said, "\n", all), lists:prefix("wrote ", Line)].

tmp() ->
    ern_helpers:tmp("ern_installation_").

%% A file written at Relative under Dir, every user's to read, and each
%% directory between them every user's to read and enter, whatever the
%% host's mask, since `ern install` refuses a package's directory that holds
%% another beneath its top (report §11.9).
write(Dir, Relative, Bytes) ->
    Path = ern_helpers:write(Dir, Relative, Bytes),
    ok = file:change_mode(Path, 8#644),
    Between = filename:split(filename:dirname(Relative)) -- ["."],
    [ok = file:change_mode(filename:join([Dir | lists:sublist(Between, Count)]), 8#755)
     || Count <- lists:seq(1, length(Between))],
    Path.

read(Path) ->
    {ok, Bytes} = file:read_file(Path),
    Bytes.

%% The names in Dir, dot names among them, sorted.
names(Dir) ->
    {ok, Names} = file:list_dir_all(Dir),
    lists:sort(Names).

%% Every name under Dir, each its path from Dir, in order.
every_name(Dir) ->
    lists:sort(lists:append([[Name | [filename:join(Name, Under) || Under <- every_name(Path)]]
                             || Name <- names(Dir), Path <- [filename:join(Dir, Name)],
                                filelib:is_dir(Path)]
                            ++ [[Name] || Name <- names(Dir),
                                          not filelib:is_dir(filename:join(Dir, Name))])).

%% The modification time of the file at Path, in seconds, and the file
%% given the time Time.
modified(Path) ->
    {ok, #file_info{mtime = Time}} = file:read_file_info(Path, [{time, posix}]),
    Time.

aged(Path, Time) ->
    ok = file:change_time(Path, Time).

%% The permission bits of the file at Path, no link followed.
mode(Path) ->
    {ok, #file_info{mode = Mode}} = file:read_link_info(Path),
    Mode band 8#7777.
