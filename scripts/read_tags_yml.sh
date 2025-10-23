#!/bin/bash
# Read a version from tags.yml.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TAGS_FILE="${PROJECT_ROOT}/tags.yml"

read_tag() {
    local key="$1"

    if [ ! -f "$TAGS_FILE" ]; then
        echo "Error: $TAGS_FILE not found" >&2
        return 1
    fi

    if [[ "$key" == *"."* ]]; then
        local parent="${key%%.*}"
        local child="${key#*.}"
        
        awk -v parent="$parent:" -v child="$child:" '
            $0 ~ "^" parent {in_section=1; next}
            in_section && /^[^ ]/ {exit}
            in_section && $0 ~ "^  " child {
                sub(/.*: */, "");
                print;
                exit
            }
        ' "$TAGS_FILE"
    else
        grep "^${key}:" "$TAGS_FILE" | awk '{print $2}'
    fi
}
