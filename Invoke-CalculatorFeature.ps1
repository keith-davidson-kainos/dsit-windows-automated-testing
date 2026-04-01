[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$FeaturePath,

    [int]$TimeoutSeconds = 10
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$resolvedFeaturePath = Resolve-Path -Path $FeaturePath -ErrorAction Stop
. (Join-Path -Path $PSScriptRoot -ChildPath 'calculatorSteps.ps1')

function Get-CalculatorFeatureDefinition {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $featureName = $null
    $scenarios = New-Object System.Collections.Generic.List[object]
    $currentScenario = $null
    $previousKeyword = $null
    $lineNumber = 0

    foreach ($rawLine in Get-Content -Path $Path) {
        $lineNumber++
        $line = $rawLine.Trim()

        if (-not $line -or $line.StartsWith('#')) {
            continue
        }

        if ($line -match '^Feature:\s*(.+)$') {
            $featureName = $Matches[1].Trim()
            $previousKeyword = $null
            continue
        }

        if ($line -match '^Scenario:\s*(.+)$') {
            $currentScenario = [pscustomobject]@{
                Name = $Matches[1].Trim()
                Steps = New-Object System.Collections.Generic.List[object]
            }
            $scenarios.Add($currentScenario)
            $previousKeyword = $null
            continue
        }

        if ($line -match '^(Given|When|Then|And|But)\s+(.+)$') {
            if (-not $currentScenario) {
                throw "Encountered a step before any Scenario at line $lineNumber in '$Path'."
            }

            $rawKeyword = $Matches[1]
            $stepText = $Matches[2].Trim()
            $effectiveKeyword = $rawKeyword

            if ($rawKeyword -in @('And', 'But')) {
                if (-not $previousKeyword) {
                    throw "Encountered '$rawKeyword' without a previous step at line $lineNumber in '$Path'."
                }

                $effectiveKeyword = $previousKeyword
            }
            else {
                $previousKeyword = $rawKeyword
            }

            $currentScenario.Steps.Add([pscustomobject]@{
                Keyword = $effectiveKeyword
                RawKeyword = $rawKeyword
                Text = $stepText
                LineNumber = $lineNumber
            })
            continue
        }

        throw "Unsupported Gherkin line at $lineNumber in '$Path': $line"
    }

    if (-not $featureName) {
        throw "Feature file '$Path' does not contain a Feature: header."
    }

    if ($scenarios.Count -eq 0) {
        throw "Feature file '$Path' does not contain any Scenario: blocks."
    }

    return [pscustomobject]@{
        Name = $featureName
        Scenarios = $scenarios
    }
}

function Assert-CalculatorWindow {
    param([hashtable]$Context)

    if (-not $Context.ContainsKey('Window') -or -not $Context.Window) {
        throw 'Calculator window is not attached. Add the step "Given the Calculator is running" before interacting with controls.'
    }
}

function New-StepFailureException {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ScenarioName,

        [Parameter(Mandatory = $true)]
        [pscustomobject]$Step,

        [Parameter(Mandatory = $true)]
        [string]$Expected,

        [Parameter(Mandatory = $true)]
        [string]$Actual,

        [string]$Message
    )

    if (-not $Message) {
        $Message = "Scenario '$ScenarioName' failed at step '$($Step.RawKeyword) $($Step.Text)'."
    }

    $exception = New-Object System.Exception($Message)
    $exception.Data['Scenario'] = $ScenarioName
    $exception.Data['Step'] = "$($Step.RawKeyword) $($Step.Text)"
    $exception.Data['Expected'] = $Expected
    $exception.Data['Actual'] = $Actual
    return $exception
}

function Get-ExceptionDataValue {
    param(
        [Parameter(Mandatory = $true)]
        [System.Exception]$Exception,

        [Parameter(Mandatory = $true)]
        [string]$Key,

        [string]$DefaultValue = ''
    )

    if ($Exception.Data.Contains($Key)) {
        return [string]$Exception.Data[$Key]
    }

    return $DefaultValue
}

function Write-ScenarioResult {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Result
    )

    $lines = @(
        "Feature  : $($Result.Feature)"
        "Scenario : $($Result.Scenario)"
        "Status   : $($Result.Status)"
    )

    if ($Result.Status -eq 'Failed') {
        $lines += @(
            "Step     : $($Result.Step)"
            "Expected : $($Result.Expected)"
            "Actual   : $($Result.Actual)"
            "Message  : $($Result.Message)"
        )
    }

    Write-Output ($lines -join [Environment]::NewLine)
}

function Invoke-CalculatorFeatureStep {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ScenarioName,

        [Parameter(Mandatory = $true)]
        [hashtable]$Context,

        [Parameter(Mandatory = $true)]
        [pscustomobject]$Step,

        [Parameter(Mandatory = $true)]
        [int]$Timeout
    )

    $stepText = $Step.Text

    if ($stepText -match '^the Calculator is running$') {
        $Context.Window = Get-CalculatorWindow -Timeout $Timeout
        Clear-Calculator -Window $Context.Window
        return
    }

    if ($stepText -match '^I enter the number "(\d+)"$') {
        Assert-CalculatorWindow -Context $Context
        Enter-CalculatorNumber -Window $Context.Window -Number ([int]$Matches[1])
        return
    }

    if ($stepText -match '^I click the "(Add|Subtract|Multiply|Divide|Equals|Clear)" button$') {
        Assert-CalculatorWindow -Context $Context
        Invoke-CalculatorButton -Window $Context.Window -ButtonName $Matches[1]
        return
    }

    if ($stepText -match '^I should see the result "(.+)"$') {
        Assert-CalculatorWindow -Context $Context
        Start-Sleep -Milliseconds 150

        $expectedText = $Matches[1]
        $rawResult = Get-CalculatorResultText -Window $Context.Window
        $actualValue = Read-CalculatorResult -RawResultText $rawResult

        if ($expectedText -match '^-?\d+(\.\d+)?$') {
            $expectedValue = [double]$expectedText
            if ($actualValue -ne $expectedValue) {
                throw (New-StepFailureException -ScenarioName $ScenarioName -Step $Step -Expected $expectedText -Actual "$actualValue (raw: $rawResult)" -Message "Expected calculator result $expectedValue but found $actualValue.")
            }
            return
        }

        if ($rawResult -ne $expectedText) {
            throw (New-StepFailureException -ScenarioName $ScenarioName -Step $Step -Expected $expectedText -Actual $rawResult -Message "Expected raw calculator text '$expectedText' but found '$rawResult'.")
        }
        return
    }

    throw (New-StepFailureException -ScenarioName $ScenarioName -Step $Step -Expected 'A supported step definition' -Actual $stepText -Message "Unsupported step text at line $($Step.LineNumber): $stepText")
}

$feature = Get-CalculatorFeatureDefinition -Path $resolvedFeaturePath

$results = New-Object System.Collections.Generic.List[object]

foreach ($scenario in $feature.Scenarios) {
    $context = @{}
    $scenarioFailed = $false

    foreach ($step in $scenario.Steps) {
        try {
            Invoke-CalculatorFeatureStep -ScenarioName $scenario.Name -Context $context -Step $step -Timeout $TimeoutSeconds
        }
        catch {
            $exception = $_.Exception
            $stepDisplay = Get-ExceptionDataValue -Exception $exception -Key 'Step' -DefaultValue "$($step.RawKeyword) $($step.Text)"
            $expected = Get-ExceptionDataValue -Exception $exception -Key 'Expected' -DefaultValue 'Step to complete successfully'
            $actual = Get-ExceptionDataValue -Exception $exception -Key 'Actual' -DefaultValue $exception.Message

            $results.Add([pscustomobject]@{
                Feature = $feature.Name
                Scenario = $scenario.Name
                Status = 'Failed'
                Step = $stepDisplay
                Expected = $expected
                Actual = $actual
                Message = $exception.Message
            })

            $scenarioFailed = $true
            break
        }
    }

    if ($scenarioFailed) {
        break
    }

    $results.Add([pscustomobject]@{
        Feature = $feature.Name
        Scenario = $scenario.Name
        Status = 'Passed'
    })
}

$failedScenarios = @($results | Where-Object { $_.Status -eq 'Failed' })

for ($index = 0; $index -lt $results.Count; $index++) {
    Write-ScenarioResult -Result $results[$index]

    if ($index -lt ($results.Count - 1)) {
        Write-Output ''
    }
}

if ($failedScenarios.Count -gt 0) {
    exit 1
}

exit 0
