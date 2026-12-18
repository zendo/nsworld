$startup = [Environment]::GetFolderPath('Startup')
$kanata = "$env:USERPROFILE\scoop\apps\kanata\current"
$config = "$env:USERPROFILE\nsworld\dotfiles\kanata\minimal.kbd"

$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut("$startup\kanata-daemon.lnk")
$shortcut.Description = "Kanata GUI"
$shortcut.TargetPath = "$kanata\kanata_windows_gui_winIOv2_x64.exe"
$shortcut.Arguments = "-c `"$config`""
$shortcut.WorkingDirectory = Split-Path $config
$shortcut.Save()

Write-Output "Installation complete! Kanata GUI will start automatically with Windows."
Start-Process -FilePath $startup
