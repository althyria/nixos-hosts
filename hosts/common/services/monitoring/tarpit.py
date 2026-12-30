"""Tell Discord once a day how many bots our SSH tarpit caught.

It only sends totals and countries, never addresses.
"""

import json
import sys
from urllib.parse import urlencode
from urllib.request import Request, urlopen

# The tarpit forgets a bot a day after its last visit. Our own network has no country.
BOTS = 'endlessh_client_open_count{country!="Unknown"}'
COUNTRIES = f"topk(3, count by (country) ({BOTS}))"
WASTED = "sum(increase(endlessh_trapped_time_seconds_total[24h]))"
LONGEST = f"max(endlessh_client_trapped_time_seconds and on (ip) {BOTS})"


def request(url, body=None):
    headers = {"User-Agent": "tarpit", "Content-Type": "application/json"}
    data = json.dumps(body).encode() if body else None
    with urlopen(Request(url, data, headers), timeout=20) as response:
        return response.read()


def ask(prometheus, query):
    """The labels and value of each result, highest first."""
    answer = json.loads(request(f"{prometheus}/api/v1/query?{urlencode({'query': query})}"))
    results = [(r["metric"], float(r["value"][1])) for r in answer["data"]["result"]]
    return sorted(results, key=lambda result: -result[1])


def number(results):
    return results[0][1] if results else 0


def plural(count, word):
    return f"{count} {word}" if count == 1 else f"{count} {word}s"


def duration(seconds):
    """The two largest units, such as 2 days and 6 hours."""
    minutes = round(seconds / 60)
    units = [(minutes // 1440, "day"), (minutes // 60 % 24, "hour"), (minutes % 60, "minute")]
    parts = [plural(count, word) for count, word in units if count]
    return " and ".join(parts[:2]) or "less than a minute"


def summary(bots, wasted, longest, countries):
    places = ", ".join(f"{labels['country']} ({count:.0f})" for labels, count in countries)
    return "\n".join([
        f"**{plural(bots, 'bot')}** wasted **{duration(wasted)}**",
        f"Most came from: {places}",
        f"The most patient one stayed {duration(longest)}",
    ])


def main(prometheus, webhook_file):
    bots = int(number(ask(prometheus, f"count({BOTS})")))
    if bots == 0:
        return

    text = summary(
        bots,
        number(ask(prometheus, WASTED)),
        number(ask(prometheus, LONGEST)),
        ask(prometheus, COUNTRIES),
    )
    embed = {"title": "🍯 Tarpit, last 24 hours", "description": text}
    with open(webhook_file) as file:
        request(file.read().strip(), {"username": "route5", "embeds": [embed]})


if __name__ == "__main__":
    main(*sys.argv[1:])
