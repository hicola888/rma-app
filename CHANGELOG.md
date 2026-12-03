# 变更记录

面向 Eddy 的白话记录。时间是 Australia/Sydney（11 月为 AEDT，UTC+11）。

**编号不要和设计稿混用。** `docs/design.md` 第 3 节的「功能 PR 4 / 5 / 6」是当时排的开发顺序，不是 GitHub PR 号。对照：

| 设计稿里的说法                       | 实际 GitHub PR                                      |
| ------------------------------------ | --------------------------------------------------- |
| 功能 PR 4：登录和租户隔离            | [#8](https://github.com/hicola888/rma-app/pull/8)   |
| 功能 PR 5：仓库、库位、员工          | [#11](https://github.com/hicola888/rma-app/pull/11) |
| 功能 PR 6：货主和 SKU                | 还没做                                              |
| （设计稿没有单独列出）安装 shadcn/ui | [#6](https://github.com/hicola888/rma-app/pull/6)   |

最上面一条是这次还没合并的文档。下面从新到旧是已经合并的 GitHub PR #12 到 #1。没有一条发布到生产，也没有写易仓。带数据库迁移的，脚本在仓库里；当时是在本地 Docker 上应用的，不是这次文档提交执行的。

## 2026-12-04 06:06 AEDT — 补文档和回滚参考脚本

未发布。未写易仓。未执行 DDL，未连接 Supabase。

- 改了什么：按通用规范 5.13 补上本文件、`docs/HANDOFF.md`、`docs/db-objects.md`，以及 `packages/db/sql/rollback/` 里三份回滚参考 SQL。README 不再把数据库说成只有占位表 `Organization`。
- 为什么：每次迭代要把「改了什么、为什么、怎么用、怎么回滚」和数据库对象清单留在仓库里。回滚脚本只给人核对，不自动执行。
- 怎么核对：读这三份文档，并用 `sha256sum` 对照 `packages/db/sql/rollback/README.md`。不要运行那些 SQL。
- 怎么回滚这次文档：合并前关掉对应 PR 即可。合并之后用 git 撤回这一次文档提交，不涉及数据库。

## 2026-11-10 17:35 AEDT — GitHub PR #12 每个功能页都带批量导入导出

未发布。未写易仓。没有新迁移，未跑 DDL。

- 改了什么：共用的导入导出按钮和接口，接到仓库、库位；员工页只能导出。规则写进 `docs/design.md`。
- 为什么：以后每个功能页都要能批量导入导出，先做成一套，后面的页面照用。
- 怎么用：`git pull`、`pnpm install`、`pnpm dev`，打开 http://localhost:3000/admin/warehouses 。导入 CSV 或 Excel 后先看预览（新增 / 更新 / 错误），再点确认。有一行错误就整批不写入。库位类型填中文，例如「收货区」。员工页只有导出。
- 怎么回滚：这次没改表。撤回该 PR 的代码即可。已导入的仓库和库位数据仍在库里，要删数据必须另经批准，不能靠这次回滚脚本（当时没有新迁移）。

## 2026-11-10 17:13 AEDT — GitHub PR #11 仓库、库位和员工角色

未发布。未写易仓。迁移 `20261110060000_warehouses_locations` 已在本地应用过。这就是设计稿里的「功能 PR 5」。

- 改了什么：表 `Warehouse`、`Location`，以及仓库 / 库位 / 员工页面。管理员可新建、修改、停用；员工只读；商家用户 403。不能降级最后一名租户管理员。`pnpm db:bootstrap` 会保证有默认仓库「Epping」（代码 `EPP`）。
- 为什么：收退货之前要先知道货放在哪、谁是管理员。
- 怎么用：`pnpm db:migrate`（或 `pnpm db:migrate:deploy`），再跑一次 `pnpm db:bootstrap`，然后 `pnpm dev`。打开 `/admin/warehouses`、`/admin/locations`、`/admin/staff`。
- 怎么回滚：参考 `packages/db/sql/rollback/20261110060000_warehouses_locations.sql`。未批准不得执行。它会删掉全部仓库和库位。

## 2026-11-10 17:03 AEDT — GitHub PR #10 登录页显示数据库里的租户和角色

未发布。未写易仓。未跑 DDL。

- 改了什么：`GET /me` 返回当前租户和角色。网页 `/me` 多了「数据库里的身份」。还没 bootstrap 时返回空值，不报 500。API 允许 `http://localhost:3000` 跨域。
- 为什么：要确认浏览器、API 和行级权限连在一起。
- 怎么用：`pnpm dev`，打开 http://localhost:3000/me 。已 bootstrap 时应看到租户「Epping 仓库」和角色「租户管理员」。API 没开时页面会提示连不上 `http://localhost:3001`。
- 怎么回滚：撤回该 PR 的代码。数据库不用动。

## 2026-11-10 16:47 AEDT — GitHub PR #9 用命令写入第一个租户账号

未发布。未写易仓。未跑 DDL（写入的是数据，不是改表）。

- 改了什么：`pnpm db:bootstrap`。用 `DIRECT_URL` 的建库账号写入租户、用户和成员，重复执行不产生重复行。`/me` 显示 Clerk User ID 和 Organization ID。
- 为什么：不用再手写 SQL 插入 `Tenant`、`User`、`Membership`。
- 怎么用：先 `pnpm db:migrate`，登录后从 `/me` 复制两个 ID，再执行 `pnpm db:bootstrap -- --user-id user_xxx --org-id org_xxx`。默认租户名「Epping 仓库」，角色 `tenant_admin`。角色是 `merchant_user` 时必须再给 `--merchant-name`。
- 怎么回滚：没有单独的删数据脚本。要清掉这次写入的租户，必须另经 Eddy 批准，不能靠停掉命令。

## 2026-11-10 14:53 AEDT — GitHub PR #8 Clerk 登录和租户隔离

未发布。未写易仓。迁移 `20261110040000_auth_tenancy` 已在本地应用过。这就是设计稿里的「功能 PR 4」。

- 改了什么：网页登录、API 校验令牌、表 `Tenant` / `Merchant` / `User` / `Membership`、行级权限，以及跨租户测试。`GET /health` 仍公开。应用连接用 `rma_app`，迁移用超级用户。
- 为什么：A 公司不能看到 B 公司的数据，这是后面所有功能的前提。
- 怎么用：Clerk 密钥只写在本机 `apps/web/.env.local` 和 `apps/api/.env`，不要提交。根目录 `.env` 里 `DATABASE_URL` 用 `rma_app`，`DIRECT_URL` 用 `rma`。然后 `docker compose up -d`、`pnpm install`、`pnpm db:migrate`、`pnpm test`、`pnpm dev`，打开 http://localhost:3000/sign-in 。第一次登录后还要用 PR #9 的 bootstrap 写入成员。
- 怎么回滚：先回滚仓库库位迁移，再看 `packages/db/sql/rollback/20261110040000_auth_tenancy.sql`。未批准不得执行。它会删掉租户、货主、用户和成员，并删掉角色 `rma_app`。

## 2026-11-10 14:18 AEDT — GitHub PR #7 同步 2026-11-10 确认的范围

未发布。未写易仓。未跑 DDL。只改文档。

- 改了什么：订单补件和配件入库留在第 1 阶段；故障率报表和内部报表放到第 2 阶段；WMS 回写不在 MVP，以后做成通用 API 同步；「已处理」和「已发出」是两个状态；补件号用 `REP` 独立流水；一张补件单只记一个快递单号，写在单头。
- 为什么：这些范围以前没定死，先改文档，后面按同一份做。
- 怎么用：读 `docs/design.md`、`docs/parts-replenishment.md`、`CLAUDE.md`。
- 怎么回滚：撤回该文档提交。没有数据库变更。

## 2026-11-06 22:39 AEDT — GitHub PR #6 安装 shadcn/ui

未发布。未写易仓。未跑 DDL。这不是设计稿里的「功能 PR 6」。

- 改了什么：把 Button、Card 的源码放进 `apps/web/components/ui`，并加了演示页 `/ui-demo`。全站布局加上 Geist 字体变量。
- 为什么：后面的管理页用同一套按钮和卡片，而不是再引一套组件库。
- 怎么用：`pnpm install` 后重新 `pnpm dev`，打开 http://localhost:3000/ui-demo 。应看到卡片、一段中文和「知道了」按钮。
- 怎么回滚：撤回该 PR 的前端依赖和组件文件。没有数据库变更。

## 2026-11-06 22:28 AEDT — GitHub PR #5 订单补件与配件入库设计

未发布。未写易仓。未跑 DDL。只加文档。

- 改了什么：新增 `docs/parts-replenishment.md`，说明补件单状态、建议用到的表，以及和退件拆件怎么共用记录。README 和设计稿加了链接。
- 为什么：补件和退件会共用拆件记录，先写规则，避免两套设计各写各的。
- 怎么用：读 `docs/parts-replenishment.md`。里面的表都还没建。
- 怎么回滚：删掉该文档提交。没有数据库变更。

## 2026-11-04 21:51 AEDT — GitHub PR #4 确认版功能清单与 CLAUDE.md

未发布。未写易仓。未跑 DDL。只加文档。

- 改了什么：`docs/design.md`（功能顺序、退件状态、表设计、易仓对接）和根目录 `CLAUDE.md`。
- 为什么：设计已经确认，放进仓库，后面写功能按这一份，不靠聊天记录。
- 怎么用：从 README 的链接打开这两份文件。
- 怎么回滚：撤回该文档提交。没有数据库变更。

## 2026-11-04 21:23 AEDT — GitHub PR #3 支持用 Supabase 作为云端数据库

未发布。未写易仓。没有新迁移。云端项目后来已暂停，见 `docs/HANDOFF.md`，不要现在去连。

- 改了什么：`.env.supabase.example`、`pnpm db:migrate:cloud`、`pnpm dev:cloud`。迁移走 `DIRECT_URL`，运行时走 `DATABASE_URL`（可以是连接池）。真实连接串在被 gitignore 的 `.env.supabase`，不进仓库。
- 为什么：本地 Docker 之外，还要能把同一套迁移应用到云端 Postgres。
- 怎么用：本地仍用 `.env`、`pnpm db:migrate`、`pnpm dev`。云端那套命令等项目恢复并且 Eddy 同意后再用。README 的「连接 Supabase」只说明命令形状，不包含口令。
- 怎么回滚：撤回该 PR 的配置和脚本。不要对云端库执行回滚。

## 2026-11-04 21:04 AEDT — GitHub PR #2 PostgreSQL 宿主机端口改为 15432

未发布。未写易仓。未改表结构。

- 改了什么：本机映射端口从 5432 改为 15432，容器内仍是 5432。Redis 仍是 6379。示例连接串改成 `localhost:15432`。
- 为什么：Windows 的 Hyper-V 会保留 5371–5470，绑定 5432 会失败。
- 怎么用：已有 `.env` 时把端口改成 15432，然后 `docker compose up -d`。`docker compose ps` 应看到 `0.0.0.0:15432->5432/tcp`。查看保留端口：`netsh interface ipv4 show excludedportrange protocol=tcp`。
- 怎么回滚：把 compose 和示例连接串改回 5432。在这台 Windows 上多半会再次绑端口失败，一般不要回滚。

## 2026-11-04 20:41 AEDT — GitHub PR #1 搭建多租户 RMA 项目骨架

未发布。未写易仓。迁移 `20261104090000_init` 已在本地应用过。当时只有占位表 `Organization`。

- 改了什么：pnpm workspace、Next.js Web、NestJS API（`GET /health` 和 Swagger）、Prisma、Docker Compose 里的 PostgreSQL 和 Redis、CI 的 lint 和 build。业务还没做。Redis 会启动，代码还没用它。
- 为什么：先让 Web、API 和数据库能在本机跑起来。
- 怎么用：Node.js 22、pnpm 10、Docker Desktop。`Copy-Item .env.example .env`，`pnpm install`，`docker compose up -d`，`pnpm db:migrate:deploy`，`pnpm dev`。网页 http://localhost:3000 ，健康检查 http://localhost:3001/health ，文档 http://localhost:3001/docs 。
- 怎么回滚：参考 `packages/db/sql/rollback/20261104090000_init.sql`。未批准不得执行。它只删占位表 `Organization`。整库退回要先退回后面两次迁移。
