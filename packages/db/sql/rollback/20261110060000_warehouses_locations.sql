-- 参考回滚脚本，不是 Prisma 迁移。
-- 未经 Eddy 本人批准，不得执行。
-- 按通用规范 5.4：真要执行时，只能由 @database 执行，并且 Eddy 先核对本文 sha256。
-- 本文件不更新 _prisma_migrations。它只把数据库对象退回到「登录与租户迁移已应用、仓库库位迁移尚未应用」的状态。
-- 必须在 20261110040000_auth_tenancy 的回滚之前执行。
-- 会删除 Warehouse、Location 里的全部数据。

DROP POLICY location_isolation ON "Location";
DROP POLICY warehouse_isolation ON "Warehouse";

DROP POLICY user_select ON "User";
DROP POLICY user_write ON "User";
DROP POLICY user_update ON "User";
DROP POLICY user_delete ON "User";

-- 仓库库位迁移删掉了原来的 user_isolation。回滚时按当时的定义建回去。
CREATE POLICY user_isolation ON "User"
    FOR ALL
    USING (id = app_current_setting('app.user_id'))
    WITH CHECK (id = app_current_setting('app.user_id'));

DROP TABLE "Location";
DROP TABLE "Warehouse";

DROP TYPE "LocationType";
