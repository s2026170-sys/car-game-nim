import std/[dom, math, random]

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
    fov*: float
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
proc createGround(name: cstring, w, h: float, scene: Scene): Mesh {.importjs: "new BABYLON.MeshBuilder.CreateGround(#, {width: #, height: #}, #)".}
proc importMesh(meshNames, rootUrl, fileName: cstring, scene: Scene, onSuccess: proc(meshes: seq[Mesh])) {.importjs: "BABYLON.SceneLoader.ImportMesh(#, #, #, #, #)".}
proc cloneMesh(mesh: Mesh, name: cstring, newParent: TransformNode): Mesh {.importjs: "#.clone(#, #)".}

proc addShadowCaster(sg: ShadowGenerator, mesh: Mesh, includeDescendants: bool) {.importjs: "#.addShadowCaster(#, #)".}
proc setTarget(cam: Camera, target: Vector3) {.importjs: "#.setTarget(#)".}
proc render(scene: Scene) {.importjs: "#.render()".}
proc runRenderLoop(engine: Engine, fn: proc()) {.importjs: "#.runRenderLoop(#)".}
proc dispose(mesh: Mesh) {.importjs: "#.dispose()".}

proc playCrashSound() {.importjs: """
  try {
    const ctx = new (window.AudioContext || window.webkitAudioContext)();
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(140, ctx.currentTime);
    osc.frequency.exponentialRampToValueAtTime(28, ctx.currentTime + 0.35);
    gain.gain.setValueAtTime(0.4, ctx.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.01, ctx.currentTime + 0.35);
    osc.connect(gain); gain.connect(ctx.destination);
    osc.start(); osc.stop(ctx.currentTime + 0.35);
  } catch(e) {}
""".}

proc playBoostSound() {.importjs: """
  try {
    const ctx = new (window.AudioContext || window.webkitAudioContext)();
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(220, ctx.currentTime);
    osc.frequency.exponentialRampToValueAtTime(680, ctx.currentTime + 0.25);
    gain.gain.setValueAtTime(0.25, ctx.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.01, ctx.currentTime + 0.25);
    osc.connect(gain); gain.connect(ctx.destination);
    osc.start(); osc.stop(ctx.currentTime + 0.25);
  } catch(e) {}
""".}

type
  TrackNode = object
    x, y, z: float
    yaw, pitch: float

  RivalCar = object
    root: TransformNode
    progress: float # 0.0 〜 float(trackSegments)
    baseSpeed: float
    laneOffset: float
    isWrecked: bool
    wreckTimer: int
    vx, vy, vz: float
    angVelX, angVelY, angVelZ: float

  Debris = object
    mesh: Mesh
    vx, vy, vz: float
    rx, rz: float
    life: int

# 滑らかな山岳標高関数
proc getMountainHeight(x, z: float): float =
  let climb = max(0.0, (z + 140.0) * 0.13)
  let wave = sin(x * 0.02) * 4.0 + cos(z * 0.018) * 4.0
  result = max(0.0, climb + wave)

proc main() =
  randomize()
  let canvas = document.getElementById("renderCanvas")
  let engine = newEngine(canvas, true)
  let scene = newScene(engine)

  scene.clearColor = newColor4(0.42, 0.70, 0.96, 1.0)

  let camera = newFreeCamera("cam", newVector3(0, 5.0, -15.0), scene)
  camera.fov = 0.85
  let hemiLight = newHemisphericLight("hemi", newVector3(0, 1, 0), scene)
  hemiLight.intensity = 0.85

  let sunLight = newDirectionalLight("sun", newVector3(-0.5, -1.0, 0.5), scene)
  sunLight.position = newVector3(80, 160, -80)
  sunLight.intensity = 0.9

  let sg = newShadowGenerator(1024, sunLight)
  sg.useBlurExponentialShadowMap = true

  let grassMat = newStandardMaterial("grassMat", scene)
  grassMat.diffuseColor = newColor3(0.24, 0.45, 0.18)
  grassMat.specularColor = newColor3(0.05, 0.05, 0.05)

  let hillMat = newStandardMaterial("hillMat", scene)
  hillMat.diffuseColor = newColor3(0.30, 0.47, 0.22)

  let roadMat = newStandardMaterial("roadMat", scene)
  roadMat.diffuseColor = newColor3(0.20, 0.21, 0.23)

  let railMat = newStandardMaterial("railMat", scene)
  railMat.diffuseColor = newColor3(0.84, 0.86, 0.90)
  railMat.specularColor = newColor3(0.6, 0.6, 0.6)

  let postMat = newStandardMaterial("postMat", scene)
  postMat.diffuseColor = newColor3(0.35, 0.35, 0.38)

  let boostPadMat = newStandardMaterial("boostPadMat", scene)
  boostPadMat.diffuseColor = newColor3(0.1, 0.8, 1.0)
  boostPadMat.emissiveColor = newColor3(0.0, 0.5, 0.9)

  let startMat = newStandardMaterial("startMat", scene)
  startMat.diffuseColor = newColor3(1.0, 0.85, 0.1)
  startMat.emissiveColor = newColor3(0.4, 0.3, 0.0)

  let sparkMat = newStandardMaterial("sparkMat", scene)
  sparkMat.diffuseColor = newColor3(1.0, 0.75, 0.1)
  sparkMat.emissiveColor = newColor3(1.0, 0.55, 0.0)

  let scrapMat = newStandardMaterial("scrapMat", scene)
  scrapMat.diffuseColor = newColor3(0.25, 0.25, 0.28)

  let baseGround = createGround("baseGround", 800.0, 800.0, scene)
  baseGround.position.y = -0.2
  baseGround.material = grassMat

  # 1. まずコースの全ウェイポイント（120分割）を正確に生成
  let trackSegments = 120
  let radiusX = 110.0
  let radiusZ = 160.0
  let roadWidth = 25.0
  var track: seq[TrackNode] = @[]

  for i in 0..<trackSegments:
    let a = (float(i) / float(trackSegments)) * 2.0 * PI
    let x = cos(a) * radiusX + sin(a * 2.0) * 22.0
    let z = sin(a) * radiusZ
    let y = getMountainHeight(x, z)
    track.add(TrackNode(x: x, y: y, z: z))

  # 各ノードの向き（yaw）と勾配（pitch）を計算
  for i in 0..<trackSegments:
    let nextIdx = (i + 1) mod trackSegments
    let dx = track[nextIdx].x - track[i].x
    let dy = track[nextIdx].y - track[i].y
    let dz = track[nextIdx].z - track[i].z
    let horiz = sqrt(dx*dx + dz*dz)
    track[i].yaw = arctan2(dx, dz)
    track[i].pitch = -arctan2(dy, horiz)

  # 2. コース路面と金属ガードレールを構築（絶対に途切れない設計）
  var boostPads: seq[Vector3] = @[]
  for i in 0..<trackSegments:
    let nextIdx = (i + 1) mod trackSegments
    let midX = (track[i].x + track[nextIdx].x) * 0.5
    let midY = (track[i].y + track[nextIdx].y) * 0.5
    let midZ = (track[i].z + track[nextIdx].z) * 0.5

    let dx = track[nextIdx].x - track[i].x
    let dy = track[nextIdx].y - track[i].y
    let dz = track[nextIdx].z - track[i].z
    let horiz = sqrt(dx*dx + dz*dz)
    let segLen = sqrt(horiz*horiz + dy*dy) + 1.8
    let yaw = track[i].yaw
    let pitch = track[i].pitch

    # 路面
    let road = createBox(cstring("road_" & $i), roadWidth, 0.5, segLen, scene)
    road.position = newVector3(midX, midY, midZ)
    road.rotation.y = yaw
    road.rotation.x = pitch
    road.material = roadMat
    road.receiveShadows = true

    # 路面の真下の山肌盛土（路面より 0.3m 下に配置して突き破りを完全防止）
    if midY > 0.3:
      let emb = createBox(cstring("emb_" & $i), roadWidth + 3.0, midY, segLen, scene)
      emb.position = newVector3(midX, midY * 0.5 - 0.3, midZ)
      emb.rotation.y = yaw
      emb.material = hillMat

    # 両サイドの金属ガードレール
    for side in [-1.0, 1.0]:
      let offset = side * (roadWidth * 0.5 + 0.3)
      let gx = midX + cos(yaw) * offset
      let gz = midZ - sin(yaw) * offset

      let beam = createBox(cstring("rail_" & $i), 0.35, 0.55, segLen, scene)
      beam.position = newVector3(gx, midY + 0.85, gz)
      beam.rotation.y = yaw
      beam.rotation.x = pitch
      beam.material = railMat
      sg.addShadowCaster(beam, true)

      let post = createBox(cstring("post_" & $i), 0.3, 1.1, 0.3, scene)
      post.position = newVector3(gx, midY + 0.55, gz)
      post.material = postMat

    # 加速ブーストパネル
    if i mod 24 == 12:
      let pad = createBox(cstring("pad_" & $i), 6.5, 0.55, 8.5, scene)
      pad.position = newVector3(midX, midY + 0.05, midZ)
      pad.rotation.y = yaw
      pad.rotation.x = pitch
      pad.material = boostPadMat
      boostPads.add(newVector3(midX, midY, midZ))

  # 3. コースの外側・内側に背景の山々を配置（コース上には絶対に置かない）
  for gx in -11..11:
    for gz in -11..11:
      let wx = float(gx) * 32.0
      let wz = float(gz) * 32.0
      # コース中心線からの最短距離をチェックし、コースから 26m 以上離れた場所だけ山を盛る
      var minD = 9999.0
      for tn in track:
        let d = sqrt((wx - tn.x)*(wx - tn.x) + (wz - tn.z)*(wz - tn.z))
        if d < minD: minD = d
      let h = getMountainHeight(wx, wz)
      if minD > 26.0 and h > 1.0:
        let hill = createBox(cstring("bgHill_" & $gx & "_" & $gz), 32.0, h, 32.0, scene)
        hill.position = newVector3(wx, h * 0.5 - 0.2, wz)
        hill.material = hillMat

  # スタートライン
  let startLine = createBox("startLine", roadWidth, 0.55, 2.5, scene)
  startLine.position = newVector3(track[0].x, track[0].y + 0.05, track[0].z)
  startLine.rotation.y = track[0].yaw
  startLine.material = startMat

  # 自機（Range Rover）：接地高さ 1.38
  let carRoot = newTransformNode("carRoot", scene)
  let carHolder = newTransformNode("carHolder", scene)
  carHolder.parent = carRoot
  carHolder.position = newVector3(0.0, 1.38, 0.0)
  carHolder.scaling = newVector3(1.5, 1.5, 1.5)

  var rivals: seq[RivalCar] = @[]
  let rivalConfigs = [
    (startIdx: 3.0, speed: 0.14, lane: -5.5),
    (startIdx: 6.0, speed: 0.13, lane: 4.5),
    (startIdx: 9.0, speed: 0.12, lane: 0.0),
    (startIdx: 12.0, speed: 0.125, lane: -3.0)
  ]

  for i, cfg in rivalConfigs:
    let rRoot = newTransformNode(cstring("rival_" & $i), scene)
    rivals.add(RivalCar(
      root: rRoot,
      progress: cfg.startIdx,
      baseSpeed: cfg.speed,
      laneOffset: cfg.lane
    ))

  importMesh("", "./", "car.glb", scene, proc(meshes: seq[Mesh]) =
    if meshes.len > 0:
      meshes[0].parent = carHolder
      for m in meshes:
        sg.addShadowCaster(m, true)

      for i in 0..<rivals.len:
        let rHolder = newTransformNode(cstring("rHolder_" & $i), scene)
        rHolder.parent = rivals[i].root
        rHolder.position = newVector3(0.0, 1.38, 0.0)
        rHolder.scaling = newVector3(1.5, 1.5, 1.5)

        let cloned = meshes[0].cloneMesh(cstring("rMesh_" & $i), rHolder)
        sg.addShadowCaster(cloned, true)
  )

  # 車両初期位置（スタートラインの少し手前）
  let startNode = track[trackSegments - 2]
  var carX = startNode.x
  var carY = startNode.y + 0.25
  var carZ = startNode.z
  var carVy = 0.0
  var carAngle = startNode.yaw
  var velocity = 0.0
  var steerAngle = 0.0
  var driftCharge = 0
  var boostTimer = 0
  var shakeTimer = 0
  var hitStopTimer = 0
  var takedowns = 0
  var nearestIdx = trackSegments - 2

  var lap = 1
  var elapsedFrames = 0
  var debrisList: seq[Debris] = @[]

  let speedEl = document.getElementById("speedVal")
  let lapEl = document.getElementById("lapVal")
  let timeEl = document.getElementById("timeVal")

  let rankEl = document.createElement("div")
  rankEl.setAttribute("style", "position:absolute; top:20px; right:25px; color:#ffffff; background:rgba(0,0,0,0.65); padding:14px 24px; border-radius:12px; font-size:26px; font-weight:bold; pointer-events:none; text-align:right;")
  rankEl.innerHTML = "TAKEDOWNS: <span style='color:#ff5544;'>0</span> | ALT: <span id='altVal' style='color:#88ff88;'>0m</span><br><span style='font-size:13px; color:#66ddff;'>SPACE: ニトロ | SHIFT離す: ドリフトターボ | R: コース復帰</span>"
  document.body.appendChild(rankEl)

  let bannerEl = document.createElement("div")
  bannerEl.setAttribute("style", "position:absolute; top:22%; left:50%; transform:translate(-50%,-50%); color:#ffaa00; font-size:46px; font-weight:900; text-shadow:3px 3px 10px #ff0000; pointer-events:none; display:none; letter-spacing:2px;")
  bannerEl.innerText = "TAKEDOWN!!"
  document.body.appendChild(bannerEl)
  var bannerTimer = 0

  var keys: array[256, bool]
  window.addEventListener("keydown", proc(e: Event) =
    let ke = cast[KeyboardEvent](e)
    if ke.keyCode < 256: keys[ke.keyCode] = true
  )
  window.addEventListener("keyup", proc(e: Event) =
    let ke = cast[KeyboardEvent](e)
    if ke.keyCode < 256:
      if ke.keyCode == 16 and driftCharge > 25:
        boostTimer = 45
        playBoostSound()
      if ke.keyCode == 16:
        driftCharge = 0
      keys[ke.keyCode] = false
  )

  proc spawnSparks(sx, sy, sz, baseVx, baseVz: float, count: int) =
    for p in 0..<count:
      let isSpark = (p mod 3 != 0)
      let size = if isSpark: 0.16 else: 0.30
      let part = createBox(cstring("deb_" & $p), size, size * 0.6, size * 1.8, scene)
      part.position = newVector3(sx, sy + 0.6 + rand(0.6), sz)
      part.material = if isSpark: sparkMat else: scrapMat
      let angleSpread = rand(2.0 * PI)
      let power = 0.25 + rand(0.65)
      debrisList.add(Debris(
        mesh: part,
        vx: cos(angleSpread) * power + baseVx * 0.5,
        vy: 0.20 + rand(0.42),
        vz: sin(angleSpread) * power + baseVz * 0.5,
        rx: (rand(1.0) - 0.5) * 0.5,
        rz: (rand(1.0) - 0.5) * 0.5,
        life: 30 + rand(20)
      ))

  engine.runRenderLoop(proc() =
    if hitStopTimer > 0:
      dec hitStopTimer
      scene.render()
      return

    inc elapsedFrames
    if boostTimer > 0: dec boostTimer
    if shakeTimer > 0: dec shakeTimer
    if bannerTimer > 0:
      dec bannerTimer
      if bannerTimer == 0: bannerEl.style.display = "none"

    # 最寄りのコースノードを探索（正確なコース位置・ガードレール判定用）
    let prevIdx = nearestIdx
    var minDist = 99999.0
    for i in 0..<trackSegments:
      let dx = carX - track[i].x
      let dz = carZ - track[i].z
      let d = dx*dx + dz*dz
      if d < minDist:
        minDist = d
        nearestIdx = i

    # ラップ判定（コース終盤から序盤へ跨いだとき）
    if prevIdx > trackSegments - 15 and nearestIdx < 15:
      inc lap
      lapEl.innerText = cstring($lap)

    # Rキーで最寄りコース中央へ即復帰
    if keys[82]:
      carX = track[nearestIdx].x
      carY = track[nearestIdx].y + 0.25
      carZ = track[nearestIdx].z
      carVy = 0.0
      carAngle = track[nearestIdx].yaw
      velocity = 0.0

    for pad in boostPads:
      let dx = carX - pad.x
      let dz = carZ - pad.z
      if sqrt(dx*dx + dz*dz) < 6.5 and boostTimer < 30:
        boostTimer = 50
        playBoostSound()

    if keys[32] and boostTimer == 0 and velocity > 0.3:
      boostTimer = 35
      playBoostSound()

    let isAccel = keys[87] or keys[38]
    let isBrake = keys[83] or keys[40]
    let isLeft = keys[65] or keys[37]
    let isRight = keys[68] or keys[39]
    let isDrifting = keys[16] and abs(velocity) > 0.4

    # 勾配による加減速
    let curPitch = track[nearestIdx].pitch
    let slopeForce = sin(curPitch) * 0.010

    if boostTimer > 0:
      velocity += 0.055
    elif isAccel:
      velocity += 0.030 + slopeForce
    elif isBrake:
      velocity -= 0.042
    else:
      velocity = velocity * 0.985 + slopeForce

    let maxSpeed = if boostTimer > 0: 1.75 elif isDrifting: 1.15 else: 1.32
    if velocity > maxSpeed: velocity = maxSpeed
    if velocity < -0.45: velocity = -0.45

    var targetSteer = 0.0
    if isLeft: targetSteer = -1.0
    if isRight: targetSteer = 1.0
    steerAngle += (targetSteer - steerAngle) * 0.28

    if isDrifting and abs(steerAngle) > 0.2:
      inc driftCharge

    let turnRate = if isDrifting: 0.046 else: 0.033
    if abs(velocity) > 0.01:
      let dir = if velocity >= 0: 1.0 else: -1.0
      carAngle += steerAngle * turnRate * dir * min(abs(velocity) * 2.2, 1.0)

    let pVx = sin(carAngle) * velocity
    let pVz = cos(carAngle) * velocity
    carX += pVx
    carZ += pVz

    # 正確なガードレール接触判定（最寄りコースノードの左右法線方向で判定）
    let tn = track[nearestIdx]
    let rightX = cos(tn.yaw)
    let rightZ = -sin(tn.yaw)
    let lateralOffset = (carX - tn.x) * rightX + (carZ - tn.z) * rightZ
    let railLimit = roadWidth * 0.5 - 1.4

    if abs(lateralOffset) > railLimit and abs(lateralOffset) < railLimit + 3.0 and abs(carY - (tn.y + 0.25)) < 2.2:
      let sign = if lateralOffset > 0: 1.0 else: -1.0
      let excess = abs(lateralOffset) - railLimit
      carX -= rightX * sign * excess
      carZ -= rightZ * sign * excess
      velocity *= 0.95
      if elapsedFrames mod 4 == 0 and abs(velocity) > 0.4:
        spawnSparks(carX + rightX * sign * 1.2, carY, carZ + rightZ * sign * 1.2, pVx, pVz, 3)

    # 路面高さ（コース上なら路面高さ、コース外なら地形高さ）
    let onRoad = abs(lateralOffset) <= railLimit + 1.5
    let targetGroundH = if onRoad: tn.y + 0.25 else: getMountainHeight(carX, carZ)

    if carY > targetGroundH + 0.2:
      carVy -= 0.032
      carY += carVy
      if carY <= targetGroundH:
        carY = targetGroundH
        carVy = 0.0
    else:
      let prevY = carY
      carY = targetGroundH
      carVy = (carY - prevY) * 0.8

    # ライバルカー更新 ＆ 剛体物理クラッシュ
    for i in 0..<rivals.len:
      if rivals[i].isWrecked:
        rivals[i].vy -= 0.038
        rivals[i].vx *= 0.992
        rivals[i].vz *= 0.992

        rivals[i].root.position.x += rivals[i].vx
        rivals[i].root.position.y += rivals[i].vy
        rivals[i].root.position.z += rivals[i].vz

        rivals[i].root.rotation.x += rivals[i].angVelX
        rivals[i].root.rotation.y += rivals[i].angVelY
        rivals[i].root.rotation.z += rivals[i].angVelZ

        let rGroundH = getMountainHeight(rivals[i].root.position.x, rivals[i].root.position.z)
        if rivals[i].root.position.y <= rGroundH:
          rivals[i].root.position.y = rGroundH
          if rivals[i].vy < -0.15:
            rivals[i].vy = -rivals[i].vy * 0.48
            rivals[i].vx *= 0.80
            rivals[i].vz *= 0.80
            rivals[i].angVelX *= 0.85
            rivals[i].angVelZ *= 0.85
          else:
            rivals[i].vy = 0.0
            rivals[i].vx *= 0.92
            rivals[i].vz *= 0.92
            rivals[i].angVelX *= 0.80
            rivals[i].angVelY *= 0.88
            rivals[i].angVelZ *= 0.80

        dec rivals[i].wreckTimer
        if rivals[i].wreckTimer <= 0:
          rivals[i].isWrecked = false
          rivals[i].progress = float((nearestIdx + 12) mod trackSegments)
          rivals[i].root.rotation.x = 0.0
          rivals[i].root.rotation.z = 0.0
      else:
        let prevRx = rivals[i].root.position.x
        let prevRz = rivals[i].root.position.z

        rivals[i].progress += rivals[i].baseSpeed
        if rivals[i].progress >= float(trackSegments):
          rivals[i].progress -= float(trackSegments)

        let idx0 = int(rivals[i].progress) mod trackSegments
        let idx1 = (idx0 + 1) mod trackSegments
        let frac = rivals[i].progress - float(int(rivals[i].progress))

        let cx = track[idx0].x + (track[idx1].x - track[idx0].x) * frac
        let cy = track[idx0].y + (track[idx1].y - track[idx0].y) * frac
        let cz = track[idx0].z + (track[idx1].z - track[idx0].z) * frac
        let yaw = track[idx0].yaw

        let rx = cx + cos(yaw) * rivals[i].laneOffset
        let rz = cz - sin(yaw) * rivals[i].laneOffset
        let ry = cy + 0.25

        rivals[i].root.position.x = rx
        rivals[i].root.position.y = ry
        rivals[i].root.position.z = rz
        rivals[i].root.rotation.y = yaw
        rivals[i].root.rotation.x = track[idx0].pitch

        let rVx = rx - prevRx
        let rVz = rz - prevRz

        let dx = rx - carX
        let dy = ry - carY
        let dz = rz - carZ
        let dist = sqrt(dx * dx + dy * dy + dz * dz)

        if dist < 4.4 and dist > 0.001:
          let nx = dx / dist
          let nz = dz / dist

          let relVx = pVx - rVx
          let relVz = pVz - rVz
          let impactSpeed = relVx * nx + relVz * nz

          if impactSpeed > 0.05:
            let restitution = 1.55
            rivals[i].vx = rVx + nx * impactSpeed * restitution + relVx * 0.40
            rivals[i].vz = rVz + nz * impactSpeed * restitution + relVz * 0.40
            rivals[i].vy = 0.35 + min(impactSpeed * 0.45, 0.55)

            let torque = nx * relVz - nz * relVx
            rivals[i].angVelY = torque * 0.38
            rivals[i].angVelZ = -nx * impactSpeed * 0.18
            rivals[i].angVelX = nz * impactSpeed * 0.18

            rivals[i].isWrecked = true
            rivals[i].wreckTimer = 180

            carX -= nx * (4.4 - dist)
            carZ -= nz * (4.4 - dist)
            velocity *= 0.88

            spawnSparks((carX + rx) * 0.5, (carY + ry) * 0.5, (carZ + rz) * 0.5, pVx, pVz, 24)
            playCrashSound()
            hitStopTimer = 3
            shakeTimer = 14
            bannerEl.style.display = "block"
            bannerTimer = 55
            inc takedowns
            rankEl.innerHTML = cstring("TAKEDOWNS: <span style='color:#ff5544;'>" & $takedowns & "</span> | ALT: <span id='altVal' style='color:#88ff88;'>" & $int(carY) & "m</span><br><span style='font-size:13px; color:#66ddff;'>SPACE: ニトロ | SHIFT離す: ドリフトターボ | R: コース復帰</span>")

    var k = 0
    while k < debrisList.len:
      dec debrisList[k].life
      debrisList[k].vy -= 0.028
      debrisList[k].mesh.position.x += debrisList[k].vx
      debrisList[k].mesh.position.y += debrisList[k].vy
      debrisList[k].mesh.position.z += debrisList[k].vz
      debrisList[k].mesh.rotation.x += debrisList[k].rx
      debrisList[k].mesh.rotation.z += debrisList[k].rz

      let dGroundH = getMountainHeight(debrisList[k].mesh.position.x, debrisList[k].mesh.position.z)
      if debrisList[k].mesh.position.y <= dGroundH + 0.1:
        debrisList[k].mesh.position.y = dGroundH + 0.1
        debrisList[k].vy = -debrisList[k].vy * 0.5
        debrisList[k].vx *= 0.8
        debrisList[k].vz *= 0.8

      if debrisList[k].life <= 0:
        debrisList[k].mesh.dispose()
        debrisList.delete(k)
      else:
        inc k

    carRoot.position.x = carX
    carRoot.position.y = carY
    carRoot.position.z = carZ
    carRoot.rotation.y = carAngle
    carRoot.rotation.x = curPitch
    carHolder.rotation.y = (if isDrifting: steerAngle * 0.28 else: 0.0)

    let kmh = int(abs(velocity) * 150.0)
    speedEl.innerText = cstring($kmh)
    let sec = float(elapsedFrames div 6) / 10.0
    timeEl.innerText = cstring($sec)
    let curAltEl = document.getElementById("altVal")
    if curAltEl != nil: curAltEl.innerText = cstring($int(carY) & "m")

    let targetFov = if boostTimer > 0: 1.05 else: 0.82 + abs(velocity) * 0.10
    camera.fov += (targetFov - camera.fov) * 0.15

    let shakeX = if shakeTimer > 0: sin(float(shakeTimer) * 2.5) * 0.45 else: 0.0
    let shakeY = if shakeTimer > 0: cos(float(shakeTimer) * 3.1) * 0.35 else: 0.0

    camera.position.x = carX - sin(carAngle) * 15.0 + shakeX
    camera.position.z = carZ - cos(carAngle) * 15.0
    camera.position.y = carY + 3.8 + shakeY
    camera.setTarget(newVector3(carX + sin(carAngle) * 14.0, carY + 2.0, carZ + cos(carAngle) * 14.0))

    scene.render()
  )

window.onload = proc(e: Event) = main()
