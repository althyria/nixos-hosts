"""Look for published security holes in the versions our hosts run.

Asks Prometheus what runs where, compares that with each project's advisories on GitHub, and
prints what it finds as metrics. Projects describe versions in their own ways, so when in doubt it
reports a hole rather than hiding it.
"""

import json
import re
import sys
from itertools import groupby
from urllib.parse import urlencode
from urllib.request import Request, urlopen

SEVERITIES = ["unknown", "low", "medium", "high", "critical"]
# We looked into these: they're about old or unreleased versions, but don't say so clearly.
IGNORED = {
    "GHSA-2x6g-h2hg-rq84",  # Grafana 8 and 9
    "GHSA-4724-7jwc-3fpw",  # Grafana 8 and 9
    "GHSA-8wjh-59cw-9xh4",  # Grafana, from January 2022
    "GHSA-8xmm-x63g-f6xv",  # Grafana, from January 2023
    "GHSA-8244-8vpr-vp9c",  # Immich's test builds before June 2026
}

NUMBER = r"\d+(?:\.\d+)+"


def fetch(url):
    request = Request(url, headers={"User-Agent": "advisories"})
    with urlopen(request, timeout=20) as response:
        return json.load(response)


def parse(version):
    """Turn 9.3 and v9.3.0 into the same tuple, so they can be compared."""
    numbers = [int(number) for number in re.search(NUMBER, version)[0].split(".")]
    return tuple(numbers + [0] * (4 - len(numbers)))


def versions_in(text, prefix=""):
    return [parse(match) for match in re.findall(prefix + r"\s*v?" + NUMBER, text or "")]


def is_affected(version, vulnerability):
    affected = vulnerability["vulnerable_version_range"]
    patched = versions_in(vulnerability["patched_versions"])

    since = versions_in(affected, ">=?")
    if since and version < min(since):
        return False

    # Older branches get fixes of their own, such as 7.2.7 next to 9.3.0.
    if patched:
        same_branch = [fix for fix in patched if fix[:2] == version[:2]]
        return version < min(same_branch or [max(patched)])

    until = versions_in(affected, "<=?")
    return not until or version <= max(until)


def next_fix(version, vulnerabilities):
    """The first version that fixes all of them, or none if one has no fix yet."""
    fixes = [
        min((fix for fix in versions_in(v["patched_versions"]) if fix > version), default=None)
        for v in vulnerabilities
    ]
    return None if None in fixes else max(fixes)


def show(version):
    return ".".join(map(str, version[:3] if version[3] == 0 else version))


def find_holes(version, advisories):
    """Pair each advisory that matters to us with the parts of it that do."""
    pairs = [
        (advisory, [v for v in advisory["vulnerabilities"] if is_affected(version, v)])
        for advisory in advisories
        if advisory["ghsa_id"] not in IGNORED
    ]
    return [(advisory, matches) for advisory, matches in pairs if matches]


def severity_of(advisory):
    severity = advisory["severity"]
    return severity if severity in SEVERITIES else "unknown"


def to_metric(service, holes):
    version = parse(service["version"])
    fix = next_fix(version, [v for _, matches in holes for v in matches])
    labels = {
        "host": service["instance"],
        "service": service["service"],
        "version": service["version"],
        "severity": max((severity_of(advisory) for advisory, _ in holes), key=SEVERITIES.index),
        "fix": f"fixed in {show(fix)}" if fix else "no fix yet",
    }
    text = ",".join(f"{name}={json.dumps(value)}" for name, value in labels.items())
    return f"service_security_holes{{{text}}} {len(holes)}"


def main(prometheus):
    query = urlencode({"query": "last_over_time(service_version_info[1d])"})
    result = fetch(f"{prometheus}/api/v1/query?{query}")["data"]["result"]
    if not result:
        sys.exit("no host tells us its versions")

    by_repository = lambda service: service["repository"]  # noqa: E731
    services = sorted((series["metric"] for series in result), key=by_repository)

    for repository, group in groupby(services, by_repository):
        advisories = fetch(
            f"https://api.github.com/repos/{repository}/security-advisories?per_page=100"
        )
        for service in group:
            holes = find_holes(parse(service["version"]), advisories)
            for advisory, _ in holes:
                print(service["service"], advisory["html_url"], file=sys.stderr)
            if holes:
                print(to_metric(service, holes))


if __name__ == "__main__":
    main(sys.argv[1])
