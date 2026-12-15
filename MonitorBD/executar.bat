@echo off
REM Coleta (somente leitura) + gera o painel + abre no navegador.
REM Uso agendado (sem abrir o navegador):  executar.bat /silencioso
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\Coletar-Snapshot.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\Gerar-Dashboard.ps1"
if /i not "%~1"=="/silencioso" start "" "dashboard\index.html"
