extends Node3D
var player: CharacterBody3D
var camera: Camera3D
var camera_mode := 1
var settings := {"fov":85.0,"sensitivity":0.18,"shadows":true,"clouds":true,"effects":true,"render_scale":1.0}
var enemies: Array[CharacterBody3D] = []
var match_active := false
var hp := 100
var score := 0
var hud: CanvasLayer
var settings_panel: PanelContainer
var status_label: Label
var touch_move := Vector2.ZERO
var look_finger := -1
var move_finger := -1
var last_look := Vector2.ZERO
var world_env: WorldEnvironment

func _ready() -> void:
    _setup_input()
    _build_world()
    _build_player()
    _build_hud()
    status_label.text = "NEON STRIKE  |  TRAINING ARENA"

func _setup_input() -> void:
    _add_key_action("move_forward",[KEY_W,KEY_UP])
    _add_key_action("move_back",[KEY_S,KEY_DOWN])
    _add_key_action("move_left",[KEY_A,KEY_LEFT])
    _add_key_action("move_right",[KEY_D,KEY_RIGHT])
    _add_key_action("jump",[KEY_SPACE])
    _add_key_action("reload",[KEY_R])
    _add_key_action("camera_next",[KEY_V])
    _add_key_action("sprint",[KEY_SHIFT])
    if not InputMap.has_action("fire"): InputMap.add_action("fire")
    var mouse := InputEventMouseButton.new()
    mouse.button_index=MOUSE_BUTTON_LEFT
    InputMap.action_add_event("fire",mouse)
func _add_key_action(action: String, keys: Array) -> void:
    if not InputMap.has_action(action): InputMap.add_action(action)
    for code in keys:
        var ev := InputEventKey.new()
        ev.keycode=code
        InputMap.action_add_event(action,ev)

func _build_world() -> void:
    var env := Environment.new()
    env.background_mode=Environment.BG_SKY
    env.sky=Sky.new()
    env.sky.sky_material=ProceduralSkyMaterial.new()
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color(0.34,0.42,0.58)
    env.ambient_light_energy=0.65
    world_env=WorldEnvironment.new()
    world_env.environment=env
    add_child(world_env)
    var sun:=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-48,-32,0)
    sun.shadow_enabled=settings.shadows
    sun.light_energy=1.25
    add_child(sun)
    _make_box("Ground",Vector3(0,-0.5,0),Vector3(90,1,90),Color(0.12,0.16,0.2))
    for x in range(-4,5):
        for z in range(-4,5):
            if abs(x)<2 and abs(z)<2: continue
            if (x*7+z*3)%3==0:
                _make_box("Cover",Vector3(x*7,0.9,z*7),Vector3(3.8,1.8,3.8),Color(0.18,0.25,0.32))
    _make_box("NorthWall",Vector3(0,2,-44),Vector3(90,4,1),Color(0.08,0.13,0.2))
    _make_box("SouthWall",Vector3(0,2,44),Vector3(90,4,1),Color(0.08,0.13,0.2))
    _make_box("EastWall",Vector3(44,2,0),Vector3(1,4,90),Color(0.08,0.13,0.2))
    _make_box("WestWall",Vector3(-44,2,0),Vector3(1,4,90),Color(0.08,0.13,0.2))
    if settings.clouds: _add_clouds()
func _make_box(label: String,pos: Vector3,size: Vector3,color: Color) -> void:
    var body:=StaticBody3D.new()
    body.name=label
    body.position=pos
    var mesh:=MeshInstance3D.new()
    var box:=BoxMesh.new()
    box.size=size
    mesh.mesh=box
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=color
    mat.roughness=0.82
    mesh.material_override=mat
    body.add_child(mesh)
    var cs:=CollisionShape3D.new()
    var shape:=BoxShape3D.new()
    shape.size=size
    cs.shape=shape
    body.add_child(cs)
    add_child(body)
func _add_clouds() -> void:
    for i in range(12):
        var cloud:=MeshInstance3D.new()
        var sphere:=SphereMesh.new()
        sphere.radius=randf_range(2,5)
        sphere.height=sphere.radius*0.55
        cloud.mesh=sphere
        cloud.name="Cloud_%02d"%i
        var mat:=StandardMaterial3D.new()
        mat.albedo_color=Color(0.68,0.76,0.88,0.42)
        mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        cloud.material_override=mat
        cloud.position=Vector3(randf_range(-42,42),randf_range(19,28),randf_range(-42,42))
        add_child(cloud)

func _build_player() -> void:
    player=CharacterBody3D.new()
    player.name="Player"
    player.position=Vector3(0,1,10)
    var visual:=MeshInstance3D.new()
    var capsule:=CapsuleMesh.new()
    capsule.radius=0.38
    capsule.height=1.8
    visual.mesh=capsule
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=Color(0.08,0.72,0.92)
    visual.material_override=mat
    player.add_child(visual)
    var cs:=CollisionShape3D.new()
    var shape:=CapsuleShape3D.new()
    shape.radius=0.38
    shape.height=1.8
    cs.shape=shape
    player.add_child(cs)
    camera=Camera3D.new()
    camera.current=true
    player.add_child(camera)
    add_child(player)
    _apply_camera()
func _apply_camera() -> void:
    camera.fov=settings.fov
    var visual=player.get_child(0)
    visual.visible=camera_mode!=0
    if camera_mode==0:
        camera.position=Vector3(0,1.52,-0.08)
        camera.rotation=Vector3.ZERO
    elif camera_mode==1:
        camera.position=Vector3(0,2.4,5.2)
        camera.rotation=Vector3(deg_to_rad(-13),0,0)
    else:
        camera.position=Vector3(0,13,0.01)
        camera.rotation=Vector3(deg_to_rad(-88),0,0)

func _build_hud() -> void:
    hud=CanvasLayer.new()
    add_child(hud)
    var root:=Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(root)
    status_label=Label.new()
    status_label.position=Vector2(20,14)
    status_label.add_theme_font_size_override("font_size",21)
    root.add_child(status_label)
    _button(root,"DEPLOY",Vector2(-185,-72),Vector2(165,52),_start_match,true)
    _button(root,"SETTINGS",Vector2(18,18),Vector2(145,46),_toggle_settings)
    _button(root,"CAMERA: THIRD",Vector2(18,74),Vector2(170,46),_cycle_camera)
    _button(root,"PAUSE",Vector2(-155,18),Vector2(130,46),_pause_match,true)
    _button(root,"FIRE",Vector2(-145,-150),Vector2(120,90),_fire_action,true)
    _button(root,"RELOAD",Vector2(-280,-82),Vector2(115,46),_reload,true)
    _button(root,"JUMP",Vector2(-280,-138),Vector2(115,46),_jump,true)
    _build_settings(root)
    var cross:=Label.new()
    cross.text="+"
    cross.add_theme_font_size_override("font_size",28)
    cross.add_theme_color_override("font_color",Color(0.4,0.95,1))
    cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    cross.position=Vector2(-8,-18)
    root.add_child(cross)
func _button(parent: Control,caption: String,pos: Vector2,size: Vector2,cb: Callable,bottom_right:=false) -> Button:
    var b:=Button.new()
    b.text=caption
    b.size=size
    b.add_theme_font_size_override("font_size",16)
    b.add_theme_color_override("font_color",Color.WHITE)
    b.add_theme_stylebox_override("normal",_style(Color(0.025,0.08,0.14,0.86)))
    b.add_theme_stylebox_override("hover",_style(Color(0.02,0.38,0.52,0.96)))
    if bottom_right:
        b.anchor_left=1; b.anchor_top=1; b.anchor_right=1; b.anchor_bottom=1
    b.position=pos
    b.pressed.connect(cb)
    parent.add_child(b)
    return b
func _style(color: Color) -> StyleBoxFlat:
    var s:=StyleBoxFlat.new()
    s.bg_color=color
    s.border_color=Color(0.05,0.78,1,0.8)
    s.set_border_width_all(1)
    s.set_corner_radius_all(9)
    return s
func _build_settings(root: Control) -> void:
    settings_panel=PanelContainer.new()
    settings_panel.visible=false
    settings_panel.position=Vector2(190,85)
    settings_panel.size=Vector2(370,540)
    settings_panel.add_theme_stylebox_override("panel",_style(Color(0.015,0.035,0.075,0.98)))
    root.add_child(settings_panel)
    var col:=VBoxContainer.new()
    col.add_theme_constant_override("separation",7)
    settings_panel.add_child(col)
    var title:=Label.new()
    title.text="MATCH CUSTOMIZATION"
    title.add_theme_font_size_override("font_size",22)
    col.add_child(title)
    _slider(col,"Field of view",55,115,settings.fov,func(v): settings.fov=v; camera.fov=v)
    _slider(col,"Sensitivity",0.04,0.6,settings.sensitivity,func(v): settings.sensitivity=v)
    _slider(col,"Render scale",0.5,1.5,settings.render_scale,func(v): settings.render_scale=v; get_viewport().scaling_3d_scale=v)
    _toggle(col,"Dynamic shadows",settings.shadows,func(v): settings.shadows=v; _set_shadows(v))
    _toggle(col,"Cloud layer",settings.clouds,func(v): settings.clouds=v; _set_clouds(v))
    _toggle(col,"Visual effects",settings.effects,func(v): settings.effects=v)
    _button(col,"CLOSE",Vector2.ZERO,Vector2(120,40),_toggle_settings)
func _slider(parent: VBoxContainer,label_text: String,lo: float,hi: float,initial: float,cb: Callable) -> void:
    var l:=Label.new()
    l.text="%s: %s"%[label_text,str(snappedf(initial,0.01))]
    parent.add_child(l)
    var s:=HSlider.new()
    s.min_value=lo; s.max_value=hi; s.step=0.01; s.value=initial
    s.custom_minimum_size=Vector2(300,28)
    s.value_changed.connect(func(v): l.text="%s: %s"%[label_text,str(snappedf(v,0.01))]; cb.call(v))
    parent.add_child(s)
func _toggle(parent: VBoxContainer,label_text: String,initial: bool,cb: Callable) -> void:
    var c:=CheckButton.new()
    c.text=label_text
    c.button_pressed=initial
    c.toggled.connect(cb)
    parent.add_child(c)
func _set_shadows(v: bool) -> void:
    for n in get_children():
        if n is DirectionalLight3D: n.shadow_enabled=v
func _set_clouds(v: bool) -> void:
    for n in get_children():
        if n is MeshInstance3D and n.name.begins_with("Cloud"): n.queue_free()
    if v: _add_clouds()
func _toggle_settings() -> void: settings_panel.visible=not settings_panel.visible
func _cycle_camera() -> void:
    camera_mode=(camera_mode+1)%3
    _apply_camera()
func _start_match() -> void:
    match_active=true
    hp=100; score=0
    _spawn_enemies()
    status_label.text="MATCH LIVE  |  HP 100  |  SCORE 0"
func _spawn_enemies() -> void:
    for e in enemies:
        if is_instance_valid(e): e.queue_free()
    enemies.clear()
    for i in range(7):
        var e:=CharacterBody3D.new()
        e.position=Vector3(randf_range(-30,30),1,randf_range(-30,30))
        var mesh:=MeshInstance3D.new()
        var cap:=CapsuleMesh.new()
        cap.radius=0.42; cap.height=1.8
        mesh.mesh=cap
        var mat:=StandardMaterial3D.new()
        mat.albedo_color=Color(0.9,0.25,0.22)
        mesh.material_override=mat
        e.add_child(mesh)
        var cs:=CollisionShape3D.new()
        var sh:=CapsuleShape3D.new()
        sh.radius=0.42; sh.height=1.8
        cs.shape=sh
        e.add_child(cs)
        add_child(e)
        enemies.append(e)
func _process(delta: float) -> void:
    if not match_active or get_tree().paused: return
    for e in enemies:
        if not is_instance_valid(e): continue
        var d=e.global_position.direction_to(player.global_position)
        if e.global_position.distance_to(player.global_position)>2.5:
            e.global_position-=d*delta*1.4
    status_label.text="MATCH LIVE  |  HP %d  |  SCORE %d  |  TARGETS %d"%[hp,score,enemies.size()]
func _physics_process(delta: float) -> void:
    if not is_instance_valid(player): return
    var axes:=Input.get_vector("move_left","move_right","move_forward","move_back")
    axes+=touch_move
    var dir=(-player.global_transform.basis.z*axes.y+player.global_transform.basis.x*axes.x).normalized()
    var speed:=7.0 if Input.is_action_pressed("sprint") else 4.8
    player.velocity.x=dir.x*speed
    player.velocity.z=dir.z*speed
    if not player.is_on_floor(): player.velocity.y-=22*delta
    elif Input.is_action_just_pressed("jump"): player.velocity.y=7.2
    player.move_and_slide()
    if Input.is_action_just_pressed("camera_next"): _cycle_camera()
    if Input.is_action_just_pressed("fire"): _fire_action()
    if Input.is_action_just_pressed("reload"): _reload()
    var gx:=Input.get_joy_axis(0,JOY_AXIS_RIGHT_X)
    var gy:=Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y)
    if abs(gx)>0.12: player.rotate_y(-gx*settings.sensitivity*4)
    if abs(gy)>0.12: camera.rotate_x(-gy*settings.sensitivity*3)
func _fire_action() -> void:
    if not match_active: return
    var a:=camera.global_position
    var b:=a-camera.global_transform.basis.z*100
    var q:=PhysicsRayQueryParameters3D.create(a,b)
    q.exclude=[player]
    var hit:=get_world_3d().direct_space_state.intersect_ray(q)
    if hit and enemies.has(hit.collider):
        enemies.erase(hit.collider)
        hit.collider.queue_free()
        score+=100
func _reload() -> void: status_label.text="RELOADING"
func _jump() -> void:
    if player.is_on_floor(): player.velocity.y=7.2
func _pause_match() -> void:
    if match_active:
        get_tree().paused=not get_tree().paused
        status_label.text="MATCH PAUSED" if get_tree().paused else "MATCH RESUMED"
func _input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        player.rotate_y(-event.relative.x*settings.sensitivity*0.01)
        camera.rotate_x(-event.relative.y*settings.sensitivity*0.01)
        camera.rotation.x=clamp(camera.rotation.x,deg_to_rad(-80),deg_to_rad(80))
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and match_active:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x<get_viewport().get_visible_rect().size.x*0.42: move_finger=event.index
            else: look_finger=event.index; last_look=event.position
        else:
            if event.index==move_finger: move_finger=-1; touch_move=Vector2.ZERO
            if event.index==look_finger: look_finger=-1
    if event is InputEventScreenDrag:
        if event.index==move_finger:
            var center:=Vector2(100,get_viewport().get_visible_rect().size.y-120)
            touch_move=(event.position-center).limit_length(75)/75
            touch_move.y=-touch_move.y
        elif event.index==look_finger:
            var delta:=event.position-last_look
            player.rotate_y(-delta.x*settings.sensitivity*0.012)
            camera.rotate_x(-delta.y*settings.sensitivity*0.012)
            camera.rotation.x=clamp(camera.rotation.x,deg_to_rad(-80),deg_to_rad(80))
            last_look=event.position
