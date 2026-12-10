import AppKit
import SceneKit
import SwiftUI
import UniformTypeIdentifiers

final class DroppableSCNView: SCNView {
    var onDropAtomicNumber: ((Int, CGPoint) -> Void)?
    var onDragTargetingChanged: ((Bool) -> Void)?
    var onAtomClicked: ((UUID) -> Void)?
    var onAtomDragHover: ((UUID?) -> Void)?
    var onAtomDroppedOnAtom: ((UUID, UUID) -> Void)?

    private var draggingAtomID: UUID?
    private var hoveredTargetAtomID: UUID?
    private var dragStartLocation: NSPoint = .zero

    override init(frame frameRect: NSRect, options: [String: Any]? = nil) {
        super.init(frame: frameRect, options: options)
        registerForDraggedTypes([
            .string,
            NSPasteboard.PasteboardType(UTType.utf8PlainText.identifier),
            NSPasteboard.PasteboardType(UTType.plainText.identifier)
        ])
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        registerForDraggedTypes([
            .string,
            NSPasteboard.PasteboardType(UTType.utf8PlainText.identifier),
            NSPasteboard.PasteboardType(UTType.plainText.identifier)
        ])
    }

    private func hitAtomID(at viewPoint: NSPoint, excluding excludedID: UUID? = nil) -> UUID? {
        let hits = hitTest(viewPoint, options: [SCNHitTestOption.searchMode: SCNHitTestSearchMode.all.rawValue])
        for hit in hits {
            var current: SCNNode? = hit.node
            while let node = current {
                if let name = node.name, name.hasPrefix("atom:"),
                   let uuid = UUID(uuidString: String(name.dropFirst(5))),
                   uuid != excludedID {
                    return uuid
                }
                current = node.parent
            }
        }
        return nil
    }

    override func mouseDown(with event: NSEvent) {
        let loc = convert(event.locationInWindow, from: nil)
        if let atomID = hitAtomID(at: loc) {
            draggingAtomID = atomID
            hoveredTargetAtomID = nil
            dragStartLocation = loc
            return
        }
        super.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        if let sourceID = draggingAtomID {
            let loc = convert(event.locationInWindow, from: nil)
            let targetID = hitAtomID(at: loc, excluding: sourceID)
            if targetID != hoveredTargetAtomID {
                hoveredTargetAtomID = targetID
                onAtomDragHover?(targetID)
            }
            return
        }
        super.mouseDragged(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        if let sourceID = draggingAtomID {
            let loc = convert(event.locationInWindow, from: nil)
            let dx = loc.x - dragStartLocation.x
            let dy = loc.y - dragStartLocation.y
            let movedDist = sqrt(dx * dx + dy * dy)
            let targetID = hitAtomID(at: loc, excluding: sourceID) ?? hoveredTargetAtomID

            draggingAtomID = nil
            hoveredTargetAtomID = nil
            onAtomDragHover?(nil)

            if movedDist >= 5, let targetID {
                onAtomDroppedOnAtom?(sourceID, targetID)
            } else if movedDist < 5 {
                onAtomClicked?(sourceID)
            }
            return
        }
        super.mouseUp(with: event)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if extractAtomicNumber(from: sender.draggingPasteboard) != nil {
            onDragTargetingChanged?(true)
            return .copy
        }
        return []
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        extractAtomicNumber(from: sender.draggingPasteboard) != nil ? .copy : []
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        onDragTargetingChanged?(false)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        onDragTargetingChanged?(false)
        guard let atomicNumber = extractAtomicNumber(from: sender.draggingPasteboard) else {
            return false
        }
        let viewPoint = convert(sender.draggingLocation, from: nil)
        // Convert AppKit bottom-left coordinates to SwiftUI top-left coordinates
        let swiftUIPoint = CGPoint(x: viewPoint.x, y: bounds.height - viewPoint.y)
        onDropAtomicNumber?(atomicNumber, swiftUIPoint)
        return true
    }

    private func extractAtomicNumber(from pasteboard: NSPasteboard) -> Int? {
        if let str = pasteboard.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
           let num = Int(str) {
            return num
        }
        if let str = pasteboard.string(forType: NSPasteboard.PasteboardType(UTType.utf8PlainText.identifier))?.trimmingCharacters(in: .whitespacesAndNewlines),
           let num = Int(str) {
            return num
        }
        if let str = pasteboard.string(forType: NSPasteboard.PasteboardType(UTType.plainText.identifier))?.trimmingCharacters(in: .whitespacesAndNewlines),
           let num = Int(str) {
            return num
        }
        return nil
    }
}

struct MoleculeScene3DView: NSViewRepresentable {
    @ObservedObject var store: MoleculeBuilderStore

    func makeCoordinator() -> Coordinator {
        Coordinator(store: store)
    }

    func makeNSView(context: Context) -> DroppableSCNView {
        let scnView = DroppableSCNView(frame: .zero, options: nil)
        scnView.backgroundColor = .white
        scnView.allowsCameraControl = true
        scnView.autoenablesDefaultLighting = true
        scnView.antialiasingMode = .multisampling4X

        scnView.onDragTargetingChanged = { targeted in
            DispatchQueue.main.async {
                context.coordinator.store.isDropTargeted = targeted
            }
        }
        scnView.onAtomClicked = { atomID in
            DispatchQueue.main.async {
                let s = context.coordinator.store
                if let atom = s.atoms.first(where: { $0.id == atomID }) {
                    s.handleAtomTap(atom)
                }
            }
        }
        scnView.onAtomDragHover = { targetID in
            DispatchQueue.main.async {
                let s = context.coordinator.store
                if !s.isBondingMode {
                    s.bondSourceAtomID = targetID
                }
            }
        }
        scnView.onAtomDroppedOnAtom = { sourceID, targetID in
            DispatchQueue.main.async {
                context.coordinator.store.reattachAtom(sourceID, to: targetID)
            }
        }
        scnView.onDropAtomicNumber = { atomicNumber, point in
            DispatchQueue.main.async {
                let s = context.coordinator.store
                let radius = ElementData.all.first(where: { $0.atomicNumber == atomicNumber })?.visualAtomRadius ?? 22
                let margin = max(radius + 8, 28)
                let maxX = max(s.canvasSize.width - margin, margin)
                let maxY = max(s.canvasSize.height - margin, margin)
                let clamped = CGPoint(
                    x: min(max(point.x, margin), maxX),
                    y: min(max(point.y, margin), maxY)
                )
                _ = s.addAtom(atomicNumber: atomicNumber, at: clamped, z: 0, autoBond: true)
            }
        }

        let scene = SCNScene()
        scene.background.contents = NSColor.white
        scnView.scene = scene

        // Camera
        let cameraNode = SCNNode()
        cameraNode.name = "mainCamera"
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.fieldOfView = 42
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.zFar = 100
        cameraNode.position = SCNVector3(0, 0.4, 9.5)
        scene.rootNode.addChildNode(cameraNode)

        // Key + Fill lighting for crisp 3D depth
        let keyLight = SCNNode()
        keyLight.light = SCNLight()
        keyLight.light?.type = .directional
        keyLight.light?.intensity = 900
        keyLight.eulerAngles = SCNVector3(-Float.pi / 4, Float.pi / 5, 0)
        scene.rootNode.addChildNode(keyLight)

        let ambientLight = SCNNode()
        ambientLight.light = SCNLight()
        ambientLight.light?.type = .ambient
        ambientLight.light?.intensity = 450
        ambientLight.light?.color = NSColor(white: 0.96, alpha: 1)
        scene.rootNode.addChildNode(ambientLight)

        let moleculeRoot = SCNNode()
        moleculeRoot.name = "moleculeRoot"
        scene.rootNode.addChildNode(moleculeRoot)

        let clickRecognizer = NSClickGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleClick(_:)))
        scnView.addGestureRecognizer(clickRecognizer)

        context.coordinator.scnView = scnView
        context.coordinator.lastCameraReset = store.cameraResetCounter

        rebuildScene(in: scnView, coordinator: context.coordinator)
        return scnView
    }

    func updateNSView(_ scnView: DroppableSCNView, context: Context) {
        context.coordinator.store = store

        if context.coordinator.lastCameraReset != store.cameraResetCounter {
            context.coordinator.lastCameraReset = store.cameraResetCounter
            resetCamera(in: scnView)
        }

        rebuildScene(in: scnView, coordinator: context.coordinator)
    }

    private func idealCameraZ() -> CGFloat {
        guard !store.atoms.isEmpty else { return 9.5 }
        let cx = max(store.canvasSize.width * 0.5, 260)
        let cy = max(store.canvasSize.height * 0.5, 220)
        let scale: CGFloat = 1.0 / 52.0
        var maxDist: CGFloat = 1.5
        for atom in store.atoms {
            let x = (atom.position.x - cx) * scale
            let y = -(atom.position.y - cy) * scale
            let z = atom.z * scale
            let r = (atom.element?.visualAtomRadius ?? 22) / 58.0
            let dist = sqrt(x * x + y * y + z * z) + r
            if dist > maxDist { maxDist = dist }
        }
        return max(9.5, maxDist * 2.85 + 2.4)
    }

    private func resetCamera(in scnView: SCNView) {
        scnView.pointOfView?.position = SCNVector3(0, 0.4, idealCameraZ())
        scnView.pointOfView?.eulerAngles = SCNVector3Zero
        if let root = scnView.scene?.rootNode.childNode(withName: "moleculeRoot", recursively: false) {
            root.eulerAngles = SCNVector3Zero
        }
    }

    private func rebuildScene(in scnView: SCNView, coordinator: Coordinator) {
        guard let root = scnView.scene?.rootNode.childNode(withName: "moleculeRoot", recursively: false) else { return }

        if coordinator.lastAtomCount != store.atoms.count {
            coordinator.lastAtomCount = store.atoms.count
            if let cam = scnView.scene?.rootNode.childNode(withName: "mainCamera", recursively: false) {
                cam.position = SCNVector3(0, 0.4, idealCameraZ())
            }
        }

        root.childNodes.forEach { $0.removeFromParentNode() }

        if store.isAutoRotating && !store.atoms.isEmpty {
            if root.action(forKey: "autoRotate") == nil {
                let spin = SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: CGFloat.pi * 2, z: 0, duration: 16))
                root.runAction(spin, forKey: "autoRotate")
            }
        } else {
            root.removeAction(forKey: "autoRotate")
        }

        guard !store.atoms.isEmpty else { return }

        let cx = max(store.canvasSize.width * 0.5, 260)
        let cy = max(store.canvasSize.height * 0.5, 220)
        let scale: CGFloat = 1.0 / 52.0

        func worldPos(for atom: MoleculeAtom) -> SCNVector3 {
            let x = (atom.position.x - cx) * scale
            let y = -(atom.position.y - cy) * scale
            let z = atom.z * scale
            return SCNVector3(x, y, z)
        }

        let positionsByID = Dictionary(uniqueKeysWithValues: store.atoms.map { ($0.id, worldPos(for: $0)) })

        for bond in store.bonds {
            guard let p1 = positionsByID[bond.fromAtomID],
                  let p2 = positionsByID[bond.toAtomID] else { continue }
            let bondNode = makeBondNode(bond: bond, from: p1, to: p2, dimmed: store.displayMode == .electronCloud)
            root.addChildNode(bondNode)

            if store.displayMode == .electronCloud {
                let cloudNode = makeBondElectronCloudNode(from: p1, to: p2, order: bond.order)
                root.addChildNode(cloudNode)
            }
        }

        for atom in store.atoms {
            guard let element = atom.element, let pos = positionsByID[atom.id] else { continue }
            let radius = element.visualAtomRadius / 58.0
            let isSelected = store.selectedAtomID == atom.id
            let isBondSource = store.bondSourceAtomID == atom.id

            let atomNode = makeAtomNode(
                atom: atom,
                element: element,
                position: pos,
                radius: radius,
                isSelected: isSelected,
                isBondSource: isBondSource
            )
            root.addChildNode(atomNode)

            if store.displayMode == .orbitals {
                let orbitalNode = makeOrbitalsNode(
                    atom: atom,
                    element: element,
                    position: pos,
                    radius: radius,
                    positionsByID: positionsByID
                )
                root.addChildNode(orbitalNode)
            } else if store.displayMode == .electronCloud {
                let cloudNode = makeAtomElectronCloudNode(
                    element: element,
                    position: pos,
                    radius: radius
                )
                root.addChildNode(cloudNode)
            }
        }
    }

    // MARK: - 3D Geometry Builders

    private func makeAtomNode(
        atom: MoleculeAtom,
        element: ChemicalElement,
        position: SCNVector3,
        radius: CGFloat,
        isSelected: Bool,
        isBondSource: Bool
    ) -> SCNNode {
        let sphere = SCNSphere(radius: radius)
        sphere.segmentCount = 40

        let nsColor = NSColor(element.cpkColor)
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = nsColor
        material.roughness.contents = 0.26
        material.metalness.contents = 0.08
        if isBondSource {
            material.emission.contents = NSColor.systemCyan.withAlphaComponent(0.45)
        } else if isSelected {
            material.emission.contents = nsColor.withAlphaComponent(0.28)
        }
        sphere.materials = [material]

        let node = SCNNode(geometry: sphere)
        node.name = "atom:\(atom.id.uuidString)"
        node.position = position

        if isSelected || isBondSource {
            let torus = SCNTorus(ringRadius: radius * 1.24, pipeRadius: 0.03)
            let ringMat = SCNMaterial()
            ringMat.diffuse.contents = isBondSource ? NSColor.systemCyan : NSColor.labelColor
            torus.materials = [ringMat]
            let ringNode = SCNNode(geometry: torus)
            ringNode.constraints = [SCNBillboardConstraint()]
            ringNode.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            node.addChildNode(ringNode)
        }

        let textGeo = SCNText(string: element.symbol, extrusionDepth: 0.02)
        textGeo.font = NSFont.systemFont(ofSize: 0.34, weight: .bold)
        textGeo.flatness = 0.1
        let textMat = SCNMaterial()
        textMat.diffuse.contents = element.prefersLightLabelOnCPK ? NSColor.white : NSColor.black.withAlphaComponent(0.90)
        textGeo.materials = [textMat]

        let textNode = SCNNode(geometry: textGeo)
        let (minBound, maxBound) = textNode.boundingBox
        let dx = (maxBound.x - minBound.x) * 0.5 + minBound.x
        let dy = (maxBound.y - minBound.y) * 0.5 + minBound.y
        textNode.pivot = SCNMatrix4MakeTranslation(dx, dy, 0)
        textNode.position = SCNVector3(0, 0, radius + 0.12)

        let labelHolder = SCNNode()
        labelHolder.constraints = [SCNBillboardConstraint()]
        labelHolder.addChildNode(textNode)
        node.addChildNode(labelHolder)

        return node
    }

    private func makeBondNode(bond: MoleculeBond, from p1: SCNVector3, to p2: SCNVector3, dimmed: Bool) -> SCNNode {
        let vx = p2.x - p1.x
        let vy = p2.y - p1.y
        let vz = p2.z - p1.z
        let length = sqrt(vx * vx + vy * vy + vz * vz)
        guard length > 0.001 else { return SCNNode() }

        let container = SCNNode()
        container.name = "bond:\(bond.id.uuidString)"
        container.position = SCNVector3((p1.x + p2.x) * 0.5, (p1.y + p2.y) * 0.5, (p1.z + p2.z) * 0.5)

        let dir = SIMD3<Double>(Double(vx / length), Double(vy / length), Double(vz / length))
        let up = SIMD3<Double>(0, 1, 0)
        let crossProd = simd_cross(up, dir)
        let dotProd = simd_dot(up, dir)

        if simd_length(crossProd) < 0.0001 {
            if dotProd < 0 {
                container.rotation = SCNVector4(1, 0, 0, Float.pi)
            }
        } else {
            let axis = simd_normalize(crossProd)
            let angle = acos(min(max(dotProd, -1.0), 1.0))
            container.rotation = SCNVector4(axis.x, axis.y, axis.z, angle)
        }

        let offsets: [CGFloat] = {
            switch bond.order {
            case .coordination: return [0]
            case .single: return [0]
            case .double: return [-0.09, 0.09]
            case .triple: return [-0.125, 0, 0.125]
            }
        }()

        if bond.order == .coordination {
            let count = 6
            let segH = CGFloat(length) / 11.0
            let dashMat = SCNMaterial()
            dashMat.lightingModel = .physicallyBased
            dashMat.diffuse.contents = NSColor(red: 0.25, green: 0.55, blue: 0.78, alpha: dimmed ? 0.28 : 0.72)
            dashMat.roughness.contents = 0.32
            dashMat.metalness.contents = 0.15
            let step = (CGFloat(length) - segH) / CGFloat(count - 1)
            for i in 0..<count {
                let cyl = SCNCylinder(radius: 0.045, height: segH)
                cyl.radialSegmentCount = 14
                cyl.materials = [dashMat]
                let cylNode = SCNNode(geometry: cyl)
                cylNode.name = "bond:\(bond.id.uuidString)"
                let y = -CGFloat(length) * 0.5 + segH * 0.5 + CGFloat(i) * step
                cylNode.position = SCNVector3(0, y, 0)
                container.addChildNode(cylNode)
            }
            return container
        }

        let cylRadius: CGFloat = bond.order == .single ? 0.085 : 0.055
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = NSColor(calibratedWhite: 0.24, alpha: dimmed ? 0.35 : 0.95)
        mat.roughness.contents = 0.28
        mat.metalness.contents = 0.25

        for offset in offsets {
            let cyl = SCNCylinder(radius: cylRadius, height: CGFloat(length))
            cyl.radialSegmentCount = 20
            cyl.materials = [mat]
            let cylNode = SCNNode(geometry: cyl)
            cylNode.name = "bond:\(bond.id.uuidString)"
            cylNode.position = SCNVector3(offset, 0, 0)
            container.addChildNode(cylNode)
        }

        return container
    }

    private func makeOrbitalsNode(
        atom: MoleculeAtom,
        element: ChemicalElement,
        position: SCNVector3,
        radius: CGFloat,
        positionsByID: [UUID: SCNVector3]
    ) -> SCNNode {
        let holder = SCNNode()
        holder.position = position

        let sSphere = SCNSphere(radius: radius * 1.48)
        sSphere.segmentCount = 28
        let sMat = SCNMaterial()
        sMat.diffuse.contents = NSColor.systemBlue.withAlphaComponent(0.11)
        sMat.transparency = 0.35
        sMat.isDoubleSided = true
        sSphere.materials = [sMat]
        holder.addChildNode(SCNNode(geometry: sSphere))

        let orbitalType = element.valenceOrbitalType
        guard orbitalType != "s" else { return holder }

        var directions: [SIMD3<Double>] = store.bonds.compactMap { bond in
            let otherID: UUID?
            if bond.fromAtomID == atom.id {
                otherID = bond.toAtomID
            } else if bond.toAtomID == atom.id {
                otherID = bond.fromAtomID
            } else {
                otherID = nil
            }
            guard let targetID = otherID, let p2 = positionsByID[targetID] else { return nil }
            let v = SIMD3<Double>(Double(p2.x - position.x), Double(p2.y - position.y), Double(p2.z - position.z))
            let len = simd_length(v)
            return len > 0.001 ? v / len : nil
        }

        if orbitalType == "p" {
            if directions.isEmpty {
                directions = [SIMD3(1, 0, 0), SIMD3(0, 1, 0)]
            }
            for dir in directions {
                holder.addChildNode(make3DLobePair(direction: dir, radius: radius, posColor: .systemCyan, negColor: .systemOrange))
            }
        } else if orbitalType == "d" {
            let dirs = [
                simd_normalize(SIMD3<Double>(1, 1, 0)),
                simd_normalize(SIMD3<Double>(-1, 1, 0))
            ]
            for dir in dirs {
                holder.addChildNode(make3DLobePair(direction: dir, radius: radius, posColor: .systemPurple, negColor: .systemTeal))
            }
        } else if orbitalType == "f" {
            for i in 0..<3 {
                let a = Double(i) * (.pi / 3)
                let dir = SIMD3<Double>(cos(a), sin(a), 0)
                holder.addChildNode(make3DLobePair(direction: dir, radius: radius, posColor: .systemPink, negColor: .systemIndigo))
            }
        }

        return holder
    }

    private func make3DLobePair(direction: SIMD3<Double>, radius: CGFloat, posColor: NSColor, negColor: NSColor) -> SCNNode {
        let pair = SCNNode()
        let up = SIMD3<Double>(0, 1, 0)
        let crossProd = simd_cross(up, direction)
        let dotProd = simd_dot(up, direction)

        if simd_length(crossProd) < 0.0001 {
            if dotProd < 0 {
                pair.rotation = SCNVector4(1, 0, 0, Float.pi)
            }
        } else {
            let axis = simd_normalize(crossProd)
            let angle = acos(min(max(dotProd, -1.0), 1.0))
            pair.rotation = SCNVector4(axis.x, axis.y, axis.z, angle)
        }

        let lobeDist = radius * 1.15
        let lobeScale = SCNVector3(0.55, 1.15, 0.55)

        let posGeo = SCNSphere(radius: radius * 0.95)
        let posMat = SCNMaterial()
        posMat.diffuse.contents = posColor.withAlphaComponent(0.32)
        posMat.isDoubleSided = true
        posGeo.materials = [posMat]
        let posNode = SCNNode(geometry: posGeo)
        posNode.scale = lobeScale
        posNode.position = SCNVector3(0, lobeDist, 0)
        pair.addChildNode(posNode)

        let negGeo = SCNSphere(radius: radius * 0.95)
        let negMat = SCNMaterial()
        negMat.diffuse.contents = negColor.withAlphaComponent(0.32)
        negMat.isDoubleSided = true
        negGeo.materials = [negMat]
        let negNode = SCNNode(geometry: negGeo)
        negNode.scale = lobeScale
        negNode.position = SCNVector3(0, -lobeDist, 0)
        pair.addChildNode(negNode)

        return pair
    }

    private func makeAtomElectronCloudNode(element: ChemicalElement, position: SCNVector3, radius: CGFloat) -> SCNNode {
        let holder = SCNNode()
        holder.position = position

        let en = element.properties?.electronegativity ?? 2.0
        let baseCloudRadius = radius * (2.0 + CGFloat(min(en, 4.0)) * 0.14)
        let baseColor = NSColor(element.cpkColor)

        let layers: [(CGFloat, CGFloat)] = [
            (0.62, 0.20),
            (0.84, 0.12),
            (1.00, 0.07)
        ]

        for (scaleFactor, alpha) in layers {
            let sphere = SCNSphere(radius: baseCloudRadius * scaleFactor)
            sphere.segmentCount = 28
            let mat = SCNMaterial()
            mat.diffuse.contents = baseColor.withAlphaComponent(alpha)
            mat.emission.contents = NSColor.systemCyan.withAlphaComponent(alpha * 0.35)
            mat.writesToDepthBuffer = false
            sphere.materials = [mat]
            holder.addChildNode(SCNNode(geometry: sphere))
        }

        return holder
    }

    private func makeBondElectronCloudNode(from p1: SCNVector3, to p2: SCNVector3, order: BondOrder) -> SCNNode {
        let vx = p2.x - p1.x
        let vy = p2.y - p1.y
        let vz = p2.z - p1.z
        let length = sqrt(vx * vx + vy * vy + vz * vz)
        guard length > 0.001 else { return SCNNode() }

        let capsule = SCNCapsule(capRadius: order == .coordination ? 0.22 : (order == .single ? 0.34 : (order == .double ? 0.44 : 0.52)), height: CGFloat(length) + 0.6)
        let mat = SCNMaterial()
        mat.diffuse.contents = NSColor.systemCyan.withAlphaComponent(0.14)
        mat.writesToDepthBuffer = false
        capsule.materials = [mat]

        let node = SCNNode(geometry: capsule)
        node.position = SCNVector3((p1.x + p2.x) * 0.5, (p1.y + p2.y) * 0.5, (p1.z + p2.z) * 0.5)

        let dir = SIMD3<Double>(Double(vx / length), Double(vy / length), Double(vz / length))
        let up = SIMD3<Double>(0, 1, 0)
        let crossProd = simd_cross(up, dir)
        let dotProd = simd_dot(up, dir)

        if simd_length(crossProd) < 0.0001 {
            if dotProd < 0 {
                node.rotation = SCNVector4(1, 0, 0, Float.pi)
            }
        } else {
            let axis = simd_normalize(crossProd)
            let angle = acos(min(max(dotProd, -1.0), 1.0))
            node.rotation = SCNVector4(axis.x, axis.y, axis.z, angle)
        }

        return node
    }

    // MARK: - Coordinator for 3D Hit Testing

    @MainActor
    final class Coordinator: NSObject {
        var store: MoleculeBuilderStore
        weak var scnView: SCNView?
        var lastCameraReset: Int = 0
        var lastAtomCount: Int = 0

        init(store: MoleculeBuilderStore) {
            self.store = store
        }

        @objc func handleClick(_ recognizer: NSClickGestureRecognizer) {
            guard let scnView else { return }
            let location = recognizer.location(in: scnView)
            let hits = scnView.hitTest(location, options: [SCNHitTestOption.searchMode: SCNHitTestSearchMode.all.rawValue])

            for hit in hits {
                var current: SCNNode? = hit.node
                while let node = current {
                    if let name = node.name {
                        if name.hasPrefix("atom:"),
                           let uuid = UUID(uuidString: String(name.dropFirst(5))),
                           let atom = store.atoms.first(where: { $0.id == uuid }) {
                            store.handleAtomTap(atom)
                            return
                        } else if name.hasPrefix("bond:"),
                                  let uuid = UUID(uuidString: String(name.dropFirst(5))) {
                            store.cycleBondOrder(uuid)
                            return
                        }
                    }
                    current = node.parent
                }
            }
        }
    }
}
