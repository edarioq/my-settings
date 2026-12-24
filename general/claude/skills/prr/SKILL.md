---
name: prr
description: Review a GitHub pull request from its link and list numbered findings in chat, posting nothing. Run only when the user types /prr <PR link>.
argument-hint: <PR link> [low|medium|high|xhigh|max]
disable-model-invocation: true
---

# /prr: review a pull request

Arguments: `$ARGUMENTS`. The first is the PR link or number; an optional second is the review effort. The user writes nothing else, so do not ask what to focus on.

## Steps

1. Read the owner, repo and number from the link. If the working directory is not a clone of that repo, say so and stop.
2. Gather context with `gh`:
   - the PR description, base branch and head SHA (`gh pr view <n> --json title,body,baseRefName,headRefName,headRefOid`);
   - every existing review thread, including the author's replies (`gh api repos/<o>/<r>/pulls/<n>/comments --paginate`);
   - for a stacked PR, the open PRs whose base is this PR's branch, and their descriptions.
3. Run the review by invoking the `code-review` skill with the PR number and the effort, if one was given. Wait for its result. Then review the PR's tests yourself, because that skill looks mainly for bugs in the code. For each behavior the PR adds or changes, find the test that covers it and ask which mistake in the code would still let it pass, such as a swapped status, a missing condition or an off-by-one limit. Look for expected values that are equal, so a mix-up does not show, and for results the test never checks. Each gap is a finding.
4. Check every finding against the code at the head SHA (`git show <sha>:<path>`). Leave a finding out when:
   - the author already answered it in a thread;
   - a later PR in the stack fixes it;
   - the PR description accepts it as a risk, for a reason that holds;
   - the code shows it is wrong or would not matter (for example, an event left out on purpose). "The code is correct today" is not a reason to leave out a weak or missing test.

   For every finding that stays, work out where it comes from by checking the base branch, not from memory:
   - **This PR**: the base branch does not have the problem.
   - **Pre-existing**: the base branch has the same problem. Code the PR only moved or renamed counts here, even though it shows in the diff.
   - **Made worse**: the base branch has the problem, and the PR makes it worse, or copies it or makes it reachable in another place.

   Compare with `git diff origin/<base>...<sha>` and `git show origin/<base>:<path>`. When the finding is about what the code does at run time and reading does not settle it, reproduce it on the base branch in a throwaway worktree and remove the worktree after. If it still cannot be settled, use **Unclear** and say why in the finding.
5. Reply in chat, following `~/.claude/CLAUDE.md`:
   - One sentence: whether the PR is ready and why.
   - The findings, numbered 1 to N across three groups: **Must fix**, **Should fix**, **Minor**. Each gets a bold short title, `file:line`, and one or two short sentences: what goes wrong, then the fix. Use a small good/bad code pair where it helps. A weak or missing test goes under **Should fix**, or **Must fix** when it covers money, tokens, access or data loss. Name the mistake the tests would miss and show the assertion that catches it.
   - **Left out**: one line per dropped finding with the reason.
   - What was not run (tests, `arch:check`, and so on).
   - **Keep or drop**: after the full review, a table with one row per numbered finding (`#`, `Keep?`, `From`, `Why`), keeps first. `From` is `This PR`, `Pre-existing`, `Made worse` or `Unclear`, from step 4. Where a finding comes from does not decide `Keep?`. The table adds to the review and never replaces it. Keep every finding about correctness, stale docs, or a weak or missing test. Drop one that can never cause an error or a wrong result, such as a label, a test name or duplicated code. Give the reason in one short clause, and when a pre-existing finding is better fixed in its own PR, say so there.
   - Last line: `Post with /pprr <numbers> or fix with /fprr <numbers>.`

   Write the whole reply in the chat yourself: the full review first, then the table. Do not shorten the review into the table.

Post nothing to GitHub. The numbers are what `/pprr` and `/fprr` refer to, so do not renumber later in the conversation.
