#!/usr/bin/env escript
%% -*- erlang -*-
%% The installation's modules without the host's debug information
%% (docs/design/install.md): every .beam and .erc under the
%% directory given, stripped in place of every chunk the host does not load
%% with, but for Ernest's ErnI, the interface, and ErnC, the canonical
%% forms a node ships to a peer that lacks a definition (report §12.7),
%% and the host's EEP 48 Docs, which its tools read. The host's development
%% tools, cover, xref and dialyzer, read what goes, and they run in the
%% checkout. Each is written as the host's compiler writes a module, and
%% not compressed as beam_lib:strip/2 leaves it, since no job reads a `.erc`
%% that is (src/shared/ern_chunk.erl). The directory's own name is no
%% pattern, so that one holding a `[` or a `*` is stripped as any other.

main([Dir]) ->
    Files = [filename:join(Dir, File) || File <- filelib:wildcard("**/*.{beam,erc}", Dir)],
    lists:foreach(fun(File) ->
                      {ok, Beam} = file:read_file(File),
                      {ok, {_, Stripped}} = beam_lib:strip(Beam, ["ErnI", "ErnC", "Docs"]),
                      ok = file:write_file(File, zlib:gunzip(Stripped))
                  end, Files).
