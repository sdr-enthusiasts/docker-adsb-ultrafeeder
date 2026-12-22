#!/usr/bin/env bash
# Fill in the feeder name and UUIDs in the sample .env file.
# Only sample values are changed, so it is safe to run again.
#   bash setup-env.sh [path to .env]
set -euo pipefail

env_file="${1:-.env}"
sample_uuid='[Xx]{8}-[Xx]{4}-[Xx]{4}-[Xx]{4}-[Xx]{12}'

if [[ ! -w "$env_file" ]]; then
    echo "Cannot write to $env_file. Run this in the directory that has your .env file." >&2
    exit 1
fi

function new_uuid() {
    if [[ -r /proc/sys/kernel/random/uuid ]]; then
        cat /proc/sys/kernel/random/uuid
    else
        uuidgen | tr '[:upper:]' '[:lower:]'
    fi
}

# set_value NAME VALUE: rewrite the file in place, which keeps its owner and permissions
function set_value() {
    local text
    text="$(sed -E "s/^$1=.*/$1=$2/" "$env_file")"
    printf '%s\n' "$text" > "$env_file"
    echo "$1=$2"
}

for var in MULTIFEEDER_UUID ADSBX_UUID; do
    if grep -qE "^$var=[\"']?($sample_uuid)?[\"']?[[:space:]]*$" "$env_file"; then
        set_value "$var" "$(new_uuid)"
    fi
done

if grep -qE "^FEEDER_NAME=[\"']?(my_feeder_name)?[\"']?[[:space:]]*$" "$env_file"; then
    suggestion="feeder-$(( RANDOM % 9000 + 1000 ))"
    name=""
    if [[ -t 0 ]]; then
        read -r -p "Feeder name, shown publicly by aggregators [$suggestion]: " name
    fi
    name="$(tr -cs 'A-Za-z0-9_-' '_' <<< "$name" | sed -E 's/^_+|_+$//g')"
    if [[ -z "$name" || "$name" == "my_feeder_name" ]]; then name="$suggestion"; fi
    set_value FEEDER_NAME "$name"
fi

echo "Done. Now set the location and the other values in $env_file."
