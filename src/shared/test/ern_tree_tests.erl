%% ern_tree: what the toolchain finds of its own under its tree.
-module(ern_tree_tests).

-include_lib("eunit/include/eunit.hrl").

%% report §11.2: the toolchain's own Erlang is the code bin/ern puts on the
%% host's path and each library's shim, by which the look, the code digest and
%% the manual pages' times know it; no test's module is among it. A regression
%% test, written after the code: moved beside their libraries the shims would
%% have fallen out of all three
own_code_test() ->
    Own = [filename:basename(Beam, ".beam") || Beam <- ern_tree:own_code()],
    ?assertEqual([], ["ern_cli", "ern_tree", "ern_node", "ern_rt", "ern_shell", "ern_json",
                      "ern_regex", "ern_uri"] -- Own),
    ?assertEqual([], [Module || Module <- ["ern_tree_tests", "ern_named", "ern_lexemes"],
                                lists:member(Module, Own)]).

%% docs/design/install.md: the directories of the toolchain's code are the
%% ones that hold it, and no directory of a test's
code_path_test() ->
    Path = ern_tree:code_path(),
    ?assertEqual([], [Directory || Directory <- Path, not filelib:is_dir(Directory)]),
    ?assert(lists:member(filename:dirname(code:which(ern_tree)), Path)),
    ?assertEqual([], [Directory || Directory <- Path, filename:basename(Directory) =/= "ebin"]).

%% docs/development.md: tools/code_path.sh, which the Makefiles and the
%% machines' tools take the code path from, names the directories
%% ern_tree:code_path/0 names, in its order, a tree with a space and a
%% quote in its name among them
code_path_script_test() ->
    Tree = ern_tree:tree(),
    Script = ern_helpers:quoted(filename:join(Tree, "tools/code_path.sh")),
    Expanded = os:cmd("eval \"set -- $(sh " ++ Script ++ " "
                      ++ ern_helpers:quoted(Tree) ++ ")\";"
                      " printf '%s\\n' \"$@\""),
    Lines = string:split(string:trim(Expanded, trailing), "\n", all),
    ?assertEqual(ern_tree:code_path(), [Arg || Arg <- Lines, Arg =/= "-pa"]),
    Named = os:cmd("sh " ++ Script ++ " \"/a b/it's\""),
    ?assertMatch({_, _}, binary:match(list_to_binary(Named),
                                      <<"-pa '/a b/it'\\''s'/build/shared/ebin ">>)).

%% docs/development.md: the repository's Makefile gives the script the
%% checkout's path quoted, so that in a checkout whose path holds a space and
%% a quote a recipe's shell reads its code path as the script names it, and
%% the checkout's path as one word. The Makefile is run in such a directory
%% through links to the three parts it reads, with a rule of the test's own.
%% A regression test: the path was given unquoted, and the code path was
%% empty.
makefile_code_path_test() ->
    ern_helpers:tmp("ern_tree_make_", fun makefile_code_path/1).

makefile_code_path(Base) ->
    Tree = ern_tree:tree(),
    Dir = filename:join(Base, "a b/it's"),
    ok = filelib:ensure_path(Dir),
    [ok = file:make_symlink(filename:join(Tree, Part), filename:join(Dir, Part))
     || Part <- ["Makefile", "test", "tools"]],
    Quoted = ern_helpers:quoted(Dir),
    Script = ern_helpers:quoted(filename:join(Tree, "tools/code_path.sh")),
    Shown = os:cmd("make -s --no-print-directory -C " ++ Quoted ++ " --eval"
                   " 'shown: ; @printf \"%s\\n\" $(HERE) $(CODE_PATH)' shown 2>/dev/null"),
    Expanded = os:cmd("eval \"set -- $(sh " ++ Script ++ " " ++ Quoted ++ ")\";"
                      " printf '%s\\n' \"$@\""),
    ?assertEqual(Dir ++ "\n" ++ Expanded, Shown).
