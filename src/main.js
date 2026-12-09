import * as THREE from 'https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.module.js';

const $ = id => document.getElementById(id);
const canvas = $('game');
const scene = new THREE.Scene();
scene.background = new THREE.Color(0x8da2ad);
scene.fog = new THREE.Fog(0x8da2ad, 28, 105);
const camera = new THREE.PerspectiveCamera(80, innerWidth/innerHeight, .1, 180);
camera.rotation.order = 'YXZ';
const renderer = new THREE.WebGLRenderer({canvas, antialias:true, powerPreference:'high-performance'});
renderer.setPixelRatio(Math.min(devicePixelRatio, 1.6));
renderer.setSize(innerWidth, innerHeight);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.outputColorSpace = THREE.SRGBColorSpace;
scene.add(new THREE.HemisphereLight(0xdcecff,0x35404b,2.0));
const sun = new THREE.DirectionalLight(0xfff0d5,2.1); sun.position.set(-15,28,12); sun.castShadow=true; sun.shadow.mapSize.set(1024,1024); scene.add(sun);

const mats = {
 floor:new THREE.MeshStandardMaterial({color:0x59646a,roughness:.95}),
 wall:new THREE.MeshStandardMaterial({color:0x7c8588,roughness:.9}),
 dark:new THREE.MeshStandardMaterial({color:0x28343b,roughness:.8}),
 crate:new THREE.MeshStandardMaterial({color:0x80664b,roughness:.9}),
 enemy:new THREE.MeshStandardMaterial({color:0xb64e3d,roughness:.85}),
 blue:new THREE.MeshStandardMaterial({color:0x3d7189,roughness:.8}),
 zone:new THREE.MeshBasicMaterial({color:0x4be5ec,transparent:true,opacity:.12,side:THREE.DoubleSide})
};
const blockers=[];
function box(x,y,z,sx,sy,sz,mat,solid=true){const m=new THREE.Mesh(new THREE.BoxGeometry(sx,sy,sz),mat);m.position.set(x,y,z);m.castShadow=true;m.receiveShadow=true;scene.add(m);if(solid)blockers.push(new THREE.Box3().setFromObject(m));return m}
function makeArena(){
 const ground=new THREE.Mesh(new THREE.PlaneGeometry(150,150),mats.floor);ground.rotation.x=-Math.PI/2;ground.receiveShadow=true;scene.add(ground);
 for(let i=-5;i<=5;i++){box(i*8,2,-34,7.5,4,1,mats.wall);box(-42,2,i*8,1,4,7.5,mats.wall);box(42,2,i*8,1,4,7.5,mats.wall);box(i*8,2,42,7.5,4,1,mats.wall)}
 for(const [x,z,s] of [[-14,-12,4],[12,-15,5],[-19,12,5],[18,10,4],[0,0,3],[-2,25,5],[27,-2,4]]){box(x,s/2,z,s,s,s,mats.crate)}
 for(let i=0;i<16;i++){const x=(Math.random()-.5)*68,z=(Math.random()-.5)*68;if(Math.abs(x)<9&&Math.abs(z)<9)continue;box(x,1.4,z,2.2,2.8,2.2,mats.dark)}
}
makeArena();

const player={pos:new THREE.Vector3(0,1.7,25),yaw:0,pitch:0,health:100,speed:7,vel:new THREE.Vector3()};
const guns=[
 {name:'RANGER',mag:30,reserve:120,rate:125,damage:34,reload:1250,spread:.012},
 {name:'VOLT SMG',mag:40,reserve:160,rate:75,damage:19,reload:1450,spread:.025},
 {name:'PULSE DMR',mag:12,reserve:60,rate:420,damage:70,reload:1650,spread:.004}
];
let gunIndex=0,ammo=30,reloading=false,lastShot=0,mode='cs',running=false,paused=false,ended=false,roundTime=0,zoneRadius=58;
const enemies=[],others=new Map(),raycaster=new THREE.Raycaster();
const keys={};let moveX=0,moveY=0,lookX=0,lookY=0,fireHeld=false,joyActive=false,joyId=null,joyOrigin={x:0,y:0};
let yawTouch=false,lastTouch={x:0,y:0};
const isTouch=()=>matchMedia('(pointer:coarse)').matches || $('input-mode').value==='touch';
function makeEnemy(x,z){const group=new THREE.Group();group.position.set(x,0,z);const body=new THREE.Mesh(new THREE.CapsuleGeometry(.42,.85,4,8),mats.enemy);body.position.y=1.05;body.castShadow=true;group.add(body);const head=new THREE.Mesh(new THREE.SphereGeometry(.25,12,10),new THREE.MeshStandardMaterial({color:0xd4a58c}));head.position.y=1.85;group.add(head);const pack=new THREE.Mesh(new THREE.BoxGeometry(.55,.55,.25),mats.dark);pack.position.set(0,1.15,-.34);group.add(pack);scene.add(group);const e={group,hp:100,alive:true,attack:0,move:Math.random()*2};enemies.push(e)}
function spawnEnemies(){for(const e of enemies)scene.remove(e.group);enemies.length=0;const count=mode==='br'?22:8;for(let i=0;i<count;i++){let x,z;do{x=(Math.random()-.5)*62;z=(Math.random()-.5)*62}while(Math.hypot(x-player.pos.x,z-player.pos.z)<12);makeEnemy(x,z)}}
function updateCamera(){camera.position.copy(player.pos);camera.rotation.set(player.pitch,player.yaw,0)}
function setMessage(t){$('message').textContent=t;$('message').style.opacity=1;clearTimeout(setMessage.timer);setMessage.timer=setTimeout(()=>$('message').style.opacity=0,1600)}
function updateHud(){$('health').textContent=Math.max(0,Math.ceil(player.health));$('health-bar').style.width=Math.max(0,player.health)+'%';$('ammo').textContent=ammo+' / '+guns[gunIndex].reserve;$('weapon-name').textContent=guns[gunIndex].name;$('alive').textContent='HOSTILES: '+enemies.filter(e=>e.alive).length}
function reload(){const g=guns[gunIndex];if(reloading||ammo===g.mag||g.reserve<=0)return;reloading=true;setMessage('RELOADING');setTimeout(()=>{const n=Math.min(g.mag-ammo,g.reserve);ammo+=n;g.reserve-=n;reloading=false;updateHud()},g.reload)}
function switchGun(){gunIndex=(gunIndex+1)%guns.length;ammo=guns[gunIndex].mag;reloading=false;updateHud();setMessage(guns[gunIndex].name)}
function shoot(){if(!running||paused||ended||reloading)return;const now=performance.now(),g=guns[gunIndex];if(now-lastShot<g.rate)return;lastShot=now;if(ammo<=0){reload();return}ammo--;updateHud();const dir=new THREE.Vector3(0,0,-1).applyEuler(camera.rotation);dir.x+=(Math.random()-.5)*g.spread;dir.y+=(Math.random()-.5)*g.spread;dir.normalize();raycaster.set(camera.position,dir);raycaster.far=90;const targets=[];for(const e of enemies)if(e.alive){e.group.traverse(o=>{if(o.isMesh)targets.push(o)})}const hits=raycaster.intersectObjects(targets,false);if(hits.length){const e=enemies.find(v=>v.group===hits[0].object.parent||v.group===hits[0].object.parent?.parent);if(e){e.hp-=g.damage;if(e.hp<=0){e.alive=false;scene.remove(e.group);setMessage('TARGET NEUTRALIZED')}else setMessage('HIT')}}}
function startGame(){mode=document.querySelector('.mode-card.selected').dataset.mode;player.pos.set(0,1.7,25);player.health=100;player.yaw=0;player.pitch=0;gunIndex=0;ammo=guns[0].mag;ended=false;paused=false;roundTime=0;zoneRadius=58;spawnEnemies();$('home').classList.add('hidden');$('settings').classList.add('hidden');$('pause-screen').classList.add('hidden');$('end-screen').classList.add('hidden');$('hud').classList.remove('hidden');$('mode-label').textContent=mode==='cs'?'STRIKE OPS':'BATTLE ROYALE';$('touch-controls').classList.toggle('hidden',!isTouch());running=true;updateHud();updateCamera();setMessage(mode==='cs'?'ELIMINATE HOSTILES':'SURVIVE THE ZONE');connectMultiplayer()}
function endGame(win){if(ended)return;ended=true;running=false;$('hud').classList.add('hidden');$('end-screen').classList.remove('hidden');$('end-title').textContent=win?'OPERATION COMPLETE':'MISSION FAILED';$('end-copy').textContent=win?'Area secured. All hostile units have been neutralized.':'Your operator is down. Regroup and redeploy.';disconnectMultiplayer()}
function togglePause(){if(!running||ended)return;paused=!paused;$('pause-screen').classList.toggle('hidden',!paused);if(paused)document.exitPointerLock?.()}
function movePlayer(dt){const f=new THREE.Vector3(-Math.sin(player.yaw),0,-Math.cos(player.yaw)),r=new THREE.Vector3(Math.cos(player.yaw),0,-Math.sin(player.yaw));const v=f.multiplyScalar(moveY).add(r.multiplyScalar(moveX));for(const k of ['KeyW','ArrowUp'])if(keys[k])v.add(new THREE.Vector3(-Math.sin(player.yaw),0,-Math.cos(player.yaw)));for(const k of ['KeyS','ArrowDown'])if(keys[k])v.add(new THREE.Vector3(Math.sin(player.yaw),0,Math.cos(player.yaw)));for(const k of ['KeyA','ArrowLeft'])if(keys[k])v.add(new THREE.Vector3(-Math.cos(player.yaw),0,Math.sin(player.yaw)));for(const k of ['KeyD','ArrowRight'])if(keys[k])v.add(new THREE.Vector3(Math.cos(player.yaw),0,-Math.sin(player.yaw)));if(v.lengthSq()>1)v.normalize();const speed=player.speed*(keys.ShiftLeft?1.35:1);const next=player.pos.clone().addScaledVector(v,speed*dt);let blocked=false;for(const b of blockers){const p=new THREE.Vector3(next.x,.9,next.z);if(b.containsPoint(p)){blocked=true;break}}if(!blocked){player.pos.x=next.x;player.pos.z=next.z}}
function updateEnemies(dt){for(const e of enemies){if(!e.alive)continue;const dx=player.pos.x-e.group.position.x,dz=player.pos.z-e.group.position.z,d=Math.hypot(dx,dz);if(d>2.7){e.group.position.x+=dx/d*dt*(mode==='br'?1.5:1.1);e.group.position.z+=dz/d*dt*(mode==='br'?1.5:1.1)}e.group.rotation.y=Math.atan2(dx,dz);e.attack-=dt;if(d<17&&e.attack<=0){e.attack=1.25;player.health-=mode==='br'?5:3;updateHud();if(player.health<=0)endGame(false)}}}
function updateZone(dt){if(mode!=='br')return;roundTime+=dt;zoneRadius=Math.max(9,58-roundTime*.42);if(Math.hypot(player.pos.x,player.pos.z)>zoneRadius){player.health-=dt*5;updateHud();if(player.health<=0)endGame(false)}}
function pollGamepad(){if($('input-mode').value==='mouse'||$('input-mode').value==='touch')return;const pads=navigator.getGamepads?.()||[];const p=[...pads].find(Boolean);if(!p)return;const dz=v=>Math.abs(v)<.16?0:v;moveX=dz(p.axes[0]||0);moveY=-dz(p.axes[1]||0);lookX=dz(p.axes[2]||0)*13;lookY=dz(p.axes[3]||0)*13;if(p.buttons[7]?.pressed||p.buttons[0]?.pressed)fireHeld=true;else if(!isTouch()&&document.pointerLockElement!==canvas)fireHeld=false;if(p.buttons[2]?.pressed&&!pollGamepad.reload){reload();pollGamepad.reload=true}else if(!p.buttons[2]?.pressed)pollGamepad.reload=false;if(p.buttons[3]?.pressed&&!pollGamepad.swap){switchGun();pollGamepad.swap=true}else if(!p.buttons[3]?.pressed)pollGamepad.swap=false}\nfunction tick(dt){if(!running||paused||ended)return;pollGamepad();movePlayer(dt);player.yaw-=lookX*.002*Number($('sensitivity').value);player.pitch=Math.max(-1.35,Math.min(1.35,player.pitch-lookY*.002*Number($('sensitivity').value)));lookX=lookY=0;updateCamera();updateEnemies(dt);updateZone(dt);if(fireHeld)shoot();const left=enemies.filter(e=>e.alive).length;if(left===0)endGame(true);sendPlayerState()}
let prev=performance.now();function frame(now){requestAnimationFrame(frame);const dt=Math.min((now-prev)/1000,.05);prev=now;tick(dt);renderer.render(scene,camera)}requestAnimationFrame(frame);

$('play').onclick=startGame;$('settings-open').onclick=()=>$('settings').classList.remove('hidden');$('settings-back').onclick=()=>$('settings').classList.add('hidden');$('pause').onclick=togglePause;$('resume').onclick=togglePause;$('quit').onclick=()=>{running=false;disconnectMultiplayer();$('pause-screen').classList.add('hidden');$('hud').classList.add('hidden');$('home').classList.remove('hidden')};$('again').onclick=startGame;$('home-button').onclick=()=>{$('end-screen').classList.add('hidden');$('home').classList.remove('hidden')};$('next-weapon').onclick=switchGun;$('touch-switch').onclick=switchGun;$('touch-reload').onclick=reload;$('touch-fire').addEventListener('pointerdown',e=>{e.preventDefault();fireHeld=true});$('touch-fire').addEventListener('pointerup',()=>fireHeld=false);$('touch-fire').addEventListener('pointercancel',()=>fireHeld=false);
document.querySelectorAll('.mode-card').forEach(b=>b.onclick=()=>{document.querySelectorAll('.mode-card').forEach(x=>x.classList.remove('selected'));b.classList.add('selected')});
$('fov').oninput=e=>{$('fov-value').textContent=e.target.value;camera.fov=Number(e.target.value);camera.updateProjectionMatrix()};$('sensitivity').oninput=e=>$('sens-value').textContent=Number(e.target.value).toFixed(1);
window.addEventListener('keydown',e=>{keys[e.code]=true;if(e.code==='KeyR')reload();if(e.code==='KeyQ')switchGun();if(e.code==='Escape')togglePause()});window.addEventListener('keyup',e=>keys[e.code]=false);
canvas.addEventListener('click',()=>{if(running&&!isTouch())canvas.requestPointerLock?.()});document.addEventListener('mousemove',e=>{if(document.pointerLockElement===canvas){lookX+=e.movementX;lookY+=e.movementY}});canvas.addEventListener('mousedown',e=>{if(e.button===0&&running)fireHeld=true});window.addEventListener('mouseup',()=>fireHeld=false);
canvas.addEventListener('touchstart',e=>{if(!running)return;const t=e.changedTouches[0];if(t.clientX>innerWidth*.42){yawTouch=true;lastTouch={x:t.clientX,y:t.clientY}}},{passive:true});canvas.addEventListener('touchmove',e=>{if(!yawTouch)return;const t=e.changedTouches[0];lookX+=(t.clientX-lastTouch.x)*2.2;lookY+=(t.clientY-lastTouch.y)*2.2;lastTouch={x:t.clientX,y:t.clientY}},{passive:true});canvas.addEventListener('touchend',()=>yawTouch=false);
const stick=$('stick'),knob=$('stick-knob');stick.addEventListener('pointerdown',e=>{joyActive=true;joyId=e.pointerId;stick.setPointerCapture(e.pointerId);joyOrigin={x:e.clientX,y:e.clientY};joyMove(e)});stick.addEventListener('pointermove',e=>{if(joyActive&&e.pointerId===joyId)joyMove(e)});stick.addEventListener('pointerup',()=>{joyActive=false;moveX=moveY=0;knob.style.transform='translate(0,0)'});function joyMove(e){const dx=e.clientX-joyOrigin.x,dy=e.clientY-joyOrigin.y,len=Math.hypot(dx,dy),s=Math.min(1,48/(len||1));moveX=dx*s/48;moveY=-dy*s/48;knob.style.transform='translate('+dx*s+'px,'+dy*s+'px)'}

let socket=null,clientId=null,lastNetwork=0;function connectMultiplayer(){const url=$('server-url').value.trim()||localStorage.getItem('neon-server-url');if(!url){return}localStorage.setItem('neon-server-url',url)try{socket=new WebSocket(url);socket.onopen=()=>{socket.send(JSON.stringify({type:'join',mode}))};socket.onmessage=e=>{let m;try{m=JSON.parse(e.data)}catch{return}if(m.type==='welcome')clientId=m.id;if(m.type==='state')renderRemotePlayers(m.players||[])};socket.onerror=()=>toast('Multiplayer server unavailable. Solo mode remains active.')}catch{toast('Could not connect to multiplayer server.')}}function sendPlayerState(){if(!socket||socket.readyState!==1)return;const now=performance.now();if(now-lastNetwork<80)return;lastNetwork=now;socket.send(JSON.stringify({type:'move',x:player.pos.x,y:player.pos.y,z:player.pos.z,yaw:player.yaw}))}function renderRemotePlayers(players){for(const p of players){if(p.id===clientId)continue;let o=others.get(p.id);if(!o){o=new THREE.Mesh(new THREE.CapsuleGeometry(.4,.9,4,8),mats.blue);scene.add(o);others.set(p.id,o)}o.position.set(p.x,1,p.z);o.rotation.y=p.yaw||0}for(const [id,o] of others)if(!players.some(p=>p.id===id)){scene.remove(o);others.delete(id)}}function disconnectMultiplayer(){if(socket){socket.close();socket=null}for(const o of others.values())scene.remove(o);others.clear()}function toast(t){$('toast').textContent=t;$('toast').style.display='block';setTimeout(()=>$('toast').style.display='none',3000)}
window.addEventListener('resize',()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight);renderer.setPixelRatio(Math.min(devicePixelRatio,1.6))});
if(isTouch())$('touch-controls').classList.remove('hidden');$('server-url').value=localStorage.getItem('neon-server-url')||'';$('server-url').addEventListener('change',()=>localStorage.setItem('neon-server-url',$('server-url').value.trim()));
