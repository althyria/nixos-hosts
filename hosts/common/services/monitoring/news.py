"""Post the security stories people find most interesting to Discord.

Hacker News readers do the picking: a story needs many votes, and a title that's about security.
"""

import json
import os
import re
import sys
import time
from urllib.parse import urlencode
from urllib.request import Request, urlopen

SEARCHES = ["CVE", "vulnerability", "exploit", "backdoor", "zero-day", "RCE", "privilege escalation"]
ABOUT_SECURITY = re.compile(
    r"\bCVE-\d|\bCVEs\b|\bRCE\b|zero.days?\b|vulnerabilit|exploit|backdoor|privilege escalation"
    r"|remote code execution|(auth|authentication) bypass",
    re.IGNORECASE,
)
MIN_POINTS = 250
MAX_STORIES = 3
DAYS = 3  # Stories need time to collect votes


def request(url, body=None):
    headers = {"User-Agent": "security-news", "Content-Type": "application/json"}
    data = json.dumps(body).encode() if body else None
    with urlopen(Request(url, data, headers), timeout=20) as response:
        return response.read()


def search(words):
    since = int(time.time()) - DAYS * 86400
    query = urlencode({
        "query": words,
        "tags": "story",
        "restrictSearchableAttributes": "title",
        "typoTolerance": "false",
        "numericFilters": f"points>={MIN_POINTS},created_at_i>{since}",
    })
    return json.loads(request(f"https://hn.algolia.com/api/v1/search?{query}"))["hits"]


def pick(stories, posted):
    """The most popular stories we haven't posted yet, each of them once."""
    found = {
        story["objectID"]: story
        for story in stories
        if story["objectID"] not in posted and ABOUT_SECURITY.search(story["title"])
    }
    return sorted(found.values(), key=lambda story: -story["points"])[:MAX_STORIES]


def to_embed(story):
    comments = f"https://news.ycombinator.com/item?id={story['objectID']}"
    return {
        "title": story["title"][:250],
        "url": story.get("url") or comments,
        "description": f"{story['points']} points, [what people say about it]({comments})",
    }


def main(webhook_file, posted_file):
    posted = open(posted_file).read().split() if os.path.exists(posted_file) else []
    stories = pick([story for words in SEARCHES for story in search(words)], posted)
    if not stories:
        return

    message = {
        "username": "security news",
        "embeds": [to_embed(story) for story in stories],
        "allowed_mentions": {"parse": []},  # A title can't ping anyone
    }
    request(open(webhook_file).read().strip(), message)

    with open(posted_file, "a") as file:
        file.writelines(f"{story['objectID']}\n" for story in stories)


if __name__ == "__main__":
    main(*sys.argv[1:])
