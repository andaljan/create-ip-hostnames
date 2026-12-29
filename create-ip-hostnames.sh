#!/bin/bash
# Create a CSV of IP,hostname pairs using reverse DNS (PTR) lookups.
#
# N/A           = DNS confirmed there is no hostname for the IP
# LOOKUP_FAILED = no usable answer (timeout, refused, etc.), so worth retrying

INPUT_FILE="$1"
OUTPUT_FILE="$2"
DNS_SERVER="$3"   # Optional, e.g. the client's internal DNS server

if [[ -z "$INPUT_FILE" || -z "$OUTPUT_FILE" ]]; then
    echo "Usage: $0 <input_file> <output_file> [dns_server]" >&2
    exit 1
fi
if ! command -v host >/dev/null; then
    echo "Error: 'host' is not installed (try the dnsutils or bind-utils package)" >&2
    exit 1
fi
if [[ ! -r "$INPUT_FILE" ]]; then
    echo "Error: cannot read $INPUT_FILE" >&2
    exit 1
fi
if [[ "$INPUT_FILE" -ef "$OUTPUT_FILE" ]]; then
    echo "Error: input and output must be different files" >&2
    exit 1
fi

# The "|| [[ -n $ip ]]" part handles a last line with no trailing newline
while read -r ip || [[ -n "$ip" ]]; do
    ip="${ip%$'\r'}"   # Remove Windows line ending
    ip="${ip%/32}"     # Treat 10.0.0.1/32 as a single IP
    [[ -z "$ip" ]] && continue

    if [[ ! "$ip" =~ ^[0-9a-fA-F:.]+$ ]]; then
        echo "Warning: skipping '$ip' (not a single IP)" >&2
        continue
    fi

    result=$(host -W 2 "$ip" ${DNS_SERVER:+"$DNS_SERVER"} 2>&1)

    # An IP can have several hostnames, so join them with ';'
    hostname=$(awk '/domain name pointer/ {print $5}' <<< "$result" | sed 's/\.$//' | paste -sd ';' -)

    if [[ -z "$hostname" ]]; then
        if [[ "$result" =~ NXDOMAIN|"has no PTR record" ]]; then
            hostname="N/A"
        else
            hostname="LOOKUP_FAILED"
        fi
    fi

    echo "$ip,$hostname"
done < "$INPUT_FILE" > "$OUTPUT_FILE" || exit 1

echo "Done. Results saved to $OUTPUT_FILE"
