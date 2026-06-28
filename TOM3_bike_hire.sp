%% --------------------------------------------
%% Bike Hire Version 1
%% TOM 2
%% Translation from Action Language Description
%% --------------------------------------------


#const n=1.

sorts

#agent = {agent1, agent2}.

#biker_type = {casual, registered}.

#hours = 1..24.
#temp = 1..100.
#is_workingday = {workday, day_off}.
#month = 1..12.
#hum = 1..100.
#windspeed = 1..100.

#step = 0..n.

#boolean = {true, false}.

%%--------
%% Fluents
%%--------

#inertial_fluent = bike_hired(#agent) + bike_not_hired(#agent) + user_engaged(#agent).

#defined_fluent = good_weather(#agent, #temp) + right_time(#agent, #hours) + convenient_day(#agent, #is_workingday) + right_month(#agent, #month) + good_humidity(#agent, #hum) + good_windspeed(#agent, #windspeed) + bad_weather(#agent, #temp) + wrong_time(#agent, #hours) + inconvenient_day(#agent, #is_workingday) + wrong_month(#agent, #month) + bad_humidity(#agent, #hum) + bad_windspeed(#agent, #windspeed) + perfect_conditions(#agent).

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
month_now(#month).
hum_now(#hum).
windspeed_now(#windspeed).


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
-month_now(M1) :- month_now(M2), M1 != M2.
-hum_now(H1) :- hum_now(H2), H1 != H2.
-windspeed_now(WS1) :- windspeed_now(WS2), WS1 != WS2.

holds(perfect_conditions(A), I) :- holds(good_weather(A, W), I), holds(convenient_day(A, D), I), holds(right_time(A, T), I), holds(right_month(A, M), I), holds(good_humidity(A, H), I), holds(good_windspeed(A, WS), I).


%%--- WEATHER ---%%

% Low weather is never good weather.
holds(good_weather(A, W), I) :- temp_now(W), W >= 60.
holds(bad_weather(A, W), I) :- temp_now(W), W < 60.


%%--- TYPE OF DAY ---%%


% Casual bikers rent bikes on non-work days
holds(convenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = day_off, B = casual.
holds(inconvenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = workday, B = casual.

% CHANGED RULES - REGISTERED USERS WILL RENT BIKES ON EVERY TYPE OF DAY

% Registered bikers rent bikes on work days and days off
holds(convenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = workday, B = registered.

holds(convenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = day_off, B = registered.

%holds(inconvenient_day(A, D), I) :- agent_personality(A, B), day_now(D), D = day_off, B = registered.


%%--- TIMING ---%%

% Casual bikers rent bikes between 10AM and 8PM
holds(right_time(A, T), I) :- agent_personality(A, B), time_now(T), B = casual, T > 10, T < 20.

holds(wrong_time(A, T), I) :- agent_personality(A, B), time_now(T), B = casual, T <= 10.
holds(wrong_time(A, T), I) :- agent_personality(A, B), time_now(T), B = casual, T >= 20.


% CHANGED RULES - REGISTERED USERS WILL RENT BIKES ON EVERY TYPE OF DAY

% Registered bikers rent bikes between 7AM and 8PM ON WORKDAYS
holds(right_time(A, T), I) :- agent_personality(A, B), B = registered, day_now(D), D = workday, time_now(T), T > 7, T < 20.

holds(wrong_time(A, T), I) :- agent_personality(A, B), B = registered, day_now(D), D = workday, time_now(T), T <= 7.
holds(wrong_time(A, T), I) :- agent_personality(A, B), B = registered, day_now(D), D = workday, time_now(T), T >= 20.

% Registered users rent bikes between 10AM and 8PM on days off (like casual users)
holds(right_time(A, T), I) :- agent_personality(A, B), time_now(T), B = registered, T > 10, T < 20, day_now(D), D = day_off.

holds(wrong_time(A, T), I) :- agent_personality(A, B), time_now(T), B = registered, T <= 10, day_now(D), D = day_off.
holds(wrong_time(A, T), I) :- agent_personality(A, B), time_now(T), B = registered, T >= 20, day_now(D), D = day_off.

%%--- MONTH ---%%

% Casual users rent bikes April - October

holds(right_month(A, M), I) :- agent_personality(A, B), B = casual, month_now(M), M >= 4,  M <= 10.
holds(wrong_month(A, M), I) :- agent_personality(A, B), B = casual, month_now(M), M < 4.
holds(wrong_month(A, M), I) :- agent_personality(A, B), B = casual, month_now(M), M > 10.


% Registered users rent bikes May - October

holds(right_month(A, M), I) :- agent_personality(A, B), B = registered, month_now(M), M >= 5,  M <= 10.
holds(wrong_month(A, M), I) :- agent_personality(A, B), B = registered, month_now(M),  M < 5.
holds(wrong_month(A, M), I) :- agent_personality(A, B), B = registered, month_now(M), M > 10.


%%--- HUMIDITY ---%%

% Casual and registered the same: good between 0.2 - 0.6

holds(good_humidity(A, H), I) :- hum_now(H), H >= 20, H <= 60.

holds(bad_humidity(A, H), I) :- hum_now(H), H < 20.
holds(bad_humidity(A, H), I) :- hum_now(H), H > 60.



%%--- WINDSPEED ---%%

% Casual and registered the same good bewteen 0.3 - 0.5

holds(good_windspeed(A, WS), I) :- windspeed_now(WS), WS >= 30, WS <= 50.
holds(bad_windspeed(A, WS), I) :- windspeed_now(WS), WS < 30.
holds(bad_windspeed(A, WS), I) :- windspeed_now(WS), WS > 50.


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

time_now(11).
temp_now(72).
day_now(day_off).
month_now(6).
hum_now(50).
windspeed_now(40).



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