param(
    [Parameter(Mandatory)][string]$GodotExe,
    [string]$GamePck,
    [switch]$WithoutLocalization,
    [Parameter(Mandatory)][string]$Output,
    [Parameter(Mandatory)][string]$Cache,
    [string]$GameAssemblyDirectory,
    [switch]$SkipBuild,
    [switch]$VerifyOnly,
    [switch]$Embedded
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
if ($WithoutLocalization -and $GamePck) { throw 'Choose either -GamePck or -WithoutLocalization.' }
if (!$WithoutLocalization -and !$GamePck) { throw 'Pass -GamePck or use -WithoutLocalization for 0.115.0.' }
if ($GamePck) { $GamePck = (Resolve-Path -LiteralPath $GamePck).Path }
if ($GameAssemblyDirectory) { $GameAssemblyDirectory = (Resolve-Path -LiteralPath $GameAssemblyDirectory).Path }
$GodotExe = (Resolve-Path $GodotExe).Path
$Cache = [IO.Path]::GetFullPath($Cache)
$Output = [IO.Path]::GetFullPath($Output)
[IO.Directory]::CreateDirectory($Cache) | Out-Null

if (!$SkipBuild) {
    $buildArgs = @('-c','Release','-p:Rt2ModsDir=','-m:1')
    if ($GameAssemblyDirectory) { $buildArgs += "-p:Sts2ReferenceDir=$GameAssemblyDirectory" }
    dotnet build (Join-Path $PSScriptRoot 'OrdinarySearchDataGenerator.csproj') @buildArgs
    if ($LASTEXITCODE) { throw 'Generator build failed' }
}
$hostDir = Join-Path $Cache 'native'
$bin = Join-Path $hostDir '.godot/mono/temp/bin/Debug'
[IO.Directory]::CreateDirectory($bin) | Out-Null
Copy-Item (Join-Path $PSScriptRoot '.godot/mono/temp/bin/Release/*') $bin -Force -Recurse
foreach ($file in 'project.godot','Runner.cs','Runner.tscn') {
    Copy-Item (Join-Path $PSScriptRoot $file) $hostDir -Force
}
$gameDll = Join-Path $bin 'sts2.dll'
if ($GameAssemblyDirectory) {
    $gameDll = Join-Path $GameAssemblyDirectory 'sts2.dll'
    if (!(Test-Path -LiteralPath $gameDll -PathType Leaf)) { throw "Missing game DLL at $gameDll" }
    Get-ChildItem -LiteralPath $GameAssemblyDirectory -File -Filter '*.dll' |
        Where-Object { $_.Name -notmatch '^(RolltheSpire2|GodotSharp|OrdinarySearchDataGenerator)\.dll$' -and
            (Test-Path -LiteralPath (Join-Path $bin $_.Name) -PathType Leaf) } |
        Copy-Item -Destination $bin -Force
}

$start = [Diagnostics.ProcessStartInfo]::new($GodotExe)
$start.UseShellExecute = $false
$start.CreateNoWindow = $true
$start.WorkingDirectory = $repo
$start.Environment['APPDATA'] = Join-Path $Cache 'appdata'
$start.Environment['LOCALAPPDATA'] = Join-Path $Cache 'localappdata'
foreach ($arg in @('--headless','--path',$hostDir,'--','--repo-root',$repo,'--game-dll',$gameDll,'--output',$Output)) {
    $start.ArgumentList.Add($arg)
}
if ($WithoutLocalization) { $start.ArgumentList.Add('--without-localization') }
else { $start.ArgumentList.Add('--pck'); $start.ArgumentList.Add($GamePck) }
if ($VerifyOnly) { $start.ArgumentList.Add('--verify-only') }
if ($Embedded) { $start.ArgumentList.Add('--embedded') }
$start.RedirectStandardOutput = $true
$start.RedirectStandardError = $true
$log = [IO.File]::Open((Join-Path $Cache 'runtime.log'), 'Create', 'Write', 'Read')
$err = [IO.File]::Open((Join-Path $Cache 'stderr.log'), 'Create', 'Write', 'Read')
try {
    $process = [Diagnostics.Process]::Start($start)
    $stdout = $process.StandardOutput.BaseStream.CopyToAsync($log)
    $stderr = $process.StandardError.BaseStream.CopyToAsync($err)
    $process.WaitForExit()
    [Threading.Tasks.Task]::WaitAll($stdout, $stderr)
    if ($process.ExitCode) { throw "Capture failed with exit code $($process.ExitCode). See $Cache/stderr.log" }
} finally {
    $log.Dispose()
    $err.Dispose()
    if ($process) { $process.Dispose() }
}
