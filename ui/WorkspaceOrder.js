.pragma library

function regular(workspaces, monitor) {
    return workspaces.filter(workspace => workspace.monitor === monitor
        && workspace.name !== "special" && !workspace.name.startsWith("special:"))
}

function neighbor(workspaces, active, direction) {
    const index = workspaces.indexOf(active)
    if (index < 0 || workspaces.length < 2)
        return null
    return workspaces[(index + direction + workspaces.length) % workspaces.length]
}
