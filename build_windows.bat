@echo off
REM ============================================================================
REM Gera o executavel Windows (cbf-calendario.exe).
REM
REM Pre-requisitos (rodar NO WINDOWS):
REM   1. Instalar o Ruby+Devkit via RubyInstaller (https://rubyinstaller.org)
REM      Versao recomendada: Ruby 3.x (x64) com MSYS2/DevKit.
REM   2. Na pasta do projeto, instalar as dependencias: bundle install
REM
REM Uso:
REM   build_windows.bat            (usa a versao padrao 1.0.0)
REM   build_windows.bat 1.2.0      (define a versao do executavel)
REM
REM Opcional: instalar o rcedit para gravar os metadados (Propriedades > Detalhes)
REM   choco install rcedit -y
REM ============================================================================

setlocal

REM Versao do app: usa o 1o argumento ou 1.0.0 por padrao.
set "APP_VERSION=%~1"
if "%APP_VERSION%"=="" set "APP_VERSION=1.0.0"

echo == Instalando dependencias (bundle install) ==
call bundle install
if errorlevel 1 goto :erro

echo.
echo == Gerando cbf-calendario.exe com Ocran ==
REM OCRAN_BUILD=1 faz o script carregar as dependencias e sair sem abrir o menu,
REM evitando que o build trave esperando entrada do usuario.
set OCRAN_BUILD=1

call bundle exec ocran cbf_calendario.rb ^
  --output cbf-calendario.exe ^
  --icon assets\icon.ico ^
  --gem-full ^
  --add-all-core ^
  --chdir-first ^
  --verbose
if errorlevel 1 goto :erro

set OCRAN_BUILD=

echo.
echo == Gravando metadados no executavel (rcedit) ==
where rcedit >nul 2>nul
if errorlevel 1 (
  echo [aviso] rcedit nao encontrado no PATH. Metadados nao foram gravados.
  echo         Instale com: choco install rcedit -y
) else (
  rcedit cbf-calendario.exe ^
    --set-icon assets\icon.ico ^
    --set-version-string "ProductName" "CBF Calendario" ^
    --set-version-string "FileDescription" "CBF - Calendario de Jogos, Placar e Estatisticas" ^
    --set-version-string "CompanyName" "CBF Calendario" ^
    --set-version-string "OriginalFilename" "cbf-calendario.exe" ^
    --set-version-string "LegalCopyright" "Dados publicos da CBF. Uso livre." ^
    --set-file-version "%APP_VERSION%.0" ^
    --set-product-version "%APP_VERSION%.0"
  if errorlevel 1 goto :erro
)

echo.
echo == Pronto! Gerado: cbf-calendario.exe (v%APP_VERSION%) ==
goto :fim

:erro
echo.
echo *** Falha ao gerar o executavel. Verifique as mensagens acima. ***
exit /b 1

:fim
endlocal
