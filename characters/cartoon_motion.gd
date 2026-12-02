extends RefCounted
## Motion controller independent of mesh generation.
## Named actions are prototypes; no claim of final animation quality.
const ACTIONS := ["idle","walk","run","attack","carry","hit","panic","fall","dance","jump"]
var model: Node3D
var mode := "idle"
var phase := 0.0
var elapsed := 0.0

func bind(target: Node3D) -> void:
	model = target

func play(action: String) -> void:
	if action not in ACTIONS or mode == action: return
	mode = action
	elapsed = 0.0

func update(dt: float) -> void:
	if not is_instance_valid(model): return
	elapsed += dt
	phase += dt * (9.0 if mode == "run" else 5.0)
	var b = model.body
	var h = model.head
	var l = model.arm_l
	var r = model.arm_r
	var kl = model.knee_l
	var kr = model.knee_r
	var hl = model.hip_l
	var hr = model.hip_r
	var el = model.elbow_l
	var er = model.elbow_r
	# Pose offsets are independent of model geometry.
	var bounce := 0.018 * sin(phase)
	var tilt := 0.0
	var lean := 0.0
	var squash := 0.0
	var swing := 0.0
	var knee := 0.0
	var a_l := 0.0
	var a_r := 0.0
	var a_z := 0.10
	var elbow := -0.10
	var face := Vector3(0.20,0.06,0.07)
	var eye_scale := 1.0
	var height := 0.69
	var yaw := 0.0
	if mode in ["walk","run","carry"]:
		var power := 0.95 if mode == "run" else 0.52
		swing = sin(phase)*power
		knee = power*0.7
		bounce = absf(cos(phase))*0.10*power
		lean = 0.22 if mode == "run" else 0.08
		squash = 0.04*cos(phase*2)
		a_l = -swing*0.8
		a_r = swing*0.8
	if mode == "carry":
		a_l = -1.15
		a_r = -1.15
		elbow = -0.6
		tilt = 0.06*sin(phase*2)
		face.y = 0.12
	elif mode == "attack":
		var strike := sin(clampf(elapsed/0.65,0.0,1.0)*PI)
		a_r = -2.6*strike
		a_l = 0.65*strike
		yaw = -0.5*strike
		lean = 0.25*strike
		face.y = 0.16
		if elapsed >= 0.65: play("idle")
	elif mode == "hit":
		var impact := (1.0-clampf(elapsed/0.55,0.0,1.0))*sin(elapsed*26.0)
		tilt = impact*0.5
		squash = impact*0.17
		a_z = 0.7*absf(impact)
		eye_scale = 1.5
		face.y = 0.19
		if elapsed >= 0.55: play("idle")
	elif mode == "panic":
		tilt = sin(elapsed*20.0)*0.13
		a_l = -1.6
		a_r = -1.6
		a_z = 0.55
		knee = 0.2
		swing = sin(elapsed*22.0)*0.19
		eye_scale = 1.6
		face.y = 0.20
	elif mode == "fall":
		var t := smoothstep(0.0,0.7,elapsed)
		height = lerpf(0.69,0.37,t)
		lean = -PI*0.5*t
		a_z = 0.8*t
		face.y = 0.03
	elif mode == "jump":
		var lift := sin(clampf(elapsed/0.8,0.0,1.0)*PI)
		bounce = 0.25*lift
		if elapsed >= 0.8: play("idle")
	elif mode == "dance":
		swing = sin(phase)*0.6
		tilt = sin(phase)*0.24
		bounce = absf(sin(phase))*0.15
		a_l = -1.0+sin(phase)*0.7
		a_r = -1.0-sin(phase)*0.7
		a_z = 0.7
		face.y = 0.14
	var blend := 1.0-exp(-18.0*dt)
	b.position = b.position.lerp(Vector3(0,height+bounce,0),blend)
	b.rotation = b.rotation.lerp(Vector3(lean,yaw,tilt),blend)
	b.scale = b.scale.lerp(Vector3(1.0+squash,1.0-squash,1.0+squash),blend)
	h.rotation = h.rotation.lerp(Vector3(-lean*0.2,0,-tilt*0.5),blend)
	l.rotation = l.rotation.lerp(Vector3(a_l,0,-a_z),blend)
	r.rotation = r.rotation.lerp(Vector3(a_r,0,a_z),blend)
	el.rotation.x = lerpf(el.rotation.x,elbow,blend)
	er.rotation.x = lerpf(er.rotation.x,elbow,blend)
	hl.rotation.x = lerpf(hl.rotation.x,swing,blend)
	hr.rotation.x = lerpf(hr.rotation.x,-swing,blend)
	kl.rotation.x = lerpf(kl.rotation.x,maxf(0.0,cos(phase))*knee,blend)
	kr.rotation.x = lerpf(kr.rotation.x,maxf(0.0,-cos(phase))*knee,blend)
	model.scarf.rotation.x = sin(phase-0.7)*0.17
	model.pack.rotation.x = sin(phase-0.4)*0.035
	model.mouth.scale = model.mouth.scale.lerp(face,blend)
	var blink := 0.12 if fposmod(phase,23.0)<0.35 else 1.0
	for pupil in [model.eye_l,model.eye_r]:
		pupil.scale.y = lerpf(pupil.scale.y,0.13*eye_scale*blink,blend)
