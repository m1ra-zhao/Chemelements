import AppKit
import SceneKit
import SwiftUI

struct AtomicScene3DView: NSViewRepresentable {
    @ObservedObject var store: AtomicStructureStore

    final class Coordinator {
        var store: AtomicStructureStore
        weak var scnView: SCNView?
        var lastSignature: String = ""
        var lastCameraReset: Int = -1

        init(store: AtomicStructureStore) {
            self.store = store
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(store: store)
    }

    func makeNSView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.allowsCameraControl = true
        scnView.autoenablesDefaultLighting = false
        scnView.antialiasingMode = .multisampling4X
        scnView.backgroundColor = NSColor.white

        let scene = SCNScene()
        scene.background.contents = NSColor.white
        scnView.scene = scene

        let cameraNode = SCNNode()
        cameraNode.name = "mainCamera"
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.fieldOfView = 42
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.zFar = 200
        cameraNode.position = SCNVector3(0, 1.2, 11.5)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)

        let keyLight = SCNNode()
        keyLight.light = SCNLight()
        keyLight.light?.type = .directional
        keyLight.light?.intensity = 950
        keyLight.eulerAngles = SCNVector3(-Float.pi / 4, Float.pi / 5, 0)
        scene.rootNode.addChildNode(keyLight)

        let fillLight = SCNNode()
        fillLight.light = SCNLight()
        fillLight.light?.type = .directional
        fillLight.light?.intensity = 420
        fillLight.eulerAngles = SCNVector3(Float.pi / 5, -Float.pi / 3, 0)
        scene.rootNode.addChildNode(fillLight)

        let ambientLight = SCNNode()
        ambientLight.light = SCNLight()
        ambientLight.light?.type = .ambient
        ambientLight.light?.intensity = 340
        scene.rootNode.addChildNode(ambientLight)

        let atomRoot = SCNNode()
        atomRoot.name = "atomRoot"
        scene.rootNode.addChildNode(atomRoot)

        context.coordinator.scnView = scnView
        context.coordinator.lastCameraReset = store.cameraResetCounter
        rebuildScene(in: scnView, coordinator: context.coordinator)
        return scnView
    }

    func updateNSView(_ scnView: SCNView, context: Context) {
        context.coordinator.store = store
        if context.coordinator.lastCameraReset != store.cameraResetCounter {
            context.coordinator.lastCameraReset = store.cameraResetCounter
            resetCamera(in: scnView)
        }
        rebuildScene(in: scnView, coordinator: context.coordinator)
    }

    private func idealCameraDistance() -> CGFloat {
        let maxN = max(1, store.shells.last?.shell ?? 1)
        switch store.viewMode {
        case .bohrShells:
            let outerR = 1.35 + CGFloat(maxN - 1) * 0.85
            return max(7.5, outerR * 2.55)
        case .subshells:
            return max(8.5, 4.5 + CGFloat(maxN) * 0.9)
        case .electronCloud:
            let outerR = 1.5 + CGFloat(maxN - 1) * 0.85
            return max(8.0, outerR * 2.45)
        }
    }

    private func resetCamera(in scnView: SCNView) {
        guard let cam = scnView.scene?.rootNode.childNode(withName: "mainCamera", recursively: false) else { return }
        let dist = idealCameraDistance()
        cam.position = SCNVector3(0, dist * 0.16, dist)
        cam.look(at: SCNVector3(0, 0, 0))
    }

    private func rebuildScene(in scnView: SCNView, coordinator: Coordinator) {
        let sig = "\(store.selectedAtomicNumber)|\(store.neutrons)|\(store.electrons)|\(store.viewMode.rawValue)|\(store.isAnimating)|\(store.orbitSpeed)|\(store.highlightedSubshell ?? "")"
        guard sig != coordinator.lastSignature else { return }
        coordinator.lastSignature = sig

        guard let root = scnView.scene?.rootNode.childNode(withName: "atomRoot", recursively: false) else { return }
        root.childNodes.forEach { $0.removeFromParentNode() }
        root.removeAllActions()

        // 1. Build 3D Nucleus (protons + neutrons)
        let nucleusNode = buildNucleusNode(protons: store.protons, neutrons: store.neutrons)
        root.addChildNode(nucleusNode)

        if store.isAnimating {
            let slowSpin = SCNAction.repeatForever(SCNAction.rotateBy(x: 0.25, y: CGFloat.pi * 2, z: 0.15, duration: 22.0 / max(0.25, store.orbitSpeed)))
            nucleusNode.runAction(slowSpin)
        }

        // 2. Build Orbitals & Electrons based on viewMode
        switch store.viewMode {
        case .bohrShells:
            buildBohrShells(into: root)
        case .subshells:
            buildSubshellOrbitals(into: root)
        case .electronCloud:
            buildElectronCloud(into: root)
        }
    }

    // MARK: - 3D Nucleus

    private func buildNucleusNode(protons: Int, neutrons: Int) -> SCNNode {
        let node = SCNNode()
        let total = protons + neutrons
        guard total > 0 else { return node }

        // Cap rendered spheres at 120 while preserving proton/neutron ratio for superheavy elements
        let maxRendered = 120
        let renderCount = min(total, maxRendered)
        let pRender = max(1, Int(round(Double(protons) / Double(total) * Double(renderCount))))
        let nRender = max(0, renderCount - pRender)

        // Interleave protons & neutrons evenly
        var isProtonList: [Bool] = []
        for i in 0..<renderCount {
            let wantP = Int(round(Double(i + 1) * Double(pRender) / Double(renderCount)))
            let curP = isProtonList.filter { $0 }.count
            isProtonList.append(curP < wantP)
        }
        // Ensure exact count
        while isProtonList.filter({ $0 }).count < pRender, let idx = isProtonList.firstIndex(of: false) {
            isProtonList[idx] = true
        }
        while isProtonList.filter({ !$0 }).count < nRender, let idx = isProtonList.lastIndex(of: true) {
            isProtonList[idx] = false
        }

        let nucleonR: CGFloat = renderCount == 1 ? 0.30 : (renderCount <= 16 ? 0.21 : (renderCount <= 50 ? 0.16 : 0.13))
        let protonMat = SCNMaterial()
        protonMat.lightingModel = .physicallyBased
        protonMat.diffuse.contents = NSColor(red: 0.90, green: 0.22, blue: 0.27, alpha: 1.0)
        protonMat.roughness.contents = 0.25
        protonMat.metalness.contents = 0.12

        let neutronMat = SCNMaterial()
        neutronMat.lightingModel = .physicallyBased
        neutronMat.diffuse.contents = NSColor(red: 0.44, green: 0.51, blue: 0.60, alpha: 1.0)
        neutronMat.roughness.contents = 0.30
        neutronMat.metalness.contents = 0.10

        let sphereGeo = SCNSphere(radius: nucleonR)
        sphereGeo.segmentCount = 24

        let goldenAngle = Double.pi * (3.0 - sqrt(5.0))
        for i in 0..<renderCount {
            let sphere = sphereGeo.copy() as! SCNSphere
            sphere.materials = [isProtonList[i] ? protonMat : neutronMat]
            let nNode = SCNNode(geometry: sphere)

            if renderCount == 1 {
                nNode.position = SCNVector3(0, 0, 0)
            } else {
                // Packed 3D Fibonacci spherical volume
                let t = (Double(i) + 0.5) / Double(renderCount)
                let shellR = pow(t, 1.0 / 3.0) * Double(nucleonR) * pow(Double(renderCount), 1.0 / 3.0) * 1.15
                let y = 1.0 - 2.0 * t
                let radAtY = sqrt(max(0.0, 1.0 - y * y))
                let theta = goldenAngle * Double(i)
                nNode.position = SCNVector3(
                    CGFloat(cos(theta) * radAtY * shellR),
                    CGFloat(y * shellR),
                    CGFloat(sin(theta) * radAtY * shellR)
                )
            }
            node.addChildNode(nNode)
        }
        return node
    }

    // MARK: - Bohr 3D Shells

    private func buildBohrShells(into root: SCNNode) {
        let shells = store.shells
        let highlightN: Int? = store.highlightedSubshell.flatMap { Int(String($0.prefix(1))) }
        let tilts: [(CGFloat, CGFloat)] = [
            (0.18, 0.05), (-0.34, 0.28), (0.48, -0.32), (-0.52, -0.25),
            (0.28, 0.52), (-0.22, -0.48), (0.60, 0.15)
        ]

        for (idx, sh) in shells.enumerated() {
            let radius = 1.35 + CGFloat(sh.shell - 1) * 0.85
            let isDimmed = (highlightN != nil && highlightN != sh.shell)
            let isValence = (idx == shells.count - 1)

            let ringHolder = SCNNode()
            let tilt = tilts[idx % tilts.count]
            ringHolder.eulerAngles = SCNVector3(tilt.0, 0, tilt.1)

            // Orbital track torus
            let torus = SCNTorus(ringRadius: radius, pipeRadius: isDimmed ? 0.012 : 0.018)
            torus.ringSegmentCount = 80
            torus.pipeSegmentCount = 12
            let ringMat = SCNMaterial()
            ringMat.lightingModel = .constant
            ringMat.diffuse.contents = isValence
                ? NSColor(red: 0.0, green: 0.65, blue: 0.88, alpha: isDimmed ? 0.18 : 0.52)
                : NSColor(red: 0.22, green: 0.48, blue: 0.85, alpha: isDimmed ? 0.14 : 0.34)
            torus.materials = [ringMat]
            ringHolder.addChildNode(SCNNode(geometry: torus))

            // Orbiting electrons spinner
            let spinner = SCNNode()
            let eRadius: CGFloat = isDimmed ? 0.08 : (isValence ? 0.125 : 0.105)
            let eGeo = SCNSphere(radius: eRadius)
            eGeo.segmentCount = 24
            let eMat = SCNMaterial()
            eMat.lightingModel = .physicallyBased
            eMat.diffuse.contents = isValence
                ? NSColor(red: 0.0, green: 0.78, blue: 0.96, alpha: isDimmed ? 0.35 : 1.0)
                : NSColor(red: 0.18, green: 0.56, blue: 0.98, alpha: isDimmed ? 0.30 : 0.95)
            eMat.emission.contents = isValence
                ? NSColor(red: 0.0, green: 0.65, blue: 0.95, alpha: isDimmed ? 0.12 : 0.55)
                : NSColor(red: 0.12, green: 0.45, blue: 0.90, alpha: isDimmed ? 0.08 : 0.35)
            eGeo.materials = [eMat]

            for eIdx in 0..<sh.count {
                let angle = (CGFloat(eIdx) / CGFloat(max(1, sh.count))) * CGFloat.pi * 2.0
                let eNode = SCNNode(geometry: eGeo)
                eNode.position = SCNVector3(cos(angle) * radius, 0, sin(angle) * radius)
                spinner.addChildNode(eNode)
            }

            if store.isAnimating {
                let dir: CGFloat = (idx % 2 == 0) ? 1.0 : -1.0
                let period = (3.2 + Double(sh.shell) * 1.45) / max(0.25, store.orbitSpeed)
                let rot = SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: dir * CGFloat.pi * 2, z: 0, duration: period))
                spinner.runAction(rot)
            }

            ringHolder.addChildNode(spinner)
            root.addChildNode(ringHolder)
        }
    }

    // MARK: - 3D s / p / d / f Subshell Orbitals

    private func buildSubshellOrbitals(into root: SCNNode) {
        let subs = store.subshells
        guard !subs.isEmpty else { return }

        // Show either the selected subshell or the highest-n subshell of each orbital type (s, p, d, f)
        let visibleSubs: [SubshellOccupancy]
        if let hl = store.highlightedSubshell, let found = subs.first(where: { $0.label == hl }) {
            visibleSubs = [found]
        } else {
            var byL: [Int: SubshellOccupancy] = [:]
            for sub in subs {
                if let prev = byL[sub.l] {
                    if sub.n >= prev.n { byL[sub.l] = sub }
                } else {
                    byL[sub.l] = sub
                }
            }
            visibleSubs = [0, 1, 2, 3].compactMap { byL[$0] }
        }

        let orbitalContainer = SCNNode()
        for sub in visibleSubs {
            let baseR: CGFloat = 1.05 + CGFloat(sub.n - 1) * 0.42
            let scaleR: CGFloat = sub.l == 0 ? baseR : max(baseR, 1.55) * 1.08
            let nsCol = NSColor(sub.color)

            let lobeMat = SCNMaterial()
            lobeMat.lightingModel = .physicallyBased
            lobeMat.diffuse.contents = nsCol.withAlphaComponent(sub.l == 0 ? 0.11 : 0.48)
            lobeMat.emission.contents = nsCol.withAlphaComponent(sub.l == 0 ? 0.04 : 0.22)
            lobeMat.isDoubleSided = true
            lobeMat.transparencyMode = .dualLayer
            lobeMat.writesToDepthBuffer = (sub.l != 0)

            let eGeo = SCNSphere(radius: 0.11)
            eGeo.segmentCount = 20
            let eMat = SCNMaterial()
            eMat.lightingModel = .physicallyBased
            eMat.diffuse.contents = nsCol
            eMat.emission.contents = nsCol.withAlphaComponent(0.55)
            eGeo.materials = [eMat]

            var lobeTips: [SCNVector3] = []

            if sub.l == 0 {
                // s orbital: spherical shell
                let sSphere = SCNSphere(radius: scaleR * 0.92)
                sSphere.segmentCount = 36
                sSphere.materials = [lobeMat]
                orbitalContainer.addChildNode(SCNNode(geometry: sSphere))
                lobeTips = [SCNVector3(scaleR * 0.92, 0, 0), SCNVector3(-scaleR * 0.92, 0, 0)]
            } else if sub.l == 1 {
                // p orbitals: 3 orthogonal dumbbell pairs (px, py, pz) based on occupancy
                let axes: [SCNVector3] = [
                    SCNVector3(1, 0, 0),
                    SCNVector3(0, 1, 0),
                    SCNVector3(0, 0, 1)
                ]
                let activeAxes = min(3, max(1, sub.electrons <= 3 ? sub.electrons : 3))
                for aIdx in 0..<activeAxes {
                    let axis = axes[aIdx]
                    for sign: CGFloat in [-1, 1] {
                        let lobe = SCNSphere(radius: scaleR * 0.44)
                        lobe.segmentCount = 28
                        lobe.materials = [lobeMat]
                        let lNode = SCNNode(geometry: lobe)
                        lNode.scale = SCNVector3(
                            axis.x != 0 ? 1.55 : 0.78,
                            axis.y != 0 ? 1.55 : 0.78,
                            axis.z != 0 ? 1.55 : 0.78
                        )
                        lNode.position = SCNVector3(
                            axis.x * sign * scaleR * 0.72,
                            axis.y * sign * scaleR * 0.72,
                            axis.z * sign * scaleR * 0.72
                        )
                        orbitalContainer.addChildNode(lNode)
                        lobeTips.append(SCNVector3(
                            axis.x * sign * scaleR * 1.15,
                            axis.y * sign * scaleR * 1.15,
                            axis.z * sign * scaleR * 1.15
                        ))
                    }
                }
            } else if sub.l == 2 {
                // d orbitals: 4-lobe cloverleafs in XY and XZ planes
                let clovers: [(SCNVector3, SCNVector3)] = [
                    (SCNVector3(1, 1, 0), SCNVector3(1, -1, 0)),
                    (SCNVector3(0, 1, 1), SCNVector3(0, 1, -1))
                ]
                let activeSets = sub.electrons > 4 ? 2 : 1
                for sIdx in 0..<activeSets {
                    let dirs = [
                        clovers[sIdx].0,
                        SCNVector3(-clovers[sIdx].0.x, -clovers[sIdx].0.y, -clovers[sIdx].0.z),
                        clovers[sIdx].1,
                        SCNVector3(-clovers[sIdx].1.x, -clovers[sIdx].1.y, -clovers[sIdx].1.z)
                    ]
                    for d in dirs {
                        let len = sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
                        let nx = d.x / len, ny = d.y / len, nz = d.z / len
                        let lobe = SCNSphere(radius: scaleR * 0.34)
                        lobe.segmentCount = 24
                        lobe.materials = [lobeMat]
                        let lNode = SCNNode(geometry: lobe)
                        lNode.position = SCNVector3(nx * scaleR * 0.78, ny * scaleR * 0.78, nz * scaleR * 0.78)
                        orbitalContainer.addChildNode(lNode)
                        lobeTips.append(SCNVector3(nx * scaleR * 1.10, ny * scaleR * 1.10, nz * scaleR * 1.10))
                    }
                }
            } else {
                // f orbitals: 8 octant lobes
                for sx: CGFloat in [-1, 1] {
                    for sy: CGFloat in [-1, 1] {
                        for sz: CGFloat in [-1, 1] {
                            let inv: CGFloat = 1.0 / sqrt(3.0)
                            let lobe = SCNSphere(radius: scaleR * 0.28)
                            lobe.segmentCount = 20
                            lobe.materials = [lobeMat]
                            let lNode = SCNNode(geometry: lobe)
                            lNode.position = SCNVector3(sx * inv * scaleR * 0.85, sy * inv * scaleR * 0.85, sz * inv * scaleR * 0.85)
                            orbitalContainer.addChildNode(lNode)
                            lobeTips.append(SCNVector3(sx * inv * scaleR * 1.15, sy * inv * scaleR * 1.15, sz * inv * scaleR * 1.15))
                        }
                    }
                }
            }

            // Place electrons on lobe tips
            if !lobeTips.isEmpty {
                for i in 0..<sub.electrons {
                    let tip = lobeTips[i % lobeTips.count]
                    let jitter: CGFloat = i >= lobeTips.count ? 0.14 : 0.0
                    let eNode = SCNNode(geometry: eGeo)
                    eNode.position = SCNVector3(tip.x + jitter, tip.y - jitter, tip.z + jitter)
                    orbitalContainer.addChildNode(eNode)
                }
            }
        }

        if store.isAnimating {
            let rot = SCNAction.repeatForever(SCNAction.rotateBy(x: 0.12, y: CGFloat.pi * 2, z: 0.08, duration: 14.0 / max(0.25, store.orbitSpeed)))
            orbitalContainer.runAction(rot)
        }
        root.addChildNode(orbitalContainer)
    }

    // MARK: - Electron Cloud

    private func buildElectronCloud(into root: SCNNode) {
        let shells = store.shells
        let cloudGroup = SCNNode()

        for (idx, sh) in shells.enumerated() {
            let r = 1.25 + CGFloat(sh.shell - 1) * 0.82
            let isOuter = (idx == shells.count - 1)

            let cloudSphere = SCNSphere(radius: r)
            cloudSphere.segmentCount = 36
            let mat = SCNMaterial()
            mat.lightingModel = .constant
            mat.diffuse.contents = NSColor(red: 0.14, green: 0.62, blue: 0.96, alpha: isOuter ? 0.16 : 0.09)
            mat.isDoubleSided = true
            mat.transparencyMode = .dualLayer
            cloudSphere.materials = [mat]
            cloudGroup.addChildNode(SCNNode(geometry: cloudSphere))

            // Subtle quantum probability dots inside shell
            let dotGeo = SCNSphere(radius: 0.055)
            dotGeo.segmentCount = 12
            let dotMat = SCNMaterial()
            dotMat.lightingModel = .constant
            dotMat.diffuse.contents = NSColor(red: 0.0, green: 0.72, blue: 0.96, alpha: 0.72)
            dotGeo.materials = [dotMat]

            let dotsCount = sh.count * 4
            let golden = Double.pi * (3.0 - sqrt(5.0))
            for i in 0..<dotsCount {
                let y = 1.0 - 2.0 * (Double(i) + 0.5) / Double(dotsCount)
                let radY = sqrt(max(0.0, 1.0 - y * y))
                let theta = golden * Double(i) + Double(sh.shell)
                let jitterR = Double(r) * (0.88 + 0.22 * sin(Double(i * 7)))
                let dNode = SCNNode(geometry: dotGeo)
                dNode.position = SCNVector3(
                    CGFloat(cos(theta) * radY * jitterR),
                    CGFloat(y * jitterR),
                    CGFloat(sin(theta) * radY * jitterR)
                )
                cloudGroup.addChildNode(dNode)
            }
        }

        if store.isAnimating {
            let rot = SCNAction.repeatForever(SCNAction.rotateBy(x: 0.15, y: CGFloat.pi * 2, z: 0.1, duration: 18.0 / max(0.25, store.orbitSpeed)))
            cloudGroup.runAction(rot)
        }
        root.addChildNode(cloudGroup)
    }
}
