-module(smart_task_cli_ffi).
-export([read_line/1, read_file/1, write_file/2, get_tasks_path/0, get_args/0]).

read_line(Prompt) ->
    case io:get_line(Prompt) of
        eof -> {ok, ""};
        Line -> {ok, Line}
    end.

read_file(Path) ->
    case file:read_file(Path) of
        {ok, Bin} -> {ok, binary_to_list(Bin)};
        {error, enoent} -> {ok, "[]"};
        {error, Reason} -> {error, Reason}
    end.

write_file(Path, Content) ->
    case file:write_file(Path, Content) of
        ok -> {ok, true};
        {error, Reason} -> {error, Reason}
    end.

get_tasks_path() ->
    Home = case os:getenv("HOME") of
        false -> os:getenv("USERPROFILE");
        H -> H
    end,
    case Home of
        false -> ".smart_tasks.json";
        "" -> ".smart_tasks.json";
        Path -> filename:join(Path, ".smart_tasks.json")
    end.

get_args() ->
    Args = init:get_plain_arguments(),
    [list_to_binary(A) || A <- Args].
