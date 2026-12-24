# Run with 64-bit Windows PowerShell 5.1 from a checkout.
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $compiler = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
    $wpf = Join-Path (Split-Path $compiler) 'WPF'
    $references = @('WindowsBase','PresentationCore','PresentationFramework','UIAutomationTypes') |
        ForEach-Object { '/reference:' + (Join-Path $wpf ($_ + '.dll')) }
    $resources = @('Window.xaml','Twilight.png','OpenSleep.ico','Strings.tsv') |
        ForEach-Object { '/resource:' + $_ + ',' + $_ }
    $output = Join-Path $PSScriptRoot 'dist'
    New-Item -ItemType Directory -Path $output -Force | Out-Null
    $exe = Join-Path $output 'OpenSleep.exe'
    & $compiler /nologo /target:winexe /platform:x64 /optimize+ /codepage:65001 /win32icon:OpenSleep.ico `
        /reference:System.Xaml.dll @references @resources /out:$exe Launcher.cs PowerMode.cs
    if ($LASTEXITCODE -ne 0) { throw 'Compilation failed' }
    Get-FileHash $exe
} finally {
    Pop-Location
}