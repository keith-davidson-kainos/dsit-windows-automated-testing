[CmdletBinding()]
param(
    [ValidateRange(0, 999999)]
    [int]$Number1,

    [ValidateRange(0, 999999)]
    [int]$Number2,

    [ValidateSet('Add', 'Subtract', 'Multiply', 'Divide')]
    [string]$Operator = 'Add',

    [int]$TimeoutSeconds = 10
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName Microsoft.VisualBasic
Add-Type -AssemblyName System.Windows.Forms

Add-Type @"
using System;
using System.Runtime.InteropServices;

public static class CalculatorNativeMethods
{
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);
}
"@

$script:CalculatorDigitIdMap = @{
    '0' = '131'
    '1' = '83'
    '2' = '82'
    '3' = '81'
    '4' = '137'
    '5' = '138'
    '6' = '139'
    '7' = '134'
    '8' = '135'
    '9' = '136'
}

$script:CalculatorNamedButtonMap = @{
    'Add' = '80'
    'Subtract' = '91'
    'Multiply' = '92'
    'Divide' = '94'
    'Equals' = '133'
    'Clear' = '121'
}

$script:CalculatorDigitKeyMap = @{
    '0' = '0'
    '1' = '1'
    '2' = '2'
    '3' = '3'
    '4' = '4'
    '5' = '5'
    '6' = '6'
    '7' = '7'
    '8' = '8'
    '9' = '9'
}

$script:CalculatorNamedKeyMap = @{
    'Add' = '{+}'
    'Subtract' = '-'
    'Multiply' = '*'
    'Divide' = '/'
    'Equals' = '='
    'Clear' = '{ESC}'
}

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

    throw 'Could not attach to a running Calculator window. Start Calculator and keep it open, then retry.'
}

function Set-CalculatorForegroundWindow {
    param(
        [Parameter(Mandatory = $true)]
        [System.Windows.Automation.AutomationElement]$Window
    )

    $nativeHandle = [IntPtr]$Window.Current.NativeWindowHandle
    if ($nativeHandle -eq [IntPtr]::Zero) {
        return
    }

    [CalculatorNativeMethods]::SetForegroundWindow($nativeHandle) | Out-Null
    Start-Sleep -Milliseconds 100
}

function Send-CalculatorKeys {
    param(
        [Parameter(Mandatory = $true)]
        [System.Windows.Automation.AutomationElement]$Window,

        [Parameter(Mandatory = $true)]
        [string]$Keys
    )

    Set-CalculatorForegroundWindow -Window $Window
    [Microsoft.VisualBasic.Interaction]::AppActivate($Window.Current.Name)
    Start-Sleep -Milliseconds 100
    [System.Windows.Forms.SendKeys]::SendWait($Keys)
    Start-Sleep -Milliseconds 100
}

function Invoke-ButtonByAutomationId {
    param(
        [Parameter(Mandatory = $true)]
        [System.Windows.Automation.AutomationElement]$Window,

        [Parameter(Mandatory = $true)]
        [string]$AutomationId
    )

    $idCondition = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::AutomationIdProperty,
        $AutomationId
    )

    $button = $Window.FindFirst(
        [System.Windows.Automation.TreeScope]::Descendants,
        $idCondition
    )

    if (-not $button) {
        throw "Could not find Calculator button with AutomationId '$AutomationId'."
    }

    $patternObj = $null
    if ($button.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$patternObj)) {
        ([System.Windows.Automation.InvokePattern]$patternObj).Invoke()
        return
    }

    if ($button.TryGetCurrentPattern([System.Windows.Automation.LegacyIAccessiblePattern]::Pattern, [ref]$patternObj)) {
        ([System.Windows.Automation.LegacyIAccessiblePattern]$patternObj).DoDefaultAction()
        return
    }

    $rect = $button.Current.BoundingRectangle
    if ($rect.Width -gt 0 -and $rect.Height -gt 0) {
        Send-CalculatorKeys -Window $Window -Keys ' '
        return
    }

    $supportedPatternNames = @(
        $button.GetSupportedPatterns() |
        ForEach-Object { $_.ProgrammaticName }
    ) -join ', '

    throw "Button '$AutomationId' does not support Invoke or LegacyIAccessible patterns. Supported patterns: $supportedPatternNames"
}

function Invoke-CalculatorButton {
    param(
        [Parameter(Mandatory = $true)]
        [System.Windows.Automation.AutomationElement]$Window,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Add', 'Subtract', 'Multiply', 'Divide', 'Equals', 'Clear')]
        [string]$ButtonName
    )

    Send-CalculatorKeys -Window $Window -Keys $script:CalculatorNamedKeyMap[$ButtonName]
}

function Enter-CalculatorNumber {
    param(
        [Parameter(Mandatory = $true)]
        [System.Windows.Automation.AutomationElement]$Window,

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 999999)]
        [int]$Number
    )

    foreach ($digit in $Number.ToString().ToCharArray()) {
        $digitAsString = [string]$digit
        if (-not $script:CalculatorDigitIdMap.ContainsKey($digitAsString)) {
            throw "Unsupported digit '$digitAsString' while entering number '$Number'."
        }

        Send-CalculatorKeys -Window $Window -Keys $script:CalculatorDigitKeyMap[$digitAsString]
    }
}

function Get-CalculatorResultText {
    param(
        [Parameter(Mandatory = $true)]
        [System.Windows.Automation.AutomationElement]$Window
    )

    $resultCondition = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::AutomationIdProperty,
        'CalculatorResults'
    )

    $resultElement = $Window.FindFirst(
        [System.Windows.Automation.TreeScope]::Descendants,
        $resultCondition
    )

    if ($resultElement) {
        return $resultElement.Current.Name
    }

    $windowRect = $Window.Current.BoundingRectangle
    $topBoundary = $windowRect.Y + ($windowRect.Height * 0.35)
    $controlCondition = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::IsControlElementProperty,
        $true
    )

    $allElements = $Window.FindAll(
        [System.Windows.Automation.TreeScope]::Descendants,
        $controlCondition
    )

    $namedCandidates = New-Object System.Collections.Generic.List[object]

    foreach ($element in $allElements) {
        $name = $element.Current.Name
        $rect = $element.Current.BoundingRectangle

        if (-not $name) {
            continue
        }

        if ($rect.Width -le 0 -or $rect.Height -le 0) {
            continue
        }

        if ($rect.Y -gt $topBoundary) {
            continue
        }

        $namedCandidates.Add([pscustomobject]@{
            Element = $element
            Name = $name
            AutomationId = $element.Current.AutomationId
            Area = $rect.Width * $rect.Height
            Y = $rect.Y
            X = $rect.X
        })
    }

    $preferredCandidate = $namedCandidates |
        Sort-Object -Property @{ Expression = 'Area'; Descending = $true }, @{ Expression = 'Y'; Descending = $false }, @{ Expression = 'X'; Descending = $false } |
        Select-Object -First 1

    if ($preferredCandidate) {
        return $preferredCandidate.Name
    }

    foreach ($fallbackAutomationId in @('150', '158', '160', '401', '404')) {
        $fallbackCondition = New-Object System.Windows.Automation.PropertyCondition(
            [System.Windows.Automation.AutomationElement]::AutomationIdProperty,
            $fallbackAutomationId
        )

        $fallbackElement = $Window.FindFirst(
            [System.Windows.Automation.TreeScope]::Descendants,
            $fallbackCondition
        )

        if ($fallbackElement -and $fallbackElement.Current.Name) {
            return $fallbackElement.Current.Name
        }
    }

    throw 'Could not find a readable calculator result element.'
}

function Read-CalculatorResult {
    param([Parameter(Mandatory = $true)][string]$RawResultText)

    $normalized = ($RawResultText -replace '^Display is\s*', '').Trim()
    $normalized = ($normalized -replace ',', '').Trim()

    if ($normalized -notmatch '^-?\d+(\.\d+)?$') {
        throw "Unexpected calculator result format: '$RawResultText'"
    }

    return [double]$normalized
}

function Get-CalculatorResult {
    param(
        [Parameter(Mandatory = $true)]
        [System.Windows.Automation.AutomationElement]$Window
    )

    $rawResult = Get-CalculatorResultText -Window $Window
    return Read-CalculatorResult -RawResultText $rawResult
}

function Clear-Calculator {
    param(
        [Parameter(Mandatory = $true)]
        [System.Windows.Automation.AutomationElement]$Window
    )

    Invoke-CalculatorButton -Window $Window -ButtonName 'Clear'
}

function Invoke-CalculatorCalculation {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 999999)]
        [int]$Number1,

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 999999)]
        [int]$Number2,

        [ValidateSet('Add', 'Subtract', 'Multiply', 'Divide')]
        [string]$Operator = 'Add',

        [int]$TimeoutSeconds = 10
    )

    $window = Get-CalculatorWindow -Timeout $TimeoutSeconds

    Clear-Calculator -Window $window
    Enter-CalculatorNumber -Window $window -Number $Number1
    Invoke-CalculatorButton -Window $window -ButtonName $Operator
    Enter-CalculatorNumber -Window $window -Number $Number2
    Invoke-CalculatorButton -Window $window -ButtonName 'Equals'

    Start-Sleep -Milliseconds 150

    $rawResult = Get-CalculatorResultText -Window $window
    $result = Read-CalculatorResult -RawResultText $rawResult

    return [pscustomobject]@{
        Number1 = $Number1
        Number2 = $Number2
        Operator = $Operator
        Result = $result
        RawUIAResultText = $rawResult
    }
}

if ($PSBoundParameters.ContainsKey('Number1') -and $PSBoundParameters.ContainsKey('Number2')) {
    Invoke-CalculatorCalculation -Number1 $Number1 -Number2 $Number2 -Operator $Operator -TimeoutSeconds $TimeoutSeconds
}
