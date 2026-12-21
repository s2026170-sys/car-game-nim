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
proc createGround(name: cstring, w, h: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateGround(#, {width: #, height: #}, #)".}
proc importMesh(meshNames, rootUrl, fileName: cstring, scene: Scene, onSuccess: proc(meshes: seq[Mesh])) {.importjs: "BABYLON.SceneLoader.ImportMesh(#, #, #, #, #)".}

proc addShadowCaster(sg: ShadowGenerator, mesh: Mesh, includeDescendants: bool) {.importjs: "#.addShadowCaster(#, #)".}
proc setTarget(cam: Camera, target: Vector3) {.importjs: "#.setTarget(#)".}
proc render(scene: Scene) {.importjs: "#.render()".}
proc runRenderLoop(engine: Engine, fn: proc()) {.importjs: "#.runRenderLoop(#)".}

proc main() =
  let canvas = document.getElementById("renderCanvas")
  let engine = newEngine(canvas, true)
  let scene = newScene(engine)

  # 爽やかな青空
  scene.clearColor = newColor4(0.45, 0.72, 0.95, 1.0)

  let camera = newFreeCamera("cam", newVector3(0, 7, -14), scene)
  let hemiLight = newHemisphericLight("hemi", newVector3(0, 1, 0), scene)
  hemiLight.intensity = 0.8

  let sunLight = newDirectionalLight("sun", newVector3(-0.5, -1.0, 0.5), scene)
  sunLight.position = newVector3(60, 100, -60)
  sunLight.intensity = 0.9

  let sg = newShadowGenerator(1024, sunLight)
  sg.useBlurExponentialShadowMap = true

  # マテリアル設定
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

  # 広大な芝生フィールド
  let ground = createGround("ground", 500.0, 500.0, scene)
  ground.material = grassMat
  ground.receiveShadows = true

  # オーバル（楕円）サーキットコースの生成
  let trackSegments = 72
  let radiusX = 90.0
  let radiusZ = 140.0
  let roadWidth = 18.0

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
    let segLen = sqrt(dx*dx + dz*dz) + 1.2
    let segAngle = arctan2(dx, dz)

    # アスファルト路面
    let road = createBox(cstring("road_" & $i), roadWidth, 0.06, segLen, scene)
    road.position = newVector3(midX, 0.03, midZ)
    road.rotation.y = segAngle
    road.material = roadMat
    road.receiveShadows = true

    # 内側・外側の縁石（赤白ストライプ）
    let mat = if i mod 2 == 0: curbRed else: curbWhite
    for side in [-1.0, 1.0]:
      let offset = side * (roadWidth * 0.5 + 0.6)
      let curb = createBox(cstring("curb_" & $i), 1.2, 0.15, segLen, scene)
      curb.position = newVector3(midX + cos(segAngle) * offset, 0.075, midZ - sin(segAngle) * offset)
      curb.rotation.y = segAngle
      curb.material = mat

  # スタート・ゴールライン（X = radiusX, Z = 0 付近）
  let startLine = createBox("startLine", roadWidth, 0.08, 2.0, scene)
  startLine.position = newVector3(radiusX, 0.04, 0.0)
  startLine.material = startMat

  # 自機（Range Rover）の親ノード
  let carRoot = newTransformNode("carRoot", scene)
  let carHolder = newTransformNode("carHolder", scene)
  carHolder.parent = carRoot
  # モデルのサイズと向きを調整
  carHolder.scaling = newVector3(1.5, 1.5, 1.5)
  carHolder.rotation.y = PI # もし前後逆なら 0.0 や PI/2.0 に変更

  importMesh("", "./", "car.glb", scene, proc(meshes: seq[Mesh]) =
    if meshes.len > 0:
      meshes[0].parent = carHolder
      for m in meshes:
        sg.addShadowCaster(m, true)
  )

  # 車両の初期位置（スタートラインの手前）
  var carX = radiusX
  var carZ = -10.0
  var carAngle = 0.0 # 北（+Z方向）向き
  var velocity = 0.0
  var steerAngle = 0.0

  # ラップ計測用変数
  var lap = 1
  var elapsedFrames = 0
  var passedHalfway = false

  let speedEl = document.getElementById("speedVal")
  let lapEl = document.getElementById("lapVal")
  let timeEl = document.getElementById("timeVal")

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

    # アクセル・ブレーキ（W: 87, S: 83）
    let isDrifting = keys[16] # Shiftキー
    if keys[87]:
      velocity += 0.025
    elif keys[83]:
      velocity -= 0.035
    else:
      # 自然減速（エンジンブレーキ）
      velocity *= 0.985

    # 最高速度制限
    let maxSpeed = if isDrifting: 1.15 else: 1.35
    if velocity > maxSpeed: velocity = maxSpeed
    if velocity < -0.45: velocity = -0.45

    # ステアリング（A: 65, D: 68）
    var targetSteer = 0.0
    if keys[65]: targetSteer = -1.0
    if keys[68]: targetSteer = 1.0
    steerAngle += (targetSteer - steerAngle) * 0.15

    # 車が動いている時だけハンドルが効く（バック時は逆転）
    let turnRate = if isDrifting: 0.038 else: 0.026
    if abs(velocity) > 0.01:
      let dir = if velocity >= 0: 1.0 else: -1.0
      carAngle += steerAngle * turnRate * dir * min(abs(velocity) * 2.0, 1.0)

    # 座標更新
    carX += sin(carAngle) * velocity
    carZ += cos(carAngle) * velocity

    carRoot.position.x = carX
    carRoot.position.z = carZ
    carRoot.rotation.y = carAngle
    # ドリフト時は車体が少し横滑りする演出
    carHolder.rotation.y = PI + (if isDrifting: steerAngle * 0.22 else: 0.0)

    # 中間地点とゴールライン通過判定
    if carX < -radiusX * 0.5:
      passedHalfway = true
    if passedHalfway and carX > 0.0 and carZ >= 0.0 and carZ < 15.0:
      inc lap
      passedHalfway = false
      lapEl.innerText = cstring($lap)

    # HUD（スピードメーター・タイム）更新
    let kmh = int(abs(velocity) * 140.0)
    speedEl.innerText = cstring($kmh)
    let sec = float(elapsedFrames div 6) / 10.0
    timeEl.innerText = cstring($sec)

    # 酔い防止の安定した追従カメラ
    camera.position.x = carX - sin(carAngle) * 12.0
    camera.position.z = carZ - cos(carAngle) * 12.0
    camera.position.y = 5.0
    camera.setTarget(newVector3(carX + sin(carAngle) * 8.0, 1.2, carZ + cos(carAngle) * 8.0))

    scene.render()
  )

window.onload = proc(e: Event) = main()
