# home-repo

Home for Max's agent sessions on his maintained projects: shared skills plus pointers to each project repo.
Start Claude Code here (`cd home-repo && claude`); see CLAUDE.md for the repos it points to.

## Setup on a new machine

1. Clone next to the project repos, `cd home-repo && claude`, and accept the trust prompt (this registers the plugin marketplaces).
2. Install the plugins once per clone, then restart Claude:

   ```bash
   claude plugin install mattpocock-skills@claude-plugins-official --scope project
   claude plugin install frontend-design@claude-plugins-official --scope project
   claude plugin install vercel-web-design-guidelines@home-repo --scope project
   claude plugin install vercel-react-best-practices@home-repo --scope project
   ```
