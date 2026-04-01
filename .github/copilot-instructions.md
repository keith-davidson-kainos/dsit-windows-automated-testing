# Project Guidelines

## Architecture
- This workspace is a PowerShell UI automation test suite for Windows Calculator.
- [Invoke-CalculatorFeature.ps1](Invoke-CalculatorFeature.ps1) is the feature runner. It parses Gherkin and executes steps scenario-by-scenario.
- [calculatorSteps.ps1](calculatorSteps.ps1) is the shared step/function library for UIA interactions and can also run direct one-shot calculations.
- [features](features) contains Gherkin feature files. Keep feature text aligned with step regexes in [Invoke-CalculatorFeature.ps1](Invoke-CalculatorFeature.ps1).

## Build and Test
- Parse-check scripts before/after edits:
  - `[System.Management.Automation.ScriptBlock]::Create((Get-Content -Raw .\calculatorSteps.ps1)) | Out-Null`
  - `[System.Management.Automation.ScriptBlock]::Create((Get-Content -Raw .\Invoke-CalculatorFeature.ps1)) | Out-Null`
- Run a single feature:
  - `.\Invoke-CalculatorFeature.ps1 -FeaturePath .\features\addition.feature`
- Run direct calculation helper:
  - `.\calculatorSteps.ps1 -Number1 12 -Number2 3 -Operator Multiply`

## Conventions
- Keep code PowerShell-first and compatible with strict mode (`Set-StrictMode -Version Latest`).
- Preserve existing step wording patterns in feature files:
  - `Given the Calculator is running`
  - `When I enter the number "N"`
  - `And I click the "Add|Subtract|Multiply|Divide|Equals|Clear" button`
  - `Then I should see the result "X"`
- Keep feature files under [features](features) and maintain at least 10 scenarios per file.
- Prefer small, targeted edits; avoid unrelated refactors.

## Environment Notes
- Tests require a running Windows Calculator instance; runner currently attaches to an existing window and does not launch Calculator.
- UI Automation IDs are version-sensitive. If button lookup fails, update mappings in [calculatorSteps.ps1](calculatorSteps.ps1).
- Runner behavior: stops at first failing scenario, prints scenario details, and exits with non-zero status on failure.
