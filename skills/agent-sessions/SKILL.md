---
name: agent-sessions
description: >-
  Route work to other agent sessions. Use before calling ListAgents or
  SendMessage, and when the user wants something passed to a session by name,
  work started in its own session, this conversation forked, work handed over,
  a subagent rather than a session, or a squad, team, agent fleet or
  orchestrator.
---

# Agent Sessions

| The user says | Do | Never |
|---|---|---|
| tell, ask, send to *X session* | Message that session | start a session or subagent |
| separate, new or another session | Start an independent top-level session with a brief | a subagent or the `fork` agent type |
| fork this conversation | Fork: a new session id holding a copy of this conversation | a subagent |
| subagent, delegate | Subagent: a child that reports back here | a new session |
| hand off | Message a session, or start one, with the work and its context; then stop on it | |

Sessions share files, services and permissions; name the worktree or branch
when isolation matters.

## Groups of agents

| Term | Means |
|---|---|
| Orchestrator | The session the user talks to. It watches and steers groups of sessions and agents, whatever their method, and does none of the work itself. It keeps their status boards (`status-board` skill). Orchestrators can stack: each keeps the board for its level, and the one above reads it. |
| Squad | A separate session whose lead runs its own subagents or team and reports to whoever gave it the work. Start it as a new session and say both in its brief. |
| Team | Agents under one lead that message each other directly. Claude Code: agent teams (experimental, one per session, teammates cannot start teams). Copilot CLI and OpenCode document no equivalent; there the lead passes findings between its workers. |
| Agent fleet | Parallel subagents working from a shared to-do list, each reporting only to whoever started it. Not a team. Copilot CLI: `/fleet`. Claude Code and OpenCode: launch parallel subagents. A fleet of services or an Aspire stack is a different meaning, outside this skill. |

## Message a session

1. List sessions (Claude Code: `ListAgents`). One match: send to that exact
   name. Several: ask which, naming each. None: say so. Never guess.
2. Send (Claude Code: `SendMessage`). The recipient cannot see this
   conversation:
   - Open with `From <this session's name, or its task>:`.
   - Name things by identifier (PR, branch, path, values), never "as
     discussed".
   - End with the ask and whether to reply.
3. Without session messaging, give the user the target and the exact text.

## Start or fork a session

Only when asked. Brief a peer that knows nothing: goal, findings, files,
isolation, done condition.

- New: `claude --bg --name <name> "<brief>"` from the directory it should
  own; check with `claude agents`.
- Fork: `claude --resume <session-id> --fork-session`, or
  `claude --continue --fork-session`.
- A client that cannot start sessions: give the user the command.

Report the session's name and id.
