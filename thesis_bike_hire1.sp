% --------------------------------------------
%% Bike Hire Version 1
%% Translation from Action Language Description
%% New
%% --------------------------------------------


#const n=1.

sorts

#agent = {agent1, agent2}.

#biker_type = {casual, registered}.

#hours = 1..24.
#temp = 1..100.
#is_workingday = {workday, day_off}.
#distance = 1..5.

#step = 0..n.

#boolean = {true, false}.

%%--------
%% Fluents
%%--------

#inertial_fluent = bike_hired(#agent) + bike_not_hired(#agent) + user_engaged(#agent).

#defined_fluent = good_weather(#agent, #temp) + right_time(#agent, #hours) + convenient_day(#agent, #is_workingday) + convenient_distance(#agent, #distance) + bad_weather(#agent, #temp) + wrong_time(#agent, #hours) + inconvenient_day(#agent, #is_workingday) + inconvenient_distance(#agent, #distance) + perfect_conditions(#agent).

#fluent = #defined_fluent + #inertial_fluent.

%%--------
%% Actions
%%--------

#action = hire_bike(#agent) + do_not_hire_bike(#agent).

%%-----------
%% Predicates
%%-----------

predicates

agent_personality(#agent, #biker_type).
time_now(#hours).
temp_now(#temp).
day_now(#is_workingday).
bike_station_distance(#distance).
destination_distance(#distance).

% planning
holds(#fluent, #step).
occurs(#action, #step).

success().
goal(#step).
something_happened(#step).

% history
obs(#fluent, #boolean, #step).
hpd(#action, #step).
current_step(#step).

% flags
planning(#step).


%%-----------------------------------------------------------
%%                         Rules
%%-----------------------------------------------------------

rules

% An agent can only have one personality
-agent_personality(A, B1) :- agent_personality(A, B2), B1 != B2.

%%---------------
%% I Causal Laws
%%---------------

%1. Good and right conditions cause bikers to hire bikes

holds(bike_hired(A), I+1) :- occurs(hire_bike(A), I), holds(perfect_conditions(A), I).

%2. Anyhting but perfect conditions prevent agents from hiring bikes

holds(bike_not_hired(A), I+1) :- occurs(do_not_hire_bike(A), I).


holds(user_engaged(A), I+1) :- occurs(hire_bike(A), I).
holds(user_engaged(A), I+1) :- occurs(do_not_hire_bike(A), I).

%%---------------------
%% II State Constraints
%% --------------------

-temp_now(W1) :- temp_now(W2), W1 != W2.
-day_now(D1) :- day_now(D2), D1 != D2.
-time_now(T1) :- time_now(T2), T1 != T2.
-bike_station_distance(D1) :- bike_station_distance(D2), D1 != D2.
-destination_distance(D1) :- destination_distance(D2), D1 != D2.

holds(perfect_conditions(A), I) :- holds(good_weather(A, W), I), holds(convenient_day(A, D), I), holds(right_time(A, T), I), holds(convenient_distance(A, D), I).


%%--- WEATHER ---%%

% Low weather is never good weather.
holds(good_weather(A, W), I) :- temp_now(W), W >= 60.
holds(bad_weather(A, W), I) :- temp_now(W), W < 60.


%%--- TYPE OF DAY ---%%

% Casual bikers rent bikes on non-work days
holds(convenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = day_off, B = casual.
holds(inconvenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = workday, B = casual.


%# Registered bikers rent bikes on work days
holds(convenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = workday, B = registered.

holds(inconvenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = day_off, B = registered.


%%--- TIMING ---%%

% Casual bikers rent bikes between 10AM and 8PM
holds(right_time(A, T), I) :- agent_personality(A, B), time_now(T), B = casual, T > 10, T < 20.

holds(wrong_time(A, T), I) :- agent_personality(A, B), time_now(T), B = casual, T <= 10.
holds(wrong_time(A, T), I) :- agent_personality(A, B), time_now(T), B = casual, T >= 20.

% Registered bikers rent bikes between 7AM and 8PM
holds(right_time(A, T), I) :- agent_personality(A, B), B = registered, day_now(D), D = workday, time_now(T), T > 7, T < 20.

holds(wrong_time(A, T), I) :- agent_personality(A, B), B = registered, day_now(D), D = workday, time_now(T), T <= 7.
holds(wrong_time(A, T), I) :- agent_personality(A, B), B = registered, day_now(D), D = workday, time_now(T), T >= 20.

%%--- DISTANCE ---%%

% Casual - max 7 total distance
holds(convenient_distance(A, D3), I) :- agent_personality(A, B), B = casual, bike_station_distance(D1), destination_distance(D2), D1 + D2 <= 7.
holds(inconvenient_distance(A, D3), I) :- agent_personality(A, B), B = casual, bike_station_distance(D1), destination_distance(D2), D1 + D2 <= 7.

% Registered - max 5 total distance
holds(convenient_distance(A, D3), I) :- agent_personality(A, B), B = registered, bike_station_distance(D1), destination_distance(D2), D1 + D2 <= 5.
holds(inconvenient_distance(A, D3), I) :- agent_personality(A, B), B = registered, bike_station_distance(D1), destination_distance(D2), D1 + D2 <=  5.

%% ----------------------------
%% III Executability Conditions
%%-----------------------------

% Impossible to hire a bike if the conditions aren't perfect.
-occurs(hire_bike(A), I) :- -holds(perfect_conditions(A), I).

% Impossible to not hire bike if conditions are perfect
-occurs(do_not_hire_bike(A), I) :- holds(perfect_conditions(A), I).


%%---------------------------------------------------------
%%                   Inertia Axiom + CWA
%%---------------------------------------------------------


% Inertial fluents
holds(F, I+1) :- #inertial_fluent(F),
		holds(F, I),
		not -holds(F, I+1).

-holds(F, I+1) :- #inertial_fluent(F),
		 -holds(F, I),
		 not holds(F, I+1).


% CWA for Defined fluents
-holds(F,I) :- not holds(F,I), #defined_fluent(F).
%-holds(F,I) :- not holds(F,I), #fluent(F).


% CWA for actions
-occurs(A, I) :- not occurs(A, I).


%%---------------------------------------------------------
%%                         Planning
%%---------------------------------------------------------


success :- goal(I),
           I <= n.
:- not success.

% an action must occur at each step
occurs(A,I) | -occurs(A,I) :- not goal(I).

% do not allow concurrent actions
:- occurs(A1, I),
   occurs(A2, I),
   A1!=A2.

% forbid agents from procrastinating
something_happened(I) :- occurs(A,I).

:- not something_happened(I),
   something_happened(I+1).

:- goal(I), goal(I-1),
   J < I,
   not something_happened(J).


%%------------------
%% Initial Condition
%%------------------

agent_personality(agent1, casual).
agent_personality(agent2, registered).

time_now(18).
temp_now(64).
day_now(day_off).
bike_station_distance(4).
destination_distance(3).




%%------------------
%% Goals
%%------------------

goal(I) :- holds(user_engaged(agent2), I).
goal(I) :- holds(user_engaged(agent1), I).

%%------------------
%% Display
%%------------------


display

goal.
occurs.
-occurs.
holds.
-holds.