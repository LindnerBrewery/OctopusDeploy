function Get-TenantTrigger {
    <#
.SYNOPSIS
    Returns all project triggers that a tenant is connected to
.DESCRIPTION
    Returns every project trigger whose list of tenants contains the given tenant. These are the connections that prevent a tenant from being deleted.
    Triggers that only target the tenant through tenant tags are not returned, because they do not reference the tenant and do not block deleting it.
    Each returned trigger gets four extra properties:
    TenantId and TenantName: the tenant the trigger was found for. Remove-TriggerFromTenant uses them when no -Tenant is given.
    ProjectName: the name of the trigger's project.
    OtherTenantCount: how many other tenants the trigger targets. 0 means the trigger only targets this tenant.
.EXAMPLE
    PS C:\> Get-TenantTrigger -Tenant "Customer A"
    Lists all project triggers the tenant "Customer A" is connected to
.EXAMPLE
    PS C:\> Get-TenantTrigger "Customer A" -Project "My Application"
    Lists the triggers of the project "My Application" that the tenant "Customer A" is connected to
.EXAMPLE
    PS C:\> Get-TenantTrigger "Customer A" | Remove-TriggerFromTenant -WhatIf
    PS C:\> Get-TenantTrigger "Customer A" | Remove-TriggerFromTenant
    PS C:\> Remove-Tenant "Customer A"
    Shows which triggers the tenant would be taken off, takes the tenant off all of them and then deletes the tenant. The triggers themselves are not deleted.
.PARAMETER Tenant
    Name, ID or object of the tenant
.PARAMETER Project
    Only return triggers of this project. Name, ID or object of the project
.INPUTS
    Octopus.Client.Model.TenantResource or a tenant name or ID
.OUTPUTS
    Octopus.Client.Model.ProjectTriggerResource with the extra properties TenantId, TenantName, ProjectName and OtherTenantCount
#>
    [CmdletBinding()]
    [OutputType([Octopus.Client.Model.ProjectTriggerResource])]
    param (
        [Parameter(Mandatory = $true,
            Position = 0,
            ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [TenantSingleTransformation()]
        [Octopus.Client.Model.TenantResource]
        $Tenant,
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [ProjectSingleTransformation()]
        [Octopus.Client.Model.ProjectResource]
        $Project
    )

    begin {
        try {
            ValidateConnection
        } catch {
            $PSCmdlet.ThrowTerminatingError($_)
        }
        $projectNames = @{}
    }

    process {
        # load the triggers per tenant, so every returned object belongs to exactly one tenant
        $triggers = $repo._repository.ProjectTriggers.FindAll()
        if ($Project) {
            $triggers = $triggers | Where-Object ProjectId -EQ $Project.Id
        }
        foreach ($trigger in $triggers) {
            $action = $trigger.Action
            # only some trigger actions have a tenant list
            if ($null -eq $action -or $null -eq $action.PSObject.Properties['TenantIds'] -or $null -eq $action.TenantIds) {
                continue
            }
            if ($action.TenantIds.Contains($Tenant.Id)) {
                if (-not $projectNames.ContainsKey($trigger.ProjectId)) {
                    $projectNames[$trigger.ProjectId] = GetProjectName -ProjectId $trigger.ProjectId
                }
                $trigger | Add-Member -NotePropertyMembers ([ordered]@{
                        TenantId         = $Tenant.Id
                        TenantName       = $Tenant.Name
                        ProjectName      = $projectNames[$trigger.ProjectId]
                        OtherTenantCount = $action.TenantIds.Count - 1
                    }) -Force -PassThru
            }
        }
    }

    end {}
}
