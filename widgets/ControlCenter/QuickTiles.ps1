param(
    [ValidateSet('Connectivity', 'Keyboard', 'Hotspot', 'Vpn')] [string]$Group = 'Connectivity',
    [ValidateSet('On', 'Off', 'Connect', 'Disconnect', 'Toggle')] [string]$Action,
    [guid]$ProfileId,
    [string]$Features = 'bluetoothPresent,hotspot,vpn'
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

function Wait-WinRT($Operation, [type]$ResultType, [int]$Timeout) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and
        $_.GetParameters().Count -eq 1 -and $_.GetGenericArguments().Count -eq 1
    } | Select-Object -First 1
    $task = $asTask.MakeGenericMethod($ResultType).Invoke($null, @($Operation))
    if (!$task.Wait($Timeout)) {
        try { $Operation.Cancel() } catch {}
        throw [TimeoutException]::new()
    }
    return ,$task.Result
}

function Error-Code($Record) {
    return '0x' + $Record.Exception.GetBaseException().HResult.ToString('X8')
}

function Read-Hotspot([string]$Requested = '') {
    $value = @{ state = 'Unknown'; reason = ''; code = ''; error = '' }
    try {
        $network = [Windows.Networking.Connectivity.NetworkInformation,Windows.Networking.Connectivity,ContentType=WindowsRuntime]
        $tethering = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager,Windows.Networking.NetworkOperators,ContentType=WindowsRuntime]
        $profile = $network::GetInternetConnectionProfile()
        if (!$profile) {
            $value.reason = 'noConnection'
        } else {
            $capability = [string]$tethering::GetTetheringCapabilityFromConnectionProfile($profile)
            if ($capability -eq 'Enabled') {
                $manager = $tethering::CreateFromConnectionProfile($profile)
                $value.state = [string]$manager.TetheringOperationalState
                if ($Requested -and $value.state -ne $Requested) {
                    if ($value.state -notin 'On', 'Off') {
                        $value.error = 'hotspotUnavailable'
                    } else {
                        $operation = if ($Requested -eq 'On') { $manager.StartTetheringAsync() } else { $manager.StopTetheringAsync() }
                        $type = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult,Windows.Networking.NetworkOperators,ContentType=WindowsRuntime]
                        $answer = Wait-WinRT $operation $type 24000
                        if ($answer.Status -ne 'Success') {
                            $value.error = 'hotspotOperationFailed'
                            $value.code = [string]$answer.Status
                        }
                        for ($i = 0; $i -lt 8; $i++) {
                            $value.state = [string]$manager.TetheringOperationalState
                            if ($value.state -eq $Requested -or $value.error) { break }
                            Start-Sleep -Milliseconds 200
                        }
                        if (!$value.error -and $value.state -ne $Requested) { $value.error = 'stateNotConfirmed' }
                    }
                }
            } else {
                $value.reason = 'unsupported'
                $value.code = $capability
            }
        }
    } catch {
        $value.state = 'Unknown'
        $value.code = Error-Code $_
        $value.reason = if ($value.code -eq '0x80070426') { 'serviceInactive' } else { 'unreadable' }
    }
    if ($Requested -and $value.reason -and !$value.error) { $value.error = 'hotspotUnavailable' }
    return $value
}

function Read-Vpn {
    $profiles = @()
    $partial = $false
    foreach ($allUsers in @($false, $true)) {
        try {
            $connections = if ($allUsers) { Get-VpnConnection -AllUserConnection } else { Get-VpnConnection }
            foreach ($item in $connections) {
                $id = [guid]::Empty
                if ([guid]::TryParse([string]$item.Guid, [ref]$id) -and $id -ne [guid]::Empty) {
                    $profiles += @{
                        id = $id.ToString('D'); name = [string]$item.Name
                        shared = $allUsers; status = [string]$item.ConnectionStatus
                    }
                }
            }
        } catch { $partial = $true }
    }
    return @{ profiles = $profiles; partial = $partial }
}

function Change-Vpn([guid]$Id, [string]$Requested) {
    $vpn = Read-Vpn
    $entry = @($vpn.profiles | Where-Object id -eq $Id.ToString('D'))
    $operation = @{ error = ''; code = '' }
    if ($entry.Count -ne 1) {
        $operation.error = 'vpnProfileUnavailable'
    } else {
        $profile = $entry[0]
        $connecting = $Requested -eq 'Connect'
        $expected = if ($connecting) { 'Connected' } else { 'Disconnected' }
        if ($profile.status -ne $expected) {
            $sameName = @($vpn.profiles | Where-Object name -eq $profile.name).Count
            $ambiguousDisconnect = !$connecting -and ($vpn.partial -or $sameName -gt 1)
            if ($profile.status -notin 'Connected','Disconnected' -or $profile.name -match '^[/\-]|"' -or $ambiguousDisconnect) {
                $operation.error = 'vpnUseWindows'
            } else {
                $base = if ($profile.shared) { $env:ProgramData } else { $env:APPDATA }
                $book = Join-Path $base 'Microsoft\Network\Connections\Pbk\rasphone.pbk'
                $arguments = '"' + $profile.name + '" '
                $arguments += if ($connecting) { '/phonebook:"' + $book + '"' } else { '/disconnect' }
                $start = [Diagnostics.ProcessStartInfo]::new((Join-Path $env:SystemRoot 'System32\rasdial.exe'), $arguments)
                $start.UseShellExecute = $false
                $start.CreateNoWindow = $true
                $start.RedirectStandardOutput = $true
                $start.RedirectStandardError = $true
                $dial = $null
                try {
                    $dial = [Diagnostics.Process]::Start($start)
                    $null = $dial.StandardOutput.ReadToEndAsync()
                    $null = $dial.StandardError.ReadToEndAsync()
                    if ($dial.WaitForExit(35000)) {
                        $code = $dial.ExitCode
                        if ($code -ne 0) {
                            $operation.error = if ($code -in 691, 703, 798, 812) { 'vpnNeedsCredentials' } else { 'vpnOperationFailed' }
                            $operation.code = [string]$code
                        }
                    } else {
                        $operation.error = 'vpnOperationTimeout'
                        if (!$dial.HasExited) { $dial.Kill() }
                    }
                } catch {
                    $operation.error = 'vpnOperationFailed'
                    $operation.code = Error-Code $_
                } finally {
                    if ($dial) { $dial.Dispose() }
                }
                for ($i = 0; $i -lt 4; $i++) {
                    $vpn = Read-Vpn
                    $actual = $vpn.profiles | Where-Object id -eq $profile.id | Select-Object -First 1
                    if ($actual.status -eq $expected -or $operation.error) { break }
                    Start-Sleep -Milliseconds 250
                }
                if (!$operation.error -and $actual.status -ne $expected) { $operation.error = 'stateNotConfirmed' }
            }
        }
    }
    return @{ vpn = $vpn; operation = $operation }
}

if ($Group -eq 'Hotspot') {
    if ($Action -notin 'On','Off') { throw 'Hotspot requires On or Off.' }
    $hotspot = Read-Hotspot $Action
    @{ hotspot = $hotspot; operation = @{ error = $hotspot.error; code = $hotspot.code } } | ConvertTo-Json -Depth 5 -Compress
    return
}
if ($Group -eq 'Vpn') {
    if ($Action -notin 'Connect','Disconnect') { throw 'Vpn requires Connect or Disconnect.' }
    Change-Vpn $ProfileId $Action | ConvertTo-Json -Depth 5 -Compress
    return
}

function Get-Keyboard {
    $path = Join-Path $env:SystemRoot 'System32\osk.exe'
    if (![IO.File]::Exists($path)) { return @{ state = 'Unavailable' } }
    $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
    $candidates = @(Get-Process -Name osk -ErrorAction SilentlyContinue | Where-Object SessionId -eq $session)
    # UIAccess can hide the executable path from a standard user.
    $instances = @(foreach ($candidate in $candidates) {
        if ($candidate.Path -eq $path) {
            $candidate
        } elseif (!$candidate.Path -and $candidate.MainWindowHandle) {
            try {
                Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
                $window = [Windows.Automation.AutomationElement]::FromHandle($candidate.MainWindowHandle)
                if ($window.Current.ClassName -eq 'OSKMainClass') { $candidate }
            } catch {}
        }
    })
    $state = if ($instances.Count) { 'On' } elseif ($candidates.Count) { 'Unavailable' } else { 'Off' }
    return @{ state = $state; instances = $instances; path = $path }
}

function Close-Keyboard($Process) {
    if (!$Process.MainWindowHandle) { return }
    try {
        Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
        $window = [Windows.Automation.AutomationElement]::FromHandle($Process.MainWindowHandle)
        $pattern = $null
        if ($window.TryGetCurrentPattern([Windows.Automation.WindowPattern]::Pattern, [ref]$pattern)) {
            $pattern.Close()
            return
        }
    } catch {}
    $null = $Process.CloseMainWindow()
}

if ($Group -eq 'Keyboard') {
    $keyboard = Get-Keyboard
    if ($Action -eq 'Toggle' -and $keyboard.state -in 'On','Off') {
        $previous = $keyboard.state
        if ($previous -eq 'Off') {
            Start-Process -FilePath $keyboard.path -WorkingDirectory (Split-Path $keyboard.path)
        } else {
            foreach ($instance in $keyboard.instances) { Close-Keyboard $instance }
        }
        for ($i = 0; $i -lt 16; $i++) {
            Start-Sleep -Milliseconds 150
            $keyboard = Get-Keyboard
            if ($keyboard.state -in 'On','Off' -and $keyboard.state -ne $previous) { break }
        }
    }
    @{ state = $keyboard.state } | ConvertTo-Json -Compress
    return
}

function Read-BluetoothPresence($Result) {
    $Result.bluetoothPresent = $null
    # Radio presence is independent of whether that radio is currently on.
    try {
        $radio = [Windows.Devices.Radios.Radio,Windows.System.Devices,ContentType=WindowsRuntime]
        $radios = Wait-WinRT ($radio::GetRadiosAsync()) ([System.Collections.Generic.IReadOnlyList[Windows.Devices.Radios.Radio]]) 2200
        $kinds = @($radios | ForEach-Object { [string]$_.Kind })
        $Result.bluetoothPresent = 'Bluetooth' -in $kinds
    } catch {}
}

$result = @{}
if ($Group -eq 'Connectivity') {
    $requested = $Features -split ','
    if ('bluetoothPresent' -in $requested) { Read-BluetoothPresence $result }
    if ('hotspot' -in $requested) { $result.hotspot = Read-Hotspot }
    if ('vpn' -in $requested) { $result.vpn = Read-Vpn }
}
$result | ConvertTo-Json -Depth 5 -Compress
