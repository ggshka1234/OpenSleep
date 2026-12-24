# Run with 64-bit Windows PowerShell 5.1 from a checkout.
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $compiler = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
    $automation = [Management.Automation.PowerShell].Assembly.Location
    $output = Join-Path $PSScriptRoot 'dist'
    New-Item -ItemType Directory -Path $output -Force | Out-Null
    $exe = Join-Path $output 'OpenSleep.exe'
    & $compiler /nologo /target:winexe /platform:x64 /optimize+ /reference:$automation /win32icon:OpenSleep.ico /resource:OpenSleep.ps1,OpenSleep.ps1 /resource:Window.xaml,Window.xaml /resource:Twilight.png,Twilight.png /resource:OpenSleep.ico,OpenSleep.ico /out:$exe Launcher.cs
    if ($LASTEXITCODE -ne 0) { throw 'Compilation failed' }
    Get-FileHash $exe
} finally {
    Pop-Location
}