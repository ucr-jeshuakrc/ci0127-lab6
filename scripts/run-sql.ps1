Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Show-Usage {
    Write-Host "Usage: .\scripts\run-sql.ps1 --server <server> --database <database> --output <file.csv> [--as-markdown]"
    Write-Host "       .\scripts\run-sql.ps1 -s <server> -d <database> -o <file.csv> [--as-markdown]"
}

function Read-OptionValue {
    param(
        [string[]]$Arguments,
        [int]$Index,
        [string]$Name
    )

    if ($Index + 1 -ge $Arguments.Count) {
        throw "Missing value for $Name."
    }

    return $Arguments[$Index + 1]
}

function ConvertTo-MarkdownCell {
    param([AllowNull()][string]$Value)

    if ($null -eq $Value) {
        return ""
    }

    return $Value.Replace("\", "\\").Replace("|", "\|").Trim()
}

function ConvertTo-MarkdownRow {
    param([string[]]$Cells)

    $escapedCells = foreach ($cell in $Cells) {
        ConvertTo-MarkdownCell -Value $cell
    }

    return "| {0} |" -f ($escapedCells -join " | ")
}

function Convert-CsvLinesToMarkdownTable {
    param([string[]]$CsvLines)

    $rows = @($CsvLines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })

    if ($rows.Count -eq 0) {
        return @()
    }

    $headers = [string[]]($rows[0] -split ",")
    $markdownLines = [System.Collections.Generic.List[string]]::new()

    $markdownLines.Add((ConvertTo-MarkdownRow -Cells $headers))
    $markdownLines.Add((ConvertTo-MarkdownRow -Cells ([string[]](1..$headers.Count | ForEach-Object { "---" }))))

    foreach ($row in @($rows | Select-Object -Skip 1)) {
        $cells = [System.Collections.Generic.List[string]]::new()
        $cells.AddRange([string[]]($row -split ","))

        while ($cells.Count -lt $headers.Count) {
            $cells.Add("")
        }

        if ($cells.Count -gt $headers.Count) {
            $cells = [System.Collections.Generic.List[string]]::new([string[]]$cells.GetRange(0, $headers.Count))
        }

        $markdownLines.Add((ConvertTo-MarkdownRow -Cells $cells.ToArray()))
    }

    return [string[]]$markdownLines
}

$server = $null
$database = $null
$output = $null
$asMarkdown = $false

for ($i = 0; $i -lt $args.Count; $i++) {
    $arg = $args[$i]

    switch -Regex ($arg) {
        "^(--server|-s)[=:](.+)$" {
            $server = $Matches[2]
            continue
        }
        "^(--database|-d)[=:](.+)$" {
            $database = $Matches[2]
            continue
        }
        "^(--output|-o)[=:](.+)$" {
            $output = $Matches[2]
            continue
        }
        "^--as-markdown$" {
            $asMarkdown = $true
            continue
        }
        "^(--server|-s)$" {
            $server = Read-OptionValue -Arguments $args -Index $i -Name $arg
            $i++
            continue
        }
        "^(--database|-d)$" {
            $database = Read-OptionValue -Arguments $args -Index $i -Name $arg
            $i++
            continue
        }
        "^(--output|-o)$" {
            $output = Read-OptionValue -Arguments $args -Index $i -Name $arg
            $i++
            continue
        }
        "^(--help|-h)$" {
            Show-Usage
            exit 0
        }
        default {
            throw "Unknown argument '$arg'."
        }
    }
}

if ([string]::IsNullOrWhiteSpace($server) -or
    [string]::IsNullOrWhiteSpace($database) -or
    [string]::IsNullOrWhiteSpace($output)) {
    Show-Usage
    exit 1
}

if (-not (Get-Command sqlcmd -ErrorAction SilentlyContinue)) {
    throw "sqlcmd was not found in PATH. Install SQL Server command-line tools or add sqlcmd to PATH."
}

$outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($output)
$outputDirectory = Split-Path -Parent $outputPath

if ($outputDirectory -and -not (Test-Path -LiteralPath $outputDirectory)) {
    New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
}

Write-Host "Enter your SQL script. Finish with a line containing only GO."

$lines = [System.Collections.Generic.List[string]]::new()

while ($true) {
    $line = [Console]::ReadLine()

    if ($null -eq $line) {
        break
    }

    if ($line.Trim() -ieq "GO") {
        break
    }

    $lines.Add($line)
}

if ($lines.Count -eq 0) {
    throw "No SQL script was provided."
}

$tempSqlPath = Join-Path ([System.IO.Path]::GetTempPath()) ("run-sql-{0}.sql" -f [System.Guid]::NewGuid())
$tempOutputPath = Join-Path ([System.IO.Path]::GetTempPath()) ("run-sql-{0}.csv" -f [System.Guid]::NewGuid())

try {
    [System.IO.File]::WriteAllText($tempSqlPath, ($lines -join [Environment]::NewLine), [System.Text.UTF8Encoding]::new($false))

    $sqlcmdArgs = @(
        "-S", $server,
        "-d", $database,
        "-E",
        "-f", "i:65001,o:65001",
        "-i", $tempSqlPath,
        "-o", $tempOutputPath,
        "-s", ",",
        "-W",
        "-w", "65535",
        "-b",
        "-r", "1"
    )

    $sqlErrors = & sqlcmd @sqlcmdArgs 2>&1
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        if (Test-Path -LiteralPath $outputPath) {
            Remove-Item -LiteralPath $outputPath -Force -ErrorAction SilentlyContinue
        }

        if (@($sqlErrors).Count -gt 0) {
            [Console]::Error.WriteLine(($sqlErrors | Out-String).Trim())
        }
        else {
            [Console]::Error.WriteLine("sqlcmd failed with exit code $exitCode.")
        }

        exit $exitCode
    }

    $utf8 = [System.Text.UTF8Encoding]::new($false)
    $csvLines = [System.IO.File]::ReadAllLines($tempOutputPath, $utf8) |
        Where-Object {
            $_ -notmatch "^\s*-+(\s*,\s*-+)*\s*$" -and
            $_ -notmatch "^\s*\(\d+\s+rows?\s+affected\)\s*$"
        }

    if ($asMarkdown) {
        [System.IO.File]::WriteAllLines($outputPath, (Convert-CsvLinesToMarkdownTable -CsvLines $csvLines), $utf8)
    }
    else {
        [System.IO.File]::WriteAllLines($outputPath, $csvLines, $utf8)
    }

    Write-Host "Query output written to $outputPath"
}
finally {
    if (Test-Path -LiteralPath $tempSqlPath) {
        Remove-Item -LiteralPath $tempSqlPath -Force -ErrorAction SilentlyContinue
    }

    if (Test-Path -LiteralPath $tempOutputPath) {
        Remove-Item -LiteralPath $tempOutputPath -Force -ErrorAction SilentlyContinue
    }
}
