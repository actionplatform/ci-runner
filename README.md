# ci-runner

Workflows that build Action Platform on GitHub-hosted runners.

## Images

`images` builds one release and publishes it to Docker Hub.

```bash
gh workflow run images.yml -R actionplatform/ci-runner -f version=web/v1.2.3
```

| Input | Meaning |
|---|---|
| `version` | Release tag, `api/vX.Y.Z` or `web/vX.Y.Z` |
| `dry_run` | Build without publishing, on by default; `false` publishes and moves `latest` |

An `api` release builds `api` and `worker`, each in a full and a `-core` variant. A `web` release builds `web`. A tag that is already published is left as it is.

A stable release then gets its install files, `docker-compose.yml`, `docker-compose.dokploy.yml`, `env.example` and `dokploy-template.b64`, with the images pinned to the release and the newest stable release of the other component. A dry run builds and checks them only. Attaching takes the secret `RELEASE_TOKEN` of the environment `release`; without it the run warns and ends green.

`synapse-web-image` builds one release of `synapse-web` and publishes it to `ghcr.io/actionplatform/synapse-web`; `dry_run` is on by default.

```bash
gh workflow run synapse-web-image.yml -R actionplatform/ci-runner -f version=vX.Y.Z -f dry_run=false
```

## Package

`pypi` builds the `action-platform` package from a release tag and publishes it to PyPI with trusted publishing, from the `pypi` environment. `dry_run` is on by default. A file PyPI already has is left as it is.

```bash
gh workflow run pypi.yml -R actionplatform/ci-runner -f version=vX.Y.Z -f dry_run=false
```

## Checks

`checks` runs the `web`, `encoding` and `api` checks on one commit, merged with the default branch or with the `base` commit given. The run name is `checks <commit>`, and each check is one job. The `api` shards run side by side, and the job `api` is green when every shard is.

```bash
gh workflow run checks.yml -R actionplatform/ci-runner -f commit=<full sha>
```

`scope=affected`, the default, runs the tests the commit reaches; `scope=full` runs every test and is required for a commit its base already holds, such as one of the default branch.

`checks=all` runs every check instead: `conventional-commit`, `gitflow`, `trivy`, `plugin-lock`, `setup`, `code-quality`, `types`, `smoke`, `deploy`, `api-types`, `web`, `encoding` and `api`. With `pull`, the number of the pull request, only the checks its files need run, a newer run of the same pull request stops the older one, and a commit no branch ends at is refused. A release branch runs every check unless its base already passed a full run. Without `pull` every check of a push runs.

```bash
gh workflow run checks.yml -R actionplatform/ci-runner -f commit=<full sha> -f checks=all -f pull=<number>
```

`report=true` with `checks=all` marks each check pending on the commit when the run starts and writes the results when all of them ended, under the contexts `conventional-commit`, `gitflow` and `jenkins/<check>`, and `jenkins/pipeline` for the whole run. A check the files do not need reports success as *skipped*. The two short jobs that write them, `start` and `report`, hold the only status credential and run no code of the source; neither keeps a runner while the checks run.

A branch of the source repository must contain the commit, so a fork never runs here.

## Other repositories

| Workflow | Checks |
|---|---|
| `action-platform-mcp` | the launcher on Linux, Windows and macOS; the plugin tests, versions, skills and build |
| `plugins-index` | the index is current, the commit messages and branch name, the vulnerability scan |
| `load-tests` | k6 reads every script |
| `synapse-web` | the types, the production build, the commit messages and branch name, the vulnerability scan |

Each one takes `commit`, reads its repository with a key of its own and has an environment of its own.

`action-platform-mcp` and `plugins-index` also take `pull`, the number of the pull request, where a newer run stops the older one, and `report`: `true` writes each result on the commit, under `ci-runner/<check>`, and `ci-runner/pipeline` for the whole run, with the secret `STATUS_TOKEN` of its environment.

`action-platform-mcp-publish` builds `master` of `action-platform-mcp` and force-pushes the `claude-plugin` branch. It takes no input. The job that pushes runs no code of the source and holds `PUBLISH_TOKEN` of the environment `action-platform-mcp-publish`.

```bash
gh workflow run action-platform-mcp-publish.yml -R actionplatform/ci-runner
```

## Rules

- Workflows start only by `workflow_dispatch`, and only on `main`.
- Secrets live in environments that accept only `main`. Publishing credentials exist only in `release`.
- The source is read with a read-only deploy key.
- Logs show the result and the duration, never the build output.
