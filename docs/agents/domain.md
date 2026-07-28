# Domain Docs

How engineering skills should consume domain documentation when exploring this repo.

## Before exploring, read these

- `CONTEXT.md` at the repo root, or
- `CONTEXT-MAP.md` at the repo root if it exists
- `docs/adr/` for architecture decisions relevant to the area

If these files do not exist, proceed silently.

## File structure

Single-context repo:

```
/
├── CONTEXT.md
├── docs/adr/
└── src/
```

## Use the glossary vocabulary

When naming domain concepts in specs, tickets, or analysis, use terms from `CONTEXT.md`.

## Flag ADR conflicts

If guidance contradicts an ADR, surface it explicitly.
