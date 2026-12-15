/* =====================================================================================
   COLETA DBA — SOMENTE LEITURA                                   (para o painel.html)
   -------------------------------------------------------------------------------------
   Uma linha por arquivo (dados e log) de cada banco: tamanho, uso, autogrowth, MAXSIZE,
   disco, recovery model, motivo do log não liberar espaço e último backup.

   COMO USAR
     1. Rode no SSMS (Results to Grid). Em "Registered Servers" você pode rodar num GRUPO
        (botão direito no grupo → New Query) para pegar todos os servidores de uma vez.
     2. Clique com o botão direito no resultado → "Copy with Headers".
     3. No painel: "Importar" → cole em "Coleta" → Importar coleta.
     Pode importar servidor por servidor: cada importação atualiza só os servidores colados.

   SEGURANÇA
     - Apenas SELECT em views de sistema e em msdb.dbo.backupset. Nada é criado ou alterado.
       (A variável de tabela @usado existe só durante a execução, como qualquer variável.)
     - Permissões: VIEW SERVER STATE (sys.dm_os_volume_stats) e leitura em msdb.dbo.backupset.
     - Ignora tempdb, bancos offline, read-only, database snapshots e sem acesso.
   ===================================================================================== */
SET NOCOUNT ON;
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET LOCK_TIMEOUT 10000;

-- Nome do servidor como aparece no e-mail (ex.: N'dw.prd.sql.hdi.br').
-- Se deixar @@SERVERNAME, o painel compara só a 1ª parte do nome (dw.prd.sql.hdi.br = DW).
DECLARE @apelido sysname = @@SERVERNAME;

------------------------------------------------------------------ espaço usado dentro de cada arquivo
DECLARE @usado TABLE (database_id int, file_id int, usado_mb decimal(18,2));
DECLARE @db sysname, @sql nvarchar(max);

DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT name FROM sys.databases
    WHERE state_desc = 'ONLINE' AND database_id <> 2 AND is_read_only = 0
      AND source_database_id IS NULL AND HAS_DBACCESS(name) = 1;
OPEN c;
FETCH NEXT FROM c INTO @db;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'USE ' + QUOTENAME(@db) + N';
        SELECT DB_ID(), file_id, CAST(FILEPROPERTY(name, ''SpaceUsed'') AS bigint) * 8 / 1024.0
        FROM sys.database_files WHERE type IN (0, 1);';
    BEGIN TRY
        INSERT @usado EXEC (@sql);
    END TRY
    BEGIN CATCH
    END CATCH;
    FETCH NEXT FROM c INTO @db;
END
CLOSE c;
DEALLOCATE c;

------------------------------------------------------------------ resultado (copiar com cabeçalho)
WITH bkp AS (
    SELECT database_name,
           MAX(CASE WHEN type = 'D' THEN backup_finish_date END) AS ultimo_full,
           MAX(CASE WHEN type = 'L' THEN backup_finish_date END) AS ultimo_log
    FROM msdb.dbo.backupset
    WHERE backup_finish_date > DATEADD(DAY, -35, GETDATE())
    GROUP BY database_name
)
SELECT
    @apelido                                                        AS servidor,
    d.name                                                          AS banco,
    CONVERT(char(16), GETDATE(), 120)                               AS data_coleta,
    d.recovery_model_desc                                           AS recovery,
    d.log_reuse_wait_desc                                           AS log_reuse_wait,
    IIF(d.replica_id IS NULL, 'NAO', 'SIM')                         AS em_ag,
    CONVERT(char(16), b.ultimo_full, 120)                           AS ultimo_full,
    CONVERT(char(16), b.ultimo_log, 120)                            AS ultimo_log,
    mf.name                                                         AS arquivo,
    IIF(mf.type = 1, 'LOG', 'DADOS')                                AS tipo,
    vs.volume_mount_point                                           AS volume,
    CAST(CAST(mf.size AS bigint) * 8 / 1024.0 AS decimal(18,0))     AS tamanho_mb,
    CAST(u.usado_mb AS decimal(18,0))                               AS usado_mb,
    CASE WHEN mf.growth = 0 THEN 'DESLIGADO'
         WHEN mf.is_percent_growth = 1 THEN 'PERCENT'
         ELSE 'MB' END                                              AS crescimento_tipo,
    CASE WHEN mf.growth = 0 THEN 0
         WHEN mf.is_percent_growth = 1 THEN mf.growth
         ELSE CAST(CAST(mf.growth AS bigint) * 8 / 1024.0 AS decimal(18,0)) END AS crescimento_valor,
    CAST(CASE WHEN mf.growth = 0 THEN 0
              WHEN mf.is_percent_growth = 1 THEN CAST(mf.size AS bigint) * 8 / 1024.0 * mf.growth / 100
              ELSE CAST(mf.growth AS bigint) * 8 / 1024.0 END AS decimal(18,0)) AS proximo_incremento_mb,
    CASE WHEN mf.max_size = -1 THEN -1
         ELSE CAST(CAST(mf.max_size AS bigint) * 8 / 1024.0 AS decimal(18,0)) END AS max_mb,
    CAST(vs.total_bytes / 1048576.0 AS decimal(18,0))               AS disco_total_mb,
    CAST(vs.available_bytes / 1048576.0 AS decimal(18,0))           AS disco_livre_mb
FROM sys.databases d
JOIN sys.master_files mf ON mf.database_id = d.database_id AND mf.type IN (0, 1)
CROSS APPLY sys.dm_os_volume_stats(mf.database_id, mf.file_id) vs
LEFT JOIN @usado u ON u.database_id = mf.database_id AND u.file_id = mf.file_id
LEFT JOIN bkp b    ON b.database_name = d.name
WHERE d.database_id <> 2
  AND d.state_desc = 'ONLINE'
  AND d.is_read_only = 0
  AND d.source_database_id IS NULL
ORDER BY d.name, mf.type, mf.file_id;
