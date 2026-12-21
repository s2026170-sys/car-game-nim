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
    alpha*: float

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
proc createSphere(name: cstring, diameter: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateSphere(#, {diameter: #}, #)".}
proc createGround(name: cstring, w, h: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateGround(#, {width: #, height: #}, #)".}
proc importMesh(meshNames, rootUrl, fileName: cstring, scene: Scene, onSuccess: proc(meshes: seq[Mesh])) {.importjs: "BABYLON.SceneLoader.ImportMesh(#, #, #, #, #)".}
proc cloneMesh(mesh: Mesh, name: cstring, newParent: TransformNode): Mesh {.importjs: "#.clone(#, #)".}

proc addShadowCaster(sg: ShadowGenerator, mesh: Mesh, includeDescendants: bool) {.importjs: "#.addShadowCaster(#, #)".}
proc setTarget(cam: Camera, target: Vector3) {.importjs: "#.setTarget(#)".}
proc render(scene: Scene) {.importjs: "#.render()".}
proc runRenderLoop(engine: Engine, fn: proc()) {.importjs: "#.runRenderLoop(#)".}
proc dispose(mesh: Mesh) {.importjs: "#.dispose()".}

# Web Audio API 簡易サウンド再生（外部ファイル不要）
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
  RivalCar = object
    root: TransformNode
    trackAngle: float
    baseSpeed: float
    laneOffset: float
    isWrecked: bool
    wreckTimer: int
    vy, vx, vz: float
    spinX, spinZ: float

  Explosion = object
    mesh: Mesh
    life: int

proc main() =
  let canvas = document.getElementById("renderCanvas")
  let engine = newEngine(canvas, true)
  let scene = newScene(engine)

  scene.clearColor = newColor4(0.42, 0.70, 0.96, 1.0)

  let camera = newFreeCamera("cam", newVector3(0, 3.8, -15.5), scene)
  camera.fov = 0.85
  let hemiLight = newHemisphericLight("hemi", newVector3(0, 1, 0), scene)
  hemiLight.intensity = 0.85

  let sunLight = newDirectionalLight("sun", newVector3(-0.5, -1.0, 0.5), scene)
  sunLight.position = newVector3(60, 100, -60)
  sunLight.intensity = 0.9

  let sg = newShadowGenerator(1024, sunLight)
  sg.useBlurExponentialShadowMap = true

  let grassMat = newStandardMaterial("grassMat", scene)
  grassMat.diffuseColor = newColor3(0.26, 0.46, 0.20)
  grassMat.specularColor = newColor3(0.05, 0.05, 0.05)

  let roadMat = newStandardMaterial("roadMat", scene)
  roadMat.diffuseColor = newColor3(0.20, 0.21, 0.23)

  let curbRed = newStandardMaterial("curbRed", scene)
  curbRed.diffuseColor = newColor3(0.90, 0.15, 0.15)

  let curbWhite = newStandardMaterial("curbWhite", scene)
  curbWhite.diffuseColor = newColor3(0.96, 0.96, 0.96)

  let boostPadMat = newStandardMaterial("boostPadMat", scene)
  boostPadMat.diffuseColor = newColor3(0.1, 0.8, 1.0)
  boostPadMat.emissiveColor = newColor3(0.0, 0.5, 0.9)

  let startMat = newStandardMaterial("startMat", scene)
  startMat.diffuseColor = newColor3(1.0, 0.85, 0.1)
  startMat.emissiveColor = newColor3(0.4, 0.3, 0.0)

  let pillarMat = newStandardMaterial("pillarMat", scene)
  pillarMat.diffuseColor = newColor3(0.85, 0.85, 0.88)

  let expMat = newStandardMaterial("expMat", scene)
  expMat.diffuseColor = newColor3(1.0, 0.45, 0.05)
  expMat.emissiveColor = newColor3(1.0, 0.3, 0.0)
  expMat.alpha = 0.9

  let ground = createGround("ground", 600.0, 600.0, scene)
  ground.material = grassMat
  ground.receiveShadows = true

  # サーキット構築
  let trackSegments = 80
  let radiusX = 95.0
  let radiusZ = 145.0
  let roadWidth = 25.0
  var boostPads: seq[Vector3] = @[]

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

    # 16セグメントごとに「加速ブーストパネル」を路面に設置！
    if i mod 16 == 8:
      let pad = createBox(cstring("pad_" & $i), 6.0, 0.12, 8.0, scene)
      pad.position = newVector3(midX, 0.06, midZ)
      pad.rotation.y = segAngle
      pad.material = boostPadMat
      boostPads.add(newVector3(midX, 0.0, midZ))

    if i mod 6 == 0:
      let poleOffset = roadWidth * 0.5 + 3.5
      let pole = createCylinder(cstring("pole_" & $i), 7.0, 0.25, 0.35, 8, scene)
      pole.position = newVector3(midX + cos(segAngle) * poleOffset, 3.5, midZ - sin(segAngle) * poleOffset)
      pole.material = pillarMat
      sg.addShadowCaster(pole, true)

  let startLine = createBox("startLine", roadWidth, 0.08, 2.5, scene)
  startLine.position = newVector3(radiusX, 0.04, 0.0)
  startLine.material = startMat

  let gateTop = createBox("gateTop", roadWidth + 4.0, 1.5, 1.5, scene)
  gateTop.position = newVector3(radiusX, 7.5, 0.0)
  gateTop.material = curbRed
  sg.addShadowCaster(gateTop, true)

  # 自機（Range Rover）：完璧な接地高さ 1.38
  let carRoot = newTransformNode("carRoot", scene)
  let carHolder = newTransformNode("carHolder", scene)
  carHolder.parent = carRoot
  carHolder.position = newVector3(0.0, 1.38, 0.0)
  carHolder.scaling = newVector3(1.5, 1.5, 1.5)

  var rivals: seq[RivalCar] = @[]
  let rivalConfigs = [
    (startAngle: 0.06, speed: 0.0072, lane: -5.5),
    (startAngle: 0.12, speed: 0.0068, lane: 4.5),
    (startAngle: 0.18, speed: 0.0063, lane: 0.0),
    (startAngle: 0.25, speed: 0.0066, lane: -3.0)
  ]

  for i, cfg in rivalConfigs:
    let rRoot = newTransformNode(cstring("rival_" & $i), scene)
    rivals.add(RivalCar(
      root: rRoot,
      trackAngle: cfg.startAngle,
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

  # 車両ステータス
  var carX = radiusX - 4.0
  var carZ = -12.0
  var carAngle = 0.0
  var velocity = 0.0
  var steerAngle = 0.0
  var driftCharge = 0
  var boostTimer = 0
  var shakeTimer = 0
  var takedowns = 0

  var lap = 1
  var elapsedFrames = 0
  var prevPlayerAngle = -0.08
  var explosions: seq[Explosion] = @[]

  let speedEl = document.getElementById("speedVal")
  let lapEl = document.getElementById("lapVal")
  let timeEl = document.getElementById("timeVal")

  # 撃破数・ニトロUIを右上に配置
  let rankEl = document.createElement("div")
  rankEl.setAttribute("style", "position:absolute; top:20px; right:25px; color:#ffffff; background:rgba(0,0,0,0.65); padding:14px 24px; border-radius:12px; font-size:28px; font-weight:bold; pointer-events:none; text-align:right;")
  rankEl.innerHTML = "TAKEDOWNS: <span style='color:#ff5544;'>0</span><br><span style='font-size:14px; color:#66ddff;'>SPACE: ニトロ | SHIFT離す: ドリフトターボ</span>"
  document.body.appendChild(rankEl)

  # テイクダウン（破壊）演出テキスト
  let bannerEl = document.createElement("div")
  bannerEl.setAttribute("style", "position:absolute; top:25%; left:50%; transform:translate(-50%,-50%); color:#ffaa00; font-size:48px; font-weight:900; text-shadow:3px 3px 10px #ff0000; pointer-events:none; display:none; letter-spacing:2px;")
  bannerEl.innerText = "TAKEDOWN!! 💥"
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
      # Shiftキー（16）を離した瞬間にドリフトチャージが溜まっていればミニターボ発動！
      if ke.keyCode == 16 and driftCharge > 25:
        boostTimer = 45
        playBoostSound()
      if ke.keyCode == 16:
        driftCharge = 0
      keys[ke.keyCode] = false
  )

  engine.runRenderLoop(proc() =
    inc elapsedFrames
    if boostTimer > 0: dec boostTimer
    if shakeTimer > 0: dec shakeTimer
    if bannerTimer > 0:
      dec bannerTimer
      if bannerTimer == 0: bannerEl.style.display = "none"

    # Rキーでコース中央へ復帰
    if keys[82]:
      let angleOnTrack = arctan2(carZ / radiusZ, carX / radiusX)
      carX = cos(angleOnTrack) * radiusX
      carZ = sin(angleOnTrack) * radiusZ
      carAngle = arctan2(-sin(angleOnTrack) * radiusX, cos(angleOnTrack) * radiusZ)
      velocity = 0.0

    # ブーストパネルを踏んだ判定
    for pad in boostPads:
      let dx = carX - pad.x
      let dz = carZ - pad.z
      if sqrt(dx*dx + dz*dz) < 5.5 and boostTimer < 30:
        boostTimer = 50
        playBoostSound()

    # スペースキー（32）でニトロ発動
    if keys[32] and boostTimer == 0 and velocity > 0.3:
      boostTimer = 35
      playBoostSound()

    # アクセル・ブレーキ（W / 上矢印, S / 下矢印）
    let isAccel = keys[87] or keys[38]
    let isBrake = keys[83] or keys[40]
    let isLeft = keys[65] or keys[37]
    let isRight = keys[68] or keys[39]
    let isDrifting = keys[16] and abs(velocity) > 0.4

    if boostTimer > 0:
      velocity += 0.055
    elif isAccel:
      velocity += 0.028
    elif isBrake:
      velocity -= 0.042
    else:
      velocity *= 0.982

    # 最高速度（ブースト中は爆速！）
    let maxSpeed = if boostTimer > 0: 1.75 elif isDrifting: 1.10 else: 1.28
    if velocity > maxSpeed: velocity = maxSpeed
    if velocity < -0.45: velocity = -0.45

    # 本家レースゲーム風のダイレクトなステアリング応答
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

    carX += sin(carAngle) * velocity
    carZ += cos(carAngle) * velocity

    # ラップ判定
    var curPlayerAngle = arctan2(carZ / radiusZ, carX / radiusX)
    if curPlayerAngle < 0.0: curPlayerAngle += 2.0 * PI
    if prevPlayerAngle > 5.0 and curPlayerAngle < 1.0:
      inc lap
      lapEl.innerText = cstring($lap)
    prevPlayerAngle = curPlayerAngle

    # ライバルカーの更新＆体当たり破壊（テイクダウン）判定
    for i in 0..<rivals.len:
      if rivals[i].isWrecked:
        # 吹き飛んで空中で回転するクラッシュ物理演算！
        rivals[i].root.position.x += rivals[i].vx
        rivals[i].root.position.y += rivals[i].vy
        rivals[i].root.position.z += rivals[i].vz
        rivals[i].vy -= 0.045 # 重力
        rivals[i].root.rotation.x += rivals[i].spinX
        rivals[i].root.rotation.z += rivals[i].spinZ

        if rivals[i].root.position.y < 0.0:
          rivals[i].root.position.y = 0.0
          rivals[i].vy *= -0.4

        dec rivals[i].wreckTimer
        if rivals[i].wreckTimer <= 0:
          # 前方にリスポーン復活
          rivals[i].isWrecked = false
          rivals[i].trackAngle = curPlayerAngle + 0.35
          rivals[i].root.position.y = 0.0
          rivals[i].root.rotation.x = 0.0
          rivals[i].root.rotation.z = 0.0
      else:
        rivals[i].trackAngle += rivals[i].baseSpeed
        let a = rivals[i].trackAngle
        let nextA = a + 0.02
        let rx = cos(a) * (radiusX + rivals[i].laneOffset)
        let rz = sin(a) * (radiusZ + rivals[i].laneOffset)
        let nrx = cos(nextA) * (radiusX + rivals[i].laneOffset)
        let nrz = sin(nextA) * (radiusZ + rivals[i].laneOffset)

        rivals[i].root.position.x = rx
        rivals[i].root.position.z = rz
        rivals[i].root.rotation.y = arctan2(nrx - rx, nrz - rz)

        # 衝突（体当たり破壊）判定！
        let dx = rx - carX
        let dz = rz - carZ
        let dist = sqrt(dx * dx + dz * dz)
        if dist < 4.2:
          # ライバルカーを空高く吹き飛ばして破壊！
          rivals[i].isWrecked = true
          rivals[i].wreckTimer = 150
          rivals[i].vy = 0.95
          rivals[i].vx = sin(carAngle) * 1.4 + (dx * 0.2)
          rivals[i].vz = cos(carAngle) * 1.4 + (dz * 0.2)
          rivals[i].spinX = 0.18
          rivals[i].spinZ = 0.22

          # 大爆発エフェクト＆カメラシェイク＆効果音
          let expMesh = createSphere("exp", 2.5, scene)
          expMesh.position = newVector3(rx, 1.5, rz)
          expMesh.material = expMat
          explosions.add(Explosion(mesh: expMesh, life: 20))

          playCrashSound()
          shakeTimer = 14
          bannerEl.style.display = "block"
          bannerTimer = 60
          inc takedowns
          rankEl.innerHTML = cstring("TAKEDOWNS: <span style='color:#ff5544;'>" & $takedowns & "</span><br><span style='font-size:14px; color:#66ddff;'>SPACE: ニトロ | SHIFT離す: ドリフトターボ</span>")
          # 体当たり成功ボーナスで少し加速！
          velocity = max(velocity, 1.25)

    # 爆発アニメーション
    var k = 0
    while k < explosions.len:
      dec explosions[k].life
      let scale = 1.0 + float(20 - explosions[k].life) * 0.35
      explosions[k].mesh.scaling = newVector3(scale, scale, scale)
      if explosions[k].life <= 0:
        explosions[k].mesh.dispose()
        explosions.delete(k)
      else:
        inc k

    carRoot.position.x = carX
    carRoot.position.z = carZ
    carRoot.rotation.y = carAngle
    carHolder.rotation.y = (if isDrifting: steerAngle * 0.28 else: 0.0)

    # HUD更新
    let kmh = int(abs(velocity) * 150.0)
    speedEl.innerText = cstring($kmh)
    let sec = float(elapsedFrames div 6) / 10.0
    timeEl.innerText = cstring($sec)

    # スピードに応じてカメラ画角（FOV）が広がる爽快スピード演出＋衝突時の画面揺れ
    let targetFov = if boostTimer > 0: 1.05 else: 0.82 + abs(velocity) * 0.10
    camera.fov += (targetFov - camera.fov) * 0.15

    let shakeX = if shakeTimer > 0: sin(float(shakeTimer) * 2.5) * 0.45 else: 0.0
    let shakeY = if shakeTimer > 0: cos(float(shakeTimer) * 3.1) * 0.35 else: 0.0

    camera.position.x = carX - sin(carAngle) * 15.0 + shakeX
    camera.position.z = carZ - cos(carAngle) * 15.0
    camera.position.y = 3.8 + shakeY
    camera.setTarget(newVector3(carX + sin(carAngle) * 14.0, 2.0, carZ + cos(carAngle) * 14.0))

    scene.render()
  )

window.onload = proc(e: Event) = main()
