# home-repo

Max's home repo: the place to start agent sessions that work on his maintained projects.
Skills live here (`.claude/skills/` and the plugins in `.claude/settings.json`); the code lives
in each project's own repo, listed below.

## Other Repos

- learn-geo (geography trainer, Vite app, macified for Raycast): ../learn-geo. Clone from git@github.com:MaxHallemeesch/learn-geo.git if missing.
- personal-finance (portfolio tracking, backend + frontend): ../personal-finance. Clone from git@github.com:MaxHallemeesch/personal-finance.git if missing.

## Working in another repo

- Read that repo's own CLAUDE.md / AGENTS.md / README before changing it. Its rules win over this file.
- Run git there with `git -C <repo>`. Never commit a project's changes into home-repo.
- Max may have a dev server running from a project folder: never restart or reuse it, and don't edit or
  switch branches in that folder. Work in a worktree next to it (`git worktree add ../<repo>-<branch> -b <branch>`)
  and start your own server on a free port.
