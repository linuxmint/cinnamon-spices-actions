#!/bin/bash

DIR="$( cd "$( dirname "$1" )" && pwd )"
TRM=$(gsettings get org.cinnamon.desktop.default-applications.terminal exec | tr -d \')

exec $TRM -- $SHELL -c "cd $DIR; xed admin://$1 > /dev/null 2>&1"
#! " > /dev/null 2>&1" hides terminal imediatelly. (Xed shows many errors)
#! (xed:64520): dconf-CRITICAL **: 23:00:05.574: unable to create file '/run/user/1000/dconf/user': Permission non accordée.  dconf will not work properly.


