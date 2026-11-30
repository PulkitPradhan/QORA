import QtQuick
import QtTest
import "../../ui/Config.js" as Config
import "../../ui/WorkspaceOrder.js" as Workspaces

TestCase {
    name: "ShellSettings"

    function test_validatedLocalConfiguration() {
        const settings = Config.parse('{"version":1,"frameRadius":40,"avatar":"/tmp/a #1.png","reducedMotion":true}')
        compare(settings.frameRadius, 40)
        compare(settings.frameThickness, 6)
        compare(settings.avatar, "file:///tmp/a%20%231.png")
        compare(settings.reducedMotion, true)
    }

    function test_rejectsInvalidConfiguration() {
        for (const json of ['{"version":2}', '{"version":1,"frameRadius":-2}',
                            '{"version":1,"pet":"https://example.com/pet.gif"}',
                            '{"version":1,"accent":"#abcd"}', '[]', '{']) {
            let rejected = false
            try { Config.parse(json) } catch (_) { rejected = true }
            verify(rejected, json)
        }
    }

    function test_workspaceOrder() {
        const main = {}
        const external = {}
        const a = { id: -1300, name: "code", monitor: main }
        const b = { id: 2, name: "2", monitor: main }
        const c = { id: 9, name: "9", monitor: main }
        const special = { id: -99, name: "special:scratch", monitor: main }
        const other = { id: 10, name: "10", monitor: external }
        const local = Workspaces.regular([a, b, c, special, other], main)
        compare(local.length, 3)
        compare(Workspaces.neighbor(local, b, 1), c)
        compare(Workspaces.neighbor(local, b, -1), a)
        compare(Workspaces.neighbor(local, a, -1), c)
        compare(Workspaces.neighbor([a], a, 1), null)
    }
}
