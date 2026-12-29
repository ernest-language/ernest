%% Appendix E.28: a compiled module read as a file, for Code.hashes, for
%% Code.docBlocks and for Code.load (ern_code_load). What refuses one is
%% said as `ern run` says it, through the functions the run and the
%% shell's `:load` say it by (ern_build), so the module stands above the
%% builder and not beside the code table (ern_code).
-module(ern_code_file).

-export([hashes/1, doc_blocks/1, read/2]).

-include_lib("checker/include/ern_canonical.hrl").
-include_lib("checker/include/ern_types.hrl").

%% Report §8.6: each receive that can wait, by its kind (docs/code_style.md):
%% the wait for the process that reads a compiled module, which the look
%% cannot see deliver.
-receives({foreign_wait, [answer/2]}).

%% Appendix E.28: Code.hashes, the definitions the compiled module at the
%% path records (§11.1), each its qualified name as text and its hash, the
%% digest in lowercase hexadecimal, in the order of their forms, which is
%% the order the module declares them; a foreign declaration has no hash
%% and no definition (Appendix H). A path that names no file answers
%% `NotFound`, one that names a named pipe, a device or a socket
%% `NotAFile`, unopened, and a file that is no `.erc` of this `ern`, whose
%% interface or forms are of another format or none, `Invalid(text)`; a
%% file the host cannot read answers the host's reason (Appendix E.1).
-spec hashes({'Path', binary()}) -> {'Right', [{binary(), binary()}]} | {'Left', term()}.
hashes({'Path', Path}) ->
    read_as(Path, fun ern_canonical:read/1,
            fun(_Interface, #recorded{definitions = Definitions}) ->
                [{unicode:characters_to_binary(ern_namespace:text(QualifiedName)),
                  binary:encode_hex(DefinitionHash, lowercase)}
                 || #definition{qualified_name = QualifiedName, hash = DefinitionHash}
                        <- Definitions]
            end).

%% Appendix E.28, report §2.2: Code.docBlocks, the doc blocks the compiled
%% module at the path records (§11.1), in the source's order, each a
%% `DocBlock` of what it documents and its lines, each its number and its
%% text (ern_docs:blocks/2). It answers as hashes/1 does, `Invalid(text)`
%% for a file whose interface or documentation is of another format or
%% shape or none, an earlier `ern`'s that records no line among them.
-spec doc_blocks({'Path', binary()}) ->
          {'Right', [{'DocBlock', binary(), [{pos_integer(), binary()}]}]} | {'Left', term()}.
doc_blocks({'Path', Path}) ->
    read_as(Path, fun ern_docs:read/1,
            fun(#interface{namespace = Namespace}, Docs) ->
                [{'DocBlock', unicode:characters_to_binary(Name), Lines}
                 || {Name, Lines} <- ern_docs:blocks(Namespace, Docs)]
            end).

%% What Answered gives of the interface of the compiled module at Path and
%% of what Records reads of it, or `Invalid(text)` where either does not
%% read. Report §11.2: records that do not read beside an interface that
%% does are another build's where another wrote the file, and no compiled
%% module's where this one did. The file is named as its path was given,
%% since `ern run`'s name for it (ern_job:shown/1) asks the host's file
%% server for the working directory, and no file is read through that.
read_as(Path, Records, Answered) ->
    Named = unicode:characters_to_list(Path),
    case read(Path, Named) of
        {ok, Bytes} ->
            case {ern_interface:read(Bytes), Records(Bytes)} of
                {{ok, #{interface := Interface}}, {ok, Recorded}} ->
                    {'Right', Answered(Interface, Recorded)};
                {{ok, Chunk}, _} ->
                    {'Left', ern_io:invalid(unread_records(Named, Chunk))};
                {{error, _}, _} ->
                    {'Left', ern_io:invalid(ern_build:unread_form(Named, Bytes, given))}
            end;
        {error, Error} ->
            {'Left', Error}
    end.

unread_records(Named, Chunk) ->
    Recorded = maps:get(compiler, Chunk, none),
    case ern_build:compiler_build() of
        Recorded -> ern_build:no_module(Named, given);
        _ -> ern_build:another_build(Named, Recorded)
    end.

%% Appendix E.28: the bytes of the compiled module that Path names, read as
%% Fs.read reads a file (ern_fs:read/1), or the Io.Error that says why
%% there are none, whose text names the file as Named: a directory is no
%% `.erc`, and anything else that is no regular file is not opened. They
%% are read in a process of their own, since a kill of the calling process
%% as it opened the file would leave the file open (ern_fs_open). No other
%% process waits for the read meanwhile.
-spec read(binary(), file:filename()) -> {ok, binary()} | {error, term()}.
read(Path, Named) ->
    Caller = erlang:self(),
    try erlang:spawn_monitor(fun() -> Caller ! {erlang:self(), ern_fs:read(Path)} end) of
        {Reader, MonitorRef} ->
            case answer(Reader, MonitorRef) of
                {ok, Bytes} -> {ok, Bytes};
                {error, Error} -> {error, read_error(Named, Error)}
            end
    catch
        error:system_limit -> {error, ern_io:limited()}
    end.

%% What the reader answers. Report §8.6: it is no process the look reads, so
%% the wait is inside foreign code for it.
answer(Reader, MonitorRef) ->
    ern_rt:entered_foreign(),
    try
        receive
            {Reader, Read} -> erlang:demonitor(MonitorRef, [flush]), Read;
            {'DOWN', MonitorRef, process, Reader, Reason} -> erlang:error(Reason)
        end
    after
        ern_rt:left_foreign()
    end.

%% Appendix E.28, E.1: a directory is no `.erc`, refused as `ern run`
%% refuses one, and a path that holds U+0000 names no file, which the host
%% calls a bad argument; any other reason the host gives is its Io.Error,
%% `NotFound` where the path names no file.
read_error(_, not_regular) -> 'NotAFile';
read_error(Named, eisdir) -> ern_io:invalid([Named, ": ", ern_job:reason(unopened)]);
read_error(Named, badarg) -> ern_io:nul_path(Named);
read_error(_, Error) -> ern_io:host_error(Error, fun file:format_error/1).
