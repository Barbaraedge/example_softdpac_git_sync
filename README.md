# SoftdPAC git sync (example)

Boilerplate for a Barbara application that watches a git repository and, when a new SoftdPAC package
appears in it, drops it into the shared volume of the **Schneider Softdpac Portable Runtime** app running in
**Integration mode**. The runtime then applies the package by itself.

It is an alternative to uploading packages by hand with a file manager: you push the package exported from
EcoStruxure Automation Expert to your repository, and every edge node that runs this app picks it up.

## How it works

1. Every `POLL_SECONDS`, the app fetches the branch of your repository.
2. It takes the **last `.zip` by name** under `GIT_PATH`, so put a version or a date in the file name
   (`tank_v1.zip`, `tank_v2.zip`, …).
3. If that package has not been delivered yet, it copies it into the Integration volume and, only when
   the copy is complete, adds the `<name>.txt` lock file the runtime waits for.
4. The runtime applies the package and deletes both files. While a package is still waiting there, the app
   does not deliver another one.

## Configure

Edit `docker-compose.yml`:

| Variable | Default | Meaning |
|---|---|---|
| `GIT_URL` | — | HTTPS URL of the repository that holds your exported packages. |
| `GIT_BRANCH` | `main` | Branch to watch. |
| `GIT_PATH` | `.` | Folder of the repository that holds the `.zip` packages. |
| `POLL_SECONDS` | `60` | How often the repository is checked. |
| `GIT_TOKEN` | empty | Access token, only for private repositories. Do not commit it. |
| `GIT_USER` | `x-access-token` | User name sent with the token (GitHub accepts the default; GitLab uses `oauth2`). |

The `softdpac-integration` volume must be the same one the SoftdPAC app watches (its `INTEGRATION_VOL`
value). Change the volume `name` here if you changed it there.

## Deploy

1. In the SoftdPAC workload, set `INTEGRATION` to `True`.
2. Zip this folder (`docker-compose.yml` and `git_sync/`), upload it to your Barbara App Library as a
   Docker Compose application and deploy it to the same edge node.
3. Push an exported package to your repository. The app log shows `delivered <name>.zip`, and the
   SoftdPAC log shows `[Integration] <name> applied successfully`.

## Test

`sh test.sh` checks the delivery logic against a local repository, without Docker.

## Make it yours

`git_sync/sync.sh` is about 50 lines of shell. Typical changes: pick the package by tag instead of by
name, verify a checksum or a signature before delivering, or report the delivered version to your own
system.
