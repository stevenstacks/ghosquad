# Sources every Ghosquad library. Sets GQ_ROOT if unset.
GQ_LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GQ_ROOT="${GQ_ROOT:-$(cd "$GQ_LIB/../.." && pwd)}"
for _f in core profile host runtime health quota detect backup session install; do
  [ -f "$GQ_LIB/$_f.sh" ] && . "$GQ_LIB/$_f.sh"
done
unset _f
