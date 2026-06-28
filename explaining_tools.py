import os
import re
from collections import defaultdict
from domain_scraper import domain_scraper

# This function runs the Prolog file (asp_file) and saves the output in answer_file, parses the solution in a legible format and returns all actions and observations
def findASPSolution(asp_file):

    # Create a name of the text file to save output of the sparc file
    answer_file = asp_file.replace(".sp", ".txt")
    # Read in the file, save output and get the solution Answer Set
    cmd = "java -jar sparc.jar " + asp_file + " -A -o " + answer_file
    solution = os.popen(cmd).readlines()
    print("File saved successfully.")
    # output = subprocess.Popen(cmd, stdout=subprocess.PIPE).communicate()[0]

    # Remove goal(I)
    solution = [re.sub(r'goal\(\d+\)', '', item) for item in solution]
    # Parse the solution in a legible format
    solution = "".join(solution).split(", ")  # convert the list of one item to a list of strings
    solution = [re.sub(r"[{}\n]", "", ele) for ele in solution]  # remove undesirable chars from solution
    happened = [ele for ele in solution if re.search("occurs", ele)]  # actions that took place
    observed = [ele for ele in solution if re.search("holds", ele)]  # fluents observed
    combined_solution = happened + observed

    initial_condition, goals, sorts, fluents, actions, predicates, axioms = domain_scraper(asp_file)
    return combined_solution, initial_condition, goals, sorts, fluents, actions, predicates, axioms

# This function finds and returns relevant object constants (relCons)
# Type 1: Closed Answer Questions (what, where, who) - if sort in q, then all const from parent sort in relCon
# Type 2: Causal Questions (Why) and Process Questions (How) - Type 1 + is sort is in g, then only that sort in relCon
# goal_state, question, type_of_question are all user inputs, sorts is taken from the relevant domain_description file
def relConFinder(goals, question, sorts):
    relCon = []
    # Question type
    question_lower = question.lower()

    why_how_keywords = ["why", "how"]
    where_what_who_keywords = ["where", "what", "who"]

    # Reject double questions
    count_why_how = sum(1 for keyword in why_how_keywords if keyword in question_lower)
    count_where_what_who = sum(1 for keyword in where_what_who_keywords if keyword in question_lower)

    type_of_question = 3  # Default value
    if count_why_how == 1 and count_where_what_who == 0:
        type_of_question = 2
    elif count_where_what_who == 1 and count_why_how == 0:
        type_of_question = 1

    if type_of_question != 1 and type_of_question != 2:
        print("ERROR: Invalid question type!")

    elif type_of_question == 1 or type_of_question == 2:  # for type 1 and type 2 questions, all objects in the sort of the constant in the question
        for sort in sorts:  # For each existing sort/Iterate over keys
            for const_val in sorts[sort]:  # iterate over values
                const_str = str(const_val)
                # Use word boundaries (\b) to ensure full word match and re.escape to handle special characters
                if re.search(r'\b' + re.escape(const_str) + r'\b', question):
                    relCon.extend(sorts[sort])
        if type_of_question == 2:  # for type 2 questions, also add those who appear directly in the goal unless already in relCon
            for sort in sorts:
                for const_val in sorts[sort]:
                    const_str = str(const_val)
                    if re.search(r'\b' + re.escape(const_str) + r'\b', goals) and const_str not in relCon:
                        relCon.append(const_str)
    return relCon


# combined_solution, initial_condition, goals, sorts, fluents, actions, predicates, axioms = findASPSolution("RA1.sp")
# relCons = relConFinder(goals, "Why inside(book, box)?", sorts)
# print(relCons)
# print("GOAL IS:")
#  print(goals)

# This function finds the relevant literals in the system description based on the answer set (from findSolution) and relevant object constants relCon
def relLitFinder(relCon, literals_solution):
    all_relevant = []  # only those where all constants are in relCon
    has_relevant = []  # has at least one relevant constant in it
    # Find a list of all literals that have a relevant object constant in it at least once
    for constant in relCon:  # For each constant in relCon
        for ele in literals_solution:
            if re.search(constant, ele):
                has_relevant.append(ele)

    # Create a list of literals where all object constants match relCons
    const_list = []
    for ele in has_relevant:  # Create a list of strings where each element corresponds to the constants for each literal
        split_ele = ele.rsplit("(", 1)
        split_const = split_ele[1].split("),")
        const_list.append(split_const[0])

    for inx, lit_constants in enumerate(
            const_list):  # If all constants for a given literal are in relCons, add the literal
        constant_list = lit_constants.split(",")
        if all(ele in relCon for ele in constant_list):
            all_relevant.append(has_relevant[inx])

    return all_relevant  # all_relevant is a list of literals containing only object constants that are also in relCon


# This function sorts and returns the list of literals chronologically for ease of reading
def chronoSort(literals_list):
    # Helper function to extract the number for sorting
    def get_sort_key(literal_string):
        # Regex to find digits between the last ',' and ')'
        match = re.search(r',(\d+)\)', literal_string)
        if match:
            return int(match.group(1))
            # Return a default value if no number is found, to avoid errors
            # Depending on desired behavior, this could be -1, 0, or raise an error.
            # For this context, we assume a number will always be present.
            return -1

        # Sort the list using the extracted number as the key
    return sorted(literals_list, key=get_sort_key)

    #return re.findall(r'\d+', literals)[-1]


# This function limits the relCon to the revised relCon based on the violated beliefs of the user (relevant_human) when compared to the observations of the robot (relevant_robot)
# Revised Rel Cons are the Rel Cons previously identified minus Rel Cons which do not appear in violated belefs
def revisedRelConFinder(relCon, relevant_robot, relevant_human):
    violatedB = chronoSort(list(set(relevant_human) - set(relevant_robot)))  # Find violated beliefs
    # Remove all elements of relCon that do not appear in the list of constants in violatedB
    flatVB = " ".join(violatedB)
    revisedRelCon = [constant for constant in relCon if re.search(constant, flatVB)]
    return revisedRelCon, violatedB
    ####
    # Return relevant literals
    #literals.sort(key=keys)
    #return literals


# Read in the ASP file and return contents as a string to get the axioms
def readASPfile(filename):
    t = open(filename, "r")
    ASPprogram = t.read()
    t.close()
    return ASPprogram


# Literals explanation - old explanation
# The old explanation is robot literals as per restricted relevant literals
# Need to isolate all literals from robot_relevant_literals and then if they are not in relCon, discard that literal
def findExplLiterals(revisedRelCon, roboot_relevant_literals, TOM_relevant_literals):
    # explanation_literals = roboot_relevant_literals
    # # Step 1: Identity only literals with revised Rel Cons
    # # For each possible explanation literal
    # for literal in explanation_literals:
    #     # Clean literal to isolate object constants
    #     literal_stripped = re.sub(r"occurs\(|holds\(", "", literal)
    #     p1, p2 = literal_stripped.split("(", 1)
    #     literal_stripped = p2.split(")", 1)[0]
    #     literal_stripped = literal_stripped.split(",")
    #     # For each object constant, check if in revisedRelCon
    #     for constant in literal_stripped:
    #         constant = constant.strip()
    #         if constant not in revisedRelCon:
    #             explanation_literals.remove(literal)

    # Step 2: Drop all literals which are known to the human
    explanation_literals = []
    # Step 1: Identity only literals with revised Rel Cons
    # For each possible explanation literal
    for literal in roboot_relevant_literals:
        # Clean literal to isolate object constants
        literal_stripped = re.sub(r"occurs\(|holds\(", "", literal)
        p1, p2 = literal_stripped.split("(", 1)
        literal_stripped = p2.split(")", 1)[0]
        literal_stripped = literal_stripped.split(",")
        # For each object constant, check if in revisedRelCon
        # print(literal_stripped)
        if set(literal_stripped).issubset(set(revisedRelCon)):
            explanation_literals.append(literal)

    unknown_explanation_literals = list(set(explanation_literals) - set(TOM_relevant_literals))
    return unknown_explanation_literals


def relevantAxioms(robot_axioms, TOM_axioms, robot_domain):

    # Identify possible axioms (axioms unique to the user)
    possible_relevant_axioms = list(set(robot_axioms) - set(TOM_axioms))
    explanation_axioms = []

    # Find axioms that HAVE or HAVE NOT been triggered related to the explanation literals
    # HEAD
    for axiom in possible_relevant_axioms:
        # Isolate the head of the axiom
        head, body = re.split(r" :- ", axiom)
        # Process the head
        head = re.sub(r'occurs\(|holds\(', '', head)
        head = head.split('(', 1)[0]
        # Match to an item in grounding list
        for item in robot_domain:
            if head in item:
                # BODY
                # Check if the axiom WAS EXECUTED and led to the POSITIVE literal

                # Check if the axiom was NOT EXECUTED and led to the NEGATIVE literal

                explanation_axioms.append(axiom)

    # BODY
    # Check if the axiom WAS EXECUTED and led to the POSITIVE literal
    # If it was executed, then all body literals had to be there
    # Isn't think kind of self evident from how Prolog works???

    # Check if the axiom was NOT EXECUTED and led to the NEGATIVE literal
    # SOME but not necessarily ALL body literals had to be missing
    # Does it matter which ones??

    # Need to GROUND the axiom fully for explanation??? (I think YES)
    # Noo? Because those would be hypotheticals???
    if explanation_axioms == 0:
        print("NO AXIOM DIFFERENCE")
    return explanation_axioms


def findInitConditionDifference(robot_init_condition, TOM_init_condition):

    initConditionDiff = list(set(robot_init_condition) - set(TOM_init_condition))

    return initConditionDiff