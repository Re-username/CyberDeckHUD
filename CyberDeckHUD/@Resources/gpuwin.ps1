# CyberDeck HUD: GPU load from Windows GPU performance counters (Intel / AMD / any WDDM adapter).
# Sums "GPU Engine\Utilization Percentage" per engine type across all processes,
# then prints the maximum across engine types (same idea as Task Manager's GPU utilization).
# Output: a number 0..100 (or NA if the counters are unavailable).
$ErrorActionPreference = 'SilentlyContinue'
try {
    $samples = (Get-Counter '\GPU Engine(*)\Utilization Percentage' -ErrorAction Stop).CounterSamples
} catch {
    $samples = @()
}
$byEngine = @{}
foreach ($x in $samples) {
    if ($x.InstanceName -match 'engtype_(.+)$') {
        $k = $Matches[1]
        $byEngine[$k] = [double]$byEngine[$k] + [double]$x.CookedValue
    }
}
if ($byEngine.Count -gt 0) {
    $max = [double]($byEngine.Values | Measure-Object -Maximum).Maximum
    # always a dot decimal separator, independent of Windows locale
    [string]::Format([System.Globalization.CultureInfo]::InvariantCulture, '{0:0.0}', $max)
} else {
    'NA'
}
