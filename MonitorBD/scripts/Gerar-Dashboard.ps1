<#
.SYNOPSIS
  Compara o snapshot mais recente com o de N dias atrás e gera dashboard\dados.js.

.DESCRIPTION
  Roda 100% local: lê os CSVs de data\snapshots e não acessa o SQL Server.
  O painel (dashboard\index.html) lê o dados.js; por isso abre direto do disco, sem servidor web.
#>
[CmdletBinding()]
param(
    [string]$Raiz = (Split-Path $PSScriptRoot -Parent)
)

$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture

$cfg     = Get-Content (Join-Path $Raiz 'config\servidores.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$dirSnap = Join-Path $Raiz 'data\snapshots'
$saida   = Join-Path $Raiz 'dashboard\dados.js'

$snaps = @(Get-ChildItem $dirSnap -Filter 'snapshot_*.csv' -ErrorAction SilentlyContinue | Sort-Object Name)
if ($snaps.Count -eq 0) { throw 'Nenhum snapshot em data\snapshots. Rode scripts\Coletar-Snapshot.ps1 primeiro.' }

function Get-DataSnapshot($arq) {
    [datetime]::ParseExact(($arq.BaseName -replace '^snapshot_', ''), 'yyyyMMdd_HHmmss', $inv)
}

function Read-Snapshot($arq) {
    $mapa = @{}
    foreach ($r in (Import-Csv $arq.FullName -Delimiter ';' -Encoding UTF8)) {
        $mapa["$($r.Servidor)|$($r.Banco)|$($r.Schema)|$($r.Tabela)"] = $r
    }
    $mapa
}

# ---------------------------------------------------------------- escolhe snapshot atual e base de comparação
$atualArq  = $snaps[-1]
$atualData = Get-DataSnapshot $atualArq
$alvo      = $atualData.AddDays(-[double]$cfg.diasComparacao).AddHours(2)   # 2h de tolerância p/ atrasos do agendamento
$anteriores = @($snaps | Select-Object -SkipLast 1)
$baseArq   = $anteriores | Where-Object { (Get-DataSnapshot $_) -le $alvo } | Select-Object -Last 1
if (-not $baseArq -and $anteriores.Count) { $baseArq = $anteriores[-1] }   # ainda não há N dias de histórico

$atual = Read-Snapshot $atualArq
$base  = if ($baseArq) { Read-Snapshot $baseArq } else { @{} }

# bancos presentes na base: evita marcar um banco inteiro como "novo" quando ele falhou na coleta anterior
$bancosNaBase = @{}
foreach ($v in $base.Values) { $bancosNaBase["$($v.Servidor)|$($v.Banco)"] = $true }

# ---------------------------------------------------------------- calcula crescimento
$minLin = [long]$cfg.minimoLinhasExibir
$minMB  = [double]$cfg.minimoMBExibir
$tabelas = New-Object System.Collections.Generic.List[object]

if ($baseArq) {
    foreach ($k in $atual.Keys) {
        $a = $atual[$k]
        if (-not $bancosNaBase.ContainsKey("$($a.Servidor)|$($a.Banco)")) { continue }

        $linA = [long]$a.Linhas
        $mbA  = [double]::Parse($a.ReservadoMB, $inv)
        $b    = $base[$k]
        $linB = if ($b) { [long]$b.Linhas } else { 0 }
        $mbB  = if ($b) { [double]::Parse($b.ReservadoMB, $inv) } else { 0 }

        $dLin = $linA - $linB
        $dMB  = [math]::Round($mbA - $mbB, 1)
        if ([math]::Abs($dLin) -lt $minLin -and [math]::Abs($dMB) -lt $minMB) { continue }

        $tabelas.Add([ordered]@{
            servidor    = $a.Servidor
            banco       = $a.Banco
            schema      = $a.Schema
            tabela      = $a.Tabela
            crescLinhas = $dLin
            crescMB     = $dMB
            linhas      = $linA
            reservadoMB = [math]::Round($mbA, 1)
            nova        = [bool](-not $b)
        })
    }
}

# ---------------------------------------------------------------- histórico de totais por servidor (para o gráfico de tendência)
$historico = @()
$arqHist = Join-Path $Raiz 'data\historico_totais.csv'
if (Test-Path $arqHist) {
    $pontos = [int]$cfg.pontosHistorico
    $historico = @(Import-Csv $arqHist -Delimiter ';' -Encoding UTF8 |
        Group-Object Data | Sort-Object Name | Select-Object -Last $pontos | ForEach-Object {
            $porServidor = @{}
            foreach ($r in $_.Group) { $porServidor[$r.Servidor] = [math]::Round([double]::Parse($r.TotalMB, $inv), 1) }
            [ordered]@{ data = ([datetime]$_.Name).ToString('yyyy-MM-dd HH:mm'); porServidor = $porServidor }
        })
}

# ---------------------------------------------------------------- erros da última coleta
$erros = @()
$arqErros = Join-Path $dirSnap ($atualArq.Name -replace '^snapshot_', 'erros_')
if (Test-Path $arqErros) {
    $erros = @(Import-Csv $arqErros -Delimiter ';' -Encoding UTF8 | ForEach-Object {
        [ordered]@{ servidor = $_.Servidor; banco = $_.Banco; mensagem = $_.Mensagem }
    })
}

# ---------------------------------------------------------------- grava dados.js
$dados = [ordered]@{
    origem        = 'coleta'
    geradoEm      = (Get-Date).ToString('yyyy-MM-dd HH:mm')
    snapshotAtual = $atualData.ToString('yyyy-MM-dd HH:mm')
    snapshotBase  = if ($baseArq) { (Get-DataSnapshot $baseArq).ToString('yyyy-MM-dd HH:mm') } else { $null }
    limites       = [ordered]@{ linhas = [long]$cfg.limiteLinhas; mb = [double]$cfg.limiteMB }
    servidores    = @($cfg.servidores | ForEach-Object { $_.nome })
    tabelas       = $tabelas.ToArray()
    historico     = $historico
    erros         = $erros
}

$json = ConvertTo-Json $dados -Depth 6 -Compress
[IO.File]::WriteAllText($saida, "window.MONITOR_DADOS = $json;", (New-Object Text.UTF8Encoding($false)))
Write-Host ("dados.js gerado: {0} tabelas com crescimento relevante | atual {1} x base {2}" -f `
    $tabelas.Count, $dados.snapshotAtual, $(if ($dados.snapshotBase) { $dados.snapshotBase } else { '(nenhuma)' }))
