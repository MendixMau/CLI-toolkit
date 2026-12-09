# Documents index (Stage 1)

One row per file under `sources/app/` (3 files).

| Source path | Consumed by | Specific finding |
|---|---|---|
| app/.dockerignore | NFR | Excludes `/legacy-php/`, `.env*` (except `.env.example`), `output`, `outputs`, `tmp`, `uploads/*` from the Docker build context. |
| app/Dockerfile | NFR | Byte-identical to app-next/Dockerfile: 3-stage Node 22 Alpine build running as non-root `nextjs` (uid 1001). |
| app/azure-pipelines.yml | NFR | CI on main/PR: Node 22.x, pnpm 10.17.1, typecheck, test, build, docker build — no deploy stage. |
