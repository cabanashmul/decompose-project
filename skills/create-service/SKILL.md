---
name: create-service
description: |
  Create a single child service repo within an existing multi-repo project
  constellation. Use when the user invokes `/create-service [name]
  [description]` from inside a meta repo, when adding a new service to an
  already-decomposed project, or when called by `/decompose-project` during
  initial bootstrap. Scaffolds a dendritic flake, language-idiomatic modular
  layout, CLAUDE.md, and README with siblings section; wires the new child
  into the meta `flake.nix` and updates sibling READMEs.
---

# create-service

Create one child service repo in a multi-repo constellation. Either standalone
(run from inside an existing meta) or composed (called by
`/decompose-project`).

Invoked as `/create-service <name> <description>`.

## Preconditions

The current working directory is, or is inside, an existing meta repo —
identified by:

- a `flake.nix` that uses `flake-parts` + `import-tree`, **and**
- a `CLAUDE.md` written by `/decompose-project` (or a manually-maintained
  equivalent), **and**
- at least one input declared as
  `git+ssh://git@github.com/<org>/...?ref=dev`.

If no meta is found, ask:

> "I don't see a meta repo above this directory. Should I create one first via
> `/decompose-project`, or treat this as a standalone repo (no parent)?"

Standalone mode is allowed but rare — most uses are inside a meta.

## Workflow

### 1. Detect context

Walk up from cwd until a `flake.nix` is found that matches the preconditions.
Read:

- `<org>` from existing input URLs.
- Existing siblings (other inputs that look like child repos).
- Meta name (basename of meta repo dir).

### 2. Discovery — MAX 2 questions

Skip any whose answer is obvious from the description.

1. **What language / framework?** Propose based on the service name and
   description. Examples: Rust, TypeScript + React, Go, Python, Nix-only,
   PostgreSQL schema, etc.
2. **Any external dependencies?** Database drivers, message brokers, ML
   runtimes, etc. — only if non-obvious.

### 3. Bootstrap the child repo

Side-by-side with the meta:

```bash
cd "$(git -C <meta> rev-parse --show-toplevel)/.."
mkdir <name> && cd <name>
git init -b dev
gh repo create <org>/<name> --private --source=. --remote=origin
```

Scaffold:

- `flake.nix` — flake-parts + import-tree. Exposes `packages.default`,
  `devShells.default`, and `apps.default` as appropriate. See the
  `nix-flake-parts` skill.
- `nix/` — dendritic per-aspect modules (e.g. `nix/package.nix`,
  `nix/devshell.nix`).
- `<lang>/` or language-idiomatic directory — bias toward many small files.
  One exported function (or a tight cluster of related functions) per file
  where the language permits. The directory tree becomes the index.
- `README.md` — see template below.
- `CLAUDE.md` — see template below.

### 4. Wire into the meta

Back in the meta repo:

- Add the new input to `flake.nix`:

  ```nix
  <name>.url                    = "git+ssh://git@github.com/<org>/<name>?ref=dev";
  <name>.inputs.nixpkgs.follows = "nixpkgs";
  ```

- Add a dendritic composition module at `nix/<name>.nix`.
- Add a row to the meta `README.md` Constellation table.
- Append the new child to the meta `CLAUDE.md` Constellation list.

### 5. Update sibling READMEs

For **every existing sibling** of the new child:

- Append the new child as a bullet in its README **Siblings** section.
- Commit + push to that sibling's `dev` (or open a PR, depending on the
  sibling's local rules).

### 6. Commit + push

In the new child:

```bash
git add .
git commit -m "feat: bootstrap <name>"
git push -u origin dev
```

In the meta:

```bash
nix flake update <name>
git add flake.nix flake.lock README.md CLAUDE.md nix/<name>.nix
git commit -m "feat: add <name> service"
git push
```

### 7. Hand off

```
✓ Child:   https://github.com/<org>/<name>
✓ Meta:    updated, flake.lock bumped
Next: cd <name> and follow its CLAUDE.md.
```

## Child `CLAUDE.md` template

```markdown
# <name>

<description>

## Responsibility

<one paragraph: what this service does and — crucially — what it does NOT do>

## Workflow rules

- Default branch is `dev`. **Do not commit to `main`.**
- One branch per task. If from an issue, branch is `<issue-number>-<slug>`.
- All changes land via PR into `dev`. Squash-merge.
- Build before pushing: `nix build` (or language-specific equivalent).

## Constellation

This service is part of the `<meta-name>` constellation. See the
[README Siblings section](./README.md#siblings) for the other repos.

The meta repo composes us via its `flake.lock` — a change here is "released"
the moment the meta bumps our input.

## Modular layout

Many small files, one exported function (or tight cluster) per file when the
language permits. The directory tree is the index — file names should be
explicit enough that you can visually search for the file that owns a given
function.
```

## Child `README.md` template

```markdown
# <name>

<one-line description>

## Siblings

Part of the [`<meta-name>`](https://github.com/<org>/<meta-name>) constellation:

- [`<meta-name>`](https://github.com/<org>/<meta-name>) — meta / composition
- [`<sibling-1>`](https://github.com/<org>/<sibling-1>) — <purpose>
- [`<sibling-2>`](https://github.com/<org>/<sibling-2>) — <purpose>

## Usage

<how to build / run this service standalone — `nix build`, `nix run`, etc.>

## Development

See [CLAUDE.md](./CLAUDE.md) for workflow rules.
```

## Child `flake.nix` skeleton

```nix
{
  description = "<name> — <one-line description>";

  inputs = {
    nixpkgs.url     = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" ];
      imports = (inputs.import-tree ./nix).imports;
    };
}
```

## Stopping conditions

- Child repo exists on GitHub, pushed.
- Meta has the new input + composition module, committed and pushed.
- Every existing sibling README lists the new child.
- A one-line summary is printed.

Then hand control back. Implementation lives inside the child repo and is
guided by its CLAUDE.md.

## Notes

- The child is **private** by default unless the user says otherwise.
- The child uses `dev` as the default branch.
- If the language has strong opinions about module structure (Rust crates, Go
  packages, Python packages), follow those conventions while still biasing
  toward small files. Don't fight the language for the sake of the philosophy.
