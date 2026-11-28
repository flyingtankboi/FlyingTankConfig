import Quickshell
import qs.bar as Bar
import qs.services as Services

Scope {
    // Create the brightness service at startup, so its IPC handler exists
    readonly property var brightnessService: Services.Brightness
	Bar.TopBar {}
	Bar.SideBar {}
}
