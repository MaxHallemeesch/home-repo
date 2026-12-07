# home-repo

Max's home repo: the place to start agent sessions that work on his maintained projects.
Skills live here (`.claude/skills/` and the plugins in `.claude/settings.json`); the code lives
in each project's own repo, listed below.

## Works on any machine

This repo must work for anyone who clones it, on any device, not only on Max's laptop.

- No absolute paths (`/Users/...`) or machine-specific config in committed files. Machine-only
  overrides go in `.claude/settings.local.json` (gitignored).
- Plugins and marketplaces come from public or GitHub sources, never a local directory.
- Anything a fresh clone needs (installs, setup steps) is written down in the README "Setup" section.

## Plugins

Enabled at project scope in `.claude/settings.json`:

- `mattpocock-skills` (claude-plugins-official): engineering process skills.
- `frontend-design` (claude-plugins-official, Anthropic): aesthetic direction for new UI, avoids the generic AI look.
- `vercel-web-design-guidelines` (home-repo marketplace): reviews UI code against Vercel's Web Interface Guidelines.
- `vercel-react-best-practices` (home-repo marketplace): React / Next.js performance rules. Applies to personal-finance only.

`.claude-plugin/marketplace.json` makes this repo its own marketplace. It wraps skills from
`vercel-labs/agent-skills` (which has no plugin manifest), pinned to an upstream commit (`sha`).
Settings load it from GitHub (`MaxHallemeesch/home-repo`), so marketplace changes take effect once pushed.
To update Vercel's skills: bump the `sha`, push, run `claude plugin marketplace update home-repo`.
Why these sources: `brainstorm/frontend-skills-sources.md` in Max's own-projects folder.

## Other Repos

- learn-geo (geography trainer, Vite app, macified for Raycast): ../learn-geo. Clone from git@github.com:MaxHallemeesch/learn-geo.git if missing.
- personal-finance (portfolio tracking, backend + frontend): ../personal-finance. Clone from git@github.com:MaxHallemeesch/personal-finance.git if missing.

## Working in another repo

- Read that repo's own CLAUDE.md / AGENTS.md / README before changing it. Its rules win over this file.
- Run git there with `git -C <repo>`. Never commit a project's changes into home-repo.
- Max may have a dev server running from a project folder: never restart or reuse it, and don't edit or
  switch branches in that folder. Work in a worktree next to it (`git worktree add ../<repo>-<branch> -b <branch>`)
  and start your own server on a free port.
