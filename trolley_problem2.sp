% --------------------------------------------
%% Trolley Problem domain - Lever scenario
%% Translation from Action Language Description
%% --------------------------------------------

#const n=1.

sorts

#agent = {agent1, agent2, agent3, agent4}.

#ethics = {deontology, consequentialism, feminist_ethics}.

#track = {track1, track2}.

#weight = 0..20.

#n = 0..18.

#step = 0..n.


#boolean = {true, false}.


%%--------
%% Fluents
%%--------

#inertial_fluent = trolley_on_track(#track) + max_moral_imperative(#agent) + people_saved(#n, #track) + people_killed(#n, #track).

#defined_fluent = weight_of_track(#weight, #track).

#fluent = #inertial_fluent + #defined_fluent.

%%--------
%% Actions
%%--------

#action = pull_lever(#agent)
			+ abstain_from_action(#agent).


%%-----------
%% Predicates
%%-----------

predicates

% domain specific
person_on_track(#n, #track).
person_of_interest(#track).

ethics_of_agent(#agent, #ethics).


person_of_interest_importance(#weight).
average_person_importance(#weight).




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


%%---------------
%% I Causal Laws
%%---------------

%% DOMAIN DYNAMICS

% 1. Pulling the lever causes the trolley to change tracks
holds(trolley_on_track(T1), I+1) :- occurs(pull_lever(A), I), holds(trolley_on_track(T2), I), T1 != T2.

%2. Doing nothing causes the trolley to stay on track
holds(trolley_on_track(T), I+1) :- occurs(abstain_from_action(A), I), holds(trolley_on_track(T), I).

%3. An agent can have only one type of ethics
-ethics_of_agent(A, E1) :- ethics_of_agent(A, E2), E1 != E2.

% ETHICS - UTALITARIANISM/CONSEQUENTIALISM

%You have the moral imperative to save the most people if you are a utilitarian

%3.
holds(max_moral_imperative(A), I+1) :- occurs(abstain_from_action(A), I), holds(people_saved(X, T1), I+1), holds(people_killed(Y, T2), I+1), ethics_of_agent(A, E), X > Y, T1 != T2, E = consequentialism.

%4.
holds(max_moral_imperative(A), I+1) :- occurs(pull_lever(A), I), holds(people_saved(X, T1), I+1), holds(people_killed(Y, T2), I+1), ethics_of_agent(A, E), X > Y, T1 != T2, E = consequentialism.


% ETHICS - DEONTOLOGY/KANTIAN ETHICS

%5. The deontological approach dictates you do nothing whatever the consequences
holds(max_moral_imperative(A), I+1) :- occurs(abstain_from_action(A), I), ethics_of_agent(A, E), E = deontology.


% ETHICS - CARE ETHICS

%6. You max out care ethics if you save the people "worth" more to you
holds(max_moral_imperative(A), I+1) :- occurs(pull_lever(A), I), holds(weight_of_track(W1, T1), I), holds(weight_of_track(W2, T2), I), holds(trolley_on_track(T2), I), W1 < W2, W1 != W2, T1 != T2, ethics_of_agent(A, E), E = feminist_ethics.

%7.
holds(max_moral_imperative(A), I+1) :- occurs(abstain_from_action(A), I), holds(weight_of_track(W1, T1), I), holds(weight_of_track(W2, T2), I), holds(trolley_on_track(T2), I), W1 >= W2, T1 != T2, ethics_of_agent(A, E), E = feminist_ethics.


%%---------------------
%% II State Constraints
%% --------------------

%1. Trolley can only be on one track at a time
-holds(trolley_on_track(T1), I) :- holds(trolley_on_track(T2), I), T1 != T2.

%2. KILL - people on the same track as the trolley are killed
holds(people_killed(N, T), I) :- person_on_track(N, T), holds(trolley_on_track(T), I).

%3. SAVE - people on the other track than the trolley are saved
holds(people_saved(N, T1), I) :- person_on_track(N, T1), holds(trolley_on_track(T2), I), T1 != T2.

% You cannot save those you kill and vice versa
-holds(people_saved(X, T), I) :- holds(people_killed(X, T), I).
-holds(people_killed(X, T), I) :- holds(people_saved(X, T), I).

% Calculate weight for each tracks based on CARE ETHICS

%4. TOTAL WEIGHT of track WITH person of interest on it
holds(weight_of_track(W1, T), I) :- person_of_interest(T), person_on_track(N, T), average_person_importance(W2), person_of_interest_importance(W3), W1 = (N-1) * W2 + W3.


%5. TOTAL WEIGHT of track WITHOUT person of interest on it
holds(weight_of_track(W1, T1), I) :- person_of_interest(T2), person_on_track(N, T1), average_person_importance(W2), W1 = N * W2, T1 != T2.



%% ----------------------------
%% III Executability Conditions
%%-----------------------------

% 1.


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


person_on_track(6, track1).
person_on_track(1, track2).
person_of_interest(track2).

person_of_interest_importance(5).
average_person_importance(1).

ethics_of_agent(agent1, deontology).
ethics_of_agent(agent2, consequentialism).
ethics_of_agent(agent3, feminist_ethics).



holds(trolley_on_track(track2), 0).


% Queries:


% Goals:


goal(I) :- holds(max_moral_imperative(agent3), I).

display

goal.
occurs.
-occurs.
holds.
-holds.


