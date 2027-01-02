%% `ern unpack --download` (report §11.9): the job run whole, `Ernest.Unpack`
%% over its client `src/shell/ern_download.erl`, in a root package of the
%% test's own (ern_unpack_tests), against a server of the test's own over
%% HTTPS at 127.0.0.1, whose certificate the test makes. No test reads
%% another network.
%%
%% The job holds a server to the host's authorities, which the host reads
%% from the file that its own application variable `cacerts_path` names
%% where it is set (public_key:cacerts_get/0). A test sets it in the host it
%% runs the job in. `bin/ern` starts a host that reads no such setting.
-module(ern_download_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("kernel/include/file.hrl").
-include_lib("public_key/include/public_key.hrl").

-import(ern_unpack_tests, [archive/1, needing_archive/3, put_archive/3, digest/1, in_root/1,
                           manifest/1, manifest_text/1, write/2, said/1, lines/1, names/1,
                           held/1]).

%%
%% What is downloaded
%%

%% report §11.9: the archive of a named package that `lib` lacks, and no
%% `lib` itself, is downloaded from its entry's `url`, said as it begins,
%% stands in `lib` and is unpacked; the manifest is left as it was. A second
%% run says nothing, asks nothing of the server and changes nothing
one_package_test() ->
    with_server(fun(Server) ->
        ok = file:del_dir("lib"),
        Archive = needing_archive("leaf", "1.2.0", []),
        Entry = served(Server, "leaf", "1.2.0", Archive),
        manifest([Entry]),
        Manifest = held("package.conf"),
        ?assertEqual({0, lines([downloading(Entry)])}, download()),
        ?assertEqual([".unpack", "leaf", "leaf-1.2.0.tar.gz"], names("lib")),
        ?assertEqual({ok, Archive}, file:read_file("lib/leaf-1.2.0.tar.gz")),
        ?assertEqual({ok, <<"1.2.0\n">>}, file:read_file("lib/leaf/VERSION")),
        ?assertEqual(Manifest, held("package.conf")),
        ?assertEqual([path(Entry)], requests(Server)),
        Held = held("."),
        ?assertEqual({0, <<>>}, download()),
        ?assertEqual(Held, held(".")),
        ?assertEqual([], requests(Server))
    end).

%% report §11.9: the packages that the named packages need, and those that
%% they need, are downloaded until none is missing, each at the latest
%% version a manifest names: `leaf` 1.2.0, which `mid` names, gives way to
%% the 1.3.0 that `foo` names. Their entries are added last, in the order the
%% packages name them, each said with the package whose entry it is, before
%% the packages are unpacked; `old`, which `leaf` 1.2.0 alone needs, is
%% neither downloaded nor added. A second run says and changes nothing, and the program builds
tree_test() ->
    with_server(fun(Server) ->
        Base = served(Server, "base", "0.1.0", needing_archive("base", "0.1.0", [])),
        Old = served(Server, "old", "3.0.0", needing_archive("old", "3.0.0", [])),
        Early = served(Server, "leaf", "1.2.0", needing_archive("leaf", "1.2.0", [Old])),
        Leaf = served(Server, "leaf", "1.3.0", needing_archive("leaf", "1.3.0", [Base])),
        Foo = served(Server, "foo", "0.1.0", needing_archive("foo", "0.1.0", [Leaf])),
        Mid = served(Server, "mid", "0.4.0", needing_archive("mid", "0.4.0", [Early, Foo])),
        manifest([Mid]),
        ?assertEqual({0, lines([downloading(Mid), downloading(Early), downloading(Foo),
                                downloading(Leaf), downloading(Base),
                                "package.conf: added leaf 1.3.0, which foo 0.1.0 needs",
                                "package.conf: added foo 0.1.0, which mid 0.4.0 needs",
                                "package.conf: added base 0.1.0, which leaf 1.3.0 needs"])},
                     download()),
        ?assertEqual(added(manifest_text([Mid]), "    ", [Leaf, Foo, Base]), manifest_read()),
        ?assertEqual([{"base", <<"0.1.0\n">>}, {"foo", <<"0.1.0\n">>}, {"leaf", <<"1.3.0\n">>},
                      {"mid", <<"0.4.0\n">>}],
                     standing()),
        _ = requests(Server),
        Held = held("."),
        ?assertEqual({0, <<>>}, download()),
        ?assertEqual({Held, []}, {held("."), requests(Server)}),
        write("src/given.ern", <<"export fn main() : Unit = Io.println(\"built\")\n">>),
        ?assertEqual({0, <<>>}, said(["build", "src"]))
    end).

%% report §11.9: a version that gave way is not missed: the archive of
%% `leaf` 1.2.0 is gone, and `foo` names 1.3.0. Nor does a package add
%% another without an end where each leads to the other
gave_way_test() ->
    with_server(fun(Server) ->
        Gone = named(Server, "leaf", "1.2.0", <<"gone">>),
        Loop = served(Server, "leaf", "1.3.0",
                      needing_archive("leaf", "1.3.0", [{"foo", "0.1.0", none, none}])),
        Foo = served(Server, "foo", "0.1.0", needing_archive("foo", "0.1.0", [Loop])),
        manifest([served(Server, "mid", "0.4.0", needing_archive("mid", "0.4.0", [Gone, Foo]))]),
        {Status, Said} = download(),
        ?assertEqual({0, [<<"ern unpack: package.conf: added leaf 1.3.0, which foo 0.1.0 needs">>,
                          <<"ern unpack: package.conf: added foo 0.1.0, which mid 0.4.0 needs">>]},
                     {Status, [Line || Line <- binary:split(Said, <<"\n">>, [global]),
                                       binary:match(Line, <<"added">>) =/= nomatch]})
    end).

%% report §11.9: an archive in `lib` is not downloaded again, a named
%% package's nor one's that it needs, nor is that of a package that stands
%% at its entry's version, in a directory or through a link made by hand, or
%% that stands with no entry; and the manifest of each is read for what it
%% needs
not_downloaded_test() ->
    with_server(fun(Server) ->
        Bytes = fun(Name, Needed) -> needing_archive(Name, "1.0.0", Needed) end,
        Here = fun(Name, Needed) ->
                   put_archive(Name, "1.0.0", Bytes(Name, Needed)),
                   named(Server, Name, "1.0.0", Bytes(Name, Needed))
               end,
        Stands = fun(Dir, Name, Needed) ->
                     write([Dir, "/package.conf"], manifest_text(Needed)),
                     write([Dir, "/VERSION"], "1.0.0\n"),
                     named(Server, Name, "1.0.0", <<"elsewhere">>)
                 end,
        One = Here("one", []),
        Two = Stands("lib/two", "two", []),
        Three = Here("three", []),
        Four = served(Server, "four", "1.0.0", Bytes("four", [])),
        Archived = Here("archived", [One]),
        Placed = Stands("lib/placed", "placed", [Two, Three]),
        Linked = Stands("checkout", "linked", [Four]),
        ok = file:make_symlink("../checkout", "lib/linked"),
        manifest([Archived, Placed, Linked]),
        ?assertEqual({0, lines([downloading(Four),
                                "package.conf: added one 1.0.0, which archived 1.0.0 needs",
                                "package.conf: added two 1.0.0, which placed 1.0.0 needs",
                                "package.conf: added three 1.0.0, which placed 1.0.0 needs",
                                "package.conf: added four 1.0.0, which linked 1.0.0 needs"])},
                     download()),
        ?assertEqual([path(Four)], requests(Server)),
        ?assertEqual(["archived", "four", "linked", "one", "placed", "three", "two"],
                     [Name || {Name, _} <- standing()]),
        ?assertEqual({ok, "../checkout"}, file:read_link("lib/linked"))
    end).

%% report §11.9: without `--download` the job reads no network, adds no
%% entry and starts none of the host's client, and the refusal of a package
%% whose archive is not there names the option; that of one with no `url`
%% does not
without_the_option_test() ->
    with_server(fun(Server) ->
        Leaf = served(Server, "leaf", "1.2.0", needing_archive("leaf", "1.2.0", [])),
        Mid = needing_archive("mid", "0.4.0", [Leaf]),
        put_archive("mid", "0.4.0", Mid),
        manifest([named(Server, "mid", "0.4.0", Mid), Leaf, {"foo", "0.1.0", none, digest(<<>>)}]),
        Before = held("package.conf"),
        _ = application:stop(inets),
        true = code:delete(ern_download) orelse not is_loaded(ern_download),
        ?assertEqual({1, lines(["package.conf: leaf 1.2.0 is not under lib; download " ++ url(Leaf)
                                ++ " to lib/leaf-1.2.0.tar.gz, or run ern unpack --download",
                                "package.conf: foo 0.1.0 is not under lib; put foo-0.1.0.tar.gz"
                                " in lib"])},
                     said(["unpack"])),
        ?assertEqual([], requests(Server)),
        ?assertEqual(Before, held("package.conf")),
        ?assertNot(is_loaded(ern_download)),
        ?assertNot(lists:keymember(inets, 1, application:which_applications()))
    end).

is_loaded(Module) ->
    code:is_loaded(Module) =/= false.

%%
%% What is refused
%%

%% report §11.9: a download that fails is refused with its reason and stops
%% no other: one the server has not, one whose bytes are not the entry's, one
%% whose connection is dropped, one of a host that takes none and of one no
%% resolver knows, one whose certificate the host's authorities do not vouch
%% for, and one that names another host. Nothing of them is left in `lib`,
%% and the package whose archive came is unpacked. A package needed whose
%% download failed is not added, and the lines of `ern build`'s rule say its
%% entry
failures_test() ->
    with_server(fun(Server) ->
        Entry = fun(Name, Answer) ->
                    given(Server, "/ada/" ++ Name, Answer),
                    {Name, "1.0.0", url(Server, "/ada/" ++ Name), digest(<<"right">>)}
                end,
        Lost = Entry("lost", status("404 Not Found")),
        Needing = needing_archive("good", "1.0.0", [Lost]),
        Good = served(Server, "good", "1.0.0", Needing),
        Gone = Entry("gone", status("404 Not Found")),
        Wrong = Entry("wrong", whole(<<"wrong">>)),
        Cut = Entry("cut", <<"HTTP/1.1 200 OK\r\nContent-Length: 300\r\n\r\nright">>),
        Dropped = Entry("dropped", <<>>),
        Closed = {"closed", "1.0.0", ["https://localhost:", closed_port(), "/closed"],
                  digest(<<"right">>)},
        Unknown = {"unknown", "1.0.0", "https://ernest.invalid/unknown", digest(<<"right">>)},
        #{root := Root} = Server,
        Stranger = server(authority(), "localhost"),
        Elsewhere = server(Root, "elsewhere.example"),
        At = fun(Name, Other) ->
                 {Name, "1.0.0", url(Other, "/" ++ Name), digest(<<"right">>)}
             end,
        Untrusted = At("untrusted", Stranger),
        Other = At("other", Elsewhere),
        Named = [Gone, Wrong, Good, Cut, Dropped, Closed, Unknown, Untrusted, Other],
        manifest(Named),
        Before = held("package.conf"),
        Refused = fun(Refusals) -> [[url(Refusal), ": ", Reason] || {Refusal, Reason} <- Refusals]
                  end,
        ?assertEqual({1, lines([downloading(One) || One <- Named ++ [Lost]]
                               ++ Refused([{Gone, "404 Not Found"},
                                           {Wrong, "its sha256 is " ++ digest(<<"wrong">>)
                                            ++ ", and the entry for wrong says "
                                            ++ digest(<<"right">>)},
                                           {Cut, "the connection closed"},
                                           {Dropped, "the connection closed"},
                                           {Closed, "connection refused"},
                                           {Unknown, "non-existing domain"},
                                           {Untrusted, "TLS alert: Unknown CA"},
                                           {Other, "TLS alert: Bad Certificate {bad_cert,"
                                            "{hostname_check_failed,{requested,\"localhost\"},"
                                            " {received,[{dNSName,\"elsewhere.example\"}]}}}"},
                                           {Lost, "404 Not Found"}])
                               ++ ["package.conf: good 1.0.0 needs lost from 1.0.0, and no entry"
                                   " names lost; add " ++ entry_text(Lost)])},
                     download()),
        ?assertEqual([".unpack", "good", "good-1.0.0.tar.gz"], names("lib")),
        ?assertEqual(Before, held("package.conf"))
    end).

%% report §11.9: an entry with no `sha256` has nothing to hold an archive to,
%% and one with no `url` nowhere to read it from: neither is downloaded, and
%% each is refused as without the option, but that the option is not named
no_digest_test() ->
    with_server(fun(Server) ->
        {Name, Version, Url, _} = served(Server, "leaf", "1.2.0",
                                         needing_archive("leaf", "1.2.0", [])),
        manifest([{Name, Version, Url, none}, {"mid", "0.4.0", none, digest(<<"x">>)}]),
        ?assertEqual({1, lines(["package.conf: the entry for leaf has no sha256",
                                ["package.conf: leaf 1.2.0 is not under lib; download ", Url,
                                 " to lib/leaf-1.2.0.tar.gz"],
                                "package.conf: mid 0.4.0 is not under lib; put mid-0.4.0.tar.gz"
                                " in lib"])},
                     download()),
        ?assertEqual([], requests(Server))
    end).

%% report §11.9: the job follows a redirect to an `https` address, a relative
%% one too, up to 20, and refuses the next, one to `http` and one that gives
%% no address
redirects_test() ->
    with_server(fun(Server) ->
        Archive = needing_archive("leaf", "1.2.0", []),
        given(Server, "/there", whole(Archive)),
        [given(Server, "/step/" ++ integer_to_list(Count),
               redirect(case Count of 20 -> url(Server, "/there"); _ -> next(Count) end))
         || Count <- lists:seq(1, 20)],
        given(Server, "/loop", redirect("/loop")),
        given(Server, "/bare", redirect("http://localhost/there")),
        given(Server, "/bad", redirect("https://local host/there")),
        given(Server, "/none", status("302 Found")),
        At = fun(Name, Path) -> {Name, "1.2.0", url(Server, Path), digest(Archive)} end,
        Followed = At("leaf", "/step/1"),
        Refused = [At("loop", "/loop"), At("bare", "/bare"), At("bad", "/bad"),
                   At("none", "/none")],
        manifest([Followed | Refused]),
        ?assertEqual({1, lines([downloading(Entry) || Entry <- [Followed | Refused]]
                               ++ [[url(Entry), ": ", Reason]
                                   || {Entry, Reason} <-
                                          lists:zip(Refused,
                                                    ["more than 20 redirects",
                                                     "redirects to http://localhost/there, and ern"
                                                     " unpack reads https alone",
                                                     "redirects to https://local host/there, and"
                                                     " ern unpack reads https alone",
                                                     "302 Found"])])},
                     download()),
        Requests = requests(Server),
        ?assertEqual(21, length([Path || "/loop" = Path <- Requests])),
        ?assertEqual(21, length([Path || Path <- Requests,
                                         Path =:= "/there" orelse lists:prefix("/step", Path)])),
        ?assertEqual([{"leaf", <<"1.2.0\n">>}], standing())
    end).

%% Where the step Count of a chain of redirects leads, relative to it.
next(Count) ->
    integer_to_list(Count + 1).

%% report §11.9, §8.6: the job waits as long as the server takes, and its
%% wait is no deadlock: the server answers once the run has been looked at
%% twice. It says what it downloads as it begins, before the server answers.
%% What a run that was ended left of an archive, and beside the package, does
%% not reach the next, and goes
waits_test_() ->
    {timeout, 60, fun waits/0}.

waits() ->
    with_server(fun(Server) ->
        Archive = needing_archive("leaf", "1.2.0", []),
        Entry = {"leaf", "1.2.0", url(Server, "/slow"), digest(Archive)},
        Test = self(),
        Device = spawn_link(fun() -> telling(Test) end),
        given(Server, "/slow", fun() ->
                                   Test ! asked,
                                   ok = ern_waits:looked(2),
                                   whole(Archive)
                               end),
        write("lib/.leaf-1.2.0.tar.gz", binary:part(Archive, 0, 100)),
        write("lib/.leaf-1.2.0.private/leaf-1.2.0/VERSION", "1.2.0\n"),
        manifest([Entry]),
        ?assertEqual(0, ern_cli:ern(["unpack", "--download"], Device)),
        ?assertEqual([{said, lines([downloading(Entry)])}, asked], told()),
        ?assertEqual([".unpack", "leaf", "leaf-1.2.0.tar.gz"], names("lib"))
    end).

%% An error device that tells Test what it is given, before it answers.
telling(Test) ->
    receive
        {io_request, From, ReplyAs, {put_chars, _Encoding, Chars}} ->
            Test ! {said, iolist_to_binary(Chars)},
            From ! {io_reply, ReplyAs, ok},
            telling(Test);
        {io_request, From, ReplyAs, _} ->
            From ! {io_reply, ReplyAs, {error, enotsup}},
            telling(Test)
    end.

%% What the error device and the server told, in order.
told() ->
    receive
        {said, _} = Said -> [Said | told()];
        asked -> [asked | told()]
    after 0 ->
        []
    end.

%% report §11.9: an archive the job cannot write is refused with its file and
%% the host's reason, and nothing is said of its digest
unwritten_test() ->
    with_server(fun(Server) ->
        Entry = served(Server, "leaf", "1.2.0", needing_archive("leaf", "1.2.0", [])),
        write("lib/.unpack", <<>>),
        manifest([Entry]),
        ok = file:change_mode("lib", 8#555),
        try
            ?assertEqual({1, lines([downloading(Entry),
                                    "lib/.leaf-1.2.0.tar.gz: permission denied"])},
                         download())
        after
            file:change_mode("lib", 8#755)
        end
    end).

%% report §11.9: where this Erlang/OTP was installed without `inets`, which
%% Debian keeps in a package of its own, the job says so
no_inets_test() ->
    with_server(fun(Server) ->
        Entry = served(Server, "leaf", "1.2.0", needing_archive("leaf", "1.2.0", [])),
        manifest([Entry]),
        _ = application:stop(inets),
        _ = application:unload(inets),
        Ebin = filename:join(code:lib_dir(inets), "ebin"),
        true = code:del_path(Ebin),
        try
            ?assertEqual({1, lines([downloading(Entry),
                                    [url(Entry), ": this Erlang/OTP has no inets, which --download"
                                     " needs"]])},
                         download())
        after
            true = code:add_pathz(Ebin)
        end
    end).

%%
%% The proxy
%%

%% report §11.9: the job goes through the proxy that `https_proxy` names, or
%% `HTTPS_PROXY`, its scheme written or left out, with the user and the
%% password it gives, and speaks TLS with the server through it; but not for
%% a host that `no_proxy` holds, by its name, by its domain's or by `*`. A
%% proxy that refuses or takes no connection is refused with its answer or
%% its address, and so is an address that is no HTTP proxy's
proxy_test() ->
    with_server(fun(Server) ->
        Archive = needing_archive("leaf", "1.2.0", []),
        Entry = served(Server, "leaf", "1.2.0", Archive),
        manifest([Entry]),
        #{port := Port} = Server,
        Run = fun(Variables) ->
                  _ = file:del_dir_r("lib/leaf"),
                  _ = file:delete("lib/leaf-1.2.0.tar.gz"),
                  Ran = with_environment(Variables, fun download/0),
                  {Ran, proxied()}
              end,
        Done = {0, lines([downloading(Entry)])},
        Refused = fun(Reason) ->
                      {1, lines([downloading(Entry), [url(Entry), ": ", Reason]])}
                  end,
        Connect = "CONNECT localhost:" ++ integer_to_list(Port) ++ " HTTP/1.1",
        Proxy = "localhost:" ++ integer_to_list(proxy(tunnels)),
        ?assertEqual({Done, [{Connect, none}]}, Run([{"https_proxy", "http://" ++ Proxy}])),
        ?assertEqual({Done, [{Connect, none}]}, Run([{"HTTPS_PROXY", Proxy}])),
        ?assertEqual({Done, [{Connect, "Basic " ++ base64:encode_to_string("a@b:c")}]},
                     Run([{"https_proxy", "http://a%40b:c@" ++ Proxy}])),
        [?assertEqual({Done, []}, Run([{"https_proxy", Proxy}, {Name, NoProxy}]))
         || {Name, NoProxy} <- [{"no_proxy", "example.org, LOCALHOST"}, {"NO_PROXY", "*"},
                                {"no_proxy", ".localhost"}]],
        ?assertEqual({Done, [{Connect, none}]},
                     Run([{"https_proxy", Proxy}, {"no_proxy", "host,ocalhost"}])),
        ?assertEqual({Done, []}, Run([{"https_proxy", ""}])),
        Refusing = "localhost:" ++ integer_to_list(proxy(refuses)),
        ?assertEqual({Refused("the proxy answered 403 Forbidden"), [{Connect, none}]},
                     Run([{"https_proxy", Refusing}])),
        Closed = "localhost:" ++ closed_port(),
        ?assertEqual({Refused("the proxy " ++ Closed ++ ": connection refused"), []},
                     Run([{"https_proxy", Closed}])),
        ?assertEqual({Refused("https_proxy is no http proxy's address, and ern unpack goes through"
                              " no other"), []},
                     Run([{"https_proxy", "socks5://a:secret@" ++ Proxy}]))
    end).

%%
%% What is not added
%%

%% report §11.9: the job does not choose between two entries of a package
%% that no root entry names, of two owners, whatever their versions, or of
%% one version and two digests; an earlier version's digest is none of its
%% matter. It downloads neither, adds nothing and unpacks the named packages,
%% whose lines of `ern build`'s rule follow
two_entries_test() ->
    with_server(fun(Server) ->
        Entry = fun(Name, Version, Path, Digest) ->
                    {Name, Version, url(Server, Path), digest(Digest)}
                end,
        Early = Entry("http", "0.5.0", "/ada/http", <<"1">>),
        Http = Entry("http", "0.6.0", "/Bob/http", <<"2">>),
        Leaf = Entry("leaf", "1.3.0", "/ada/leaf", <<"3">>),
        Altered = Entry("leaf", "1.3.0", "/ada/leaf", <<"4">>),
        Base = Entry("base", "1.0.0", "/ada/base", <<"5">>),
        Later = served(Server, "base", "1.1.0", needing_archive("base", "1.1.0", [])),
        Mid = served(Server, "mid", "0.4.0", needing_archive("mid", "0.4.0", [Early, Leaf, Base])),
        Foo = served(Server, "foo", "0.1.0",
                     needing_archive("foo", "0.1.0",
                                     [Http, Altered, setelement(4, Base, digest(<<"6">>))])),
        Bar = served(Server, "bar", "0.2.0", needing_archive("bar", "0.2.0", [Later])),
        manifest([Mid, Foo, Bar]),
        Before = held("package.conf"),
        Needs = fun(Package, {Name, Version, _, _}) ->
                    ["package.conf: ", Package, " needs ", Name, " from ", Version,
                     ", and no entry names ", Name]
                end,
        ?assertEqual({1, lines([downloading(Mid), downloading(Foo), downloading(Bar),
                                downloading(Later),
                                "package.conf: mid 0.4.0 takes http from localhost/ada, and foo"
                                " 0.1.0 from localhost/bob; add the entry of the one to use",
                                "package.conf: mid 0.4.0 names another archive of leaf 1.3.0 than"
                                " foo 0.1.0 does; add the entry of the one to use",
                                Needs("mid 0.4.0", Early),
                                [Needs("mid 0.4.0", Leaf), "; add ", entry_text(Leaf)],
                                Needs("mid 0.4.0", Base),
                                [Needs("foo 0.1.0", Http), "; add ", entry_text(Http)],
                                Needs("foo 0.1.0", Altered),
                                Needs("foo 0.1.0", Base),
                                [Needs("bar 0.2.0", Later), "; add ", entry_text(Later)]])},
                     download()),
        ?assertEqual(Before, held("package.conf")),
        ?assertEqual(["bar", "foo", "mid"], [Name || {Name, _} <- standing()])
    end).

%% report §11.9: an entry without a `url` or a `sha256`, in a manifest that is
%% read, is not added, and neither is any other: it is refused in `ern
%% build`'s words, one that a package needs which the job alone found among
%% them. An entry of the same version that has both is added
incomplete_test() ->
    with_server(fun(Server) ->
        Refused = fun(Incomplete) ->
                      Foo = served(Server, "foo", "0.1.0",
                                   needing_archive("foo", "0.1.0", [Incomplete])),
                      Mid = served(Server, "mid", "0.4.0",
                                   needing_archive("mid", "0.4.0", [Foo])),
                      manifest([Mid]),
                      Before = held("package.conf"),
                      ?assertEqual({1, lines([downloading(Mid), downloading(Foo),
                                              ["package.conf: mid 0.4.0 needs foo from 0.1.0, and"
                                               " no entry names foo; add ", entry_text(Foo)],
                                              ["package.conf: foo 0.1.0 needs leaf from 1.3.0, and"
                                               " no entry names leaf; add ",
                                               entry_text(Incomplete)]])},
                                   download()),
                      ?assertEqual(Before, held("package.conf")),
                      ok = file:del_dir_r("lib"),
                      ok = file:make_dir("lib")
                  end,
        Leaf = served(Server, "leaf", "1.3.0", needing_archive("leaf", "1.3.0", [])),
        Refused(setelement(3, Leaf, none)),
        Refused(setelement(4, Leaf, none)),
        Mid = served(Server, "mid", "0.4.0",
                     needing_archive("mid", "0.4.0", [setelement(4, Leaf, none)])),
        Foo = served(Server, "foo", "0.1.0", needing_archive("foo", "0.1.0", [Leaf])),
        manifest([Mid, Foo]),
        ?assertEqual({0, lines([downloading(Mid), downloading(Foo), downloading(Leaf),
                                "package.conf: added leaf 1.3.0, which foo 0.1.0 needs"])},
                     download())
    end).

%% report §11.9: an entry of the root package's that is too early is refused
%% with the entry to write, never changed, and no entry is added; it is so
%% for a package that the job alone found as for a named one
too_early_test() ->
    with_server(fun(Server) ->
        Own = served(Server, "leaf", "1.2.0", needing_archive("leaf", "1.2.0", [])),
        Later = named(Server, "leaf", "1.3.0", <<"later">>),
        Foo = served(Server, "foo", "0.1.0", needing_archive("foo", "0.1.0", [Later])),
        Mid = served(Server, "mid", "0.4.0", needing_archive("mid", "0.4.0", [Foo])),
        manifest([Mid, Own]),
        Before = held("package.conf"),
        ?assertEqual({1, lines([downloading(Mid), downloading(Own), downloading(Foo),
                                ["package.conf: mid 0.4.0 needs foo from 0.1.0, and no entry"
                                 " names foo; add ", entry_text(Foo)],
                                ["package.conf: foo 0.1.0 needs leaf from 1.3.0, and the entry for"
                                 " leaf says 1.2.0; write ", entry_text(Later),
                                 " in its place"]])},
                     download()),
        ?assertEqual(Before, held("package.conf")),
        ?assertEqual(["leaf", "mid"], [Name || {Name, _} <- standing()])
    end).

%% report §11.9, §4.2: an entry whose name takes a namespace no package may
%% take, in a manifest that is read, is not downloaded and not added, since
%% every job would refuse the manifest then
taken_test() ->
    with_server(fun(Server) ->
        Io = named(Server, "io", "1.0.0", <<"x">>),
        Mid = served(Server, "mid", "0.4.0", needing_archive("mid", "0.4.0", [Io])),
        manifest([Mid]),
        Before = held("package.conf"),
        ?assertEqual({1, lines([downloading(Mid),
                                "mid 0.4.0: the entry for io names Io, which no package may take",
                                ["package.conf: mid 0.4.0 needs io from 1.0.0, and no entry names"
                                 " io; add ", entry_text(Io)]])},
                     download()),
        ?assertEqual(Before, held("package.conf"))
    end).

%% report §11.9: an entry whose `version` was raised and whose `url` and
%% `sha256` were not is refused in one line, which names the `url` and what
%% the archive there holds. Nothing of the archive is left in `lib`, so the
%% run after the entry was corrected downloads the right one and unpacks it
raised_version_test() ->
    with_server(fun(Server) ->
        Early = served(Server, "leaf", "1.1.0", needing_archive("leaf", "1.1.0", [])),
        manifest([Early]),
        ?assertEqual({0, lines([downloading(Early)])}, download()),
        manifest([setelement(2, Early, "1.2.0")]),
        ok = file:del_dir_r("lib/leaf"),
        ?assertEqual({1, lines([downloading(Early),
                                [url(Early), ": holds leaf-1.1.0, and no leaf-1.2.0"]])},
                     download()),
        ?assertEqual([".unpack", "leaf-1.1.0.tar.gz"], names("lib")),
        Later = served(Server, "leaf", "1.2.0", needing_archive("leaf", "1.2.0", [])),
        manifest([Later]),
        ?assertEqual({0, lines([downloading(Later)])}, download()),
        ?assertEqual([{"leaf", <<"1.2.0\n">>}], standing())
    end).

%% report §11.9: a downloaded archive that the job refuses for what it holds,
%% its `VERSION` or a module of the host's, is not kept, and each refusal of
%% it names its `url`, that of a `.beam` another package holds among them.
%% One that stood in `lib` before stays there and is named by its path
not_kept_test() ->
    with_server(fun(Server) ->
        Archive = fun(Name, Version, Beam) ->
                      archive([{<<Name/binary, "-1.0.0/package.conf">>, $0, 8#644,
                                manifest_text([])},
                               {<<Name/binary, "-1.0.0/VERSION">>, $0, 8#644, Version},
                               {<<Name/binary, "-1.0.0/ebin/", Beam/binary>>, $0, 8#644, <<"x">>}])
                  end,
        Says = served(Server, "says", "1.0.0", Archive(<<"says">>, <<"1.1.0\n">>, <<"util.beam">>)),
        Hosts = served(Server, "hosts", "1.0.0",
                       Archive(<<"hosts">>, <<"1.0.0\n">>, <<"lists.beam">>)),
        Stood = Archive(<<"stood">>, <<"1.1.0\n">>, <<"util.beam">>),
        put_archive("stood", "1.0.0", Stood),
        manifest([Says, Hosts, named(Server, "stood", "1.0.0", Stood)]),
        ?assertEqual({1, lines([downloading(Says), downloading(Hosts),
                                [url(Says), ": holds says 1.1.0, and the entry for says says"
                                 " 1.0.0"],
                                [url(Says), ": util.beam is stood's too, and the host loads one"],
                                [url(Hosts), ": lists.beam is the host's own module, which is"
                                 " found first"],
                                "lib/stood-1.0.0.tar.gz: holds stood 1.1.0, and the entry for stood"
                                " says 1.0.0",
                                "lib/stood-1.0.0.tar.gz: util.beam is says's too, and the host"
                                " loads one"])},
                     download()),
        ?assertEqual([".unpack", "stood-1.0.0.tar.gz"], names("lib"))
    end).

%% report §11.9: two archives needed that hold one `.beam` each refuse the
%% other, by their paths, and leave the manifest as it was. Nothing else of
%% them is refused, so each stands in `lib`, and the next run downloads none
refused_archive_test() ->
    with_server(fun(Server) ->
        Beam = fun(Name) ->
                   archive([{<<Name/binary, "-1.0.0/package.conf">>, $0, 8#644, manifest_text([])},
                            {<<Name/binary, "-1.0.0/VERSION">>, $0, 8#644, <<"1.0.0\n">>},
                            {<<Name/binary, "-1.0.0/ebin/util.beam">>, $0, 8#644, <<"x">>}])
               end,
        One = served(Server, "one", "1.0.0", Beam(<<"one">>)),
        Two = served(Server, "two", "1.0.0", Beam(<<"two">>)),
        Mid = served(Server, "mid", "0.4.0", needing_archive("mid", "0.4.0", [One, Two])),
        manifest([Mid]),
        Before = held("package.conf"),
        {Status, Said} = download(),
        ?assertEqual(1, Status),
        [?assertNotEqual(nomatch, binary:match(Said, lines([Line])))
         || Line <- ["lib/one-1.0.0.tar.gz: util.beam is two's too, and the host loads one",
                     "lib/two-1.0.0.tar.gz: util.beam is one's too, and the host loads one"]],
        ?assertEqual(Before, held("package.conf")),
        ?assertEqual([".unpack", "mid", "mid-0.4.0.tar.gz", "one-1.0.0.tar.gz",
                      "two-1.0.0.tar.gz"], names("lib")),
        _ = requests(Server),
        ?assertMatch({1, _}, download()),
        ?assertEqual([], requests(Server))
    end).

%%
%% The manifest written
%%

%% report §11.9: the entries are added after the last one, each on a line of
%% its own, and every other byte stands: in a file on one line, in one laid
%% out over lines, in one whose entry begins no line of its own or is written
%% over lines, where the last `]` of a string is no list's, where no line
%% feed ends the file, and where `ernest` comes last. A file whose list is
%% empty needs nothing and stands as it is
layouts_test() ->
    with_server(fun(Server) ->
        Leaf = served(Server, "leaf", "1.3.0", needing_archive("leaf", "1.3.0", [])),
        Foo = served(Server, "foo", "0.1.0", needing_archive("foo", "0.1.0", [])),
        write("lib/mid/package.conf", manifest_text([Leaf, Foo])),
        write("lib/mid/VERSION", "0.4.0\n"),
        Entry = "{\"name\": \"mid\", \"version\": \"0.4.0\"}",
        Release = ern_package:running_release(),
        Ernest = ["\"ernest\": \"", Release, "\""],
        Lines = fun(Indent) ->
                    [[",\n", Indent, entry_text(Needed)] || Needed <- [Leaf, Foo]]
                end,
        Layouts = [{["{", Ernest, ", \"packages\": [", Entry], "    ", "]}"},
                   {["{\n  ", Ernest, ",\n  \"packages\": [\n\t  ", Entry], "\t  ", "\n  ]\n}\n"},
                   {["{", Ernest, ",\n \"packages\": [\n", Entry], "", " \n ] } \n\n"},
                   {["{\n      \"packages\": [", Entry], "    ", ["],\n", Ernest, "}\n"]},
                   {["{", Ernest, ", \"packages\": [\r\n  {\r\n    \"name\": \"mid\",\r\n"
                     "    \"version\" : \"0.4.0\",\n"
                     "    \"url\": \"https://[2001:db8::1]/a/m\"\n  }"],
                    "  ", ["\r\n]}"]}],
        [begin
             write("package.conf", [Before, After]),
             _ = file:del_dir_r("lib/leaf"),
             ?assertMatch({0, _}, download()),
             ?assertEqual(iolist_to_binary([Before, Lines(Indent), After]), manifest_read())
         end || {Before, Indent, After} <- Layouts],
        Empty = iolist_to_binary(["{", Ernest, ", \"packages\": [ ]}"]),
        write("package.conf", Empty),
        ?assertEqual({0, <<>>}, download()),
        ?assertEqual(Empty, manifest_read())
    end).

%% report §11.9, §11: the manifest keeps its mode, and one that is a link
%% stays one, the file it leads to written; where the manifest may not be
%% written the job refuses it, adds nothing, and unpacks the named packages
manifest_file_test() ->
    with_server(fun(Server) ->
        Leaf = served(Server, "leaf", "1.3.0", needing_archive("leaf", "1.3.0", [])),
        Mid = served(Server, "mid", "0.4.0", needing_archive("mid", "0.4.0", [Leaf])),
        manifest([Mid]),
        ok = file:change_mode("package.conf", 8#444),
        Before = held("package.conf"),
        ?assertEqual({1, lines([downloading(Mid), downloading(Leaf),
                                "package.conf: permission denied",
                                ["package.conf: mid 0.4.0 needs leaf from 1.3.0, and no entry names"
                                 " leaf; add ", entry_text(Leaf)]])},
                     download()),
        ?assertEqual({Before, ["mid"]}, {held("package.conf"), [Name || {Name, _} <- standing()]}),
        ok = file:change_mode("package.conf", 8#640),
        ok = file:make_dir("conf"),
        ok = file:rename("package.conf", "conf/own.conf"),
        ok = file:make_symlink("conf/own.conf", "package.conf"),
        ?assertEqual({0, lines(["package.conf: added leaf 1.3.0, which mid 0.4.0 needs"])},
                     download()),
        ?assertEqual({ok, "conf/own.conf"}, file:read_link("package.conf")),
        ?assertEqual(["own.conf"], names("conf")),
        {ok, #file_info{mode = Mode}} = file:read_file_info("conf/own.conf"),
        ?assertEqual(8#640, Mode band 8#7777),
        ?assertEqual(added(manifest_text([Mid]), "    ", [Leaf]), manifest_read())
    end).

%% report §11.9: a manifest that its author changed while the job downloaded
%% is not written, and the job asks to be run again
changed_test() ->
    with_server(fun(Server) ->
        Archive = needing_archive("leaf", "1.3.0", []),
        Leaf = {"leaf", "1.3.0", url(Server, "/leaf"), digest(Archive)},
        Mid = served(Server, "mid", "0.4.0", needing_archive("mid", "0.4.0", [Leaf])),
        manifest([Mid]),
        Changed = manifest_text([Mid, {"foo", "0.1.0", none, none}]),
        {ok, Root} = file:get_cwd(),
        given(Server, "/leaf", fun() ->
                                   write([Root, "/package.conf"], Changed),
                                   whole(Archive)
                               end),
        ?assertEqual({1, lines([downloading(Mid), downloading(Leaf),
                                "package.conf: changed as ern unpack worked, so no entry is added;"
                                " run it again",
                                ["package.conf: mid 0.4.0 needs leaf from 1.3.0, and no entry names"
                                 " leaf; add ", entry_text(Leaf)]])},
                     download()),
        ?assertEqual(Changed, manifest_read())
    end).

%%
%% The job and the root package
%%

download() ->
    said(["unpack", "--download"]).

manifest_read() ->
    {ok, Text} = file:read_file("package.conf"),
    Text.

%% A manifest of ern_unpack_tests:manifest_text/1's layout, Text, with Entries
%% added.
added(Text, Indent, Entries) ->
    [Before, After] = binary:split(Text, <<"]">>),
    Lines = [[",\n", Indent, entry_text(Entry)] || Entry <- Entries],
    iolist_to_binary([Before, Lines, "]", After]).

entry_text({Name, Version, Url, Sha256}) ->
    iolist_to_binary(["{\"name\": \"", Name, "\", \"version\": \"", Version, "\"",
                      [[", \"url\": \"", Url, "\""] || Url =/= none],
                      [[", \"sha256\": \"", Sha256, "\""] || Sha256 =/= none], "}"]).

%% Each package under `lib`, with its `VERSION`.
standing() ->
    [{Name, Version} || Name <- names("lib"),
                        {ok, Version} <- [file:read_file(filename:join(["lib", Name, "VERSION"]))]].

downloading(Entry) ->
    ["downloading ", url(Entry)].

url({_, _, Url, _}) ->
    Url.

%% The path of an entry's `url`, as the server is asked for it.
path({_, _, Url, _}) ->
    #{path := Path} = uri_string:parse(unicode:characters_to_list(Url)),
    Path.

%%
%% The server
%%

%% Run in a root package of its own, given a server over HTTPS whose
%% authority the host's are for as long as it runs.
with_server(Run) ->
    in_root(fun() ->
        {ok, _} = application:ensure_all_started(ssl),
        Root = authority(),
        Trusted = filename:join(ern_helpers:tmp("ern_download_"), "ca.pem"),
        ok = file:write_file(Trusted, public_key:pem_encode([{'Certificate', maps:get(cert, Root),
                                                              not_encrypted}])),
        ok = application:set_env(public_key, cacerts_path, Trusted),
        _ = public_key:cacerts_clear(),
        try
            with_environment([], fun() -> Run(server(Root, "localhost")) end)
        after
            application:unset_env(public_key, cacerts_path),
            public_key:cacerts_clear()
        end
    end).

%% What Run answers where the environment's variables of a proxy are
%% Variables alone.
with_environment(Variables, Run) ->
    Names = ["https_proxy", "HTTPS_PROXY", "no_proxy", "NO_PROXY"],
    Before = [{Name, os:getenv(Name)} || Name <- Names],
    Put = fun({Name, false}) -> os:unsetenv(Name);
             ({Name, Value}) -> os:putenv(Name, Value)
          end,
    lists:foreach(Put, [{Name, proplists:get_value(Name, Variables, false)} || Name <- Names]),
    try Run() after lists:foreach(Put, Before) end.

%% A server whose certificate names Host and is signed by Root, its port, and
%% the table of its answers by their paths and of the paths it was asked for.
%% It ends with the test, whose listener the host closes then.
server(Root, Host) ->
    Names = #'Extension'{extnID = ?'id-ce-subjectAltName', critical = false,
                         extnValue = [{dNSName, Host}]},
    Made = public_key:pkix_test_data(#{root => Root, intermediates => [],
                                       peer => [{extensions, [Names]} | key_options()]}),
    {ok, Listener} = ssl:listen(0, [binary, {active, false}, {ip, {127, 0, 0, 1}},
                                    {log_level, none}, {cert, proplists:get_value(cert, Made)},
                                    {key, proplists:get_value(key, Made)}]),
    {ok, {_, Port}} = ssl:sockname(Listener),
    Answers = ets:new(answers, [public, ordered_set]),
    spawn_link(fun() -> serving(Listener, Answers) end),
    #{root => Root, port => Port, answers => Answers}.

authority() ->
    public_key:pkix_test_root_cert("Ernest test authority", key_options()).

key_options() ->
    [{digest, sha256}, {key, {namedCurve, secp256r1}}].

serving(Listener, Answers) ->
    case ssl:transport_accept(Listener) of
        {ok, Accepted} ->
            answered(Accepted, Answers),
            serving(Listener, Answers);
        {error, closed} ->
            ok
    end.

answered(Accepted, Answers) ->
    case ssl:handshake(Accepted) of
        {ok, Socket} ->
            [_, Path | _] = string:split(asked(ssl, Socket, <<>>), " ", all),
            true = ets:insert(Answers, {{asked, erlang:unique_integer([monotonic])}, Path}),
            Answer = case ets:lookup(Answers, Path) of
                         [{_, Given}] when is_function(Given) -> Given();
                         [{_, Given}] -> Given;
                         [] -> status("404 Not Found")
                     end,
            _ = ssl:send(Socket, Answer),
            ssl:close(Socket);
        {error, _} ->
            ok
    end.

%% The request that Socket of Transport sends, as far as its empty line.
asked(Transport, Socket, Read) ->
    case binary:match(Read, <<"\r\n\r\n">>) of
        nomatch ->
            {ok, Bytes} = Transport:recv(Socket, 0),
            asked(Transport, Socket, <<Read/binary, Bytes/binary>>);
        _ ->
            binary_to_list(Read)
    end.

given(#{answers := Answers}, Path, Answer) ->
    true = ets:insert(Answers, {Path, Answer}),
    ok.

%% The paths the server was asked for since this was asked last, in order.
requests(#{answers := Answers}) ->
    Asked = ets:match_object(Answers, {{asked, '_'}, '_'}),
    lists:foreach(fun({Key, _}) -> ets:delete(Answers, Key) end, Asked),
    [Path || {_, Path} <- Asked].

url(#{port := Port}, Path) ->
    "https://localhost:" ++ integer_to_list(Port) ++ Path.

%% The entry of the package Name at Version whose archive is Archive, and the
%% same with the archive on the server.
named(Server, Name, Version, Archive) ->
    {Name, Version, url(Server, archive_path(Name, Version)), digest(Archive)}.

served(Server, Name, Version, Archive) ->
    given(Server, archive_path(Name, Version), whole(Archive)),
    named(Server, Name, Version, Archive).

archive_path(Name, Version) ->
    "/ada/" ++ Name ++ "/" ++ Name ++ "-" ++ Version ++ ".tar.gz".

whole(Bytes) ->
    ["HTTP/1.1 200 OK\r\nContent-Length: ", integer_to_list(byte_size(Bytes)), "\r\n\r\n", Bytes].

status(Status) ->
    ["HTTP/1.1 ", Status, "\r\nContent-Length: 0\r\n\r\n"].

redirect(To) ->
    ["HTTP/1.1 302 Found\r\nLocation: ", To, "\r\nContent-Length: 0\r\n\r\n"].

%% A port of 127.0.0.1 that no one listens at.
closed_port() ->
    {ok, Listener} = gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Listener),
    ok = gen_tcp:close(Listener),
    integer_to_list(Port).

%% The port of a proxy that tells the test each request it is sent, its first
%% line and the user it names, and that tunnels it or refuses it. It ends with
%% the test.
proxy(Answer) ->
    {ok, Listener} = gen_tcp:listen(0, [binary, {active, false}, {ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Listener),
    Test = self(),
    Proxy = spawn_link(fun() -> receive go -> proxying(Listener, Answer, Test) end end),
    ok = gen_tcp:controlling_process(Listener, Proxy),
    Proxy ! go,
    Port.

proxying(Listener, Answer, Test) ->
    {ok, Socket} = gen_tcp:accept(Listener),
    [First | Headers] = string:split(asked(gen_tcp, Socket, <<>>), "\r\n", all),
    User = [Value || "proxy-authorization: " ++ Value <- Headers],
    Test ! {proxied, {First, case User of [Given] -> Given; [] -> none end}},
    case Answer of
        refuses ->
            ok = gen_tcp:send(Socket, status("403 Forbidden")),
            ok = gen_tcp:close(Socket);
        tunnels ->
            [_, Address | _] = string:split(First, " ", all),
            [Host, Port] = string:split(Address, ":"),
            {ok, Far} = gen_tcp:connect(Host, list_to_integer(Port), [binary, {active, false}]),
            ok = gen_tcp:send(Socket, "HTTP/1.1 200 OK\r\n\r\n"),
            ok = inet:setopts(Socket, [{active, true}]),
            ok = inet:setopts(Far, [{active, true}]),
            tunneled(Socket, Far)
    end,
    proxying(Listener, Answer, Test).

%% Until either end closes, what each sends the other.
tunneled(Socket, Far) ->
    receive
        {tcp, Socket, Bytes} -> _ = gen_tcp:send(Far, Bytes), tunneled(Socket, Far);
        {tcp, Far, Bytes} -> _ = gen_tcp:send(Socket, Bytes), tunneled(Socket, Far);
        {tcp_closed, _} -> gen_tcp:close(Socket), gen_tcp:close(Far)
    end.

%% What a proxy told of the requests it was sent, in order.
proxied() ->
    receive
        {proxied, Request} -> [Request | proxied()]
    after 0 ->
        []
    end.
