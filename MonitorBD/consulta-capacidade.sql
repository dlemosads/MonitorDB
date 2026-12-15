/* =====================================================================================
   CAPACIDADE POR BANCO — SOMENTE LEITURA
   Rode no SSMS (Results to Grid), clique com o botão direito no resultado →
   "Copy with Headers" e cole no painel (painel.html → "Colar capacidade").

   - Apenas SELECT em views de sistema; nenhuma tabela, job ou objeto é criado.
     (A variável de tabela @usado existe só durante a execução, como qualquer variável.)
   - Precisa de VIEW SERVER STATE (para sys.dm_os_volume_stats).
   - Dica: em "Registered Servers", clique com o direito num GRUPO → New Query
     para rodar em todos os servidores de uma vez.

   disponivel_mb = espaço livre dentro dos arquivos de dados
                 + quanto os arquivos ainda podem crescer (limitado pelo MAXSIZE e pelo disco livre)
   ===================================================================================== */
SET NOCOUNT ON;
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

-- Nome do servidor como aparece no e-mail (ex.: N'dw.prd.sql.hdi.br'). Se deixar @@SERVERNAME,
-- o painel compara só a primeira parte do nome (dw.prd.sql.hdi.br ≈ DW).
DECLARE @apelido sysname = @@SERVERNAME;

DECLARE @usado TABLE (banco sysname, file_id int, usado_mb decimal(18,2));
DECLARE @db sysname, @sql nvarchar(max);

DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT name FROM sys.databases
    WHERE state_desc = 'ONLINE' AND database_id <> 2 AND HAS_DBACCESS(name) = 1;
OPEN c;
FETCH NEXT FROM c INTO @db;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'USE ' + QUOTENAME(@db) + N';
        SELECT DB_NAME(), file_id, CAST(FILEPROPERTY(name, ''SpaceUsed'') AS bigint) * 8 / 1024.0
        FROM sys.database_files WHERE type = 0;';
    BEGIN TRY
        INSERT @usado EXEC (@sql);
    END TRY
    BEGIN CATCH
    END CATCH;
    FETCH NEXT FROM c INTO @db;
END
CLOSE c;
DEALLOCATE c;

WITH arq AS (
    SELECT DB_NAME(mf.database_id)                     AS banco,
           mf.file_id,
           vs.volume_mount_point                        AS volume,
           mf.size * 8 / 1024.0                         AS alocado_mb,
           vs.available_bytes / 1048576.0               AS disco_livre_mb,
           CASE
               WHEN mf.growth = 0     THEN 0                                   -- autogrowth desligado
               WHEN mf.max_size = -1  THEN vs.available_bytes / 1048576.0      -- ilimitado: até o disco encher
               ELSE IIF((mf.max_size - mf.size) * 8 / 1024.0 < vs.available_bytes / 1048576.0,
                        (mf.max_size - mf.size) * 8 / 1024.0,
                        vs.available_bytes / 1048576.0)
           END                                          AS pode_crescer_mb
    FROM sys.master_files mf
    CROSS APPLY sys.dm_os_volume_stats(mf.database_id, mf.file_id) vs
    WHERE mf.type = 0                    -- só arquivos de dados (ROWS)
      AND mf.database_id <> 2            -- ignora tempdb
),
vol AS (   -- vários arquivos no mesmo disco não podem somar mais que o disco livre
    SELECT banco,
           IIF(SUM(pode_crescer_mb) < MAX(disco_livre_mb), SUM(pode_crescer_mb), MAX(disco_livre_mb)) AS pode_crescer_mb
    FROM arq
    GROUP BY banco, volume
),
tot AS (
    SELECT a.banco,
           SUM(a.alocado_mb)                          AS alocado_mb,
           SUM(ISNULL(u.usado_mb, a.alocado_mb))      AS usado_mb   -- sem acesso: assume arquivo cheio (pessimista)
    FROM arq a
    LEFT JOIN @usado u ON u.banco = a.banco AND u.file_id = a.file_id
    GROUP BY a.banco
)
SELECT @apelido                                              AS servidor,
       t.banco,
       CONVERT(char(10), GETDATE(), 120)                     AS data,
       CAST(t.usado_mb AS decimal(18,0))                     AS usado_mb,
       CAST(t.alocado_mb AS decimal(18,0))                   AS alocado_mb,
       CAST(t.alocado_mb - t.usado_mb + v.pode_crescer_mb AS decimal(18,0)) AS disponivel_mb
FROM tot t
JOIN (SELECT banco, SUM(pode_crescer_mb) AS pode_crescer_mb FROM vol GROUP BY banco) v ON v.banco = t.banco
ORDER BY disponivel_mb;
