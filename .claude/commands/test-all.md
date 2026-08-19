---
description: Run the full test suite and summarize failures
---

!`go test -race -cover ./... 2>&1 | tail -100`

Summarize the results above. For any failures, point to the failing file
and the most likely cause before proposing a fix — don't just say "tests
failed." Note the coverage line if it dropped notably.
