# Atualizador de Drivers - Windows 10/11
# Execute em Windows PowerShell 5.1 como Administrador.
# Exporta drivers instalados e instala drivers oferecidos pelo Windows Update.
# Ferramentas OEM sao opcionais e precisam ser validadas por modelo/versao.

$ErrorActionPreference = "Stop"
$base = "C:\DriverUpdate"
$stamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$logDir = Join-Path $base "Logs"
$backupDir = Join-Path $base "Backup\$stamp"
New-Item -ItemType Directory -Force -Path $logDir,$backupDir | Out-Null
$log = Join-Path $logDir "Drivers_$stamp.log"
Start-Transcript -Path $log -Append

try {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw "Execute como Administrador."
    }

    $computer = Get-CimInstance Win32_ComputerSystem
    $os = Get-CimInstance Win32_OperatingSystem
    Write-Host "Computador: $env:COMPUTERNAME"
    Write-Host "Fabricante/modelo: $($computer.Manufacturer) $($computer.Model)"
    Write-Host "Sistema: $($os.Caption) $($os.Version)"

    try {
        Export-WindowsDriver -Online -Destination $backupDir -ErrorAction Stop | Out-Null
        Write-Host "Backup de drivers exportado: $backupDir"
    } catch {
        Write-Warning "Falha ao exportar drivers: $($_.Exception.Message)"
    }

    # Dell Command Update (se instalado). Apenas drivers; reboot desabilitado.
    if ($computer.Manufacturer -match "Dell") {
        $paths = @("$env:ProgramFiles\Dell\CommandUpdate\dcu-cli.exe",
            "${env:ProgramFiles(x86)}\Dell\CommandUpdate\dcu-cli.exe")
        $exe = $paths | Where-Object { Test-Path $_ } | Select-Object -First 1
        if ($exe) {
            & $exe /applyUpdates -silent -updateType=driver -reboot=disable "-outputLog=$(Join-Path $logDir "Dell_$stamp.log")"
            Write-Host "Dell Command Update exit code: $LASTEXITCODE"
        } else { Write-Host "Dell Command Update nao encontrado; ignorado." }
    }

    # Lenovo System Update: parametros variam por versao; validar antes de usar em producao.
    if ($computer.Manufacturer -match "Lenovo") {
        $paths = @("${env:ProgramFiles(x86)}\Lenovo\System Update\tvsu.exe",
            "$env:ProgramFiles\Lenovo\System Update\tvsu.exe")
        $exe = $paths | Where-Object { Test-Path $_ } | Select-Object -First 1
        if ($exe) {
            Write-Warning "A chamada /CM depende da configuracao e versao do Lenovo System Update."
            & $exe /CM
            Write-Host "Lenovo System Update exit code: $LASTEXITCODE"
        } else { Write-Host "Lenovo System Update nao encontrado; ignorado." }
    }

    # HP Image Assistant (se instalado).
    if ($computer.Manufacturer -match "HP|Hewlett") {
        $paths = @("C:\SWSetup\HPImageAssistant\HPImageAssistant.exe",
            "$env:ProgramFiles\HP\HP Image Assistant\HPImageAssistant.exe",
            "${env:ProgramFiles(x86)}\HP\HP Image Assistant\HPImageAssistant.exe")
        $exe = $paths | Where-Object { Test-Path $_ } | Select-Object -First 1
        if ($exe) {
            $report = Join-Path $logDir "HP_$stamp"
            New-Item -ItemType Directory -Force -Path $report | Out-Null
            & $exe /Operation:Analyze /Category:Drivers /Selection:AutoInstallable /Action:Install /Silent "/ReportFolder:$report"
            Write-Host "HP Image Assistant exit code: $LASTEXITCODE"
        } else { Write-Host "HP Image Assistant nao encontrado; ignorado." }
    }

    # Windows Update Agent: somente atualizacoes classificadas como drivers.
    $session = New-Object -ComObject Microsoft.Update.Session
    $session.ClientApplicationID = "Windows Driver Updater PowerShell"
    $searcher = $session.CreateUpdateSearcher()
    $result = $searcher.Search("IsInstalled=0 and IsHidden=0 and Type='Driver'")
    if ($result.Updates.Count -eq 0) {
        Write-Host "Nenhum driver disponivel no Windows Update."
    } else {
        $updates = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($update in $result.Updates) {
            Write-Host "Encontrado: $($update.Title)"
            if (-not $update.EulaAccepted) { $update.AcceptEula() }
            [void]$updates.Add($update)
        }
        $downloader = $session.CreateUpdateDownloader()
        $downloader.Updates = $updates
        $download = $downloader.Download()
        Write-Host "Resultado download (0-5): $($download.ResultCode)"

        $ready = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($update in $updates) {
            if ($update.IsDownloaded) { [void]$ready.Add($update) }
        }
        if ($ready.Count -gt 0) {
            $installer = $session.CreateUpdateInstaller()
            $installer.Updates = $ready
            $installer.AllowSourcePrompts = $false
            $installed = $installer.Install()
            Write-Host "Resultado instalacao (0-5): $($installed.ResultCode)"
            Write-Host "Reinicio necessario: $($installed.RebootRequired)"
            for ($i=0; $i -lt $ready.Count; $i++) {
                $itemResult = $installed.GetUpdateResult($i)
                Write-Host "$($ready.Item($i).Title) | Resultado: $($itemResult.ResultCode) | HRESULT: $($itemResult.HResult)"
            }
        }
    }
    Write-Host "Concluido. O script nao reinicia automaticamente."
} catch {
    Write-Error $_
    exit 1
} finally {
    Stop-Transcript | Out-Null
}
