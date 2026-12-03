# Staged workflows

Cloud sessions cannot push `.github/workflows/**`. A workflow change is staged here under the same file name, and `remove.txt` lists live workflows to delete. A person applies them:

```
sh scripts/apply-ci.sh
```

`scripts/check-workflows.sh` checks the staged files and every live workflow that has no staged replacement.
