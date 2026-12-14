@echo off
if "%SPHINXBUILD%"=="" set SPHINXBUILD=sphinx-build
%SPHINXBUILD% -W --keep-going -b html "%~dp0" "%~dp0_build\html"
exit /b %errorlevel%
