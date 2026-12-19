#!/bin/bash
uname2="$(stat -c '%U' "$1")" 
if [[ -f $1 && "x${uname2}" != "x${USER}" ]]
then
# Pas propriètaire
    exit 0
fi
# Propriètaire
    exit 1
