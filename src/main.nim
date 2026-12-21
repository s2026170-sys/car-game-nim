import std/[dom, math]

# --- Babylon.js バインディング定義 ---
type
  Engine {.importjs: "BABYLON.Engine".} = ref object
  Scene {.importjs: "BABYLON.Scene".} = ref object
    clearColor*: Color4
  Vector3 {.importjs: "BABYLON.Vector3".} = ref object
    x*, y*, z*: float
  Color3 {.importjs: "BABYLON.Color3".} = ref object
  Color4 {.importjs: "BABYLON.Color4".} = ref object
  Camera {.importjs: "BABYLON.FreeCamera".} = ref object
    position*: Vector3
  HemisphericLight {.importjs: "BABYLON.HemisphericLight".} = ref object
    intensity*: float
  DirectionalLight {.importjs: "BABYLON.DirectionalLight".} = ref object
    position*: Vector3
    intensity*: float
  ShadowGenerator {.importjs: "BABYLON.ShadowGenerator".} = ref object
    useBlurExponentialShadowMap*: bool
  TransformNode {.importjs: "BABYLON.TransformNode".} = ref object
    position*: Vector3
    rotation*: Vector3
    scaling*: Vector3
    parent*: TransformNode
  Mesh {.importjs: "BABYLON.Mesh".} = ref object
    position*: Vector3
    rotation*: Vector3
    scaling*: Vector3
    material*: StandardMaterial
    parent*: TransformNode
    receiveShadows*: bool
  StandardMaterial {.importjs: "BABYLON.StandardMaterial".} = ref object
    diffuseColor*: Color3
    specularColor*: Color3
    emissiveColor*: Color3

proc newEngine(canvas: Element, antialias: bool): Engine {.importjs: "new BABYLON.Engine(#, #)".}
proc newScene(engine: Engine): Scene {.importjs: "new BABYLON.Scene(#)".}
proc newVector3(x, y, z: float): Vector3 {.importjs: "new BABYLON.Vector3(#, #, #)".}
proc newColor3(r, g, b: float): Color3 {.importjs: "new BABYLON.Color3(#, #, #)".}
proc newColor4(r, g, b, a: float): Color4 {.importjs: "new BABYLON.Color4(#, #, #, #)".}
proc newFreeCamera(name: cstring, pos: Vector3, scene: Scene): Camera {.importjs: "new BABYLON.FreeCamera(#, #, #)".}
proc newHemisphericLight(name: cstring, dir: Vector3, scene: Scene): HemisphericLight {.importjs: "new BABYLON.HemisphericLight(#, #, #)".}
proc newDirectionalLight(name: cstring, dir: Vector3, scene: Scene): DirectionalLight {.importjs: "new BABYLON.DirectionalLight(#, #, #)".}
proc newShadowGenerator(size: int, light: DirectionalLight): ShadowGenerator {.importjs: "new BABYLON.ShadowGenerator(#, #)".}
proc newTransformNode(name: cstring, scene: Scene): TransformNode {.importjs: "new BABYLON.TransformNode(#, #)".}
proc newStandardMaterial(name: cstring, scene: Scene): StandardMaterial {.importjs: "new BABYLON.StandardMaterial(#, #)".}

proc createBox(name: cstring, w, h, d: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateBox(#, {width: #, height: #, depth: #}, #)".}
proc createCylinder(name: cstring, h, dTop, dBot: float, tess: int, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateCylinder(#, {height: #, diameterTop: #, diameterBottom: #, tessellation: #}, #)".}
proc createGround(name: cstring, w, h: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateGround(#, {width: #, height: #}, #)".}
proc importMesh(meshNames, rootUrl, fileName: cstring, scene: Scene, onSuccess: proc(meshes: seq[Mesh])) {.importjs: "BABYLON.SceneLoader.ImportMesh(#, #, #, #, #)".}
proc cloneMesh(mesh: Mesh, name: cstring, newParent: TransformNode): Mesh {.importjs: "#.clone(#, #)".}

proc addShadowCaster(sg: ShadowGenerator, mesh: Mesh, includeDescendants: bool) {.importjs: "#.addShadowCaster(#, #)".}
proc setTarget(cam: Camera, target: Vector3) {.importjs: "#.setTarget(#)".}
proc render(scene: Scene) {.importjs: "#.render()".}
proc runRenderLoop(engine: Engine, fn: proc()) {.importjs: "#.runRenderLoop(#)".}

# ライバルカーのデータ構造
type
  RivalCar = object
    root: TransformNode
    trackAngle: float   # コース上の周回角度（ラジアン）
    baseSpeed: float    # 基本スピード
    laneOffset: float   # コース中央からの左右ズレ（イン・アウト）
    lap: int
    totalProgress: float

proc main() =
  let canvas = document.getElementById("renderCanvas")
  let engine = newEngine(canvas, true)
  let scene = newScene(engine)

  scene.clearColor = newColor4(0.45, 0.72, 0.95, 1.0)

  let camera = newFreeCamera("cam", newVector3(0, 7, -14), scene)
  let hemiLight = newHemisphericLight("hemi", newVector3(0, 1, 0), scene)
  hemiLight.intensity = 0.8

  let sunLight = newDirectionalLight("sun", newVector3(-0.5, -1.0, 0.5), scene)
  sunLight.position = newVector3(60, 100, -60)
  sunLight.intensity = 0.9

  let sg = newShadowGenerator(1024, sunLight)
  sg.useBlurExponentialShadowMap = true

  let grassMat = newStandardMaterial("grassMat", scene)
  grassMat.diffuseColor = newColor3(0.28, 0.48, 0.22)
  grassMat.specularColor = newColor3(0.05, 0.05, 0.05)

  let roadMat = newStandardMaterial("roadMat", scene)
  roadMat.diffuseColor = newColor3(0.22, 0.23, 0.25)

  let curbRed = newStandardMaterial("curbRed", scene)
  curbRed.diffuseColor = newColor3(0.85, 0.15, 0.15)

  let curbWhite = newStandardMaterial("curbWhite", scene)
  curbWhite.diffuseColor = newColor3(0.95, 0.95, 0.95)

  let startMat = newStandardMaterial("startMat", scene)
  startMat.diffuseColor = newColor3(1.0, 0.85, 0.1)
  startMat.emissiveColor = newColor3(0.4, 0.3, 0.0)

  let pillarMat = newStandardMaterial("pillarMat", scene)
  pillarMat.diffuseColor = newColor3(0.85, 0.85, 0.88)

  let ground = createGround("ground", 500.0, 500.0, scene)
  ground.material = grassMat
  ground.receiveShadows = true

  # オーバルサーキット（幅 24.0）
  let trackSegments = 80
  let radiusX = 95.0
  let radiusZ = 145.0
  let roadWidth = 24.0

  for i in 0..<trackSegments:
    let a1 = (float(i) / float(trackSegments)) * 2.0 * PI
    let a2 = (float(i + 1) / float(trackSegments)) * 2.0 * PI

    let x1 = cos(a1) * radiusX
    let z1 = sin(a1) * radiusZ
    let x2 = cos(a2) * radiusX
    let z2 = sin(a2) * radiusZ

    let midX = (x1 + x2) * 0.5
    let midZ = (z1 + z2) * 0.5
    let dx = x2 - x1
    let dz = z2 - z1
    let segLen = sqrt(dx*dx + dz*dz) + 1.5
    let segAngle = arctan2(dx, dz)

    let road = createBox(cstring("road_" & $i), roadWidth, 0.06, segLen, scene)
    road.position = newVector3(midX, 0.03, midZ)
    road.rotation.y = segAngle
    road.material = roadMat
    road.receiveShadows = true

    let mat = if i mod 2 == 0: curbRed else: curbWhite
    for side in [-1.0, 1.0]:
      let offset = side * (roadWidth * 0.5 + 0.6)
      let curb = createBox(cstring("curb_" & $i), 1.2, 0.18, segLen, scene)
      curb.position = newVector3(midX + cos(segAngle) * offset, 0.09, midZ - sin(segAngle) * offset)
      curb.rotation.y = segAngle
      curb.material = mat

    # 8セグメントごとにコース脇の照明ポール（スピード感アップ）を配置
    if i mod 8 == 0:
      let poleOffset = roadWidth * 0.5 + 3.5
      let pole = createCylinder(cstring("pole_" & $i), 7.0, 0.25, 0.35, 8, scene)
      pole.position = newVector3(midX + cos(segAngle) * poleOffset, 3.5, midZ - sin(segAngle) * poleOffset)
      pole.material = pillarMat
      sg.addShadowCaster(pole, true)

  # スタート・ゴールゲート（アーチ）
  let startLine = createBox("startLine", roadWidth, 0.08, 2.5, scene)
  startLine.position = newVector3(radiusX, 0.04, 0.0)
  startLine.material = startMat

  let gateTop = createBox("gateTop", roadWidth + 4.0, 1.5, 1.5, scene)
  gateTop.position = newVector3(radiusX, 7.5, 0.0)
  gateTop.material = curbRed
  sg.addShadowCaster(gateTop, true)

  # 自機（Range Rover）
  let carRoot = newTransformNode("carRoot", scene)
  let carHolder = newTransformNode("carHolder", scene)
  carHolder.parent = carRoot
  carHolder.position = newVector3(0.0, 0.65, 0.0)
  carHolder.scaling = newVector3(1.5, 1.5, 1.5)
  carHolder.rotation.y = 0.0

  # ライバルカー3台の初期化
  var rivals: seq[RivalCar] = @[]
  let rivalConfigs = [
    (startAngle: 0.04, speed: 0.0074, lane: -5.5), # イン側を走る速いライバル
    (startAngle: 0.08, speed: 0.0069, lane: 4.5),  # アウト側を走る中堅ライバル
    (startAngle: 0.12, speed: 0.0064, lane: 0.0)   # 中央を走るライバル
  ]

  for i, cfg in rivalConfigs:
    let rRoot = newTransformNode(cstring("rival_" & $i), scene)
    rivals.add(RivalCar(
      root: rRoot,
      trackAngle: cfg.startAngle,
      baseSpeed: cfg.speed,
      laneOffset: cfg.lane,
      lap: 1,
      totalProgress: cfg.startAngle
    ))

  # car.glb を読み込んで自機とライバル3台に適用
  importMesh("", "./", "car.glb", scene, proc(meshes: seq[Mesh]) =
    if meshes.len > 0:
      meshes[0].parent = carHolder
      for m in meshes:
        sg.addShadowCaster(m, true)

      for i in 0..<rivals.len:
        let rHolder = newTransformNode(cstring("rHolder_" & $i), scene)
        rHolder.parent = rivals[i].root
        rHolder.position = newVector3(0.0, 0.65, 0.0)
        rHolder.scaling = newVector3(1.5, 1.5, 1.5)
        rHolder.rotation.y = 0.0

        let cloned = meshes[0].cloneMesh(cstring("rMesh_" & $i), rHolder)
        sg.addShadowCaster(cloned, true)
  )

  # 車両の初期位置（4番グリッドからスタート！）
  var carX = radiusX - 4.0
  var carZ = -12.0
  var carAngle = 0.0
  var velocity = 0.0
  var steerAngle = 0.0

  var lap = 1
  var elapsedFrames = 0
  var prevPlayerAngle = -0.08

  let speedEl = document.getElementById("speedVal")
  let lapEl = document.getElementById("lapVal")
  let timeEl = document.getElementById("timeVal")

  # 順位表示バッジを画面右上に追加
  let rankEl = document.createElement("div")
  rankEl.setAttribute("style", "position:absolute; top:20px; right:25px; color:#ffffff; background:rgba(0,0,0,0.6); padding:12px 24px; border-radius:12px; font-size:36px; font-weight:bold; pointer-events:none;")
  rankEl.innerText = "4th / 4"
  document.body.appendChild(rankEl)

  # コースアウト警告表示
  let warnEl = document.createElement("div")
  warnEl.setAttribute("style", "position:absolute; top:35%; left:50%; transform:translate(-50%,-50%); color:#ff3333; font-size:36px; font-weight:bold; text-shadow:2px 2px 6px black; pointer-events:none; display:none;")
  warnEl.innerText = "OFF TRACK! (脱線中)"
  document.body.appendChild(warnEl)

  var keys: array[256, bool]
  window.addEventListener("keydown", proc(e: Event) =
    let ke = cast[KeyboardEvent](e)
    if ke.keyCode < 256: keys[ke.keyCode] = true
  )
  window.addEventListener("keyup", proc(e: Event) =
    let ke = cast[KeyboardEvent](e)
    if ke.keyCode < 256: keys[ke.keyCode] = false
  )

  engine.runRenderLoop(proc() =
    inc elapsedFrames

    # Rキー（82）でコース中央へ復帰
    if keys[82]:
      let angleOnTrack = arctan2(carZ / radiusZ, carX / radiusX)
      carX = cos(angleOnTrack) * radiusX
      carZ = sin(angleOnTrack) * radiusZ
      carAngle = arctan2(-sin(angleOnTrack) * radiusX, cos(angleOnTrack) * radiusZ)
      velocity = 0.0

    # コース内外（脱線）判定
    let normX = carX / radiusX
    let normZ = carZ / radiusZ
    let distFromCenter = sqrt(normX * normX + normZ * normZ)
    let isOffTrack = abs(distFromCenter - 1.0) > 0.11
    warnEl.style.display = if isOffTrack: "block" else: "none"

    # アクセル・ブレーキ
    let isDrifting = keys[16]
    if keys[87]:
      velocity += 0.022
    elif keys[83]:
      velocity -= 0.032
    else:
      velocity *= 0.985

    var maxSpeed = if isDrifting: 0.95 else: 1.18
    if isOffTrack:
      maxSpeed = 0.42
      velocity *= 0.96

    if velocity > maxSpeed: velocity = maxSpeed
    if velocity < -0.4: velocity = -0.4

    # ステアリング
    var targetSteer = 0.0
    if keys[65]: targetSteer = -1.0
    if keys[68]: targetSteer = 1.0
    steerAngle += (targetSteer - steerAngle) * 0.18

    let turnRate = if isDrifting: 0.044 else: 0.032
    if abs(velocity) > 0.01:
      let dir = if velocity >= 0: 1.0 else: -1.0
      carAngle += steerAngle * turnRate * dir * min(abs(velocity) * 2.5, 1.0)

    carX += sin(carAngle) * velocity
    carZ += cos(carAngle) * velocity

    # 自機の現在コース角度（0〜2PI）と周回進行度を計算
    var curPlayerAngle = arctan2(carZ / radiusZ, carX / radiusX)
    if curPlayerAngle < 0.0: curPlayerAngle += 2.0 * PI

    # スタートライン（角度0付近）を順方向に跨いだらラップ加算
    if prevPlayerAngle > 5.0 and curPlayerAngle < 1.0:
      inc lap
      lapEl.innerText = cstring($lap)
    elif prevPlayerAngle < 1.0 and curPlayerAngle > 5.0:
      dec lap
      lapEl.innerText = cstring($lap)
    prevPlayerAngle = curPlayerAngle

    let playerTotalProgress = float(lap - 1) * 2.0 * PI + curPlayerAngle

    # ライバルカー3台の更新と接触判定
    var currentRank = 1
    for i in 0..<rivals.len:
      # カーブや直線で少しペースが変化する人間らしいAI
      let speedVariation = 1.0 + sin(float(elapsedFrames) * 0.02 + float(i) * 2.0) * 0.08
      rivals[i].trackAngle += rivals[i].baseSpeed * speedVariation
      rivals[i].totalProgress = rivals[i].trackAngle

      let a = rivals[i].trackAngle
      let nextA = a + 0.02
      let rx = cos(a) * (radiusX + rivals[i].laneOffset)
      let rz = sin(a) * (radiusZ + rivals[i].laneOffset)
      let nrx = cos(nextA) * (radiusX + rivals[i].laneOffset)
      let nrz = sin(nextA) * (radiusZ + rivals[i].laneOffset)

      rivals[i].root.position.x = rx
      rivals[i].root.position.z = rz
      rivals[i].root.rotation.y = arctan2(nrx - rx, nrz - rz)

      # 自機とライバルカーの接触（押し出しバウンス）判定
      let dx = carX - rx
      let dz = carZ - rz
      let dist = sqrt(dx * dx + dz * dz)
      if dist < 3.6 and dist > 0.01:
        let push = (3.6 - dist) * 0.5
        carX += (dx / dist) * push
        carZ += (dz / dist) * push
        velocity *= 0.92

      # 自分より前にいるライバルがいれば順位を下げる
      if rivals[i].totalProgress > playerTotalProgress:
        inc currentRank

    # 順位表示の更新（1st, 2nd, 3rd, 4th）
    let rankStr = case currentRank
      of 1: "1st / 4"
      of 2: "2nd / 4"
      of 3: "3rd / 4"
      else: "4th / 4"
    rankEl.innerText = cstring(rankStr)

    carRoot.position.x = carX
    carRoot.position.z = carZ
    carRoot.rotation.y = carAngle
    carHolder.rotation.y = (if isDrifting: steerAngle * 0.22 else: 0.0)

    # HUD更新
    let kmh = int(abs(velocity) * 140.0)
    speedEl.innerText = cstring($kmh)
    let sec = float(elapsedFrames div 6) / 10.0
    timeEl.innerText = cstring($sec)

    # カメラを少し引いて車全体とライバルが見渡せるアングルに調整
    camera.position.x = carX - sin(carAngle) * 15.5
    camera.position.z = carZ - cos(carAngle) * 15.5
    camera.position.y = 6.2
    camera.setTarget(newVector3(carX + sin(carAngle) * 8.0, 1.5, carZ + cos(carAngle) * 8.0))

    scene.render()
  )

window.onload = proc(e: Event) = main()
