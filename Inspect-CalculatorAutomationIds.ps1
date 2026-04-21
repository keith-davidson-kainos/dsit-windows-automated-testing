param([int]$TimeoutSeconds = 10)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

function Get-CalculatorWindow {
    param([int]$Timeout = 10)
    $deadline = (Get-Date).AddSeconds($Timeout)
    $processNames = @('CalculatorApp', 'Win32Calc', 'ApplicationFrameHost')

    do {
        foreach ($name in $processNames) {
            $process = Get-Process -Name $name -ErrorAction SilentlyContinue |
                Where-Object {
                    $_.MainWindowHandle -ne 0 -and
                    $_.MainWindowTitle -and
                    $_.MainWindowTitle -match 'Calculator'
                } |
                Select-Object -First 1

            if ($process) {
                $mainWindow = [System.Windows.Automation.AutomationElement]::FromHandle($process.MainWindowHandle)
                if ($mainWindow) {
                    return $mainWindow
                }
            }
        }

        $windowCondition = New-Object System.Windows.Automation.PropertyCondition(
            [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
            [System.Windows.Automation.ControlType]::Window
        )

        $topLevelWindows = [System.Windows.Automation.AutomationElement]::RootElement.FindAll(
            [System.Windows.Automation.TreeScope]::Children,
            $windowCondition
        )

        foreach ($window in $topLevelWindows) {
            if ($window.Current.Name -match 'Calculator') {
                return $window
            }
        }

        Start-Sleep -Milliseconds 250
    } while ((Get-Date) -lt $deadline)

    throw 'Could not attach to a running Calculator window.'
}

$window = Get-CalculatorWindow -Timeout $TimeoutSeconds
Write-Host "Found Calculator window: $($window.Current.Name)"
Write-Host "Window AutomationId: '$($window.Current.AutomationId)'"
Write-Host ""

Write-Host "Searching for all elements that support Invoke pattern (actually clickable):"
Write-Host ("=" * 80)
Write-Host ""

$allElements = $window.FindAll(
    [System.Windows.Automation.TreeScope]::Descendants,
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::IsControlElementProperty,
        $true
    ))
)

$invokable = @()
foreach ($element in $allElements) {
    $patternObj = $null
    if ($element.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$patternObj)) {
        $invokable += $element
    }
}

if ($invokable.Count -eq 0) {
    Write-Host "No invokable elements found!"
} else {
    Write-Host "Found $($invokable.Count) invokable elements:`n"
    
    $invokable | Sort-Object { $_.Current.AutomationId } | ForEach-Object {
        $rect = $_.Current.BoundingRectangle
        
        Write-Host "AutomationId: '$($_.Current.AutomationId)'" -ForegroundColor Cyan
        Write-Host "ControlType:  $($_.Current.ControlType.ProgrammaticName)"
        Write-Host "Name:         '$($_.Current.Name)'"
        Write-Host "LocalizedControlType: '$($_.Current.LocalizedControlType)'"
        Write-Host "Position:     X=$($rect.X), Y=$($rect.Y), Width=$($rect.Width), Height=$($rect.Height)"
        Write-Host ""
    }
}
