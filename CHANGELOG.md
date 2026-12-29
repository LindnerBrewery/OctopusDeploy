# Change Log

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/)
and this project adheres to [Semantic Versioning](http://semver.org/).

## [2.6.0] - 2026-12-29

### Added

- **Remove-Machine**: New function. Deletes a machine (deployment target). Accepts a machine object, name or ID, through the pipeline or `-Machine` (alias `-Name`), e.g. `Get-Machine -Tenant "Customer A" | Remove-Machine`. Asks for confirmation before each deletion; `-Force` or `-Confirm:$false` skips the question. Supports `-WhatIf`. A name with wildcards that matches several machines is rejected.

### Changed

- **Get-Machine**: `-Role` with several roles now returns only the machines that have all of them. In PowerShell 7, machines with any of the roles were returned before.
- **Module import**: `Octopus.Client.dll` is only loaded if it is not loaded yet.

### Fixed

- **Get-Machine**: `-Role` returned no machines in Windows PowerShell 5.1.
- **Remove-Tenant**, **Remove-Project**, **Remove-Release**, **Invoke-Deployment**, **Invoke-RunbookRun**: `-WhatIf` was ignored when used together with `-Force`, so the deletion, deployment or run was carried out. `-Force` now only skips the confirmation question.

### Removed

- **Import-OctopusclientDll**: Removed the unused private function. The DLL is loaded by `startup.ps1`.

## [2.5.1] - 2026-12-29

### Added

- **Get-TenantTrigger**: New function. Returns all project triggers whose list of tenants contains the given tenant, i.e. the triggers that prevent the tenant from being deleted. Accepts a tenant name, ID or object, also from the pipeline, and `-Project` to limit the result to one project. Each trigger gets the extra properties `TenantId`, `TenantName`, `ProjectName` and `OtherTenantCount`.
- **Remove-TriggerFromTenant**: New function. Takes a tenant off the given project triggers, usually piped from `Get-TenantTrigger`: `Get-TenantTrigger "Customer A" | Remove-TriggerFromTenant`. `-Tenant` is optional when the triggers come from `Get-TenantTrigger`. Tenants can be piped in instead, together with `-ProjectTrigger`: `"Customer A","Customer B" | Remove-TriggerFromTenant -ProjectTrigger "ProjectTriggers-123"`. Supports `-WhatIf` and `-Confirm`; the `-WhatIf` text names the trigger and its project. Triggers are never deleted. A warning is written when a trigger is left with no tenants and no tenant tags; the trigger is kept. Triggers whose action has no tenant list (e.g. "deploy to new deployment targets" or "create release" triggers) are skipped. Each trigger is reloaded from the server just before it is changed, so changes made since it was loaded are kept. If the server rejects a change, the local trigger object stays unchanged.

### Changed

- **Remove-TenantFromTrigger**: Is now an alias of `Remove-TriggerFromTenant`. Existing calls keep working, including piping tenants in. As a result it also supports `-WhatIf` and `-Confirm`, skips triggers whose action has no tenant list instead of failing, keeps changes made to the trigger since it was loaded, and leaves the local trigger object unchanged if the server rejects the change.

## [2.5.0] - 2026-12-23

### Added

- **Connect-Octopus**: `-Space` now accepts a space ID as well as a space name. A value in the format `Spaces-<number>` (case-insensitive, e.g. `Spaces-2`) is treated as an ID, any other value as a name. If no space with that ID exists, an error is thrown.

### Fixed

- **Connect-Octopus**, **Set-Space**: The "space not found" error showed the literal text `$name` instead of the space name, and said "name" when an ID was given. It now shows the name or ID that was not found.

## [2.4.1] - 2026-11-27

### Fixed

- **Get-CommonTenantVariable**: With `-Environment`, the default value of a variable was not returned when the tenant had a value for that variable scoped to a different environment. One value per variable is now returned: the value scoped to the environment, otherwise the unscoped tenant value, otherwise the default value.
- **Set-CommonTenantVariable**: Resetting an unscoped variable to its default with `-Value ''` failed with `Object reference not set to an instance of an object`. The unscoped value is now removed so the default applies. `-Value $null` works the same way.

### Changed

- **Get-CommonTenantVariable**: Returns the full variable objects, including `ScopeIds`, `TemplateID`, `IsSensitive`, `VariableId`, `LibraryVariableSetId` and `ValueObject`. `VariableSetName`, `Name`, `Value`, `IsDefaultValue` and `Scope` are still displayed by default and sensitive values are still masked.

### Removed

- **GetCommonTenantVariable**: The internal helper is no longer exported. Use `Get-CommonTenantVariable` instead.

## [2.4.0] - 2026-10-15

### Added

- **Set-ProjectTenantVariable**: `-Environment` is now optional. Without it, the unscoped value is created or updated. It also accepts multiple environments to set a single value scoped to all of them.

### Fixed

- **Set-ProjectTenantVariable**: Setting a value for an environment that is part of a multi-environment scope created a second, conflicting value. Existing scoped values are now adjusted: values with the same scope are updated, values whose scope is fully covered are removed, and values whose scope is partially covered keep their value for the remaining environments.
- **Set-ProjectTenantVariable**: Environments not connected to the tenant for the project are rejected with a clear error, and `-WhatIf` is supported.

## [2.3.0] - 2026-10-15

### Fixed

- **Get-ProjectTenantVariable**: Unscoped tenant variable values were not returned. Values are now read via the `TenantVariables` API, so unscoped values (set or template default) are returned alongside environment scoped values.

### Changed

- **Get-ProjectTenantVariable**: Output now contains one entry per set value plus the unscoped value (set or template default) instead of one entry per connected environment. The `Environment` property contains the scope's environment names (can be multiple) or `$null` for unscoped values. With `-Environment`, the value whose scope contains that environment is returned, otherwise the unscoped value.

## [2.2.2] - 2026-01-27

### Added

- **Stop-Task**: Added progress bar when cancelling multiple tasks, showing current progress and task descriptions for better user feedback.

### Changed

- **Stop-Task**: Enhanced `Task` parameter to accept arrays of tasks using the new `TaskTransformation` class, allowing multiple tasks to be cancelled in a single call or via pipeline.

### Fixed

- **Stop-Task**: Removed `ValueFromPipeline` from the `Regarding` parameter to resolve parameter set ambiguity when piping task objects. Tasks can now be piped directly to the function without conflicts.

## [2.2.1] - 2026-01-14

### Fixed

- **Set-ProjectTenantVariable**: Refactored variable template retrieval to cache the result outside loops, significantly improving performance by reducing redundant API calls. Fixed an issue where sensitive variables were not properly set by correctly passing the `IsSensitive` flag from the template to the PropertyValueResource.
- **Get-ProjectTenantVariable**: Fixed `IsDefaultValue` logic to correctly determine when a variable is using its default value, accounting for variables with empty string values that should still be considered as set (not default).

### Improved

- **Connect-Octopus**: Added connection confirmation message displaying the server URL, user, and space after successful connection for better user feedback.

## [2.2.0] - 2026-01-09

### Added

- **Get-CurrentTenantDeployment**: New function that returns the latest successful deployments for a tenant, grouped by project and environment. Accepts mandatory `Tenant` parameter and optional `Environment` parameter. Parses task descriptions to extract project name, release version, and deployment date. Results are sorted by environment (A-Z) then by date (newest first).

### Fixed

- **Get-Tenant**: Now writes an error when a tenant is not found instead of silently returning nothing, allowing users to handle the error appropriately.
- **TenantSingleTransformation**: Improved feedback when tenant is not found, providing clearer error messages.
- **Set-ConnectionConfiguration**: Fixed an issue on macOS where the configuration folder was not created, resulting in an error when saving connection settings.

## [2.1.0] - 2025-12-19

### Improved

- **Get-Task**: Added support for retrieving tasks from `DeploymentResource` objects.
- **Get-CommonTenantVariable**: Added support for filtering by Environment, made VariableSet optional to retrieve all variable sets, and improved output to include scope and variable set name.
- **Set-CommonTenantVariable**: Enhanced to handle scoped common tenant variables with environment scoping support. Intelligently handles scope conflicts (disjoint, overlapping, equal, contained), supports setting multiple variables at once via hashtable, includes comprehensive verbose logging, and detailed comment-based help with multiple examples.

## [2.0.0] - Configuration as Code Runbook Support 🎉

### Added

- **Get-Runbook**: Configuration as Code (CaC) runbook support with optional `BranchName` parameter for Git-based projects. Auto-detects default branch when not specified.
- **Invoke-RunbookRun**: Execute CaC runbooks directly from Git branches with new `BranchName` parameter. Enhanced tenant and project type validation.

### Changed - BREAKING

- **Get-Runbook**: 
  - Renamed parameter `RunbookID` → `Id`
  - Changed `-Name` from wildcard to exact match only
  - Simplified parameter sets (removed `byName`)
  - `Project` parameter now accepts single object instead of array
- **Invoke-RunbookRun**:
  - Separate parameter sets for CaC (`Runbook`) vs traditional (`RunbookSnapshot`) projects
  - No longer auto-resolves published snapshots
  - Changed to non-terminating errors for better pipeline handling

### Migration Guide

```powershell
# Get-Runbook
Get-Runbook -RunbookID "Runbooks-123"  # Before
Get-Runbook -Id "Runbooks-123"         # After

# Invoke-RunbookRun (CaC projects)
Invoke-RunbookRun -Runbook $runbook -Environment Production -BranchName "main"

# Invoke-RunbookRun (Traditional projects)
$snapshot = Get-RunbookSnapshot -Runbook $runbook -Latest
Invoke-RunbookRun -RunbookSnapshot $snapshot -Environment Production
```

### Improved

- Enhanced error handling with specific exception types and non-terminating errors
- Comprehensive verbose logging for debugging
- Updated comment-based help with extensive examples

### Fixed

- Corrected inverted CaC validation logic in Invoke-RunbookRun
- Fixed default branch selection for multiple branches

**Related Issues**: DNA-337
