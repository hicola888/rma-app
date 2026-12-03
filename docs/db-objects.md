# 数据库里实际有什么

本文只列**迁移文件里已经建出来的对象**。设计稿 `docs/design.md` 里的大部分表还没建，列在文末，不要当成已经存在。

对象的完整 SQL 在：

- `packages/db/prisma/migrations/20261104090000_init/migration.sql`
- `packages/db/prisma/migrations/20261110040000_auth_tenancy/migration.sql`
- `packages/db/prisma/migrations/20261110060000_warehouses_locations/migration.sql`

`schema.prisma` 只有表、字段和 Prisma 关系。角色、函数、授权、行级策略都只在上面的 SQL 里。所以重建必须走迁移，不能用 `prisma db push`。

回滚参考脚本在 `packages/db/sql/rollback/`。它们不接入 Prisma，未批准不得执行。

本文不写口令。本地默认账号在 `.env.example` 和迁移 SQL 里。

## 从零重建

在仓库根目录，数据库已经按下面的依赖建好时不必重来。空库时：

```powershell
docker compose up -d
pnpm db:migrate:deploy
pnpm db:bootstrap
```

`pnpm db:migrate:deploy` 按时间顺序应用三次迁移，并记下 `_prisma_migrations`（这张表是 Prisma 自己建的，不在我们的 SQL 里）。

`pnpm db:bootstrap` 不是 SQL 种子文件。它用 `DIRECT_URL` 的超级用户写入第一套业务数据，重复执行不会插出第二份：

- 租户：按 Clerk Organization ID 查找；没有名称时用「Epping 仓库」
- 用户：只按 Clerk User ID 查找或创建，不写姓名和邮箱
- 成员：默认角色 `tenant_admin`；角色是 `merchant_user` 时必须带货主名称
- 货主：只有给了货主名称才创建，代码是名称里的空格换成 `-`
- 仓库：名称「Epping」，代码 `EPP`。已经存在则不改名

本地应用连接要用 `rma_app`（`DATABASE_URL`）。迁移和 bootstrap 用超级用户（`DIRECT_URL`）。超级用户会绕过行级权限。

## 依赖关系

从先到后：

1. `public` schema（PostgreSQL 自带；第一条迁移只做了 `CREATE SCHEMA IF NOT EXISTS`）
2. 占位表 `Organization`（不依赖别的业务表，也没有行级权限）
3. 枚举 `MembershipRole`
4. 表 `Tenant`、`User`（彼此不引用）
5. 表 `Merchant`（外键到 `Tenant`）
6. 表 `Membership`（外键到 `User`、`Tenant`、可空的 `Merchant`），以及检查约束
7. 角色 `rma_app`、函数、授权
8. `Tenant` / `Merchant` / `User` / `Membership` 的行级策略（策略依赖函数 `app_current_setting`）
9. 枚举 `LocationType`
10. 表 `Warehouse`（外键到 `Tenant`）
11. 表 `Location`（外键只到 `Warehouse`，`tenantId` 没有外键）
12. 仓库和库位的行级策略；同时换成 `User` 的四条分策略

退回时从新到旧，见回滚目录的 README。

## 枚举

| 名称             | 值                                                                         | 来源           |
| ---------------- | -------------------------------------------------------------------------- | -------------- |
| `MembershipRole` | `tenant_admin`、`tenant_staff`、`merchant_user`                            | 登录与租户迁移 |
| `LocationType`   | `receiving`、`inspection`、`quarantine`、`storage`、`floor_stock`、`parts` | 仓库库位迁移   |

页面上的中文（收货区、待检区等）不在数据库里，只在程序里对照。

## 表

都在 schema `public`。主键都是 `TEXT`。业务表的 id 由程序生成（Prisma 里是 uuid），占位表 `Organization` 的 id 在程序里是 cuid。迁移 SQL 本身没有 id 默认值。

### Organization

占位表，没有租户隔离。业务不要再用它。

| 列                        | 说明       |
| ------------------------- | ---------- |
| `id`                      | 主键       |
| `name`                    | 必填       |
| `slug`                    | 必填，唯一 |
| `createdAt` / `updatedAt` | 时间       |

索引：`Organization_pkey`，唯一索引 `Organization_slug_key`。无外键，无行级策略。

### Tenant

一个 3PL 公司。Clerk 的 Organization ID 记在 `clerkOrgId`。

列：`id`、`name`、`clerkOrgId`（唯一）、`createdAt`、`updatedAt`。

索引：`Tenant_pkey`，唯一索引 `Tenant_clerkOrgId_key`。

### Merchant

货主，属于一个租户。

列：`id`、`tenantId`、`name`、`code`、`createdAt`、`updatedAt`。

索引：`Merchant_pkey`，`Merchant_tenantId_idx`，唯一 `(tenantId, code)` 即 `Merchant_tenantId_code_key`。

外键：`Merchant_tenantId_fkey` → `Tenant.id`，删除租户时连带删除。

### User

登录身份。和 Clerk 用户一一对应。

列：`id`、`clerkUserId`（唯一）、`email`（可空）、`name`（可空）、`createdAt`、`updatedAt`。

索引：`User_pkey`，唯一索引 `User_clerkUserId_key`。无外键。

### Membership

一个人在一个租户里的角色。同一个用户在同一个租户只能有一行。

列：`id`、`userId`、`tenantId`、`merchantId`（可空）、`role`、`createdAt`。没有 `updatedAt`。

索引：`Membership_pkey`，`Membership_tenantId_idx`，`Membership_merchantId_idx`，唯一 `(userId, tenantId)`。

外键：

- `Membership_userId_fkey` → `User.id`
- `Membership_tenantId_fkey` → `Tenant.id`
- `Membership_merchantId_fkey` → `Merchant.id`（可空）

三处都是删除父行时连带删除。

检查约束 `Membership_merchant_user_requires_merchant`：角色是 `merchant_user` 时 `merchantId` 不能空。

### Warehouse

仓库。代码在同一个租户里不能重复。

列：`id`、`tenantId`、`name`、`code`、`address`（可空）、`active`（默认 true）、`createdAt`、`updatedAt`。

索引：`Warehouse_pkey`，`Warehouse_tenantId_idx`，唯一 `(tenantId, code)`。

外键：`Warehouse_tenantId_fkey` → `Tenant.id`，删除租户时连带删除。

### Location

库位。代码在同一个仓库里不能重复。

列：`id`、`tenantId`、`warehouseId`、`code`、`type`、`active`（默认 true）、`createdAt`、`updatedAt`。

索引：`Location_pkey`，`Location_tenantId_idx`，唯一 `(warehouseId, code)`。

外键：只有 `Location_warehouseId_fkey` → `Warehouse.id`。`tenantId` **没有**外键。这是已知缺口，见 `docs/HANDOFF.md`。

## 函数

| 函数                              | 作用                                                                            | 谁可以执行                         |
| --------------------------------- | ------------------------------------------------------------------------------- | ---------------------------------- |
| `app_current_setting(text)`       | 读取 `app.tenant_id` 这类会话变量；没设置时当空                                 | `rma_app`。`PUBLIC` 没有被单独收回 |
| `app_find_membership(text, text)` | 用 Clerk 用户 ID 和组织 ID 查出成员。`SECURITY DEFINER`，`search_path = public` | 先收回 `PUBLIC`，再授给 `rma_app`  |

行级策略依赖 `app_current_setting`。登录时查成员依赖 `app_find_membership`，因为那时还不知道租户，不能先套行级策略。

## 角色和授权

迁移会建登录角色 `rma_app`：不是超级用户，不能绕过行级权限（`NOSUPERUSER NOBYPASSRLS`）。已存在则不重复建。

授权：

- 当前库的 `CONNECT`
- schema `public` 的 `USAGE`
- 当时已有表的 `SELECT` / `INSERT` / `UPDATE` / `DELETE`（含占位表 `Organization`）
- 以后由迁移用户新建的表，默认也把这四项授给 `rma_app`
- 仓库库位迁移再明确授一次 `Warehouse` 和 `Location`

本地 Docker 里的超级用户会绕过行级权限。API 不能用那个账号。

## 行级策略

表都是 `ENABLE` 并且 `FORCE`。表主也躲不开。`Organization` 没有策略。

当前生效的是三次迁移都跑完之后的样子：

| 策略                   | 表           | 命令 | 规则                                                                                                                   |
| ---------------------- | ------------ | ---- | ---------------------------------------------------------------------------------------------------------------------- |
| `tenant_isolation`     | `Tenant`     | 全部 | 行的 id 等于 `app.tenant_id`                                                                                           |
| `merchant_isolation`   | `Merchant`   | 全部 | 属于当前租户；若设置了 `app.merchant_id`，还要是那一个货主                                                             |
| `membership_isolation` | `Membership` | 全部 | 属于当前租户。读的时候，没设货主、或成员属于该货主、或就是当前用户，都能看见。写的时候，设了货主就只能写这个货主的成员 |
| `user_select`          | `User`       | 只读 | 自己；或者当前不是货主账号，且这个人在当前租户有成员身份（这样员工名单才能看到同事姓名）                               |
| `user_write`           | `User`       | 插入 | 只能插入自己的 id                                                                                                      |
| `user_update`          | `User`       | 更新 | 只能改自己                                                                                                             |
| `user_delete`          | `User`       | 删除 | 只能删自己                                                                                                             |
| `warehouse_isolation`  | `Warehouse`  | 全部 | `tenantId` 等于 `app.tenant_id`                                                                                        |
| `location_isolation`   | `Location`   | 全部 | `tenantId` 等于 `app.tenant_id`                                                                                        |

登录与租户迁移原先在 `User` 上建的是一条 `user_isolation`（全部命令，只能看见自己）。仓库库位迁移删掉了它，换成上面四条。回滚仓库库位时会把 `user_isolation` 建回去。

会话变量由程序在每次请求的事务里用 `set_config(..., true)` 设置，只活在这个事务里：`app.tenant_id`、`app.merchant_id`、`app.user_id`。租户管理员和员工的 `app.merchant_id` 是空的。

## 没有的对象

迁移里没有视图、触发器、存储过程、序列。没有单独的 SQL 种子文件。

## 设计稿里还没建的表

`docs/design.md` 写了，但三次迁移都没有建：

`MerchantUser`、`Product`、`MerchantRule`、`Integration`、`ReturnOrder`、`Parcel`、`UnmatchedParcel`、`ReturnItem`、`Inspection`、`InspectionPhoto`、`Disposition`、`InventoryMovement`、`BillableEvent`、`AuditLog`、`ApiKey`。

`docs/parts-replenishment.md` 建议过、同样没建：

`PartsOrder`、`PartsOrderLine`、`Part`、`PartInventory`、`PartMovement`、`DisassemblyRecord`。

已经建了的 `Tenant`、`Warehouse`、`Location`、`User`、`Merchant` 和设计稿同名，但字段并不一样。例如库里的仓库有地址和启用标志，设计稿写的是时区；库里的员工身份在 `Membership` 上，不是设计稿那张带 `tenantId` 的 `User`。以迁移为准，不要按设计稿的字段去查现库。

## 完成前自查

- 变更说明在 `CHANGELOG.md`，交接在 `docs/HANDOFF.md`
- 已建对象的完整 SQL 在上面三份迁移里，能按「从零重建」再搭出来
- 依赖和「还没建」的表写在本文
- 回滚脚本只作参考，sha256 在 `packages/db/sql/rollback/README.md`
- 这次没有执行任何 SQL，没有连接 Supabase
