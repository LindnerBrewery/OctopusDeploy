function Remove-TriggerFromTenant {
    <#
.SYNOPSIS
    Disconnects project triggers from a tenant by taking the tenant off each trigger
.DESCRIPTION
    Takes the tenant off every given project trigger. The triggers are never deleted and keep working for their other tenants.
    You can pipe in either triggers or tenants:
    - Triggers, usually from Get-TenantTrigger. If -Tenant is not given, the tenant noted on each trigger by Get-TenantTrigger is used.
    - Tenants (objects, names or IDs), together with -ProjectTrigger. Each piped tenant is taken off the given triggers.
    Remove-TenantFromTrigger is an alias of this function, so existing scripts keep working.
    Octopus has no batch operation for triggers, so each trigger is changed with its own request, one after another.
    Triggers that do not target the tenant, or that have no tenant list, are skipped.
    If a trigger is left without tenants and without tenant tags, a warning is written and the trigger is kept.
.EXAMPLE
    PS C:\> Get-TenantTrigger "Customer A" | Remove-TriggerFromTenant -WhatIf
    Shows which triggers the tenant "Customer A" would be taken off, without changing anything
.EXAMPLE
    PS C:\> Get-TenantTrigger "Customer A" | Remove-TriggerFromTenant
    PS C:\> Remove-Tenant "Customer A"
    Takes the tenant "Customer A" off all its triggers, then deletes the tenant
.EXAMPLE
    PS C:\> Get-TenantTrigger "Customer A" | Where-Object OtherTenantCount -gt 0 | Remove-TriggerFromTenant -Confirm
    Takes the tenant off only the triggers that also target other tenants and asks for confirmation for each one
.EXAMPLE
    PS C:\> Remove-TriggerFromTenant -ProjectTrigger "ProjectTriggers-123" -Tenant "Customer A"
    Takes the tenant "Customer A" off the trigger with the ID ProjectTriggers-123
.EXAMPLE
    PS C:\> "Customer A", "Customer B" | Remove-TriggerFromTenant -ProjectTrigger "ProjectTriggers-123"
    Takes the tenants "Customer A" and "Customer B" off the trigger with the ID ProjectTriggers-123
.PARAMETER ProjectTrigger
    The project trigger(s). Trigger objects, names or IDs. Accepts pipeline input
.PARAMETER Tenant
    The tenant to take off the triggers. Name, ID or object. Accepts pipeline input when -ProjectTrigger is given. Optional when the triggers come from Get-TenantTrigger
.INPUTS
    Octopus.Client.Model.ProjectTriggerResource, e.g. from Get-TenantTrigger
    Octopus.Client.Model.TenantResource or System.String (tenant name or ID), together with -ProjectTrigger
.OUTPUTS
    None
#>
    [CmdletBinding(SupportsShouldProcess = $true,
        ConfirmImpact = 'Medium')]
    [OutputType([Void])]
    [Alias('Remove-TenantFromTrigger')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '', Justification = 'ShouldProcess is called in RemoveTenantFromProjectTrigger through this function''s $PSCmdlet')]
    param (
        [Parameter(Mandatory = $true,
            Position = 0,
            ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [ProjectTriggerTransformation()]
        [Octopus.Client.Model.ProjectTriggerResource[]]
        $ProjectTrigger,
        [Parameter(Mandatory = $false,
            ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [TenantSingleTransformation()]
        [Octopus.Client.Model.TenantResource]
        $Tenant
    )

    begin {
        try {
            ValidateConnection
        } catch {
            $PSCmdlet.ThrowTerminatingError($_)
        }
        $tenantCache = @{}
        $projectNames = @{}
    }

    process {
        foreach ($trigger in $ProjectTrigger) {
            $_tenant = $Tenant
            if ($null -eq $_tenant) {
                # use the tenant noted by Get-TenantTrigger
                $tenantId = $trigger.PSObject.Properties['TenantId'].Value
                if (-not $tenantId) {
                    $err = [System.Management.Automation.ErrorRecord]::new(
                        [System.ArgumentException]::new("No tenant given for project trigger $($trigger.Name) ($($trigger.Id)). Use -Tenant or pipe the triggers from Get-TenantTrigger"),
                        'OctopusDeploy.TenantMissing',
                        'InvalidArgument',
                        $trigger
                    )
                    $PSCmdlet.WriteError($err)
                    continue
                }
                if (-not $tenantCache.ContainsKey($tenantId)) {
                    try {
                        $tenantCache[$tenantId] = Get-Tenant -ID $tenantId -ErrorAction Stop
                    } catch {
                        $PSCmdlet.WriteError($_)
                        continue
                    }
                }
                $_tenant = $tenantCache[$tenantId]
            }
            # project name for the messages: noted by Get-TenantTrigger, otherwise looked up once per project
            $projectName = $trigger.PSObject.Properties['ProjectName'].Value
            if (-not $projectName) {
                if (-not $projectNames.ContainsKey([string]$trigger.ProjectId)) {
                    $projectNames[[string]$trigger.ProjectId] = GetProjectName -ProjectId $trigger.ProjectId
                }
                $projectName = $projectNames[[string]$trigger.ProjectId]
            }
            RemoveTenantFromProjectTrigger -ProjectTrigger $trigger -Tenant $_tenant -Cmdlet $PSCmdlet -ProjectName $projectName
        }
    }

    end {}
}
