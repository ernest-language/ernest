%% Report §11.9: the client of `ern unpack --download`, which reads an
%% archive over HTTPS into a file, by the host's `httpc`. It reads `https`
%% alone, and follows each redirect itself, since `httpc` follows one from
%% `https` to `http`. It holds the server's certificate to the host's
%% authorities, and goes through the proxy that the environment names as
%% `curl` reads it, which `httpc` does not read. What is downloaded and
%% where it goes are the job's Ernest's (src/shell/ernest/unpack.ern), and so
%% are its digest and its place in `lib`.
%%
%% No job but that one calls this module, so no other loads it or `inets`.
-module(ern_download).

-export([downloaded/2]).

%% Report §8.6: the wait for what `httpc` sends, which the look cannot see
%% deliver.
-receives({foreign_wait, [answered/2, streamed/3]}).

%% Report §11.9: the redirects the job follows of one archive.
-define(REDIRECTS, 20).

%% The client's profile, which holds one request's proxy and goes with it.
-define(PROFILE, ?MODULE).

%% Report §11.9: what the server answers for the archive at Url, an entry's
%% `url`, written at File, where nothing stands; or the refusal, Url and the
%% reason, or File and why it cannot be written. A File not written whole is
%% left to the job, which removes it. The wait for a server has no limit.
-spec downloaded(binary(), {'Path', binary()}) -> {'Right', 'Unit'} | {'Left', binary()}.
downloaded(Url, {'Path', File}) ->
    ern_rt:entered_foreign(),
    try followed(unicode:characters_to_list(Url), File, 0) of
        ok ->
            {'Right', 'Unit'};
        {unwritten, Error} ->
            {'Left', worded(File, ern_io:host_error(Error, fun file:format_error/1))};
        {refused, Reason} ->
            {'Left', worded(Url, {'Other', unicode:characters_to_binary(Reason)})}
    after
        ern_rt:left_foreign()
    end.

%% The refusal of What for an Io.Error, in `Io.errorText`'s words.
worded(What, Error) ->
    {'BadFile', Text} = ern_io:path_error(What, Error),
    Text.

%% Report §11.9: the archive read from the address Given, Followed redirects
%% after the first. A redirect to what is no `https` URL is refused, one that
%% cannot be read among them.
followed(Given, File, Followed) ->
    case uri_string:normalize(Given, [return_map]) of
        #{scheme := "https", host := [_ | _] = Host} = Address ->
            Url = uri_string:recompose(Address),
            case requested(Url, Host, File) of
                {redirected, _} when Followed =:= ?REDIRECTS ->
                    {refused, ["more than ", integer_to_list(?REDIRECTS), " redirects"]};
                {redirected, Location} ->
                    followed(resolved(Location, Url), File, Followed + 1);
                Answer ->
                    Answer
            end;
        _ ->
            {refused, ["redirects to ", Given, ", and ern unpack reads https alone"]}
    end.

%% A redirect's address, taken from Url where it is relative, and as it was
%% given where it is no address.
resolved(Location, Url) ->
    case uri_string:resolve(Location, Url) of
        {error, _, _} -> Location;
        Address -> Address
    end.

%% One request of Url, whose host is Host, each in a profile of its own. The
%% connection serves no other request, so that `httpc` sends none again on
%% another connection after part of its answer has been written. Nor does
%% `httpc` wait, where a server asks it to, to send one again.
requested(Url, Host, File) ->
    maybe
        ok ?= started([inets, ssl]),
        {ok, Trust} ?= trust(),
        {ok, Proxy, ProxyAuth} ?= proxy(Host),
        {ok, _} = inets:start(httpc, [{profile, ?PROFILE}]),
        try
            ok = httpc:set_options(dialing(Host, Proxy), ?PROFILE),
            Sent = httpc:request(get, {Url, [{"connection", "close"}]},
                                 [{autoredirect, false}, {autoretry, 0}, {timeout, infinity},
                                  {connect_timeout, infinity}, {ssl, Trust} | ProxyAuth],
                                 [{sync, false}, {stream, {self, once}}, {body_format, binary}],
                                 ?PROFILE),
            case Sent of
                {ok, Request} -> answered(Request, File);
                {error, Reason} -> {failed, Reason}
            end
        of
            {failed, Failure} -> {refused, reason(Failure, Proxy)};
            Answer -> Answer
        after
            inets:stop(httpc, ?PROFILE)
        end
    end.

%% What the server answers to Request: the archive, written at File, a
%% redirect's address, or any other status, which is refused.
answered(Request, File) ->
    receive
        {http, {Request, stream_start, _Headers, Handler}} ->
            written(Request, File, Handler);
        {http, {Request, {error, Reason}}} ->
            {failed, Reason};
        {http, {Request, {{_Version, Code, Phrase}, Headers, _Body}}} ->
            case {lists:member(Code, [301, 302, 303, 307, 308]),
                  lists:keyfind("location", 1, Headers)} of
                {true, {_, Location}} -> {redirected, Location};
                _ -> {refused, status(Code, Phrase)}
            end
    end.

written(Request, File, Handler) ->
    case file:open(File, [write, exclusive, raw]) of
        {ok, Device} ->
            Answer = streamed(Request, Handler, Device),
            case {Answer, file:close(Device)} of
                {ok, {error, Error}} -> {unwritten, Error};
                _ -> Answer
            end;
        {error, Error} ->
            {unwritten, Error}
    end.

%% The archive written at Device a piece at a time, the next asked for once
%% one is written.
streamed(Request, Handler, Device) ->
    ok = httpc:stream_next(Handler),
    receive
        {http, {Request, stream, Piece}} ->
            case file:write(Device, Piece) of
                ok -> streamed(Request, Handler, Device);
                {error, Error} -> {unwritten, Error}
            end;
        {http, {Request, stream_end, _Headers}} ->
            ok;
        {http, {Request, {error, Reason}}} ->
            {failed, Reason}
    end.

%%
%% What the client needs
%%

%% Report §11.9: the host's applications that the client needs, started, or
%% which of them this Erlang/OTP has not.
started(Applications) ->
    case application:ensure_all_started(Applications) of
        {ok, _} ->
            ok;
        {error, {Application, {"no such file or directory", _}}} ->
            {refused, ["this Erlang/OTP has no ", atom_to_list(Application),
                       ", which --download needs"]};
        {error, Reason} ->
            {refused, ern_rt:host_term(Reason)}
    end.

%% Report §11.9: the options by which a server's certificate is held to the
%% host's authorities and to the server's name. The host would log an alert
%% on standard error too, which the refusal says.
trust() ->
    try httpc:ssl_verify_host_options(true) of
        Options -> {ok, [{log_level, none} | Options]}
    catch
        error:Raised ->
            {refused, ["the system's certificate authorities cannot be read: ",
                       ern_rt:host_term(Raised)]}
    end.

%%
%% The proxy
%%

%% Report §11.9: the proxy for Host that `https_proxy` names, its host and
%% its port, and the user and the password it gives; or none, where
%% `https_proxy` names none or `no_proxy` holds Host. Each variable's name is
%% read in capitals too, where it is not there as it is. As `curl` reads a
%% proxy, its scheme may be left out, and its port is 1080 where it gives
%% none.
proxy(Host) ->
    Named = environment("https_proxy", "HTTPS_PROXY"),
    IsDirect = Named =:= "" orelse is_exempt(Host, environment("no_proxy", "NO_PROXY")),
    case IsDirect orelse uri_string:parse(with_scheme(Named)) of
        true ->
            {ok, none, []};
        #{scheme := "http", host := [_ | _] = Name} = Given ->
            Port = case Given of
                       #{port := Number} when is_integer(Number) -> Number;
                       _ -> 1080
                   end,
            {ok, {Name, Port}, proxy_auth(Given)};
        _ ->
            {refused, "https_proxy is no http proxy's address, and ern unpack goes through no"
             " other"}
    end.

environment(Name, InCapitals) ->
    case os:getenv(Name) of
        false -> os:getenv(InCapitals, "");
        Value -> Value
    end.

with_scheme(Named) ->
    case string:find(Named, "://") of
        nomatch -> "http://" ++ Named;
        _ -> Named
    end.

proxy_auth(#{userinfo := UserInfo}) ->
    [User | Password] = string:split(UserInfo, ":"),
    [{proxy_auth, {uri_string:percent_decode(User),
                   uri_string:percent_decode(lists:append(Password))}}];
proxy_auth(_) ->
    [].

%% Report §11.9: whether NoProxy, names separated by commas or spaces, holds
%% Host, by its name or by that of a domain it is in, in either case of their
%% letters; `*` holds every host.
is_exempt(Host, NoProxy) ->
    Name = string:lowercase(Host),
    lists:any(fun("*") ->
                  true;
                 (Given) ->
                  Domain = string:trim(string:lowercase(Given), both, "."),
                  Name =:= Domain orelse lists:suffix("." ++ Domain, Name)
              end, string:lexemes(NoProxy, ", ")).

%% The profile's options: the proxy, and the family of the addresses of the
%% host that is dialed, IPv4's first, as `Tcp.connect` dials one (report
%% Appendix E.18).
dialing(Host, none) ->
    [{ipfamily, family(Host)}];
dialing(_Host, {Name, _} = Proxy) ->
    [{https_proxy, {Proxy, []}}, {ipfamily, family(Name)}].

family(Host) ->
    case inet:getaddr(Host, inet) of
        {ok, _} ->
            inet;
        {error, _} ->
            case inet:getaddr(Host, inet6) of
                {ok, _} -> inet6;
                {error, _} -> inet
            end
    end.

%%
%% The reasons
%%

%% Report §11.9: why a request failed, in the host's words, short, and with
%% the proxy's address where it is the proxy that could not be reached. An
%% alert's words are those after its level, on one line.
reason({failed_connect, Tried}, Proxy) ->
    case {lists:last(Tried), Proxy} of
        {{_, _, {tls_alert, {_, Text}}}, _} ->
            ["TLS alert: ", ern_io:folded(unicode:characters_to_binary(
                                            string:trim(lists:last(string:split(Text, "Fatal - ")),
                                                        trailing)))];
        {{_, _, Reason}, none} ->
            dial_text(Reason);
        {{_, _, Reason}, {Name, Port}} ->
            ["the proxy ", Name, ":", integer_to_list(Port), ": ", dial_text(Reason)]
    end;
reason({could_not_establish_ssl_tunnel, {_Version, Code, Phrase}}, _Proxy) ->
    ["the proxy answered ", status(Code, Phrase)];
reason(Closed, _Proxy) when Closed =:= socket_closed_remotely;
                            Closed =:= {shutdown, server_closed} ->
    "the connection closed";
reason(Reason, _Proxy) ->
    ern_rt:host_term(Reason).

dial_text(Reason) when is_atom(Reason) -> inet:format_error(Reason);
dial_text(Reason) -> ern_rt:host_term(Reason).

%% A status as the server wrote it, `404 Not Found`, its phrase left out
%% where it gives none.
status(Code, Phrase) ->
    string:trim([integer_to_list(Code), " ", Phrase], trailing).
