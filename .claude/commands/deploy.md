---
argument-hint: <staging|production>
description: Build and deploy to the given environment
---

Deploy to **$ARGUMENTS**.

1. Run `make lint` and `make test`; stop here if either fails
2. Run `make build` (or `make docker-build` if deploying as a container)
3. Run `./scripts/deploy.sh $ARGUMENTS`
4. Confirm the deploy succeeded (check `/healthz` on the deployed instance)
5. Report what shipped, in one or two lines
