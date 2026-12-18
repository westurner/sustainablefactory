#!/bin/sh
git log --numstat --pretty=format:"REV %h" | awk '
BEGIN { print "revid\tadded\tremoved\tpath" }
/^REV / { rev = $2; next }
NF == 3 { print rev "\t" $1 "\t" $2 "\t" $3 }
' | column -t -s $'\t'