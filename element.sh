#!/bin/bash

NEWLINE='
'

PSQL="psql --username=freecodecamp --dbname=periodic_table -t --no-align -c"
# ================================================================================
# Functions
# ================================================================================
val_is_valid()
{
    local MODE=$1
    local INPUT_VAL=$2
    local ROW_COUNT=0
    if [ "$MODE" = 'atomic_number' ]; then
        ROW_COUNT=$($PSQL "SELECT COUNT(1) FROM elements WHERE $MODE = $INPUT_VAL;")
    else
        ROW_COUNT=$($PSQL "SELECT COUNT(1) FROM elements WHERE LOWER($MODE) = LOWER('$INPUT_VAL');")
    fi
    [ $ROW_COUNT -lt 1 ] && return 1
    return 0
}

get_mode_for_value()
{
    local INPUT_VAL=$1
    local MODE=''
    echo "$INPUT_VAL" | grep -q -E '^[0-9]+$'
    if [ $? -eq 0 ]; then
        MODE='atomic_number'
    elif [ "${#INPUT_VAL}" -lt 3 ]; then 
        MODE='symbol'
    else
        MODE='name'
    fi
    echo $MODE
}

script_arg_is_valid()
{
    local FUNC_ARG=$1
    echo "$FUNC_ARG" | grep -q -E ' +'
    if [ $? -eq 0 ]; then
        return 1
    fi
    MODE=$(get_mode_for_value "$FUNC_ARG")
    echo "$MODE"
    val_is_valid $MODE $FUNC_ARG
}

atomic_number_for_symbol_name()
{
    local MODE=$1
    local VAL=$2
    MODE=$(echo "$MODE" | tr '[[:upper:]]' '[[:lower:]]')
    if ! ([ $MODE = 'symbol' ] || [ $MODE = 'name' ]); then
        return 1
    fi
    echo "$($PSQL "SELECT atomic_number FROM elements WHERE LOWER($MODE) = LOWER('$VAL');")"
}

print_element_summary()
{
    local ATOMIC_NUMBER=$1
    local SYMBOL=$($PSQL "SELECT symbol FROM elements WHERE atomic_number = $ATOMIC_NUMBER;")
    local ELEMENT_NAME=$($PSQL "SELECT name FROM elements WHERE atomic_number = $ATOMIC_NUMBER;")
    local ATOMIC_MASS=$($PSQL "SELECT atomic_mass FROM properties WHERE atomic_number = $ATOMIC_NUMBER;")
    local BOILING_POINT=$($PSQL "SELECT boiling_point_celsius FROM properties WHERE atomic_number = $ATOMIC_NUMBER;")
    local MELTING_POINT=$($PSQL "SELECT melting_point_celsius FROM properties WHERE atomic_number = $ATOMIC_NUMBER;")
    local ELEMENT_TYPE=$($PSQL "SELECT t.type FROM properties AS p LEFT JOIN types AS t USING(type_id) WHERE p.atomic_number = $ATOMIC_NUMBER;")
    echo "The element with atomic number $ATOMIC_NUMBER is $ELEMENT_NAME ($SYMBOL). It's a $ELEMENT_TYPE, with a mass of $ATOMIC_MASS amu. $ELEMENT_NAME has a melting point of $MELTING_POINT celsius and a boiling point of $BOILING_POINT celsius."
}

# ================================================================================
# Main
# ================================================================================

if [ $# -lt 1 ]; then
    echo "Please provide an element as an argument."
    exit
fi

ATOMIC_NUM_LIST=''
for ARG in "$@"; do
    MODE=$(script_arg_is_valid $ARG)
    if [ $? -eq 0 ]; then
        if [ "$MODE" != 'atomic_number' ]; then
            ATOMIC_NUMBER=$(atomic_number_for_symbol_name "$MODE" "$ARG")
        else
            ATOMIC_NUMBER=$ARG
        fi
        ATOMIC_NUM_LIST="${ATOMIC_NUM_LIST}${ATOMIC_NUMBER}${NEWLINE}"
    else
        echo "I could not find that element in the database."
        exit
    fi
done

for ATOMIC_NUM in $ATOMIC_NUM_LIST; do
    print_element_summary $ATOMIC_NUM
done
