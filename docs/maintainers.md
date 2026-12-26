# Maintainer's Guide

This document is intended for [DevDocs maintainers](#list-of-maintainers).

## Merging pull requests

- PRs should be approved by at least one maintainer before being merged.

- PRs that add or update documentations should always be built and tested locally, and the doc files uploaded by the `thor docs:upload` command, before the PR is merged on GitHub.

  This workflow is required because there is a dependency between the local and production environments. The `thor docs:download` command downloads documentations from production files uploaded by the `thor docs:upload` command. If a PR adding a new documentation is merged and pushed to GitHub before the files have been uploaded to production, the `thor docs:download` will fail for the new documentation and the docker container will not build properly until the new documentation is deployed to production.

## Updating docs

The process for updating docs is as follows:

- Follow the checklist in [CONTRIBUTING.md#updating-existing-documentations](../.github/CONTRIBUTING.md#updating-existing-documentations).
- Commit the changes (protip: use the `thor docs:commit` command documented below).
- Optional: do more updates.
- Run `thor docs:upload` (documented below).
- Push to GitHub to [deploy the app](#deploying-devdocs) and verify that everything works in production.
- Run `thor docs:clean` (documented below).

### Checking an update against the previous version

A scraper can silently break when the upstream markup changes: the generation succeeds, but entries or pages go missing. Before bumping a version, keep the currently published build as a baseline and compare the new build against it.

1. Find outdated docs: `thor docs:outdated [doc]...` (or the latest [versions report](https://github.com/freeCodeCamp/devdocs/issues?q=Documentation+versions+report+is%3Aissue+author%3Adevdocs-bot+sort%3Acreated-desc)). Note that the command takes scraper names (`jquery_core`), not slugs (`jquery`).
2. Download the published build into `tmp/baseline/<path>` (this leaves `public/docs` untouched): `thor docs:baseline --rclone jquery_core`.
3. Make sure that the site documents the new version: some lag behind the release, and some pages are no longer updated at all. Then bump `self.release` (and check attribution, icons and links, see [CONTRIBUTING.md](../.github/CONTRIBUTING.md#updating-existing-documentations)).
4. Generate and package: `thor docs:generate jquery_core --force --package --fresh` (`--fresh` fetches the pages again rather than reusing the responses cached by an earlier run, and downloads the source again for the file scrapers that can; a source you [put in place by hand](./file-scrapers.md) has to be replaced by hand). `thor docs:upload` needs the package; `thor docs:package jquery_core` creates it afterwards.
5. Compare: `thor docs:compare jquery_core`. It prints the number of entries, types and pages before and after, how many pages have changed content, the type counts that changed, and the entries and pages that were added or removed. It fails if entries, types or pages drop by more than 5% (`--threshold`) or if a type disappears.

   `thor docs:update --rclone jquery_core` does steps 2, 4 and 5 in one go, after the bump. A version that hasn't been published yet is generated without a comparison. To get one, copy the baseline of the previous version (`cp -R tmp/baseline/ruby~4.0 tmp/baseline/ruby~4.1`) and run `thor docs:compare ruby@4.1`.

   Read the list of removed pages even if the comparison passes, as a few missing pages stay below the threshold. Open them on the live site: if a page is gone, upstream removed it; if it's still there, either its download failed (generate again) or nothing links to it anymore (add it to `initial_paths`).

   Also investigate if many entries are renamed. Growth is usually fine (new APIs), but check that new entries are real and not navigation/boilerplate. Spot-check a few pages in the app (`rackup`) for rendering issues.

6. If the diff is explained by upstream changes, commit with `thor docs:commit <doc>`; otherwise fix the scraper/filters and go back to step 4.
7. After all updates: `thor docs:upload --rclone <doc>...` (or `--packaged` for all packaged docs), deploy, then `thor docs:clean` (cached responses) and `rm -rf tmp/baseline`.

To update many docs, bump them all and run several `thor docs:update` processes side by side, each with a few docs of its own. Put the slow and rate-limited ones in different processes, and keep to about four: the caches and builds take up a lot of disk space. Commit each doc separately.

Note: changes to `public/docs/docs.json` should never be committed. This file reflects which documentations have been downloaded or generated locally, which is always none on a fresh `git clone`.

## Setup requirements

In order to deploy DevDocs, you must:

- be given access to Heroku, [configure the Heroku CLI](https://devcenter.heroku.com/articles/heroku-cli) on your computer, and familiarize yourself with Heroku's UI and CLI, as well as that of New Relic (accessible through [the Heroku dashboard](https://dashboard.heroku.com/apps/devdocs)).

- be given access to DevDocs's [Sentry instance](https://sentry.io/devdocs/devdocs-js/) (for JS error tracking) and familiarize yourself with its UI.

- be provided with DevDocs's S3 credentials, and install (`brew install awscli` on macOS) and [configure](https://docs.aws.amazon.com/cli/latest/reference/configure/) the AWS CLI on your computer. Alternatively, [rclone](https://rclone.org/) [s3](https://rclone.org/s3/) may be used (add `--rclone` to the commands). The configuration must add a named profile called "devdocs":

  ```
  aws configure --profile devdocs
  ```

  A documentation consists of thousands of small files, for which the default of 10 concurrent requests is low. Raising it speeds up `thor docs:upload` considerably:

  ```
  aws configure set s3.max_concurrent_requests 100 --profile devdocs
  aws configure set s3.max_queue_size 10000 --profile devdocs
  ```

## Thor commands

In addition to the [publicly-documented commands](https://github.com/freeCodeCamp/devdocs#available-commands), the following commands are aimed at DevDocs maintainers:

- `thor docs:package`

  Generates packages for one or more documentations. Those packages are intended to be uploaded to DevDocs's S3 bundle zone by maintainers via the `thor docs:upload` command, and downloaded by users via the `thor docs:download` command.

  Versions can be specified as such: `thor docs:package rails@5.2 node@10\ LTS`.

  Packages can also be automatically generated during the scraping process by passing the `--package` option to `thor docs:generate`.

- `thor docs:upload`

  This command does two operations:

  1. sync the files for the specified documentations with S3 (used by the Heroku app);
  2. upload the documentations' packages to DevDocs's S3 bundle zone (used by the `thor docs:download` command).

  For the command to work, you must have the AWS CLI configured as indicated above.

  **Important:** the app should always be deployed immediately after this command has finished running. Do not run this command unless you are able and ready to deploy DevDocs.

  After syncing, the `meta.json` of each documentation is read back from S3 and compared with the local file. Once uploaded and verified, the packages are deleted (packages of documentations that failed to upload or verify are kept, and the command exits with an error).

  To upload all documentations that are packaged on your computer, run `thor docs:upload --packaged`.
  To test your configuration and the effect of this command without uploading anything, pass the `--dryrun` option.

- `thor docs:commit`

  Shortcut command to create a Git commit for a given documentation once it has been updated. Scraper and `assets/` file changes will be committed. The commit message will include the most recent version that the documentation was updated to. If some files were missed by the commit, use `git commit --amend` to add them to the commit. The command may be run before `thor docs:upload` is run, but the commit should not be pushed to GitHub before the files have been uploaded and the app deployed.

- `thor docs:clean`

  Shortcut command to delete all package files (once uploaded via `thor docs:upload`, they are not needed anymore), as well as the responses cached by the scrapers in `tmp/cache` (see the [Scraper Reference](./scraper-reference.md#response-cache)).

## Shell completion for fish

The [`fish/`](../fish) directory provides a `devdocs` function for the [fish shell](https://fishshell.com/), with completion for the `docs:` commands and the documentation slugs. Install it by symlinking the files into your fish configuration:

```bash
ln -s $PWD/fish/functions/devdocs.fish ~/.config/fish/functions/
ln -s $PWD/fish/completions/devdocs.fish ~/.config/fish/completions/
```

The `docs:` namespace is implied, so `devdocs package rails@5.2` runs `thor docs:package rails@5.2`. The commands must be run from the repository root, like `thor` itself.

Completion of the documentation slugs is cached in `~/.cache/devdocs/docs-list` and refreshed weekly; delete that file to update it after adding a documentation.

## Deploying DevDocs

Once docs have been uploaded via `thor docs:upload` (if applicable), you can push to the DevDocs main branch (or merge the PR containing the updates). This triggers a GitHub action which starts by running the tests. If they succeed, the Heroku application will be deployed automatically.

- If you're deploying documentation updates, verify that the documentations work properly once the deploy is done. Keep in mind that you'll need to wait a few seconds for the service worker to finish caching the new assets. You should see a "DevDocs has been updated" notification appear when the caching is done, after which you need to refresh the page to see the changes.
- If you're deploying frontend changes, monitor [Sentry](https://sentry.io/devdocs/devdocs-js/) for new JS errors once the deploy is done.
- If you're deploying server changes, monitor New Relic (accessible through [the Heroku dashboard](https://dashboard.heroku.com/apps/devdocs)) for Ruby exceptions and throughput or response time changes once the deploy is done.

If any issue arises, run `heroku rollback` to rollback to the previous version of the app (this can also be done via Heroku's UI). Note that this will not revert changes made to documentation files that were uploaded via `thor docs:upload`. Try and fix the issue as quickly as possible, then re-deploy the app. Reach out to other maintainers if you need help.

If this is your first deploy, make sure another maintainer is around to assist.

## Infrastructure

The bundled documents are available at downloads.devdocs.io and the documents themselves at documents.devdocs.io. Download and document requests are proxied to S3 buckets devdocs-downloads.s3.amazonaws.com and devdocs-documents.s3.amazonaws.com respectively.

New proxy VMs should be created from the `devdocs-proxy` snapshot. Before adding them to the load-balancer, it's necessary to add their IP addresses to the aws:SourceIp lists for both buckets, or their requests will be rejected.

When creating a new proxy VM and the `devdocs-proxy` snapshot is not available, then the new vm should be provisioned as follows:

```bash
# we need at least nginx 1.19.x
wget https://nginx.org/keys/nginx_signing.key
apt-key add nginx_signing.key
echo 'deb https://nginx.org/packages/mainline/ubuntu/ focal nginx' >> /etc/apt/sources.list
echo 'deb-src https://nginx.org/packages/mainline/ubuntu/ focal nginx' >> /etc/apt/sources.list
apt-get -y remove nginx-common
apt-get -y update
apt-get -y install nginx

# the config is on github
rm -rf /etc/nginx/*
rm -rf /etc/nginx/.* 2> /dev/null
git clone https://github.com/freeCodeCamp/devdocs-nginx-config.git /etc/nginx

# at this point we need to add the certs from Cloudflare and test the config
nginx -t

# if nginx is already running, just
# ps aux | grep nginx
# find the number and kill it

nginx
```

## List of maintainers in alphabetical order

The following people (used to) maintain DevDocs:

- [Ahmad Abdolsaheb](https://github.com/ahmadabdolsaheb)
- [Bryan Hernández](https://github.com/MasterEnoc)
- [Jasper van Merle](https://github.com/jmerle)
- [Jed Fox](https://github.com/j-f1)
- [Mrugesh Mohapatra](https://github.com/raisedadead)
- [Oliver Eyton-Williams](https://github.com/ojeytonwilliams)
- [Simon Legner](https://github.com/simon04)
- [Thibaut Courouble](https://github.com/thibaut)

To reach out, please ping [@freeCodeCamp/devdocs](https://github.com/orgs/freeCodeCamp/teams/devdocs).

Interested in helping maintain DevDocs? Come talk to us on [Discord](https://discord.gg/PRyKn3Vbay) :)

In addition, we appreciate the major contributions made by [these great people](https://github.com/freeCodeCamp/devdocs/graphs/contributors).
