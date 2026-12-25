#!/usr/bin/env python3
"""Report whether a web application is UP or DOWN from its HTTP status code."""
import argparse
import ssl
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime


def check(url, timeout, context):
    try:
        with urllib.request.urlopen(url, timeout=timeout, context=context) as response:
            code = response.status
    except urllib.error.HTTPError as error:  # server answered with 4xx or 5xx
        code = error.code
    except Exception as error:  # refused, timeout, DNS or TLS failure
        return False, str(error)
    return 200 <= code < 400, f"HTTP {code}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    parser.add_argument("--timeout", type=float, default=5)
    parser.add_argument("--interval", type=float, default=0, help="repeat every N seconds")
    parser.add_argument("--cafile", help="trust this certificate (for self-signed TLS)")
    parser.add_argument("--log", default="app_health.log")
    args = parser.parse_args()

    context = ssl.create_default_context(cafile=args.cafile)
    while True:
        up, detail = check(args.url, args.timeout, context)
        line = f"{datetime.now():%F %T} {'UP' if up else 'DOWN'} {args.url} ({detail})"
        print(line, flush=True)
        with open(args.log, "a") as log_file:
            log_file.write(line + "\n")
        if not args.interval:
            sys.exit(0 if up else 1)
        time.sleep(args.interval)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass
