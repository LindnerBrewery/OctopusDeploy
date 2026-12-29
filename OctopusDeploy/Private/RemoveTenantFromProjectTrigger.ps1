function RemoveTenantFromProjectTrigger {
    <#
.SYNOPSIS
    Removes one tenant from one project trigger. Used by Remove-TriggerFromTenant.
.DESCRIPTION
    Only the tenant is taken off the trigger. The trigger itself is never deleted.
    Triggers whose action has no tenant list (e.g. "deploy to new deployment targets" or "create release" triggers) are skipped.
    The trigger is reloaded from the server just before it is changed, so changes made since $ProjectTrigger was loaded are kept.
    If the trigger is left without tenants and without tenant tags, a warning is written.
    ShouldProcess and errors are handled through the calling cmdlet, so -WhatIf, -Confirm and -ErrorAction of the caller apply.
.PARAMETER ProjectTrigger
    The project trigger to change
.PARAMETER Tenant
    The tenant to take off the trigger
.PARAMETER Cmdlet
    $PSCmdlet of the calling public function
.PARAMETER ProjectName
    Name of the trigger's project, shown in messages and the -WhatIf text. If empty, the project ID is shown
#>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '', Justification = 'ShouldProcess is called on the calling function''s $PSCmdlet, which supports ShouldProcess')]
    param (
        [Parameter(Mandatory = $true)]
        [Octopus.Client.Model.ProjectTriggerResource]
        $ProjectTrigger,
        [Parameter(Mandatory = $true)]
        [Octopus.Client.Model.TenantResource]
        $Tenant,
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet]
        $Cmdlet,
        [Parameter(Mandatory = $false)]
        [string]
        $ProjectName
    )

    if (-not $ProjectName) {
        $ProjectName = $ProjectTrigger.ProjectId
    }
    $target = "project trigger $($ProjectTrigger.Name) ($($ProjectTrigger.Id)) in project $ProjectName"

    $action = $ProjectTrigger.Action
    # only some trigger actions have a tenant list
    if ($null -eq $action -or $null -eq $action.PSObject.Properties['TenantIds'] -or $null -eq $action.TenantIds) {
        Write-Verbose "The $target does not target tenants. Skipped"
        return
    }
    if (-not $action.TenantIds.Contains($Tenant.Id)) {
        Write-Verbose "Tenant $($Tenant.Name) is not connected to the $target"
        return
    }
    if (-not $Cmdlet.ShouldProcess($target, "Remove tenant $($Tenant.Name)")) {
        return
    }

    try {
        # Modify saves the whole trigger. Change the current version from the server, so an outdated $ProjectTrigger does not undo other changes
        $currentTrigger = $repo._repository.ProjectTriggers.Get($ProjectTrigger.Id)
        if ($currentTrigger.Action.TenantIds.Remove($Tenant.Id)) {
            $null = $repo._repository.ProjectTriggers.Modify($currentTrigger)
        }
    } catch {
        $Cmdlet.WriteError($_)
        return
    }
    # keep the object of the caller in line with the server
    $null = $action.TenantIds.Remove($Tenant.Id)
    Write-Verbose "Removed tenant $($Tenant.Name) from the $target"

    $action = $currentTrigger.Action
    $hasTenantTags = $null -ne $action.TenantTags -and $action.TenantTags.Count -gt 0
    if ($action.TenantIds.Count -eq 0 -and -not $hasTenantTags) {
        Write-Warning "The $target has no tenants or tenant tags left. The trigger was not deleted. Check whether it is still needed."
    }
}
