"""Write one commit status on the source repository for each check of this run, and `<prefix>/pipeline` for the whole of it: pending with `start`, the results with `end`."""

from __future__ import annotations

import json
import os
import sys
import time
import urllib.error
import urllib.request
from typing import Any

API = "https://api.github.com/repos"
REPOSITORY = os.environ.get("REPOSITORY") or "action-platform"
SOURCE = f"{API}/actionplatform/{REPOSITORY}"
PREFIX = os.environ.get("PREFIX") or "jenkins"
PIPELINE = f"{PREFIX}/pipeline"
RULES = ["conventional-commit", "gitflow"]
CHECKS = [
    "trivy",
    "plugin-lock",
    "setup",
    "code-quality",
    "types",
    "smoke",
    "deploy",
    "api-types",
    "web",
    "encoding",
    "api",
]
STEP = 10
WAIT = 2 * 60
ATTEMPTS = 4


def call(url: str, token: str, body: dict[str, Any] | None = None) -> Any:
    request = urllib.request.Request(
        url,
        data=None if body is None else json.dumps(body).encode(),
        headers={
            "Authorization": f"Bearer {token}",
            "Accept": "application/vnd.github+json",
        },
    )

    for attempt in range(1, ATTEMPTS + 1):
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                return json.load(response)
        except urllib.error.HTTPError as e:
            if e.code < 500 or attempt == ATTEMPTS:
                raise
        except OSError:
            if attempt == ATTEMPTS:
                raise

        time.sleep(attempt * 2)


def run_url() -> str:
    return f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}"


def context(check: str) -> str:
    return check if check in RULES else f"{PREFIX}/{check}"


def post(name: str, state: str, description: str, url: str = "") -> None:
    call(
        f"{SOURCE}/statuses/{os.environ['COMMIT']}",
        os.environ["STATUS_TOKEN"],
        {
            "context": name,
            "state": state,
            "description": description[:140],
            "target_url": url or run_url(),
        },
    )
    print(f"{name}: {state}", flush=True)


def finished(checks: list[str]) -> dict[str, dict[str, Any]]:
    """The jobs of this run that ended, by check."""
    jobs = call(
        f"{API}/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}/jobs?per_page=100",
        os.environ["GH_TOKEN"],
    )["jobs"]

    return {j["name"]: j for j in jobs if j["name"] in checks and j["conclusion"]}


def follow(checks: list[str]) -> list[str]:
    """Post the result of each job, which the host may list a moment after it ended; the checks that did not pass."""
    waiting = list(checks)
    failed = []
    deadline = time.monotonic() + WAIT

    while waiting and time.monotonic() < deadline:
        for check, job in finished(waiting).items():
            passed = job["conclusion"] == "success"
            post(
                context(check),
                "success" if passed else "failure",
                "passed" if passed else "failed",
                job["html_url"],
            )
            waiting.remove(check)

            if not passed:
                failed.append(check)

        if waiting:
            time.sleep(STEP)

    for check in waiting:
        post(context(check), "error", "no result in time")

    return failed + waiting


def known(selected: list[str]) -> list[str]:
    """The checks to report: those of action-platform, the skipped ones too, or the selected ones of another repository."""
    if REPOSITORY != "action-platform":
        return selected

    return [*(RULES if os.environ["PULL"] else []), *CHECKS]


def start() -> None:
    post(PIPELINE, "pending", "running")

    for check in json.loads(os.environ["SELECTED"]):
        post(context(check), "pending", "running")


def end() -> None:
    if os.environ["PLAN"] != "success":
        post(PIPELINE, "error", "the checks could not start")

        return

    selected = json.loads(os.environ["SELECTED"])

    for check in known(selected):
        if check not in selected:
            post(context(check), "success", "skipped: not affected")

    failed = follow(selected)
    names = ", ".join(context(check) for check in failed)
    post(
        PIPELINE,
        "failure" if failed else "success",
        f"failed: {names}" if failed else "passed",
    )


def stopped() -> None:
    post(PIPELINE, "error", "the results could not be written")


def main() -> None:
    {"start": start, "end": end, "stopped": stopped}[sys.argv[1]]()


if __name__ == "__main__":
    main()
