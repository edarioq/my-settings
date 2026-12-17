---
name: c
description: Commit the open changes, push them, open a pull request against the named base branch and answer the review comments that /fprr fixed. Run only when the user types /c <base-branch>, optionally with no-verify to skip git hooks.
argument-hint: <base-branch> [no-verify]
disable-model-invocation: true
---

# /c: commit and open a pull request

Arguments: `$ARGUMENTS`. The first is the base branch the PR targets. An optional second, `no-verify` (also `--no-verify` or `nv`), skips git hooks on commit and push. Typing `/c` is the go-ahead to commit, push and open the PR, so do not ask again.

## Steps

1. Check the starting point. Stop and say why when:
   - there is no base branch argument;
   - the working directory is not a git repo, or `HEAD` is detached;
   - `git fetch origin <base>` fails, which means the base branch does not exist on the remote;
   - there are no changes and the branch has no commits ahead of `origin/<base>`.
2. Pick the branch. When the current branch is the base branch or the repo's default branch (`gh repo view --json defaultBranchRef`), create a new one with `git switch -c <name>`. Name it after the change in short kebab-case, following the naming in `git branch -r` if the repo has one. Otherwise stay on the current branch.
3. Stage the changes. When some files are already staged, commit only those and leave the rest alone. Otherwise stage everything, including new files. Never stage secrets, local env files or build output, and list anything left out.
4. Write the commit message from the staged diff (`git diff --staged`). Match the style of `git log -10`. Follow `~/.claude/CLAUDE.md`: a subject line that says what changed in plain words, then a short body only when the reason is not obvious from the subject.
5. Commit, adding `--no-verify` only when it was passed. When a hook fails without it:
   - if the hook changed files (a formatter), stage them and commit again;
   - if it reports errors in the changed code, fix them, stage the fix and commit again;
   - if it fails for a reason outside the change, stop, show the hook output, and say that `/c <base> no-verify` skips it.

   Never add `--no-verify` on your own, and never amend a commit that is already on the remote.
6. Push with `git push -u origin HEAD`, adding `--no-verify` only when it was passed. Never force push. When the push is rejected, stop and show why.
7. Open the PR. When an open PR already exists for the branch (`gh pr view --json url,baseRefName,state`), do not open another. Give its link, and when its base differs from the named one, ask before changing it. Otherwise:
   - Title: the commit subject for a single commit, or a plain summary of `git log origin/<base>..HEAD` for several.
   - Body: fill in the repo's PR template (`.github/pull_request_template.md` or `.github/PULL_REQUEST_TEMPLATE/`) when there is one. Otherwise say what changed and why in a few short sentences. Name only checks that actually ran. Write it to a file in the scratchpad.
   - Run `gh pr create --base <base> --head <branch> --title "<title>" --body-file <file>`.
8. Answer the reviewers. Skip this step unless this conversation has a `/fprr` reply for this PR with `R` lines. For each **Fixed** `R` line, reply with `Fixed in <short sha>.` plus what changed, in one sentence, following `~/.claude/CLAUDE.md` and mentioning no one with `@`. Post it only when the fix is in the pushed commits. Otherwise skip it and say so.
   - **A thread**, whose link ends in `#discussion_r<id>`: `gh api -X POST repos/<o>/<r>/pulls/<n>/comments/<id>/replies -f body="<text>"`.
   - **A person's review body or conversation comment:** one comment in the PR conversation for all of them, quoting each point before its answer, with `gh pr comment <n> --body-file <file>`.
   - **A bot's review body:** no reply.

   `/fprr` already answered the **Not fixed** lines. Skip a comment already answered from your login (`gh api user --jq .login`), since that is also the user's. Never resolve a thread: CodeRabbit resolves its own once it checks the reply, and people resolve theirs.
9. Reply with the branch, the commit subject, the PR link, any files left out in step 3, whether hooks ran or were skipped, and which `R` comments got a reply.
