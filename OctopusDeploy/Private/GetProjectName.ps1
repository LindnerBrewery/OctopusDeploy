function GetProjectName {
    <#
.SYNOPSIS
    Returns the name of a project, or the project ID if the project cannot be read.
.DESCRIPTION
    Used for readable messages, e.g. the -WhatIf text of Remove-TriggerFromTenant. Never fails: if the lookup fails, the ID is returned.
.PARAMETER ProjectId
    The project ID, e.g. Projects-1
#>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]
        $ProjectId
    )

    if (-not $ProjectId) {
        return $ProjectId
    }
    try {
        $project = $repo._repository.Projects.Get($ProjectId)
        if ($project.Name) {
            return $project.Name
        }
    } catch {
        Write-Verbose "Could not read project $ProjectId : $($_.Exception.Message)"
    }
    return $ProjectId
}