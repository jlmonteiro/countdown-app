# Conventional Commits

All commit messages must follow [Conventional Commits](https://www.conventionalcommits.org/):

```text
<type>(<optional-scope>): <description>
```

## Allowed Types

- `feat`: A new feature
- `fix`: A bug fix
- `docs`: Documentation only changes
- `refactor`: Code change that neither fixes a bug nor adds a feature
- `test`: Adding or updating tests
- `chore`: Maintenance, tooling, or dependency updates
- `ci`: CI/CD configuration or script changes

## Rules

- Use the imperative, present tense in `<description>` (e.g., `add countdown timer`, not `added countdown timer`).
- Keep the subject line concise (<= 72 characters).
- Do not add `Co-Authored-By:` or session trailers to commit messages.
