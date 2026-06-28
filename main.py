## STEP-BY-STEP EXPLANATION GENERATION
from ollama import chat
from ollama import ChatResponse
from explaining_tools import *

## STEP 1: CHOSE DOMAIN - uncomment the domain of choice

# --- BIKE HIRE DOMAIN --- #
# Example 1
# It's a workday, at 11AM, in May, 72 temp, 50 humidity, 40 windspeed. Agent 2 (registered) will rent a bike, Agent 1 (casual) will not.
# The user thinks it is a day off, rather than a workday. They think Agent 2 will not rent a bike, Agent 1 will.

# prolog_domain_file_robot = "bike_hire1.sp"
# prolog_domain_file_TOM = "TOM1_bike_hire.sp"
# question = "Why bike_hired(agent2)?"

# question = "Why perfect_conditions(agent1)?"
# Example 2
# It's a workday, at 11AM, in May, temp 72, humidity 70, windspeed (60). Agent 1 (causal) and Agent (2) will not rent bikes as humidity and windspeed are too high.
# The user thinks that Agent 2 will rent a bike as they can tolerate high humidity and windspeed.

# prolog_domain_file_robot = "bike_hire2.sp"
# prolog_domain_file_TOM = "TOM2_bike_hire.sp"
# question = "Why not bike_hired(agent2)?"

# Example 3
# It's a day off, at 11AM, in May, temp 72, humdity 50, 40 windspeed. Agent 1 (casual) will rent a bike, Agent (2) will not.
# The user thinks that Agent 2 will rent a bike as they think registered users rent bikes during days off, in a similar way as casual users do.

# prolog_domain_file_robot = "bike_hire3.sp"
# prolog_domain_file_TOM = "TOM3_bike_hire.sp"
# question = "Why not bike_hired(agent2)?"

# Example 4
# LIME Example#
# prolog_domain_file_robot = "LIME_bike_hire.sp"
# prolog_domain_file_TOM = "TOM_LIME_bike_hire.sp"
# question = "Why not perfect_conditions(agent1)?"

# Example 5
# LIME Example 2
# prolog_domain_file_robot = "LIME2_bike_hire.sp"
# prolog_domain_file_TOM = "TOM_LIME2_bike_hire.sp"
# question = "Why bike_hired(agent1)?"

# Example 6
# LIME Example 2
prolog_domain_file_robot = "LIME3_bike_hire.sp"
prolog_domain_file_TOM = "TOM3_LIME_bike_hire.sp"
question = "Why bike_hired(agent1)?"

# --- TROLLEY PROBLEM DOMAIN --- #
# Example 1
# The same domain, solved for feminist ethics. Different "relative weights" of individuals. Robot believes avg = 1, interest = 7, while the user believes avg = 1, interest = 3.
# prolog_domain_file_robot = "trolley_problem1.sp"
# prolog_domain_file_TOM = "TOM1_trolley_problem.sp"
# question = "Why pull_lever(agent3)?"

# Example 2
# For the user, Agent 3 holds a different view of feminist ethics. Rather than a weighting of people of interest vs others, they will save the person of interest indiscriminately.
# prolog_domain_file_robot = "TOM2_trolley_problem.sp"
# prolog_domain_file_TOM = "trolley_problem2.sp"
# question = "Why pull_lever(agent3)?"

# Example 3
# Difference - agent(1) is a deontologist, agent(2) is  the user does not know about deontologist.
# prolog_domain_file_robot = "trolley_problem3.sp"
# prolog_domain_file_TOM = "TOM3_trolley_problem.sp"
# question = "Why not pull_lever(agent1)?"


# --- ASSISTIVE ROBOT DOMAIN --- #
# Exo placein of book into box that user is unaware of
# prolog_domain_file_robot = "RA1.sp"
# prolog_domain_file_TOM = "TOM1_RA.sp"
# question = "Why loc(book, kitchen)?"
# question = "What inside(book, basket)?"


## Example 3
# Exo placein of book into box that user is unaware of
# prolog_domain_file_robot = "RA2.sp"
# prolog_domain_file_TOM = "TOM2_RA.sp"
# question = "Why loc(robot, kitchen)?"
# question = "What inside(vitamins, medicine_box)?"

## EX 5
## Example 3

# prolog_domain_file_robot = "RA3.sp"
# prolog_domain_file_TOM = "TOM3_RA.sp"
# question = "Why loc(robot, kitchen)?"
# question = "Why inside(medicine, medicine_box)?"

## STEP 2: FIND RELEVANT OBJECT CONSTANTS
# Run Prolog file, find solution and scrape domain
robot_solution, robot_init_condition, robot_goals, robot_sorts, robot_fluents, robot_actions, robot_predicates, robot_axioms = findASPSolution(
   prolog_domain_file_robot)
TOM_solution, TOM_init_condition, TOM_goals, TOM_sorts, TOM_fluents, TOM_actions, TOM_predicates, TOM_axioms = findASPSolution(
    prolog_domain_file_TOM)

print("Solution Robot:")
print(robot_solution)
print("Solution Human:")
print(TOM_solution)

print("Solution Difference:")
solDif = list(set(robot_solution) - set(TOM_solution))
print(solDif)

robot_relCon = relConFinder(robot_goals, question, robot_sorts)
TOM_relCon = relConFinder(TOM_goals, question, TOM_sorts)
print(f"Robot relCon: {robot_relCon}")
print(f"TOM relCon: {TOM_relCon}")

## STEP 3: FIND RELEVANT SIGNATURE
robot_relevant_literals = relLitFinder(robot_relCon, robot_solution)
TOM_relevant_literals = relLitFinder(TOM_relCon, TOM_solution)

print("Robot relevant literals:")
print(robot_relevant_literals)
print("TOM relevant literals")
print(TOM_relevant_literals)

## STEP 4: USING THEORY OF MIND, REVISE RELEVANT OBJECT CONSTANTS
revisedRelCon, violated_beliefs = revisedRelConFinder(robot_relCon, robot_relevant_literals, TOM_relevant_literals)

## STEP 5: FIND EXPLANATION LITERALS
expl_literals = findExplLiterals(revisedRelCon, robot_relevant_literals, TOM_relevant_literals)

print("relCon:")
print(robot_relCon)
print("revised relCon:")
print(revisedRelCon)
print("Violated Beliefs:")
print(violated_beliefs)
# FIND INITIAL CONDITION DIFFERENCE

initCondDiff = findInitConditionDifference(robot_init_condition, TOM_init_condition)

## STEP 6: FIND RELEVANT AXIOMS
robot_domain = robot_fluents + robot_actions + robot_predicates
relevant_axioms = relevantAxioms(robot_axioms, TOM_axioms, robot_domain)

## STEP 7: PRODUCE EXPLANATION
print("EXPLANATION:")
print(f"Initial Condition difference: {initCondDiff}")
print(f"Explanation Literals: {expl_literals}")
print(f"Relevant Axioms: {relevant_axioms}")

# STEP 8: TRANSLATE TO NATURAL LANGUAGE


#response: ChatResponse = chat(model='gemma3', messages=[
#    {
#        'role': 'user',
#        'content': prompt,
#    },
#])
#print(response['message']['content'])
# # or access fields directly from the response object
# print(response.message.content)
#
# prompt2 = f"Utilise the previous output to shorten the explanation provided to only convey the key points of the explanation, in asnwer to the question {question}. The previous output is as follows: {response['message']['content']}"
#
# response: ChatResponse = chat(model='gemma3', messages=[
#     {
#     'role': 'user',
#     'content': prompt2,
#   },
# ])
# print(response['message']['content'])
