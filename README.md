# Windows Calculator UI Automation (PowerShell BDD)

This project is a PowerShell-based UI automation test suite for Windows Calculator.
It uses simple Gherkin-style feature files and a custom runner that executes scenarios step-by-step.

## Project Layout

- `Invoke-CalculatorFeature.ps1`: Feature runner that parses and executes `.feature` files.
- `calculatorSteps.ps1`: Shared UI automation functions and optional direct calculation entry point.
- `features/`: Gherkin-style test scenarios.

## Prerequisites

- Windows machine with Windows Calculator installed.
- PowerShell 5.1+ (PowerShell 7 also works for most setups).
- A Calculator window must already be open before running tests.

## Quick Start

1. Open Calculator and keep it running.
2. From this project folder, run a feature:

```powershell
.\Invoke-CalculatorFeature.ps1 -FeaturePath .\features\addition.feature
```

3. Optionally run a direct one-shot calculation (without feature parsing):

```powershell
.\calculatorSteps.ps1 -Number1 12 -Number2 3 -Operator Multiply
```

## Script Validation (Parse Check)

Use these commands after edits to catch syntax issues early:

```powershell
[System.Management.Automation.ScriptBlock]::Create((Get-Content -Raw .\calculatorSteps.ps1)) | Out-Null
[System.Management.Automation.ScriptBlock]::Create((Get-Content -Raw .\Invoke-CalculatorFeature.ps1)) | Out-Null
```

## Feature Runner Behavior

- Parses `Feature:` and `Scenario:` blocks.
- Supports steps that begin with `Given`, `When`, `Then`, `And`, `But`.
- `And`/`But` inherit context from the previous keyword.
- Stops at the first failing scenario.
- Prints scenario-level results and exits non-zero on failure.

## Supported Step Wording

Keep feature text aligned with these patterns:

- `Given the Calculator is running`
- `When I enter the number "N"`
- `And I click the "Add|Subtract|Multiply|Divide|Equals|Clear" button`
- `Then I should see the result "X"`

## Result Handling Notes

- UIA result text is read from `CalculatorResults` when available, with fallbacks for Calculator builds that expose different display elements.
- Numeric assertions normalize strings like `Display is 1,234` into numeric values before comparison.
- Input numbers are validated in the range `0..999999` for direct script parameters.

## Input Handling Notes

- Calculator input is sent by keyboard to the foreground Calculator window.
- This avoids version-specific failures where Calculator keys are exposed as non-invokable UI Automation panes instead of standard buttons.

## Troubleshooting

### Could not attach to Calculator window

- Ensure Calculator is open and visible.
- Keep at least one Calculator window active.
- Increase timeout if needed using optional parameter

```powershell
.\Invoke-CalculatorFeature.ps1 -FeaturePath .\features\addition.feature -TimeoutSeconds 20
```

### Cannot execute script

If errors are reported when trying to run PowerShell scripts directly, you can force a bypass of policy

```powershell
powershell -ExecutionPolicy Bypass -File .\Invoke-CalculatorFeature.ps1 -FeaturePath .\features\addition.feature
```

### Button lookup failures

- Some Calculator builds expose controls as non-invokable panes rather than standard buttons.
- The current implementation uses keyboard input as the primary interaction method, so direct button lookup should no longer be the first thing to debug.
- If input stops working, first verify that Calculator is the active foreground window when the script runs.

## Adding New Features

- Add new `.feature` files under `features/`.
- Keep step text consistent with supported wording above.
- Maintain at least 10 scenarios per feature file to match project conventions.
