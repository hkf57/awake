#!/bin/bash
set -eu

RULES=/etc/sudoers.d/awake-pmset

if [[ "$EUID" -ne 0 || -z "${SUDO_USER:-}" ]]; then
    printf 'Run this installer with sudo so SUDO_USER identifies the Awake user.\n' >&2
    exit 1
fi

case "${1:-}" in
    --uninstall)
        rm -f "$RULES"
        printf 'Removed %s\n' "$RULES"
        exit 0
        ;;
    '') ;;
    *)
        printf 'Usage: sudo %s [--uninstall]\n' "$0" >&2
        exit 64
        ;;
esac

TMP=$(mktemp -t awake-pmset.XXXXXX)
trap 'rm -f "$TMP"' EXIT
cat > "$TMP" <<EOF
# Awake closed-display mode; installed for $SUDO_USER.
$SUDO_USER ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
EOF
visudo -cf "$TMP"
install -o root -g wheel -m 0440 "$TMP" "$RULES"
printf 'Installed %s for %s\n' "$RULES" "$SUDO_USER"
