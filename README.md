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

## Checks

`checks` runs the `web`, `encoding` and `api` checks on one commit, merged with the default branch or with the `base` commit given. The run name is `checks <commit>`, and each check is one job.

```bash
gh workflow run checks.yml -R actionplatform/ci-runner -f commit=<full sha>
```

The commit must be the tip of a branch of the source repository, so a fork never runs here.

## Rules

- Workflows start only by `workflow_dispatch`, and only on `main`.
- Secrets live in the `release` and `checks` environments, which accept only `main`. Publishing credentials exist only in `release`.
- The source is read with a read-only deploy key.
- Logs show the result and the duration, never the build output.
