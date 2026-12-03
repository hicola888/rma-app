-- 参考回滚脚本，不是 Prisma 迁移。
-- 未经 Eddy 本人批准，不得执行。
-- 按通用规范 5.4：真要执行时，只能由 @database 执行，并且 Eddy 先核对本文 sha256。
-- 本文件不更新 _prisma_migrations。它只撤销「登录与租户」这次迁移建出的对象。
-- 必须先执行 20261110060000_warehouses_locations 的回滚，否则 Warehouse 仍引用 Tenant，删表会失败。
-- 会删除 Tenant、Merchant、User、Membership 里的全部数据。
-- 收回默认权限和删除角色 rma_app 时，要用当初跑迁移的超级用户（本地是 .env 里的 DIRECT_URL），不要用 rma_app 自己。

DROP POLICY membership_isolation ON "Membership";
DROP POLICY merchant_isolation ON "Merchant";
DROP POLICY user_isolation ON "User";
DROP POLICY tenant_isolation ON "Tenant";

DROP FUNCTION app_find_membership(text, text);
DROP FUNCTION app_current_setting(text);

DROP TABLE "Membership";
DROP TABLE "Merchant";
DROP TABLE "User";
DROP TABLE "Tenant";

DROP TYPE "MembershipRole";

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM rma_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE SELECT, INSERT, UPDATE, DELETE ON TABLES FROM rma_app;
REVOKE USAGE ON SCHEMA public FROM rma_app;

DO $$
BEGIN
    EXECUTE format('REVOKE CONNECT ON DATABASE %I FROM rma_app', current_database());
END
$$;

DROP ROLE rma_app;
