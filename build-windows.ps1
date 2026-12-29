$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$framework = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$refs = Join-Path ${env:ProgramFiles(x86)} 'Reference Assemblies\Microsoft\Framework\.NETFramework\v4.8'
New-Item -ItemType Directory -Force dist | Out-Null
& "$framework\csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /out:dist/Vanta.exe /reference:"$refs\System.Windows.Forms.dll" /reference:"$refs\System.Drawing.dll" /reference:"$refs\System.Net.Http.dll" /reference:"$refs\System.Web.Extensions.dll" /reference:"$refs\System.Security.dll" /reference:"$refs\System.Speech.dll" Vanta.cs
if ($LASTEXITCODE -ne 0) { throw 'Native compilation failed' }
