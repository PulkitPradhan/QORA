.pragma library

const defaults = Object.freeze({
    version: 1,
    theme: "system",
    accent: "",
    scale: 1,
    reducedMotion: false,
    reducedTransparency: false,
    frameRadius: 24,
    frameThickness: 6,
    frameColor: "#171b22",
    monitor: "",
    workspaceLayout: "vertical",
    hoverDelay: 110,
    collapseDelay: 210,
    greeting: "Workspace",
    showAvatar: true,
    avatar: "",
    avatarSize: 42,
    avatarPosition: "center",
    pet: "",
    petSize: 54,
    petPosition: "right"
})

const ranges = {
    scale: [0.8, 1.6],
    frameRadius: [0, 80],
    frameThickness: [0, 32],
    hoverDelay: [0, 2000],
    collapseDelay: [0, 3000],
    avatarSize: [24, 80],
    petSize: [24, 96]
}

const choices = {
    theme: ["system", "dark", "light"],
    workspaceLayout: ["vertical", "horizontal", "island", "hidden"],
    avatarPosition: ["center", "top", "bottom"],
    petPosition: ["left", "right"]
}

function parse(text) {
    const data = JSON.parse(text)
    if (!data || Array.isArray(data) || data.version !== 1)
        throw new Error("Expected a version 1 configuration object")

    const settings = Object.assign({}, defaults)
    for (const key of Object.keys(data)) {
        if (!Object.prototype.hasOwnProperty.call(defaults, key))
            throw new Error("Unknown option: " + key)
        const value = data[key]
        if (typeof value !== typeof defaults[key])
            throw new Error("Invalid type for " + key)
        if (ranges[key] && (value < ranges[key][0] || value > ranges[key][1]))
            throw new Error("Value out of range for " + key)
        if (choices[key] && !choices[key].includes(value))
            throw new Error("Invalid option for " + key)
        if ((key === "frameColor" || (key === "accent" && value !== "")) && !/^#[0-9a-f]{6}$/i.test(value))
            throw new Error("Expected a six-digit color for " + key)
        if ((key === "greeting" || key === "monitor") && value.length > 80)
            throw new Error("Text too long for " + key)
        if ((key === "avatar" || key === "pet") && value !== "") {
            if (!value.startsWith("/") || /[\x00-\x1f]/.test(value) || value.length > 4096)
                throw new Error("Expected an absolute local path for " + key)
            settings[key] = "file://" + value.split("/").map(encodeURIComponent).join("/")
        } else {
            settings[key] = value
        }
    }
    return settings
}
