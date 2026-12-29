# IP to Hostname

Given a list of IPs, this script looks up the hostname for each one using reverse DNS and saves the results as `IP,hostname` pairs. It's handy for matching hostnames to IPs when writing pentest reports.

## Alternative one-liners: 
```while read ip; do host "$ip" | awk -v ip="$ip" '/domain name pointer/ {print ip "," $5} !/domain name pointer/ {print ip ",Unresolved"}'; done < ip-file.txt > all-ips-hostnames.csv```

```for i in $(cat "$1"); do printf "%s, %s\n" "$i" $(dig +short @"$2" -x "$i");done;```

## Requirements

- Bash
- The `host` command (in the `dnsutils` or `bind9-host` package on Debian/Ubuntu/Kali, `bind-utils` on RHEL/Fedora)
- A text file of IPs, one per line, e.g. `ips.txt`

## Usage

1. Clone this repo.
2. Run the script:

   ```
   bash ip-to-hostname.sh <INPUT_FILE> <OUTPUT_FILE> [DNS_SERVER]
   ```

For example:

```
$ bash ip-to-hostname.sh ips.txt hosts.csv
Done. Results saved to hosts.csv

$ cat hosts.csv
10.0.0.1,dc01.corp.local
10.0.0.2,web.corp.local;www.corp.local
10.0.0.3,LOOKUP_FAILED
10.0.0.4,N/A
```

Internal hostnames need the client's DNS server, which you can add as a third argument:

```
bash ip-to-hostname.sh ips.txt hosts.csv 10.0.0.53
```

## Reading the results

| Result | Meaning |
| --- | --- |
| `dc01.corp.local` | The hostname found for the IP |
| `web.corp.local;www.corp.local` | The IP has more than one hostname |
| `N/A` | DNS confirmed there is no hostname for the IP |
| `LOOKUP_FAILED` | No usable answer, e.g. a timeout or refused query, so worth retrying |

## Tip: run it from anywhere

On Linux or macOS, copy the script into `/usr/local/bin` and make it executable:

```
sudo cp ip-to-hostname.sh /usr/local/bin/ip-to-hostname
sudo chmod 755 /usr/local/bin/ip-to-hostname
```

Then run it from any directory:

```
ip-to-hostname ips.txt hosts.csv
```

## Notes

- Without a DNS server argument, lookups go to your default resolver, which may fail for internals and/or worse, reveal client IPs to a third party.
- The output file is overwritten on each run.
- IPs are looked up one at a time, so large lists can take a while.
