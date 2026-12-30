-module(ern@services).

-dialyzer(no_return).

-export(['$6'/0,
         '$7'/0,
         '$9'/0,
         '$11'/0,
         '$13'/0,
         '$init'/0,
         '$6.init'/0,
         '$7.init'/0,
         '$9.init'/0,
         '$11.init'/0,
         '$spawned'/2]).

%% Services.services
'$6'() -> ern_rt:binding({ern@services, '$6'}).

%% Services.store
'$7'() -> ern_rt:binding({ern@services, '$7'}).

%% Services.storing
'$8'(Stock_1) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_9} -> erlang:throw(Fault_9);
            {'Change', Key_2, By_3, Reply_4} ->
                Held_5 = '$23'(Stock_1, Key_2),
                case Held_5 + By_3 < 0 of
                    true ->
                        Wanted_6 = -By_3,
                        try ern_rt:fault(<<Key_2/binary, ": cannot take ",
                                           (erlang:integer_to_binary(Wanted_6))/binary,
                                           " of ",
                                           (erlang:integer_to_binary(Held_5))/binary>>)
                        after
                            ok
                        end;
                    false ->
                        ern_rt:answer(Reply_4, Held_5 + By_3),
                        '$8'(ern@map:'$4'(Stock_1, Key_2, Held_5 + By_3))
                end;
            {'Get', Key_7, Reply_8} ->
                ern_rt:answer(Reply_8, '$23'(Stock_1, Key_7)),
                '$8'(Stock_1)
        end
    end.

%% Services.ids
'$9'() -> ern_rt:binding({ern@services, '$9'}).

%% Services.counting
'$10'(Next_10) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_12} -> erlang:throw(Fault_12);
            {'NextId', Reply_11} ->
                ern_rt:answer(Reply_11, Next_10),
                '$10'(Next_10 + 1)
        end
    end.

%% Services.audit
'$11'() -> ern_rt:binding({ern@services, '$11'}).

%% Services.recording
'$12'(Entries_13) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_16} -> erlang:throw(Fault_16);
            {'Record', Entry_14} -> '$12'(Entries_13 ++ [Entry_14]);
            {'Entries', Reply_15} ->
                ern_rt:answer(Reply_15, Entries_13),
                '$12'(Entries_13)
        end
    end.

%% Services.main
'$13'() ->
    ern_rt:monitor_restarts(begin
                                Argument_17 = '$7'(),
                                try ern_rt:process_of(Argument_17) catch
                                    Class_18:Error_19:Trace_20 ->
                                        ern_boundary:shim_raised(ern_rt,
                                                                 process_of,
                                                                 1,
                                                                 Class_18,
                                                                 Error_19,
                                                                 Trace_20)
                                end
                            end,
                            fun (Argument_21) -> {'StoreDown', Argument_21}
                            end),
    Me_22 = ern_rt:self(),
    _ = ern_rt:spawn(fun () -> '$15'(Me_22) end,
                     <<"Services.main:143">>),
    '$14'(ern@map:'$1'()).

%% Services.serving
'$14'(Known_23) ->
    begin
        ern_rt:at_receive(),
        receive
            '$ern_restart' -> ern_rt:restart_now();
            {'$ern_fault', Fault_34} -> erlang:throw(Fault_34);
            {'Line', Line_24, Reply_25} ->
                Known_26 = '$16'(Line_24, Known_23),
                ern_rt:answer(Reply_25, 'Unit'),
                '$14'(Known_26);
            'InputEnded' -> 'Unit';
            {'StoreDown', {'Down', _, 'Restarted', _}} ->
                Known_29 = ern@map:'$7'(Known_23,
                                        fun (Key_27, Held_28) ->
                                                ern@option:'$4'('$18'(Key_27),
                                                                Held_28)
                                        end),
                ern@io:'$8'(<<"the store restarted, and holds ",
                              ('$25'(Known_29))/binary>>),
                '$14'(Known_29);
            {'StoreDown', Down_30} ->
                ern@io:'$8'(<<"the store has ended, past its group's "
                              "limit: ",
                              (ern_io:show(erlang:element(3, Down_30),
                                           {con,
                                            none,
                                            [{'Returned', []},
                                             {'Killed', []},
                                             {'ProgramEnd', []},
                                             {'Fault', [string]},
                                             {'Unknown', []},
                                             {'Unreachable', []},
                                             {'Restarted', []}]}))/binary>>),
                try ern_rt:exit_program(1) catch
                    Class_31:Error_32:Trace_33 ->
                        ern_boundary:shim_raised(ern_rt,
                                                 exit_program,
                                                 1,
                                                 Class_31,
                                                 Error_32,
                                                 Trace_33)
                end
        end
    end.

%% Services.readLines
'$15'(Main_35) ->
    case ern@io:'$12'() of
        {'Some', Line_36} ->
            ern_rt:call_forever(Main_35,
                                fun (Reply_37) -> {'Line', Line_36, Reply_37}
                                end,
                                {unit, <<"reply does not match Unit">>}),
            '$15'(Main_35);
        'None' -> ern_rt:send(Main_35, 'InputEnded')
    end.

%% Services.obey
'$16'(Line_38, Known_39) ->
    Command_40 = ern@string:'$16'(Line_38),
    case '$21'(Line_38) of
        {'Some', {'Add', Key_41, Count_42}} ->
            '$17'(Known_39,
                  Key_41,
                  '$19'(Key_41, Count_42, Command_40),
                  Command_40);
        {'Some', {'Take', Key_43, Count_44}} ->
            '$17'(Known_39,
                  Key_43,
                  '$19'(Key_43, -Count_44, Command_40),
                  Command_40);
        {'Some', {'Count', Key_45}} ->
            '$17'(Known_39, Key_45, '$18'(Key_45), Command_40);
        {'Some', 'Audit'} ->
            case '$20'('$11'(),
                       fun (Argument_46) -> {'Entries', Argument_46} end)
                of
                {'Some', Entries_47} ->
                    ern@io:'$8'(<<"audit: ", ('$24'(Entries_47))/binary>>);
                'None' ->
                    ern@io:'$8'(<<Command_40/binary, ": no answer">>)
            end,
            Known_39;
        'None' ->
            ern@io:'$8'(<<"commands: add KEY COUNT, take KEY COUNT, "
                          "count KEY, audit">>),
            Known_39
    end.

%% Services.tellHeld
'$17'(Known_48, Key_49, Answered_50, Command_51) ->
    case Answered_50 of
        {'Some', Count_52} ->
            ern@io:'$8'(<<Key_49/binary, ": ",
                          (erlang:integer_to_binary(Count_52))/binary>>),
            ern@map:'$4'(Known_48, Key_49, Count_52);
        'None' ->
            ern@io:'$8'(<<Command_51/binary, ": no answer">>),
            Known_48
    end.

%% Services.stockOf
'$18'(Key_53) ->
    ern_rt:call('$7'(),
                fun (Reply_54) -> {'Get', Key_53, Reply_54} end,
                5000,
                {int, <<"reply does not match Int">>}).

%% Services.change
'$19'(Key_55, By_56, Command_57) ->
    Answered_59 = ern_rt:call('$7'(),
                              fun (Reply_58) ->
                                      {'Change', Key_55, By_56, Reply_58}
                              end,
                              5000,
                              {int, <<"reply does not match Int">>}),
    ern@option:'$7'(Answered_59,
                    fun (_) ->
                            case '$20'('$9'(),
                                       fun (Argument_60) ->
                                               {'NextId', Argument_60}
                                       end)
                                of
                                {'Some', Id_61} ->
                                    ern_rt:send('$11'(),
                                                {'Record',
                                                 <<"#",
                                                   (erlang:integer_to_binary(Id_61))/binary,
                                                   " ", Command_57/binary>>});
                                'None' ->
                                    ern@io:'$8'(<<Command_57/binary,
                                                  ": no answer">>)
                            end
                    end),
    Answered_59.

%% Services.asked
'$20'(Service_62, Request_63) ->
    case ern_rt:call(Service_62, Request_63, 1000, none) of
        {'Some', Value_64} -> {'Some', Value_64};
        'None' ->
            ern_rt:call(Service_62, Request_63, 1000, none)
    end.

%% Services.parsed
'$21'(Line_65) ->
    case try ern_string:words(Line_65) catch
             Class_66:Error_67:Trace_68 ->
                 ern_boundary:shim_raised(ern_string,
                                          words,
                                          1,
                                          Class_66,
                                          Error_67,
                                          Trace_68)
         end
        of
        [<<"add">>, Key_69, Count_70] ->
            ern@option:'$5'('$22'(Count_70),
                            fun (N_71) -> {'Add', Key_69, N_71} end);
        [<<"take">>, Key_72, Count_73] ->
            ern@option:'$5'('$22'(Count_73),
                            fun (N_74) -> {'Take', Key_72, N_74} end);
        [<<"count">>, Key_75] -> {'Some', {'Count', Key_75}};
        [<<"audit">>] -> {'Some', 'Audit'};
        _ -> 'None'
    end.

%% Services.counted
'$22'(Text_76) ->
    case ern@list:'$15'(try ern_string:to_list(Text_76)
                        catch
                            Class_77:Error_78:Trace_79 ->
                                ern_boundary:shim_raised(ern_string,
                                                         to_list,
                                                         1,
                                                         Class_77,
                                                         Error_78,
                                                         Trace_79)
                        end,
                        fun ern@char:'$1'/1)
        of
        true -> ern@string:'$30'(Text_76);
        false -> 'None'
    end.

%% Services.inStock
'$23'(Stock_80, Key_81) ->
    ern@option:'$4'(try ern_map:get(Stock_80, Key_81) catch
                        Class_82:Error_83:Trace_84 ->
                            ern_boundary:shim_raised(ern_map,
                                                     get,
                                                     2,
                                                     Class_82,
                                                     Error_83,
                                                     Trace_84)
                    end,
                    0).

%% Services.audited
'$24'(Entries_85) ->
    case ern@list:'$3'(Entries_85) of
        true -> <<"none">>;
        false -> ern@string:'$29'(Entries_85, <<", ">>)
    end.

%% Services.stockText
'$25'(Known_86) ->
    case ern@map:'$2'(Known_86) of
        true -> <<"nothing">>;
        false ->
            ern@string:'$29'(ern@list:'$7'(try
                                               maps:to_list(Known_86)
                                           catch
                                               Class_87:Error_88:Trace_89 ->
                                                   ern_boundary:shim_raised(maps,
                                                                            to_list,
                                                                            1,
                                                                            Class_87,
                                                                            Error_88,
                                                                            Trace_89)
                                           end,
                                           fun ({Key_90, Held_91}) ->
                                                   <<Key_90/binary, " ",
                                                     (erlang:integer_to_binary(Held_91))/binary>>
                                           end),
                             <<", ">>)
    end.

'$init'() ->
    ern@services:'$6.init'(),
    ern@services:'$7.init'(),
    ern@services:'$9.init'(),
    ern@services:'$11.init'(),
    ok.

%% the initializer of Services.services
'$6.init'() ->
    ern_rt:initializing(<<"Services.services:89">>),
    persistent_term:put({ern@services, '$6'},
                        ern_rt:spawn(ern@supervisor:'$10'('RestForOne',
                                                          {'RestartLimit',
                                                           3,
                                                           10000}),
                                     <<"Services.services:90">>)).

%% the initializer of Services.store
'$7.init'() ->
    ern_rt:initializing(<<"Services.store:92">>),
    persistent_term:put({ern@services, '$7'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () ->
                                                                  '$8'(ern@map:'$1'())
                                                          end),
                                     <<"Services.store:92">>)).

%% the initializer of Services.ids
'$9.init'() ->
    ern_rt:initializing(<<"Services.ids:114">>),
    persistent_term:put({ern@services, '$9'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () -> '$10'(1)
                                                          end),
                                     <<"Services.ids:114">>)).

%% the initializer of Services.audit
'$11.init'() ->
    ern_rt:initializing(<<"Services.audit:124">>),
    persistent_term:put({ern@services, '$11'},
                        ern_rt:spawn(ern@supervisor:'$28'('$6'(),
                                                          fun () -> '$12'([])
                                                          end),
                                     <<"Services.audit:124">>)).

'$spawned'('$13', []) -> '$13'().
