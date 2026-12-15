<#
.SYNOPSIS
  Tira uma "foto" (snapshot) do tamanho de todas as tabelas de cada servidor configurado.

.DESCRIPTION
  SOMENTE LEITURA. Nada é criado ou alterado no SQL Server:
    - apenas SELECT em views de catálogo (sys.databases, sys.tables, sys.partitions, sys.allocation_units);
    - READ UNCOMMITTED + LOCK_TIMEOUT para nunca ficar bloqueado nem bloquear ninguém;
    - usa System.Data.SqlClient, que já vem no Windows (.NET Framework) — nada para instalar.

  O resultado fica em arquivos locais:
    data\snapshots\snapshot_AAAAMMDD_HHMMSS.csv   (uma linha por tabela)
    data\snapshots\erros_AAAAMMDD_HHMMSS.csv      (servidores/bancos que falharam, se houver)
    data\historico_totais.csv                    (total reservado por servidor a cada coleta)

  Autenticação: Windows (Integrated Security) com o usuário que executa o script.
  Permissão necessária: login com acesso aos bancos (metadados visíveis). Não precisa de VIEW SERVER STATE.
#>
[CmdletBinding()]
param(
    [string]$Raiz = (Split-Path $PSScriptRoot -Parent)
)

$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture

$cfg      = Get-Content (Join-Path $Raiz 'config\servidores.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$dirSnap  = Join-Path $Raiz 'data\snapshots'
$dirLog   = Join-Path $Raiz 'data\logs'
New-Item -ItemType Directory -Force -Path $dirSnap, $dirLog | Out-Null

$agora    = Get-Date
$carimbo  = $agora.ToString('yyyyMMdd_HHmmss')
$arqLog   = Join-Path $dirLog ("coleta_{0}.log" -f $agora.ToString('yyyyMMdd'))
$timeout  = if ($cfg.timeoutConsultaSeg) { [int]$cfg.timeoutConsultaSeg } else { 120 }

function Write-Log([string]$msg) {
    $linha = '{0}  {1}' -f (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'), $msg
    Write-Host $linha
    Add-Content -Path $arqLog -Value $linha -Encoding UTF8
}

# ---------------------------------------------------------------- consultas (somente SELECT)
$sqlSessao = 'SET NOCOUNT ON; SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED; SET LOCK_TIMEOUT 10000;'

$sqlBancos = @'
SELECT name
FROM sys.databases
WHERE state_desc = 'ONLINE'
  AND database_id > 4                -- ignora master, tempdb, model, msdb
  AND source_database_id IS NULL     -- ignora database snapshots
  AND HAS_DBACCESS(name) = 1         -- só bancos que o login consegue abrir
ORDER BY name;
'@

# Linhas: só heap/clustered (index_id 0/1) para não contar índices duas vezes.
# Reservado: todas as allocation units (dados, LOB, row-overflow, índices) = mesmo critério do sp_spaceused "reserved".
$sqlTabelas = @'
WITH linhas AS (
    SELECT object_id, SUM(rows) AS qtd
    FROM sys.partitions
    WHERE index_id IN (0, 1)
    GROUP BY object_id
), paginas AS (
    SELECT p.object_id, SUM(au.total_pages) AS qtd
    FROM sys.partitions p
    JOIN sys.allocation_units au ON au.container_id = p.partition_id
    GROUP BY p.object_id
)
SELECT s.name                                   AS SchemaName,
       t.name                                   AS TableName,
       ISNULL(l.qtd, 0)                         AS Linhas,
       CAST(ISNULL(pg.qtd, 0) * 8 / 1024.0 AS decimal(18, 2)) AS ReservadoMB
FROM sys.tables t
JOIN sys.schemas s   ON s.schema_id = t.schema_id
LEFT JOIN linhas l   ON l.object_id  = t.object_id
LEFT JOIN paginas pg ON pg.object_id = t.object_id
WHERE t.is_ms_shipped = 0;
'@

function Invoke-Consulta($Conexao, [string]$Sql) {
    $cmd = $Conexao.CreateCommand()
    $cmd.CommandText    = $sqlSessao + "`n" + $Sql
    $cmd.CommandTimeout = $timeout
    $tabela = New-Object System.Data.DataTable
    $leitor = $cmd.ExecuteReader()
    try { $tabela.Load($leitor) } finally { $leitor.Dispose(); $cmd.Dispose() }
    , $tabela
}

# ---------------------------------------------------------------- coleta
$resultado = New-Object System.Collections.Generic.List[object]
$erros     = New-Object System.Collections.Generic.List[object]
$totais    = New-Object System.Collections.Generic.List[object]

Write-Log "Início da coleta ($($cfg.servidores.Count) servidores)"

foreach ($srv in $cfg.servidores) {
    $nome     = $srv.nome
    $ignorar  = @($srv.ignorarBancos)
    $somente  = @($srv.bancos) | Where-Object { $_ }
    $totalMB  = 0.0
    $conexao  = New-Object System.Data.SqlClient.SqlConnection
    $conexao.ConnectionString = "Server=$nome;Database=master;Integrated Security=SSPI;Connect Timeout=15;Application Name=MonitorBD (somente leitura)"

    try {
        $conexao.Open()
        $bancos = (Invoke-Consulta $conexao $sqlBancos).Rows | ForEach-Object { $_.name }
        if ($somente) { $bancos = $bancos | Where-Object { $somente -contains $_ } }
        $bancos = $bancos | Where-Object { $ignorar -notcontains $_ }

        foreach ($db in $bancos) {
            try {
                $conexao.ChangeDatabase($db)
                foreach ($r in (Invoke-Consulta $conexao $sqlTabelas).Rows) {
                    $mb = [double]$r.ReservadoMB
                    $totalMB += $mb
                    $resultado.Add([pscustomobject]@{
                        Servidor    = $nome
                        Banco       = $db
                        Schema      = $r.SchemaName
                        Tabela      = $r.TableName
                        Linhas      = ([long]$r.Linhas).ToString($inv)
                        ReservadoMB = $mb.ToString('0.##', $inv)
                    })
                }
            }
            catch {
                $erros.Add([pscustomobject]@{ Servidor = $nome; Banco = $db; Mensagem = $_.Exception.Message })
                Write-Log "  [ERRO] $nome/$db : $($_.Exception.Message)"
            }
        }
        $totais.Add([pscustomobject]@{
            Data = $agora.ToString('yyyy-MM-dd HH:mm:ss'); Servidor = $nome; TotalMB = $totalMB.ToString('0.##', $inv)
        })
        Write-Log ("  OK  {0}: {1} bancos" -f $nome, @($bancos).Count)
    }
    catch {
        $erros.Add([pscustomobject]@{ Servidor = $nome; Banco = ''; Mensagem = $_.Exception.Message })
        Write-Log "  [ERRO] $nome : $($_.Exception.Message)"
    }
    finally {
        $conexao.Dispose()
    }
}

# ---------------------------------------------------------------- gravação (arquivo temporário + renomear = nunca fica um CSV pela metade)
if ($resultado.Count -gt 0) {
    $final = Join-Path $dirSnap "snapshot_$carimbo.csv"
    $tmp   = "$final.tmp"
    $resultado | Export-Csv -Path $tmp -Delimiter ';' -NoTypeInformation -Encoding UTF8
    Move-Item $tmp $final -Force

    $arqHist = Join-Path $Raiz 'data\historico_totais.csv'
    if (Test-Path $arqHist) { $totais | Export-Csv $arqHist -Delimiter ';' -NoTypeInformation -Encoding UTF8 -Append }
    else                    { $totais | Export-Csv $arqHist -Delimiter ';' -NoTypeInformation -Encoding UTF8 }
    Write-Log "Snapshot gravado: $final ($($resultado.Count) tabelas)"
}
else {
    Write-Log 'Nenhuma tabela coletada — snapshot não gravado.'
}

if ($erros.Count -gt 0) {
    $erros | Export-Csv -Path (Join-Path $dirSnap "erros_$carimbo.csv") -Delimiter ';' -NoTypeInformation -Encoding UTF8
}

# ---------------------------------------------------------------- limpeza local (apenas arquivos desta pasta)
if ($cfg.retencaoDias -gt 0) {
    $limite = $agora.AddDays(-[int]$cfg.retencaoDias)
    Get-ChildItem $dirSnap -File | Where-Object { $_.LastWriteTime -lt $limite } | Remove-Item -Force
}

Write-Log "Fim da coleta ($($erros.Count) erro(s))"
