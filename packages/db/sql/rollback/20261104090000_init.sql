-- 参考回滚脚本，不是 Prisma 迁移。
-- 未经 Eddy 本人批准，不得执行。
-- 按通用规范 5.4：真要执行时，只能由 @database 执行，并且 Eddy 先核对本文 sha256。
-- 本文件不更新 _prisma_migrations。它只撤销第一条迁移里的占位表 Organization。
-- 必须先执行后面两次迁移的回滚。public 这个 schema 是 PostgreSQL 自带的，这里不删除。
-- 会删除 Organization 里的全部数据。

DROP TABLE "Organization";
