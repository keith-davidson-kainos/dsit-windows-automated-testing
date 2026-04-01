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

$script:CalculatorDigitIdMap = @{
    '0' = 'num0Button'
    '1' = 'num1Button'
    '2' = 'num2Button'
    '3' = 'num3Button'
    '4' = 'num4Button'
    '5' = 'num5Button'
    '6' = 'num6Button'
    '7' = 'num7Button'
    '8' = 'num8Button'
    '9' = 'num9Button'
}

$script:CalculatorNamedButtonMap = @{
    'Add' = 'plusButton'
    'Subtract' = 'minusButton'
    'Multiply' = 'multiplyButton'
    'Divide' = 'divideButton'
    'Equals' = 'equalButton'
    'Clear' = 'clearButton'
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

    $buttonTypeCondition = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
        [System.Windows.Automation.ControlType]::Button
    )

    $condition = New-Object System.Windows.Automation.AndCondition($idCondition, $buttonTypeCondition)

    $button = $Window.FindFirst(
        [System.Windows.Automation.TreeScope]::Descendants,
        $condition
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

    Invoke-ButtonByAutomationId -Window $Window -AutomationId $script:CalculatorNamedButtonMap[$ButtonName]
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

        Invoke-ButtonByAutomationId -Window $Window -AutomationId $script:CalculatorDigitIdMap[$digitAsString]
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

    if (-not $resultElement) {
        throw 'Could not find result element with AutomationId ''CalculatorResults''.'
    }

    return $resultElement.Current.Name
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
