pragma ComponentBehavior: Bound

import QtQuick
import "../services"

QtObject {
    id: root

    property real target: 0
    property real value: 0
    property real velocity: 0

    property bool open: true

    property real bloopZeta: Number(ConfigService.get("springDamping", 0.70))
    property real dampZeta: 1.0
    property real stiffness: Number(ConfigService.get("springStiffness", 240))

    property real zeta: root.open ? root.bloopZeta : root.dampZeta

    property real epsilon: 0.05
    property real vEpsilon: 0.5

    property FrameAnimation anim: FrameAnimation {
        running: false
        onTriggered: {
            const dtTotal = Math.min(frameTime, 0.064)
            const c = 2 * Math.sqrt(Math.max(1, root.stiffness)) * root.zeta
            const maxSubstep = 1 / 120
            let t = dtTotal
            while (t > 0) {
                const dt = Math.min(t, maxSubstep)
                const force = root.stiffness * (root.target - root.value) - c * root.velocity
                root.velocity += force * dt
                root.value += root.velocity * dt
                t -= dt
            }

            if (Math.abs(root.target - root.value) < root.epsilon
                && Math.abs(root.velocity) < root.vEpsilon) {
                root.value = root.target
                root.velocity = 0
                stop()
                root.settled()
            }
        }
    }

    readonly property bool active: anim.running

    signal settled()

    function snap(v) {
        root.value = v
        root.velocity = 0
        if (Math.abs(root.target - root.value) > root.epsilon) {
            anim.restart()
        } else {
            root.value = root.target
            anim.stop()
        }
    }

    function park(v) {
        root.value = v
        root.velocity = 0
        anim.stop()
    }

    function impulse(v) {
        root.velocity += v
        if (!anim.running) anim.restart()
    }

    onTargetChanged: {
        if (ModesService.effectiveReduceMotion) {
            root.value = root.target
            root.velocity = 0
            anim.stop()
            root.settled()
        } else if (!anim.running) {
            anim.restart()
        }
    }
}
