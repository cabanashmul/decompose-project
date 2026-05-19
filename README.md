# decompose-project

Two Claude Code skills for bootstrapping multi-repo projects as constellations
of small, single-purpose services linked via Nix flake inputs.

| Skill | Trigger | Role |
|-------|---------|------|
| [`decompose-project`](./skills/decompose-project/SKILL.md) | `/decompose-project <name> <description>` | Orchestrator. From nothing → meta repo + N children. |
| [`create-service`](./skills/create-service/SKILL.md)       | `/create-service <name> <description>`     | Primitive. Adds one child to an existing meta. Used standalone or composed by `decompose-project`. |

## Philosophy

- **Multi-repo, not monorepo.** Children are linked via `git+ssh` flake inputs.
- **Meta = composition + deployment.** Pure Nix + bash glue; nearly no
  application code.
- **Hyper-modular within each repo.** Many small files over few big files —
  the directory tree becomes the index.
- **`flake.lock` is the release.** Child `main` is workspace; the meta's
  `flake.lock` is the source of truth for "what's stable."
- **README is the navigation register.** Every repo links to its siblings.

## Install

Drop the skill folders into `~/.claude/skills/`:

```bash
git clone https://github.com/cabanashmul/decompose-project ~/.cache/decompose-project
cp -r ~/.cache/decompose-project/skills/* ~/.claude/skills/
```

Or as a Nix flake input (home-manager):

```nix
inputs.decompose-project.url = "github:cabanashmul/decompose-project";

# in a home-manager module:
home.file.".claude/skills/decompose-project/SKILL.md".source =
  "${inputs.decompose-project}/skills/decompose-project/SKILL.md";
home.file.".claude/skills/create-service/SKILL.md".source =
  "${inputs.decompose-project}/skills/create-service/SKILL.md";
```

Cabanashmul users: enable `cabanashmul.decompose-project` in your profile.

## License

MIT.
