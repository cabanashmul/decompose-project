---
name: decompose-project
description: |
  Bootstrap a new multi-repo project as a constellation of small, single-purpose
  services linked via Nix flake inputs. Use when the user invokes
  `/decompose-project [name] [description]`, when they want to start a new
  project from scratch with a multi-repo + dendritic flake structure, or when
  they describe a fuzzy project idea and want help decomposing it into
  services. NOT for adding a service to an existing meta repo — use the
  `create-service` skill for that.
---

# decompose-project

Bootstrap a multi-repo project: a meta repo (composition + deployment) and N
child service repos linked via flake inputs.

Invoked as `/decompose-project <name> <description>` from a clean working
directory.

## Philosophy

- **Multi-repo, not monorepo.** Children are linked via `git+ssh` flake inputs.
- **Meta repo = composition + deployment.** Nearly no application code; pure
  Nix + bash glue.
- **Hyper-modular within each repo.** Many small files over few big files,
  respecting language idioms when they exist (one exported function or tight
  cluster per file when possible).
- **`flake.lock` is the release.** Child `main` is workspace; the meta's
  `flake.lock` is the source of truth for "what's stable."
- **README is the navigation register.** Every repo's README links to its
  siblings. The meta `flake.nix` is the build-time truth; READMEs are the
  navigation truth.

## Workflow

### 1. Discovery dialog — MAX 3 questions before proposing

Ask these in order, then stop. After three, propose a concrete plan and
iterate via yes/no/edit — never ask more blind questions.

1. **What is this project, in one sentence?** Confirm or extend the description
   arg.
2. **What services do you imagine it needs?** Propose your own decomposition
   first, then let the user edit. Examples:
   - Webapp → `<name>-frontend`, `<name>-backend`, `<name>-database`
   - Game → `<name>-engine`, `<name>-graphics`, `<name>-assets`
   - CLI tool → `<name>-core`, `<name>-cli`, `<name>-plugins`
   - Data pipeline → `<name>-ingest`, `<name>-transform`, `<name>-store`
3. **What is the deployment shape?**
   - Plain flakes (each child is a flake output; meta composes via overlays/apps)
   - Dockerized children + `docker compose` in meta
   - NixOS modules (each child exports a module; meta builds a system)
   - Other — let the user specify

### 2. Confirm plan

Present back:

```
Meta repo:   <name>                 (private, github.com/<org>/<name>)
Children:    <name>-<svc1>          (private)
             <name>-<svc2>          (private)
             ...
Deployment:  <chosen shape>
Default branch: dev
```

Wait for "yes" or edits. Then proceed.

### 3. Bootstrap the meta repo

```bash
mkdir <name> && cd <name>
git init -b dev
gh repo create <org>/<name> --private --source=. --remote=origin
```

Write:

- `flake.nix` — flake-parts + import-tree skeleton, one input per child
  (`git+ssh://git@github.com/<org>/<name>-<svc>?ref=dev`). See the
  `nix-flake-parts` skill for the dendritic flake pattern.
- `nix/` — dendritic module directory. One file per aspect of composition
  (e.g., `nix/<svc>.nix` per child).
- `README.md` — see template below.
- `CLAUDE.md` — see template below.

### 4. Bootstrap each child

For each service, invoke the `create-service` skill **with parent meta
context**. That skill:

- creates `<org>/<name>-<svc>` (private)
- scaffolds a dendritic flake + language-idiomatic modular layout
- writes its own CLAUDE.md + README (with a Siblings section)
- adds the child as an input to the meta `flake.nix`
- updates the meta README's Constellation table
- appends the new sibling to every existing child README's Siblings section

### 5. Finalize the meta

After all children exist:

```bash
nix flake update                 # lock all children at current dev tips
git add . && git commit -m "feat: bootstrap <name> constellation"
git push -u origin dev
nix flake check                  # if the deployment shape allows
```

### 6. Hand off

Report back:

```
✓ Meta:      https://github.com/<org>/<name>
✓ Children:  https://github.com/<org>/<name>-<svc1>
             https://github.com/<org>/<name>-<svc2>
             ...
Next: cd into a child and follow its CLAUDE.md.
```

## Meta `CLAUDE.md` template

```markdown
# <name>

<description>

## Workflow rules

- Default branch is `dev`. **Do not commit to `main`.**
- One branch per task. If working from an issue, branch name is
  `<issue-number>-<slug>`.
- All changes land via PR into `dev`. Squash-merge.
- `flake.lock` is the stability source of truth. Bumping a child = update its
  flake input + commit the lock.

## Constellation (composition)

This is the meta repo. Children are linked via `flake.nix` inputs:

<list of children with relative path / URL>

Navigate the project via each child's README **Siblings** section.

## Decomposition

This project was bootstrapped by `/decompose-project`. The decomposition is
intentional: each child has a single responsibility and is independently
buildable. New services are added via `/create-service` (run from this
directory).

## Deployment

<deployment-shape-specific notes>
```

## Meta `README.md` template

```markdown
# <name>

<one-line description>

## Constellation

| Repo                                            | Purpose                  |
|-------------------------------------------------|--------------------------|
| [`<name>-<svc1>`](https://github.com/<org>/<name>-<svc1>) | <purpose>      |
| [`<name>-<svc2>`](https://github.com/<org>/<name>-<svc2>) | <purpose>      |

## Usage

<deployment commands — `nix build`, `docker compose up`, etc.>

## Development

See [CLAUDE.md](./CLAUDE.md) for workflow rules.
```

## Meta `flake.nix` skeleton

```nix
{
  description = "<name> — <one-line description>";

  inputs = {
    nixpkgs.url     = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    # Children. Pinned to `dev` tips; `nix flake update` locks them.
    <svc1>.url                    = "git+ssh://git@github.com/<org>/<name>-<svc1>?ref=dev";
    <svc1>.inputs.nixpkgs.follows = "nixpkgs";
    <svc2>.url                    = "git+ssh://git@github.com/<org>/<name>-<svc2>?ref=dev";
    <svc2>.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" ];
      imports = (inputs.import-tree ./nix).imports;
    };
}
```

## Stopping conditions

- Meta repo exists on GitHub, pushed.
- Every child exists on GitHub, pushed, with CLAUDE.md + README.
- Meta `flake.lock` references every child.
- Every child's README Siblings section lists every other child + the meta.
- A final summary is printed with all repo URLs.

Then hand control back. Future implementation work happens by entering a child
repo and following its CLAUDE.md.

## Notes

- All repos are **private by default** unless the user says otherwise in the
  description.
- All repos use `dev` as the default branch.
- Branch protection (no direct push to `main`) is a CLAUDE.md convention, not
  enforced via GitHub settings here. If the user wants enforcement, suggest a
  follow-up `gh api` call to set branch protection rules.
