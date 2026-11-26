param([switch]$Llm)

$ErrorActionPreference = 'Stop'
$previousEncoding = [Console]::OutputEncoding
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Push-Location $PSScriptRoot
$compose = @('compose', '-f', 'docker-compose.yml')
if ($Llm) {
    $compose += @('-f', 'docker-compose.llm.yml')
}
$evidence = [System.Collections.Generic.List[string]]::new()
$evidence.Add('# Docker evidence')
$evidence.Add('')
$evidence.Add("Run at $(Get-Date -Format o)")
$evidence.Add('')
$fence = '~~~'

function Invoke-DockerStep {
    param([string[]]$Arguments, [switch]$AllowFailure)

    $evidence.Add('')
    $evidence.Add('## docker ' + ($Arguments -join ' '))
    $evidence.Add('')
    $evidence.Add($fence + 'text')
    $ErrorActionPreference = 'Continue'
    $PSNativeCommandUseErrorActionPreference = $false
    & docker @Arguments 2>&1 | ForEach-Object {
        $line = "$_"
        $evidence.Add($line)
        Write-Host $line
    }
    $status = $LASTEXITCODE
    $evidence.Add($fence)
    $evidence.Add('')
    $evidence.Add("Exit code: $status")
    if ($status -ne 0 -and -not $AllowFailure) {
        throw "Docker step failed with exit code $status"
    }
}

try {
    Invoke-DockerStep -Arguments ($compose + @('up', '-d', '--build', '--wait', '--wait-timeout', '300'))
    Invoke-DockerStep -Arguments ($compose + @('ps', '-a'))
    Invoke-DockerStep -Arguments @('ps', '--filter', 'label=com.docker.compose.project=p2-rag-v3')
    Invoke-DockerStep -Arguments ($compose + @('exec', '-T', 'db', 'psql', '-U', 'rag', '-d', 'rag', '-c', "SELECT source, count(*) FROM chunks GROUP BY source ORDER BY source; SELECT indexname FROM pg_indexes WHERE tablename = 'chunks' ORDER BY indexname;"))

    $binding = & docker @compose port rag 8080
    if ($LASTEXITCODE -ne 0 -or $binding -notmatch '^127\.0\.0\.1:[0-9]+$') {
        throw 'Could not resolve the local API port'
    }
    $baseUri = "http://$binding"
    Write-Host "API: $baseUri"
    $health = Invoke-RestMethod -Uri "$baseUri/health" -TimeoutSec 10
    $body = @{question = 'What file encryption algorithm does SEC-04 require?'} | ConvertTo-Json -Compress
    $answer = Invoke-RestMethod -Method Post -Uri "$baseUri/ask" -Body $body -ContentType 'application/json; charset=utf-8' -TimeoutSec 150
    $evidence.Add('')
    $evidence.Add('## HTTP health and answer')
    $evidence.Add('')
    $evidence.Add($baseUri)
    $evidence.Add('')
    $evidence.Add($fence + 'json')
    $evidence.Add((@{health = $health; answer = $answer} | ConvertTo-Json -Depth 8))
    $evidence.Add($fence)
    if ($health.chunks -lt 11 -or $answer.answer -notmatch 'AES-256' -or $answer.sources.document -notcontains 'file-sharing.pdf') {
        throw 'Unexpected API result'
    }
    if ($Llm -and $answer.mode -ne 'ollama') {
        throw 'The LLM run did not return a generated, cited response'
    }

    Invoke-DockerStep -Arguments ($compose + @('exec', '-T', 'rag', 'python', 'app.py', 'evaluate'))
    $evidence.Add('')
    $evidence.Add('Result: Compose, database, HTTP, and evaluation checks ran successfully.')
    if ($Llm) {
        $evidence.Add('Ollama generated the cited API answer.')
    }
}
catch {
    $evidence.Add('')
    $evidence.Add('Result: verification stopped with an error.')
    $evidence.Add('')
    $evidence.Add($_.Exception.Message)
    try {
        Invoke-DockerStep -Arguments ($compose + @('ps', '-a')) -AllowFailure
        Invoke-DockerStep -Arguments ($compose + @('logs', '--no-color', '--tail=35')) -AllowFailure
    }
    catch {
        $evidence.Add($_.Exception.Message)
    }
    throw
}
finally {
    try {
        $evidenceFile = if ($Llm) { 'docker-evidence-llm.md' } else { 'docker-evidence.md' }
        $evidence | Set-Content -Encoding utf8 -LiteralPath $evidenceFile
        Write-Host "Saved $evidenceFile"
    }
    finally {
        Pop-Location
        [Console]::OutputEncoding = $previousEncoding
    }
}
