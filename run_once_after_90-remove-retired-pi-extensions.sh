#!/bin/sh
set -eu

# Remove only the Pi components that this source previously managed. Leave
# authentication, sessions, and any unrelated user data untouched.
for target in \
  "$HOME/.pi/agent/extensions" \
  "$HOME/.pi/agent/packages/pi-ask-user" \
  "$HOME/.pi/extensions/review-buddy"; do
  if [ -e "$target" ]; then
    echo "Removing retired Pi component: $target"
    rm -rf -- "$target"
  fi
done
