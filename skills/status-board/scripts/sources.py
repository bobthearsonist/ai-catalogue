"""Read ticket and pull request states from Azure DevOps and GitHub. Read-only."""
import base64
import json
import os
import shutil
import subprocess
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

# The fixed application id of Azure DevOps in Microsoft Entra ID, the same for every tenant.
ADO_RESOURCE = "499b84ac-1321-427f-aa17-267ca6975798"
STATES = {
    "new": "todo", "to do": "todo", "proposed": "todo", "approved": "todo", "open": "todo",
    "active": "active", "in progress": "active", "doing": "active", "committed": "active",
    "resolved": "review", "in review": "review",
    "closed": "done", "done": "done", "completed": "done",
    "removed": "dropped", "cut": "dropped", "blocked": "blocked",
}
# Azure DevOps files every state, custom ones included, under one of these.
CATEGORIES = {"Proposed": "todo", "InProgress": "active", "Resolved": "review", "Completed": "done",
              "Removed": "dropped"}
HINTS = {401: "sign-in refused; run az login or renew AZURE_DEVOPS_EXT_PAT",
         403: "sign-in refused; run az login or renew AZURE_DEVOPS_EXT_PAT",
         404: "not found, or you can't read it"}


def run(*cmd):
    exe = shutil.which(cmd[0])
    if not exe:
        raise RuntimeError(f"{cmd[0]} isn't installed")
    done = subprocess.run([exe, *cmd[1:]], capture_output=True, text=True, encoding="utf-8", timeout=60)
    if done.returncode:
        raise RuntimeError((done.stderr.strip().splitlines() or ["failed"])[-1][:200])
    return done.stdout


def ado_auth():
    pat = os.environ.get("AZURE_DEVOPS_EXT_PAT")
    if pat:
        return "Basic " + base64.b64encode(f":{pat}".encode()).decode()
    token = run("az", "account", "get-access-token", "--resource", ADO_RESOURCE,
                "--query", "accessToken", "-o", "tsv").split()
    if len(token) != 1:  # never repeat the output: part of it may be the token
        raise RuntimeError("az didn't return a usable token; run az login")
    return "Bearer " + token[0]


def ado_client(cfg):
    """A function that GETs JSON, plus the organization and project addresses."""
    org, project = cfg.get("org", "").rstrip("/"), cfg.get("project", "")
    host = urllib.parse.urlsplit(org).hostname or ""
    # A board is a shared file, so it must not be able to send the user's token somewhere else.
    if not project or not org.startswith("https://") or not (
            host == "dev.azure.com" or host.endswith(".visualstudio.com")):
        raise RuntimeError("sources.ado needs project, and org as https://dev.azure.com/NAME "
                           "or https://NAME.visualstudio.com")
    auth = ado_auth()

    def get(url):
        req = urllib.request.Request(url, headers={"Authorization": auth, "Accept": "application/json"})
        with urllib.request.urlopen(req, timeout=30) as resp:
            body = resp.read()
        try:
            return json.loads(body)
        except ValueError:
            raise RuntimeError("Azure DevOps answered with a sign-in page; run az login")

    return get, org, f"{org}/{urllib.parse.quote(project)}"


def read_ado(refs, cfg):
    get, org, base = ado_client(cfg)
    states = {**STATES, **{k.lower(): v for k, v in cfg.get("states", {}).items()}}
    categories = {}

    def meaning(kind, state):
        """What a state means, and whether that is only the tracker's own broad category."""
        if state.lower() in states:
            return states[state.lower()], False
        if kind not in categories:
            try:
                found = get(f"{base}/_apis/wit/workitemtypes/{urllib.parse.quote(kind)}/states?api-version=7.1")
            except (urllib.error.URLError, RuntimeError, TimeoutError):
                found = {"value": []}  # this state stays unknown; the other tickets are still readable
            categories[kind] = {s["name"]: CATEGORIES.get(s["category"]) for s in found["value"]}
        category = categories[kind].get(state)
        return category or "unknown", bool(category)

    def work_items(chunk):
        ids = ",".join(r.split("/")[1] for r in chunk)
        fields = "System.State,System.Title,System.WorkItemType"
        rows = get(f"{org}/_apis/wit/workitems?ids={ids}&fields={fields}&errorPolicy=omit&api-version=7.1")["value"]
        found = {str(r["id"]): r["fields"] for r in rows if r}
        out = {}
        for ref in chunk:
            num = ref.split("/")[1]
            if num not in found:
                out[ref] = {"error": "not found, or you can't read it"}
                continue
            f = found[num]
            state = f["System.State"]
            status, guessed = meaning(f["System.WorkItemType"], state)
            out[ref] = {"kind": f["System.WorkItemType"].lower(), "state": state, "title": f["System.Title"],
                        "status": status, "url": f"{base}/_workitems/edit/{num}"}
            if guessed:
                out[ref]["guessed"] = True
        return out

    def pull_request(ref):
        num = ref.split("/")[1]
        pr = get(f"{org}/_apis/git/pullrequests/{num}?api-version=7.1")
        votes = [r.get("vote", 0) for r in pr.get("reviewers", [])]
        if pr["status"] == "completed":
            state, status = "Merged", "done"
        elif pr["status"] == "abandoned":
            state, status = "Abandoned", "dropped"
        elif pr.get("isDraft"):
            state, status = "Draft", "active"
        elif min(votes, default=0) < 0:
            state, status = "Changes requested", "active"
        else:
            state, status = ("Approved" if max(votes, default=0) >= 5 else "In review, no votes"), "review"
        repo = urllib.parse.quote(pr["repository"]["name"])
        return {ref: {"kind": "pr", "state": state, "title": pr["title"], "status": status,
                      "opened": pr["creationDate"][:10],
                      "url": f"{base}/_git/{repo}/pullrequest/{num}"}}

    wis = [r for r in refs if r.startswith("ado:wi/")]
    jobs = [(work_items, wis[n:n + 200]) for n in range(0, len(wis), 200)]
    jobs += [(pull_request, r) for r in refs if r.startswith("ado:pr/")]
    return gather(jobs)


def read_github(refs, _cfg):
    def one(ref):
        repo, num = ref[3:].split("#")
        issue = json.loads(run("gh", "api", f"repos/{repo}/issues/{num}"))
        fact = {"title": issue["title"], "url": issue["html_url"]}
        if "pull_request" not in issue:
            state = "Closed" if issue["state"] == "closed" else "Open"
            unwanted = issue.get("state_reason") in ("not_planned", "duplicate")
            status = "todo" if state == "Open" else "dropped" if unwanted else "done"
            return {ref: {**fact, "kind": "issue", "state": state, "status": status}}
        if issue["pull_request"].get("merged_at"):
            state, status = "Merged", "done"
        elif issue["state"] == "closed":
            state, status = "Closed unmerged", "dropped"
        elif issue.get("draft"):
            state, status = "Draft", "active"
        else:
            state, status = "In review", "review"
        return {ref: {**fact, "kind": "pr", "state": state, "status": status, "opened": issue["created_at"][:10]}}

    return gather([(one, r) for r in refs])


def gather(jobs):
    """Run every read; one that fails becomes an error for its own refs only."""
    def attempt(job):
        fn, arg = job
        try:
            return fn(arg)
        except urllib.error.HTTPError as e:
            error = HINTS.get(e.code, f"HTTP {e.code}")
        except Exception as e:  # noqa: BLE001 - any failed read must surface on the card, not stop the others
            error = str(e) or type(e).__name__
        return {r: {"error": error} for r in (arg if isinstance(arg, list) else [arg])}

    out = {}
    with ThreadPoolExecutor(8) as pool:
        for part in pool.map(attempt, jobs):
            out.update(part)
    return out


def belonging(links, sources):
    """Child tickets and linked pull requests of the effort's own Azure DevOps tickets, one level down."""
    ids = [x.split("/")[1] for x in links if x.startswith("ado:wi/")]
    if not ids:
        return []
    get, org, _base = ado_client(sources.get("ado", {}))
    found = set()
    for item in get(f"{org}/_apis/wit/workitems?ids={','.join(ids)}&$expand=relations&errorPolicy=omit"
                    "&api-version=7.1")["value"]:
        for link in (item or {}).get("relations") or []:
            last = urllib.parse.unquote(link["url"]).split("/")[-1]
            if link["rel"] == "System.LinkTypes.Hierarchy-Forward":
                found.add("ado:wi/" + last)
            elif link["url"].startswith("vstfs:///Git/PullRequestId/"):
                found.add("ado:pr/" + last)
    return sorted(found)


def read_all(refs, sources):
    out = {}
    for prefix, reader in (("ado:", read_ado), ("gh:", read_github)):
        mine = [r for r in refs if r.startswith(prefix)]
        if not mine:
            continue
        try:
            out.update(reader(mine, sources.get(prefix[:-1], {})))
        except Exception as e:  # noqa: BLE001 - sign-in or config failure: every ref of this source is unread
            out.update({r: {"error": str(e)} for r in mine})
    return out
