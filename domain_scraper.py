## DOMAIN SCAPER scrapes the sparc file to isolate SORTS and AXIOMS for later processing
# Considerations - universal or only written by me?
import re


def domain_scraper(filename):
    programme = readASPfile(filename)
    initial_condition = initialConditionParser(programme)
    goals = goalParser(programme)
    sorts = sortsParser(programme)
    fluents = fluentsParser(programme)
    actions = actionsParser(programme)
    predicates = predicatesParser(programme)
    axioms = axiomsParser(programme)
    return initial_condition, goals, sorts, fluents, actions, predicates, axioms


# Read in the ASP file and return contents as a string to get the axioms
def readASPfile(filename):
    t = open(filename, "r")
    ASPprogram = t.read()
    t.close()
    return ASPprogram


# GOAL
# Take in the ASP Programme string and return a string of active goals in the programme
def goalParser(programme):
    # For each item in the ASP code text file (split by .), add to goals list if matches goal(I). Strip of extra chars
    goals = [re.sub('(\n)|%|-|(Goals)| ', '', item) for item in programme.split(".") if
             re.search('(goal\(I\) :-.)',
                       item)]
    # Splice out the literal itself
    goals = goals[0].replace('goal(I):', '')
    return goals


# programme = readASPfile("RA1.sp")
# goals = goalParser(programme)
# print(f"Goals: {goals}")


# SORTS
# Take in the ASP Programme string and return a dict of Sorts
def sortsParser(programme):
    part1, part2 = programme.split("sorts", 1)
    sorts = part2.split("Fluents", 1)[0]
    processed_sorts_list = re.sub((r'#'), '', sorts).split("\n")
    processed_sorts_list = [x for x in processed_sorts_list if
                            x and not x.startswith("%")]  # remove empty elements and formatting strings

    # For every line in the processed list
    sorts_dict = {}  # Create empty sorts dictionary
    for sort_item in processed_sorts_list:
        # key
        key = sort_item.split(" ")[0]
        key = key.replace("_", " ").title()

        # Skip 'Step' and 'Boolean' keys
        if key == 'Step' or key == 'Boolean':
            continue

        # values (clean braces and trailing dot correctly, without affecting '..')
        values_raw = sort_item.split(" = ")[-1]
        # First, remove curly braces
        values_cleaned = values_raw.replace('{', '').replace('}', '').strip()
        # Then, remove trailing dot if present
        if values_cleaned.endswith('.'):
            values_cleaned = values_cleaned[:-1].strip()
        # processed_values = []
        # Check if it's a number range (e.g., "1..24")
        if '..' in values_cleaned:
            parts = values_cleaned.split('..')
            # Ensure both parts are digits for a valid range
            if len(parts) == 2 and parts[0].isdigit() and parts[1].isdigit():
                start = int(parts[0])
                end = int(parts[1])
                processed_values = list(range(start, end + 1))
            else:
                # If it has '..' but isn't a valid digit range, treat as generic string list
                processed_values = [v.strip() for v in values_cleaned.split(',')]
        else:
            # Otherwise, it's a comma-separated list of strings
            processed_values = [v.strip() for v in values_cleaned.split(',')]

        # DEAL WITH AGGREGATE SORTS
        if not isinstance(processed_values[0], int):
            if "+" in processed_values[0]:  # Check if aggregate object
                processed_values = processed_values[0].split('+')
                processed_values = [x.title().strip() for x in processed_values]
        # Dump to dict
        sorts_dict.update({key: processed_values})

    return sorts_dict


# programme = readASPfile("thesis_bike_hire1.sp")
# print("Hello!")
# print(sortsParser(programme))


# Function to transform argument names: remove '#' and format 'word_word' to 'Word Word'
def format_argument_name(match):
    arg_name = match.group(1)  # e.g., 'agent', 'is_workingday'
    # Split by underscore, capitalize each part, join with space
    return ' '.join([part.capitalize() for part in arg_name.split('_')])


# FLUENTS
# Take in the ASP Programme and return a list of fluents
def fluentsParser(programme):
    # Extract the right part of the string and turn into a list
    part1, part2 = programme.split("Fluents", 1)
    fluents = part2.split("Actions", 1)[0]
    fluents = re.sub(r'(\n)|%|-', '', fluents).split(".")

    # 1. Remove everything up to and including the first '=' sign and strip whitespace
    # 2. Split each resulting string by '+' and strip whitespace from individual terms
    # 3. Filter out empty terms and terms without arguments (i.e., no parentheses)
    # 4. Apply argument formatting to the remaining terms
    final_processed_fluents = [
        re.sub(r'#([a-zA-Z_]+)', format_argument_name, fluent_item)
        for fluent_group_raw in fluents
        for cleaned_group in [re.sub(r'^.*?=', '', fluent_group_raw).strip()]  # Clean and strip once per group
        if cleaned_group  # Filter out empty strings resulting from initial cleaning
        for fluent_item in [term.strip() for term in cleaned_group.split('+') if term.strip()]
        # Split by '+' and filter empty terms
        if '(' in fluent_item and ')' in fluent_item  # Only include fluents that have arguments
    ]

    return final_processed_fluents


# ACTIONS
# Take in the ASP Programme and return a list of actions
def actionsParser(programme):
    # Extract the right part of the string and turn into a list
    part1, part2 = programme.split("Actions", 1)
    actions = part2.split("Predicates", 1)[0]
    actions = re.sub(r'(\n)|%|-', '', actions).split(".")

    # Simplified processing using nested list comprehensions
    processed_actions = [
        re.sub(r'#([a-zA-Z_]+)', format_argument_name, item_from_group)
        for group_string in actions
        # Refined regex to handle optional leading whitespace before '#action = '
        for cleaned_group in [re.sub(r'^\s*#action = |\.$', '', group_string).strip()]
        if cleaned_group  # Only proceed if the cleaned group is not empty
        for item_from_group in [item.strip() for item in cleaned_group.split('+') if item.strip()]
        # Split and clean individual items
        if '(' in item_from_group and ')' in item_from_group  # Filter for items with arguments
    ]

    return processed_actions


# PREDICATES
# Take in the ASP Programme and return a list of predicates
def predicatesParser(programme):
    # Extract the right part of the string and turn into a list
    part1, part2 = programme.split("predicates", 1)
    predicates = part2.split("% planning", 1)[0]
    predicates = predicates.split(".")
    # Process
    cleaned_predicates = [re.sub(r'(\n)|%|-', '', p).strip() for p in predicates if re.sub(r'(\n)|%|-', '', p).strip()]
    processed_predicates = [
        re.sub(r'#([a-zA-Z_]+)', format_argument_name, predicate_item)
        for predicate_item in cleaned_predicates
    ]
    return processed_predicates


# AXIOMS
def axiomsParser(programme):
    # Extract the right part of the string and turn into a list
    part1, part2 = programme.split("rules", 1)
    axioms = part2.split("Inertia Axiom + CWA", 1)[0]
    axioms_raw = axioms.split("\n")
    # Process the axioms list:
    # 1. Remove leading/trailing whitespace
    # 2. Filter out empty strings
    # 3. Filter out strings that start with '%'
    # 4. Remove all '%' characters from the remaining strings
    axioms = [axiom.strip().replace('%', '') for axiom in axioms_raw if
              axiom.strip() and not axiom.strip().startswith('%')]
    return axioms


# INITIAL CONDITION

def initialConditionParser(programme):
    part1, part2 = programme.split("Initial Condition", 1)
    initial_condition = part2.split("Goals", 1)[0]
    lines_raw = initial_condition.split("\n")

    initial_condition = [init_condition.strip() for init_condition in lines_raw if
                         init_condition.strip() and not init_condition.strip().startswith('%')]
    return initial_condition
