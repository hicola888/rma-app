# 交接

- 更新时间：2026-12-04 06:06 AEDT（Australia/Sydney）
- 当前主干：`main`，最新提交 `a7f388c`（Merge pull request #12，批量导入导出）
- 本文件所在改动：文档和回滚参考脚本，尚未合并，不改变程序
- 预览 / 生产：都没有。没有部署，也没有 BUILD_TAG
- 发布：没有
- 合并 GitHub `main`：没有（本轮只开 PR）
- 把 Retool 的 merge 推到 GitHub：没有
- 写易仓：没有
- 改 APPOPTION：没有
- 执行 DDL：没有。没有跑迁移，没有连接 Supabase

待批准的后端函数：无。这不是 Retool 应用。

## 现在做到哪

已经在 `main` 上：

- 工程骨架、本机 Postgres 端口 15432、Supabase 的连接方式（只是命令和示例，云端项目已暂停）
- 设计文档 `docs/design.md`、补件设计 `docs/parts-replenishment.md`、`CLAUDE.md`
- shadcn/ui 的 Button 和 Card
- Clerk 登录、租户 / 货主 / 用户 / 成员，以及按 `app.tenant_id` 的行级权限
- `pnpm db:bootstrap`，以及 `/me` 显示数据库里的租户和角色
- 仓库、库位、员工页面。管理员可改，员工只读，商家用户 403
- 仓库和库位的批量导入导出；员工只能导出

## 下一步

做设计稿第 3 节的「功能 PR 6」：货主和 SKU 主数据（含 CSV 导入），唯一键是租户 + 货主 + SKU。

这不是 GitHub PR #6。GitHub PR #6 已经是安装 shadcn/ui。编号对照见 `CHANGELOG.md` 开头。

## 已知问题

- `Location.tenantId` 有列、有索引、有行级策略，但**没有**指向 `Tenant` 的外键。库位只通过 `warehouseId` 连到仓库，仓库才连到租户。
- 占位表 `Organization` 还在。业务租户用的是 `Tenant`。不要把这两张表当成同一张。
- `pnpm db:bootstrap` 只按 Clerk User ID 写入 `User`，不保存姓名和邮箱。用户行上的 `name`、`email` 会是空的，除非别处再写。
- 角色 `rma_app`、函数 `app_current_setting` / `app_find_membership`、授权和行级策略都只写在迁移 SQL 里，不在 `schema.prisma`。从零重建必须用 `pnpm db:migrate:deploy`（或 `pnpm db:migrate`）。不要用 `prisma db push`，否则这些对象不会出现。
- Supabase 项目 `rma-app` 在 `ap-southeast-1`，并且已暂停。README 里写 Sydney 区域主机名一般带 `ap-southeast-2`，和这个已暂停项目不一致。本轮没有去连它，也不要为了核对去打开它。
- 还没有 rma-app 自己的 MCP。按规范 5.12，以后若要做，计划地址是 `https://mcp.salesbay.live/rma-app/mcp`，现在没部署。`https://rma.salesbay.live/mcp` 属于另一边的 Retool 应用 rma-react，不是这个仓库。

## 本轮决定

Eddy 批准：这一轮只加文档和回滚参考脚本，不改 `schema.prisma`、不改已有迁移、不改程序、不跑迁移、不连 Supabase、不部署、不写密钥。

回滚 SQL 在 `packages/db/sql/rollback/`。未批准不得执行。真要执行只能走 @database，并且 Eddy 先核对 sha256（规范 5.4）。

## 接手时先读

1. 仓库根目录 `CLAUDE.md`
2. 本文件
3. `CHANGELOG.md`
4. `docs/design.md` 和 `docs/db-objects.md`
