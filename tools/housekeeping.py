"""What is left lying around: worktrees, branches, stray files and stale issues.

    python tools/housekeeping.py           # a report, changes nothing
    python tools/housekeeping.py --github  # also the remote branches and the open issues

Report only: it never deletes. Each line says what to do with what it found, as
CLAUDE.md's *Housekeeping* section asks:

  - a worktree whose branch is merged into master: `git worktree remove <path>`;
  - a worktree with uncommitted work: commit it (or ask the owner) first;
  - a local branch merged into master and out of every worktree: `git branch -d`;
  - a branch not merged and untouched for STALE_DAYS: tag it `archive/<name>`,
    then delete it (`git tag archive/<b> <b> && git branch -D <b>`);
  - an untracked file at the repository's root or under .claude/worktrees;
  - with --github: a remote branch merged into master, and an issue labelled
    `waiting` with no activity for WAITING_DAYS (close it with a comment that
    invites the player back).

The owner's hand-drawn look (branch `hand-drawn`) is never reported.
"""
import argparse
import datetime
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STALE_DAYS = 14
WAITING_DAYS = 7
NEVER = {"master", "hand-drawn"}


def git(*args, cwd=ROOT, check=True):
    done = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, encoding="utf-8")
    if check and done.returncode != 0:
        return ""
    return done.stdout.strip()


def merged(branch):
    return subprocess.run(["git", "merge-base", "--is-ancestor", branch, "master"], cwd=ROOT,
                          capture_output=True).returncode == 0


def age_days(ref):
    stamp = git("log", "-1", "--format=%ct", ref)
    if not stamp:
        return None
    return (datetime.datetime.now().timestamp() - int(stamp)) / 86400


def worktrees():
    out, path, branch = [], None, None
    for line in git("worktree", "list", "--porcelain").splitlines() + [""]:
        if line.startswith("worktree "):
            path = line[9:]
        elif line.startswith("branch "):
            branch = line[7:].replace("refs/heads/", "")
        elif line == "" and path:
            out.append((path, branch))
            path, branch = None, None
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--github", action="store_true", help="also remote branches and waiting issues")
    args = parser.parse_args()
    todo = []

    live = os.path.normcase(os.path.abspath(ROOT))
    # The branch this runs from is the work in hand, whatever it holds.
    in_worktree = {git("branch", "--show-current")}
    for path, branch in worktrees():
        if os.path.normcase(os.path.abspath(path)) == live:
            continue
        in_worktree.add(branch)
        if branch in NEVER:
            continue
        dirty = git("status", "--porcelain", cwd=path)
        if dirty:
            todo.append("worktree %s (%s) has uncommitted work: commit it or ask the owner" % (path, branch))
        elif branch and merged(branch):
            todo.append("worktree %s: %s is merged, remove it (git worktree remove)" % (path, branch))

    for branch in git("branch", "--format=%(refname:short)").splitlines():
        if branch in NEVER or branch in in_worktree:
            continue
        if merged(branch):
            todo.append("branch %s is merged: git branch -d %s" % (branch, branch))
        else:
            days = age_days(branch)
            if days is not None and days > STALE_DAYS:
                todo.append("branch %s untouched for %d days: tag archive/%s, then delete it" % (branch, days, branch))

    for line in git("status", "--porcelain", "--untracked-files=all").splitlines():
        if line.startswith("?? "):
            name = line[3:]
            if "/" not in name.rstrip("/") or name.startswith(".claude/worktrees/"):
                todo.append("untracked %s: delete it, or commit it where it belongs" % name)

    if args.github:
        git("fetch", "--prune", "--quiet", "origin")
        for ref in git("branch", "-r", "--merged", "origin/master", "--format=%(refname:short)").splitlines():
            name = ref.split("/", 1)[-1]
            if ref in ("origin", "origin/master", "origin/HEAD") or name in NEVER:
                continue
            todo.append("remote branch %s is merged: git push origin --delete %s" % (name, name))
        done = subprocess.run(["gh", "issue", "list", "--state", "open", "--label", "waiting", "--limit", "100",
                               "--json", "number,title,updatedAt"], cwd=ROOT, capture_output=True, text=True,
                              encoding="utf-8")
        if done.returncode == 0:
            now = datetime.datetime.now(datetime.timezone.utc)
            for issue in json.loads(done.stdout or "[]"):
                updated = datetime.datetime.fromisoformat(issue["updatedAt"].replace("Z", "+00:00"))
                days = (now - updated).days
                if days >= WAITING_DAYS:
                    todo.append("issue #%d waiting %d days with no word: close it, inviting the player back (%s)"
                                % (issue["number"], days, issue["title"][:60]))
        else:
            todo.append("gh could not list the issues: %s" % (done.stderr.strip() or "no answer"))

    if not todo:
        print("housekeeping: nothing left lying around")
        return 0
    print("housekeeping: %d thing(s) to tidy" % len(todo))
    for line in todo:
        print("  - " + line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
