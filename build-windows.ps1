$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$framework = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$refs = Join-Path ${env:ProgramFiles(x86)} 'Reference Assemblies\Microsoft\Framework\.NETFramework\v4.8'
New-Item -ItemType Directory -Force dist | Out-Null
& "$framework\csc.exe" /nologo /noconfig /nostdlib+ /target:winexe /platform:x64 /optimize+ /out:dist/Vanta.exe /reference:"$refs\mscorlib.dll" /reference:"$refs\System.dll" /reference:"$refs\System.Core.dll" /reference:"$refs\System.Windows.Forms.dll" /reference:"$refs\System.Drawing.dll" /reference:"$refs\System.Net.Http.dll" /reference:"$refs\System.Web.Extensions.dll" /reference:"$refs\System.Security.dll" /reference:"$refs\System.Speech.dll" Vanta.cs
if ($LASTEXITCODE -ne 0) { throw 'Native compilation failed' }

$process = Start-Process -FilePath (Join-Path $PSScriptRoot "dist\Vanta.exe") -ArgumentList "--smoke-test" -PassThru
if (-not $process.WaitForExit(20000)) { $process.Kill(); throw "Vanta startup smoke test timed out" }
if ($process.ExitCode -ne 0) { throw "Vanta startup smoke test failed: $($process.ExitCode)" }
