# onespec

Write a service down once. Build it in whichever language you want, and prove the build is right.

`onespec` is a working name (2026-12-24). This is an experiment with one example service, not a finished tool.

| Part | What it is |
|---|---|
| [`spec/`](spec/spec.md) | The service, as plain TypeScript (types and one short handler per route), one page of prose, the schema and a reference build on Bun |
| [`plugins/`](plugins) | One `SKILL.md` per language: how an agent builds a spec there |
| `conformance/`, `parity.sh` | What a build must answer, byte for byte, and what the database must see |
| [`builds/`](builds) | What fresh agents wrote from `spec/` and one skill, unedited |

The example is a small bookshop API. Fresh agents built it in Rust, Go, Bun and Blood, and all four passed on the first hand-in:
[the trial, benchmarks and a side-by-side read](wiki/subsystem-plugins.md). Why it is shaped this way: [the decision](wiki/decision-spec-shape.md).

## Use it

Give an agent `spec/` and `plugins/<language>/SKILL.md`, and ask for a build. Then:

```sh
docker build -t my-build path/to/build
./parity.sh my-build
./smoke.sh                 # the reference build and everything in builds/, on both databases
```

You need Docker, Bash and curl.

## Limits

- One service. `parity.sh` still has the bookshop's tables and checks written into it.
- Benchmarks come from [bench-please](https://github.com/keonik/bench-please), a one-core benchmark of the same API in many languages.
