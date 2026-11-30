-module(server_ssrf_ffi).
-export([is_host_public/1, http_get/3]).

is_host_public(HostBin) when is_binary(HostBin) ->
    HostStr = unicode:characters_to_list(HostBin),
    case inet:parse_address(HostStr) of
        {ok, Ip} ->
            is_public_ip(Ip);
        {error, _} ->
            V4 = case inet:getaddrs(HostStr, inet) of
                {ok, Addrs4} -> Addrs4;
                {error, _} -> []
            end,
            V6 = case inet:getaddrs(HostStr, inet6) of
                {ok, Addrs6} -> Addrs6;
                {error, _} -> []
            end,
            case V4 ++ V6 of
                [] -> false;
                Addrs -> lists:all(fun is_public_ip/1, Addrs)
            end
    end.

http_get(UrlBin, HeadersList, TimeoutMs)
  when is_binary(UrlBin), is_list(HeadersList), is_integer(TimeoutMs) ->
    UrlStr = unicode:characters_to_list(UrlBin),
    ErlHeaders = [
        {unicode:characters_to_list(K), unicode:characters_to_list(V)}
        || {K, V} <- HeadersList
    ],
    HttpOpts = [{timeout, TimeoutMs}, {autoredirect, false}],
    Opts = [{body_format, binary}, {socket_opts, [{ipfamily, inet6fb4}]}],
    case httpc:request(get, {UrlStr, ErlHeaders}, HttpOpts, Opts) of
        {ok, {{_, Status, _}, RespHeaders, Body}} ->
            GleamHeaders = [
                {list_to_binary(K), list_to_binary(V)}
                || {K, V} <- RespHeaders
            ],
            {ok, {Status, GleamHeaders, Body}};
        {error, Reason} ->
            {error, unicode:characters_to_binary(io_lib:format("~p", [Reason]))}
    end.

is_public_ip({0, _, _, _}) -> false;
is_public_ip({10, _, _, _}) -> false;
is_public_ip({100, B, _, _}) when B >= 64, B =< 127 -> false;
is_public_ip({127, _, _, _}) -> false;
is_public_ip({169, 254, _, _}) -> false;
is_public_ip({172, B, _, _}) when B >= 16, B =< 31 -> false;
is_public_ip({192, 168, _, _}) -> false;
is_public_ip({A, _, _, _}) when A >= 224 -> false;
is_public_ip({_, _, _, _}) -> true;

is_public_ip({0, 0, 0, 0, 0, 0, 0, 0}) -> false;
is_public_ip({0, 0, 0, 0, 0, 0, 0, 1}) -> false;
is_public_ip({0, 0, 0, 0, 0, 16#ffff, Hi, Lo}) ->
    is_public_ip({Hi bsr 8, Hi band 16#ff, Lo bsr 8, Lo band 16#ff});
is_public_ip({A, _, _, _, _, _, _, _}) when (A band 16#fe00) =:= 16#fc00 -> false;
is_public_ip({A, _, _, _, _, _, _, _}) when (A band 16#ffc0) =:= 16#fe80 -> false;
is_public_ip({A, _, _, _, _, _, _, _}) when (A band 16#ff00) =:= 16#ff00 -> false;
is_public_ip({_, _, _, _, _, _, _, _}) -> true.
