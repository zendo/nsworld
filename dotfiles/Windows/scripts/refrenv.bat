<!-- : Begin batch script
@echo off
REM RefrEnv - refresh CMD environment from System, User and Volatile environment.
REM Based on https://github.com/badrelmers/RefrEnv (simplified).
REM Options: RefrEnv_ResetPath=yes (drop the current PATH additions),
REM          RefrEnv_debug=yes (keep and open the generated files).

set "RefrEnv_tmp=%TEMP%\refrenv"
if not exist "%RefrEnv_tmp%" mkdir "%RefrEnv_tmp%"
set "RefrEnv_out=%RefrEnv_tmp%\_NewEnv.cmd"

REM Detect whether the caller has delayed expansion enabled.
set "RefrEnv_delayed=IsDisabled"
if "^!" == "^!^" set "RefrEnv_delayed=IsEnabled"

if "%RefrEnv_debug%"=="yes" (
    echo RefrEnv - Refresh the Environment for CMD ^(Debug enabled^)
) else (
    echo RefrEnv - Refresh the Environment for CMD
)

cscript //nologo "%~f0?.wsf" "%RefrEnv_out%" %RefrEnv_delayed%

REM Each line is NAME=value; apply it to the current CMD process.
for /f "usebackq delims= eol=" %%a in ("%RefrEnv_out%") do set %%a

if "%RefrEnv_debug%"=="yes" (
    explorer "%RefrEnv_tmp%"
) else (
    rmdir /q /s "%RefrEnv_tmp%"
)

set "RefrEnv_tmp="
set "RefrEnv_out="
set "RefrEnv_delayed="
set "RefrEnv_debug="
exit /b

----- Begin wsf script --->
<job><script language="VBScript">
REM Generate a .cmd file with all environment variables to set.
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
Set out = fso.CreateTextFile(WScript.Arguments(0), True)
delayed = WScript.Arguments(1)

REM Variables owned by CMD/Windows that must not be overwritten.
Set skip = CreateObject("Scripting.Dictionary")
For Each n In Array("ALLUSERSPROFILE", "APPDATA", "CommonProgramFiles", "CommonProgramFiles(x86)", "CommonProgramW6432", "COMPUTERNAME", "ComSpec", "HOMEDRIVE", "HOMEPATH", "LOCALAPPDATA", "LOGONSERVER", "NUMBER_OF_PROCESSORS", "OS", "PATHEXT", "PROCESSOR_ARCHITECTURE", "PROCESSOR_ARCHITEW6432", "PROCESSOR_IDENTIFIER", "PROCESSOR_LEVEL", "PROCESSOR_REVISION", "ProgramData", "ProgramFiles", "ProgramFiles(x86)", "ProgramW6432", "PUBLIC", "SystemDrive", "SystemRoot", "TEMP", "TMP", "USERDOMAIN", "USERDOMAIN_ROAMINGPROFILE", "USERNAME", "USERPROFILE", "windir", "SESSIONNAME")
    skip(n) = 1
Next

Set sys = sh.Environment("System")
Set usr = sh.Environment("User")
Set vol = sh.Environment("Volatile")
Set proc = sh.Environment("Process")

Sub Emit(raw)
    Dim p, n, v
    p = InStr(raw, "=")
    If p = 0 Then Exit Sub
    n = UCase(Left(raw, p - 1))
    If n = "PATH" Or skip.Exists(n) Then Exit Sub
    v = sh.ExpandEnvironmentStrings(Mid(raw, p + 1))
    WriteLine n & "=" & v
End Sub

Sub WriteLine(line)
    REM Escape carets and bangs when the caller has delayed expansion enabled.
    If delayed = "IsEnabled" And InStr(line, "!") > 0 Then
        line = Replace(Replace(line, "^", "^^"), "!", "^!")
    End If
    out.WriteLine line
End Sub

For Each item In sys : Emit item : Next
For Each item In usr : Emit item : Next
For Each item In vol : Emit item : Next

REM Merge all four PATHs (unless ResetPath=yes), expand, then dedupe keeping order.
newPath = sys("PATH") & ";" & usr("PATH") & ";" & vol("PATH")
If proc("RefrEnv_ResetPath") <> "yes" Then newPath = newPath & ";" & proc("PATH")
newPath = sh.ExpandEnvironmentStrings(newPath)

Set seen = CreateObject("Scripting.Dictionary")
seen.CompareMode = 1
res = ""
For Each p In Split(newPath, ";")
    If Not seen.Exists(p) Then
        seen.Add p, ""
        res = res & p & ";"
    End If
Next
If Len(res) > 0 Then res = Left(res, Len(res) - 1)
WriteLine "PATH=" & res

out.Close
</script></job>
