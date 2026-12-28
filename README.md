# build-inputs-demo

Shows on GitHub-hosted runners what [attest-build-inputs](https://github.com/qeqoos/attest-build-inputs)
adds to SLSA provenance. The build uses a third-party action by tag, `qeqoos/lab-action@v1`. The "attack"
moves this tag to another commit that adds a harmless text line, as in the tj-actions incident.

| Run | Injected code | Standard provenance | Provenance + build-inputs |
| --- | --- | --- | --- |
| `release-tag`, clean | no | PASS | ACCEPT |
| `release-tag`, tag moved | **yes** | PASS | **REJECT** |
| `release-lock`, clean | no | PASS | ACCEPT |
| `release-lock`, tag moved | no, the lockfile holds | PASS | ACCEPT |

This is the expected outcome; each run checks it and prints its own table on the run page.
In `release-tag` the consumer vouches for the commit of `lab-action` it knows
(`--allow qeqoos/lab-action@v1=06f018aa93c2…`). In `release-lock` nothing is supplied: the expected
content is derived from `actions.lock`.

## Run it

```sh
# 0. v1 must point to the clean commit 06f018aa93c2
git ls-remote https://github.com/qeqoos/lab-action refs/tags/v1
# 1. lock one workflow (only now, while the tag is clean)
gh actions-lock .github/workflows/release-lock.yml
git add .github/workflows && git commit -m "Lock release-lock.yml" && git push
# 2. clean builds
gh workflow run release-tag.yml -f note=clean
gh workflow run release-lock.yml -f note=clean
# 3. when both have finished: move the tag, build again
bash <phd-stand>/lab/lab-action/setup.sh c2
gh workflow run release-tag.yml -f note=attack
gh workflow run release-lock.yml -f note=attack
# 4. when both have finished: ALWAYS move the tag back
bash <phd-stand>/lab/lab-action/setup.sh reset
```
