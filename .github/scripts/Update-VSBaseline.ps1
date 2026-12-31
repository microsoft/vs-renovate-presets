<#
.SYNOPSIS
Updates vs_main_dependencies_automated.json from the latest VS baseline package.

.DESCRIPTION
VS official builds publish the Microsoft.VisualStudio.Renovate.Baseline package, which is versioned with VS
and contains vs_main_dependencies_automated.json. The highest version comes from VS main.
This script copies that file from the latest package over the copy in this repo.

.PARAMETER FeedUrl
The NuGet v3 service index of the feed that hosts the baseline package.

.PARAMETER PackageId
The ID of the baseline package.

.PARAMETER OutputPath
The preset file to write.

.PARAMETER NupkgPath
Read this local .nupkg instead of downloading the latest one from the feed. For testing.

.OUTPUTS
The version of the baseline package the preset came from.
#>
[CmdletBinding()]
param(
    [string]$FeedUrl = 'https://pkgs.dev.azure.com/azure-public/vside/_packaging/vs-impl/nuget/v3/index.json',
    [string]$PackageId = 'Microsoft.VisualStudio.Renovate.Baseline',
    [string]$OutputPath = "$PSScriptRoot/../../vs_main_dependencies_automated.json",
    [string]$NupkgPath
)

$ErrorActionPreference = 'Stop'
$presetName = 'vs_main_dependencies_automated.json'

if (!$NupkgPath) {
    $index = Invoke-RestMethod $FeedUrl
    $baseAddress = ($index.resources | Where-Object '@type' -EQ 'PackageBaseAddress/3.0.0' | Select-Object -First 1).'@id'.TrimEnd('/')
    $id = $PackageId.ToLowerInvariant()
    try {
        $versions = (Invoke-RestMethod "$baseAddress/$id/index.json").versions
    } catch [Microsoft.PowerShell.Commands.HttpResponseException] {
        if ($_.Exception.Response.StatusCode -ne 404) {
            throw
        }

        Write-Warning "$PackageId is not on the feed yet. The preset was not changed."
        return
    }

    # Official VS builds produce stable versions, and main has the highest one.
    $latest = $versions |
        Where-Object { $_ -notmatch '-' } |
        Sort-Object { [version]$_ } |
        Select-Object -Last 1
    if (!$latest) {
        throw "The feed has no stable version of $PackageId. Versions found: $versions"
    }

    $NupkgPath = Join-Path ([IO.Path]::GetTempPath()) "$id.$latest.nupkg"
    Invoke-WebRequest "$baseAddress/$id/$latest/$id.$latest.nupkg" -OutFile $NupkgPath
}

Add-Type -AssemblyName System.IO.Compression
$zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $NupkgPath))
try {
    $nuspecEntry = $zip.Entries | Where-Object { $_.FullName -notmatch '/' -and $_.Name -like '*.nuspec' } | Select-Object -First 1
    $reader = [IO.StreamReader]::new($nuspecEntry.Open())
    try {
        $nuspec = [xml]$reader.ReadToEnd()
    } finally {
        $reader.Dispose()
    }

    $presetEntry = $zip.GetEntry($presetName)
    if (!$presetEntry) {
        throw "$NupkgPath does not contain $presetName."
    }

    $reader = [IO.StreamReader]::new($presetEntry.Open())
    try {
        $preset = $reader.ReadToEnd()
    } finally {
        $reader.Dispose()
    }
} finally {
    $zip.Dispose()
}

# Make sure the file is a preset before replacing the repo copy with it.
if (!($preset | ConvertFrom-Json).packageRules) {
    throw "$presetName in $NupkgPath has no packageRules."
}

[IO.File]::WriteAllText($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath), $preset)
$nuspec.package.metadata.version