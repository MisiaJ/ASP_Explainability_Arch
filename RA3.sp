%%-----------------
%% RA3
%%-----------------

#const n = 6. %max timesteps


sorts
#location =  {bedroom, living_room, kitchen, study, conservatory}.
#agent = {robot}.
#object = {vitamins, medicine}.
#container = {medicine_box}.
#package = #object + #container.
#boolean = {true, false}.
#entity = #agent + #object + #container.

#step = 0..n. %number of timesteps

%%--------
%% Fluents
%%--------

#fluent = loc(#entity, #location) +
		in_hand(#agent, #package) +
		inside(#object, #package).

%%--------
%% Actions
%%--------

#agent_action = move(#agent, #location) +
		pickup(#agent, #package) +
		putdown(#agent, #package) +
		placein(#agent, #object, #container) +
		takeout(#agent, #object, #package).

%% Exogenous action(s) to be included in diagnostics
#exo_action = exo_move(#package, #location) +
		exo_remove(#object, #package) +
		exo_place(#object, #container).

#action =  #agent_action + #exo_action.


%%-----------
%% Predicates
%%-----------

predicates

next_to(#location, #location).

% planning

holds(#fluent, #step).
occurs(#action, #step).

obs(#fluent, #boolean, #step).
hpd(#action, #step).
current_step(#step).
unobserved(#exo_action, #step).


success().
goal(#step).
something_happened(#step).

%% flags
planning(#step).
diagnosing(#step).

%%-----------------------------------------------------------
%%                         Rules
%%-----------------------------------------------------------

rules

%1. Commutative property and negations for the static relation
next_to(R1, R2) :- next_to(R2, R1), R1 != R2.
-next_to(R1, R2) :- not next_to(R1, R2).



%% --- CAUSAL LAWS ---
%1. Moving leads to being in desired place
holds(loc(A, L), I+1) :- occurs(move(A, L), I).

%2. Pickup causes the target object to be in hand iff object and agent are in the same location
holds(in_hand(A, O), I+1) :- occurs(pickup(A, O), I).

%Object inside of the container moves together with the container
holds(loc(O, L), I+1) :- occurs(move(A, L), I), holds(in_hand(A, C), I), holds(inside(O, C), I).

%3. Putdown causes object to not be in agent's hand anymore
-holds(in_hand(A, O), I+1) :- occurs(putdown(A, O), I).

%13. Putdown causes the held object to be in the same location as agent
holds(loc(O, L), I+1) :- occurs(putdown(A, O), I), holds(loc(A, L), I).

%5.Placing an object inside a container causes the object to be inside the container
holds(inside(O, C), I+1) :- occurs(placein(A, O, C), I).

%7. Placing something inside a container causes it to be in the container and not in the agent's hand
-holds(in_hand(A, O), I+1) :- occurs(placein(A, O, C), I).

%6. Taking an object out of a container causes the object to no longer be in that container
-holds(inside(O, C), I+1) :- occurs(takeout(A, O, C), I).

%8. Taking something out of a container results in that object being in the agent's hand
holds(in_hand(A, O), I+1) :- occurs(takeout(A, O, C), I).



%4. Exo move causes the object to be in the place it was moved to
holds(loc(O,L),I+1) :- occurs(exo_move(O,L),I).

%9. Exo take out causes no longer inside the container
-holds(inside(O, C), I+1) :- occurs(exo_remove(O, C), I).

%10. Exo place causes inside the container
holds(inside(O, C), I+1) :- occurs(exo_place(O, C), I).

%11. Exo remove doesnt change the location of the object
holds(loc(O, L), I+1) :- occurs(exo_remove(O, C), I), holds(loc(O, L), I).

%12. Exo remove does not change the location of the box
holds(loc(C, L), I+1) :- occurs(exo_remove(O, C), I), holds(loc(C, L), I).



%% --- STATE CONSTRAINTS ---
%1. One agent/object cannot be in two locations
-holds(loc(E, L1), I) :- holds(loc(E, L2), I), L1!=L2.

%2. One object can only be held by one agent
-holds(in_hand(A1, O), I) :- holds(in_hand(A2, O), I), A1!=A2.

%. Only one object can be inside a container
-holds(inside(O1, C), I) :- holds(inside(O2, C), I), O1 != O2.

%3. If agent is in a location holding object, object is in same location
holds(loc(O, L), I) :- holds(loc(A, L), I), holds(in_hand(A, O), I).

%4. An object cannot be inside a container while it's in sbdys hand
-holds(inside(O, C), I) :- holds(in_hand(A, O), I).

%5. An object cannot be in hand while inside a container
-holds(in_hand(A, O), I) :- holds(inside(O, C), I).

%6. Object cannot be in a different location if it's inside a box that's in a different place.
-holds(loc(O, L1), I) :- holds(loc(C, L2), I), holds(inside(O, C), I), L1 != L2.

%7. Cannot hold two things at once (i.e. object and box)
-holds(in_hand(A, O1), I) :- holds(in_hand(A, O2), I), O1 != O2.

%8. Something cannot be inside itself
-holds(inside(O, C), I) :- O = C.


%% --- EXECUTABILITY CONDITIONS ---
%1. Cannot/do not move to a location you are already in
-occurs(move(A, L), I) :- holds(loc(A, L), I).

%2. Can only move to locations next to current location
-occurs(move(A, L2), I) :- holds(loc(A, L1),I), -next_to(L1,L2), L1!=L2.

%3. Cannot pick up if not in the same room as the object
-occurs(pickup(A, O), I) :- holds(loc(A, L1), I), holds(loc(O, L2), I), L1 != L2.

%4. Cannot putdown object not in hand
-occurs(putdown(A, O), I) :- -holds(in_hand(A, O), I).

%5. Cannot pick up if: something in hand already, someone else is holding it
-occurs(pickup(A, O), I) :- holds(in_hand(A, O), I).
-occurs(pickup(A, O), I) :- holds(in_hand(A, P), I), #package(P).
-occurs(pickup(A1, O), I) :- holds(in_hand(A2, O), I), A1 != A2.

%6. Cannot pick up object if object inside the box (has to take it out first)
-occurs(pickup(A, O), I) :- holds(inside(O, C), I).

%7. Cannot take out of something that's not there
-occurs(takeout(A, O, C), I) :- -holds(inside(O, C), I).

%8. Cannot take something out if you're not in the same location and the container
-occurs(takeout(A, O, C), I) :- holds(loc(A, L1), I), holds(loc(C, L2), I), L1 != L2.

%9. Cannot put something into a container if you're not in the same room
-occurs(placein(A, O, C), I) :-  holds(loc(A, L1), I), holds(loc(C, L2), I), L1 != L2.

%10. Cannot put something into the container if you don't have it in hand
-occurs(placein(A, O, C), I) :- -holds(in_hand(A, O), I).

% Cannot put something into the container if you're holding something else
-occurs(placein(A, O1, C), I) :- holds(in_hand(A, O2), I), O1 != O2.

% Cannot put something into the container if the container is already full
-occurs(placein(A, O1, C), I) :- holds(inside(O2, C), I), O1 != O2.

%11. Cannot take something out of the container if your hands are busy
-occurs(takeout(A, O1, P), I) :- holds(in_hand(A, O2), I), O1 != O2.

% Cannot takeout something out of itself
-occurs(takeout(A, O, P), I) :- O = P.

%12. Cannot exo act on something an agent is holding in hand.
-occurs(exo_remove(O, P), I) :- holds(in_hand(A, P), I).
-occurs(exo_remove(O, P), I) :- holds(in_hand(A, O), I).

%13. Same as 13 but with exo_place
-occurs(exo_place(O, B), I) :- holds(in_hand(A, B), I).
-occurs(exo_place(O, B), I) :- holds(in_hand(A, B), I).

%14. Cannot exo remove something that wasn't there in the first place
-occurs(exo_remove(O, P), I) :- -holds(inside(O, P), I).

% Cannot exo remove something out of itself
-occurs(exo_remove(O,P), I) :- O = P.

%15. Cannot exo move object to a location it already is in
-occurs(exo_move(O, L), I) :- holds(loc(O, L), I).

%16. Cannot exo move object if an agent is holding that object
-occurs(exo_move(O, L), I) :- holds(in_hand(A, O), I).

%17. Cannot exo place object which is not in the same room
-occurs(exo_place(O, C), I) :- holds(loc(O, L1), I), holds(loc(C, L2), I), L1 != L2.

%18. Cannot exo move something that's inside the box
-occurs(exo_move(O, L), I) :- holds(inside(O, C), I).


%%---------------------------------------------------------
%%                   Inertia Axiom + CWA
%%---------------------------------------------------------

% If I only have inertial fluents: the values of fluents do not change unless acted upon
holds(F, I+1) :- #fluent(F),
		holds(F, I),
		not -holds(F, I+1).
-holds(F, I+1) :- #fluent(F),
		 -holds(F, I),
		 not holds(F, I+1).


%% Any inertial fluent not explicitly true initially is false
-holds(F, 0) :- not holds(F, 0), #fluent(F).

% CWA for actions: if you don't know whether something happened, it didn't
-occurs(A, I) :- not occurs(A, I).

% All fluents taken into consideration
holds(F,0) | -holds(F,0) :- #fluent(F).

% Record the actions which really happened: be aware of observed events
occurs(A,I) :- hpd(A,I), current_step(I1), I<I1.

% Reality check: cannot hold oposing views
:- current_step(I1), I <= I1, obs(F, true, I), -holds(F,I).
:- current_step(I1), I <= I1, obs(F, false, I), holds(F,I).

% Acknolwedge exo actions/flags
occurs(A,I) :- unobserved(A,I), #exo_action(A).
unobserved(A,I0) :+ current_step(I1), diagnosing(I1), I0 < I1, not hpd(A,I0), #exo_action(A).

success :- goal(I).
:- not success.

occurs(A,I) | -occurs(A,I) :- not goal(I), #agent_action(A).

% No concurrent action occurs
:- occurs(A1,I), occurs(A2,I), A1 != A2, #agent_action(A1), #agent_action(A2).

% Take actions towards the goal/ do not be idle
something_happened(I1) :- current_step(I0), planning(I0), I0 <= I1, occurs(A,I1), #agent_action(A).

:- goal(I), not goal(I-1), not something_happened(J), I0 <= J, J < I, current_step(I0), planning(I0).

%%------------------
%% Initial Condition
%%------------------

% Simplified layout: kitchen - living_room - bedroom - study - conservatory - garden
next_to(living_room, kitchen).
next_to(bedroom, living_room).
next_to(bedroom, study).
next_to(study, conservatory).


%% EXAMPLE 3
%Initial location of entities: kitchen - living_room (vitamins)(medicine_box((medicine))) - bedroom (robot) - study - conservatory - garden
holds(loc(robot, bedroom), 0).
holds(loc(medicine_box, living_room), 0).
holds(loc(medicine, living_room), 0).
holds(loc(vitamins, living_room), 0).
holds(inside(medicine, medicine_box), 0).



%%------------------
%% Goals
%%-----------------

goal(I) :- holds(in_hand(robot, medicine_box), I), holds(inside(vitamins,medicine_box), I).

planning(0).
current_step(0).

%%%%
display
goal.
occurs.
-occurs.
%unobserved.
obs.
holds.
-holds.