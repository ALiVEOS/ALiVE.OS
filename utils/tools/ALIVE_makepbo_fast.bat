@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "stage="
set exe="%~dp0MakePbo.exe" -A -P -N -U -X=thumbs.db,*.h,*.dep,*.bak,*.png,*.log,*.pew,README.txt,NOTES.txt,notes.txt,TODO.txt,todo.txt,TACOM_FSM_KNOWLEDGE.md,Cfg3rdPartyObjectiveObjects.md,CIV_CLUSTER_GENERATION.txt,Map_Analysis_Generation_Notes.txt,Cluster_Generation_Notes.txt,new_3.txt,function_list.txt,ALiVE_GM_Classnames.txt,GM-Unit-Classnames.txt
set source=P:\x\alive\addons

rem ********************
rem find the arma3 path
rem ********************
:v64_path_a2
For /F "Tokens=2* skip=2" %%A In ('REG QUERY "HKLM\SOFTWARE\Wow6432Node\Bohemia Interactive\ArmA 3" /v "MAIN"') Do (set _ARMA3PATH=%%B)

IF NOT DEFINED _ARMA3PATH (GOTO v32_path_a2) ELSE (GOTO v64_path_a2oa)

:v32_path_a2

For /F "Tokens=2* skip=2" %%C In ('REG QUERY "HKLM\SOFTWARE\Bohemia Interactive Studio\ArmA 3" /v "MAIN"') Do (set _ARMA3PATH=%%D)

IF NOT DEFINED _ARMA3PATH (GOTO uac_PATH_A2) ELSE (GOTO v64_path_a2oa)

:uac_PATH_A2

@FOR /F "tokens=2* delims=	 " %%I IN ('REG QUERY "HKLM\SOFTWARE\Wow6432Node\Bohemia Interactive\ArmA 3" /v "MAIN"') DO (SET _ARMA3PATH=%%J)

IF NOT DEFINED _ARMA3PATH (GOTO std_PATH_A2) ELSE (GOTO v64_path_a2oa)

rem arma2 not there

:std_PATH_A2
@FOR /F "tokens=2* delims=	 " %%K IN ('REG QUERY "HKLM\SOFTWARE\Bohemia Interactive\ArmA 3" /v "MAIN"') DO (SET _ARMA3PATH=%%L)

IF NOT DEFINED _ARMA3PATH (GOTO ENDfailA2) ELSE (GOTO v64_path_a2oa)

:v64_path_a2oa
echo PATH - %_ARMA3PATH%
echo EXE - %exe%
echo SOURCE - %source%

set target="%_ARMA3PATH%\@alive\addons"

IF NOT EXIST %target% (
	MD %target%
)

rem Enable function recompilation by define the flag
if not defined TEMP goto err
for %%T in ("%TEMP%") do set "tempRoot=%%~fT"
set "buildName=ALiVE_fast_%RANDOM%_%RANDOM%"
md "%tempRoot%\%buildName%" || goto err
set "stage=%tempRoot%\%buildName%"
> "%stage%\dev.hpp" echo #define ALIVE_DEV_RECOMPILE_FUNCTIONS
robocopy "%source%" "%stage%\addons" /E /XJ /MT:8 /R:1 /W:1 /NFL /NDL /NP /XF *.pbo
if errorlevel 8 goto err

for /F "eol=. delims=" %%A in ('dir "%source%" /ad /b') do (
    copy /Y /B "%stage%\dev.hpp"+"%source%\%%A\config.cpp" "%stage%\addons\%%A\config.cpp" >nul || goto err
    %exe% "%stage%\addons\%%A"
    if errorlevel 1 goto err
    if not exist "%stage%\addons\%%A.pbo" goto err
)
move /Y "%stage%\addons\*.pbo" %target%\ || goto err

rem Optional PBOs
set source=P:\x\alive\optional
set target="%_ARMA3PATH%\@alive\optional"

IF NOT EXIST %target% (
	MD %target%
)

FOR /F "tokens=1* delims=," %%A in ('dir %source% /ad /b') do (
    echo %%A | findstr /b "\." >nul
    if errorlevel 1 (
        %exe% "%source%\%%A"
        if ERRORLEVEL 1 goto err
    )
)

move /Y %source%\*.pbo %target%\ || goto err

call :cleanup
echo Fast build complete. Enable -filePatching and restart mission preview to reload SQF.
exit /b 0

:err
:ENDfailA2
call :cleanup
echo ALiVE fast build failed.
pause
exit /b 1

:cleanup
if not defined stage exit /b
for %%D in ("%stage%") do if /I "%%~fD"=="%tempRoot%\%buildName%" rd /S /Q "%%~fD"
exit /b
