extends Node
# This scene sends controls to unmodified level data and player physics only.
var routes = {
"L1":[[295,"walk"],[534,"double"],[704,"double"],[586,"jump"],[706,"jump"],[901,"double"],[824,"walk"]],
"L2":[[132,"pad"],[256,"walk"],[256,"switch"],[466,"walk"],[466,"switch"],[732,"walk"]],
"L3":[[105,"hop"],[116,"jump"],[231,"jump"],[248,"jump"],[276,"zip"],[746,"walk"],[875,"dash"]],
"L4":[[192,"walk"],[320,"dash"],[372,"pad"],[373,"switch"],[395,"walk"],[518,"jump"],[645,"jump"],[635,"switch"],[792,"jump"],[898,"jump"],[861,"walk"]]
}
func _ready():
 Controls.scripted=true
 var passed=0
 for id in Levels.ORDER:
  Controls.reset()
  var level=GameLevel.new()
  add_child(level)
  level.build(id,Levels.get_level(id))
  level.spawn_player()
  var p=level.player
  var switches=0
  var saw_zip=false
  var saw_bounce=false
  var last_phase=level.phase
  for i in 16: await get_tree().physics_frame
  for instruction in routes[id]:
   var x=instruction[0]
   var action=instruction[1]
   var launched=false
   var stop=false
   for t in 142:
    if level.finished or level.deaths>0: break
    Controls.reset()
    var dx=x-p.position.x
    var brake=p.velocity.x*abs(p.velocity.x)/(2.0*(2600.0 if p.is_on_floor() else 1800.0))
    Controls.move_axis=clampf((dx-brake)/6.0,-1,1)
    if action=="switch":
     Controls.interact_held=(t==1)
     stop=t==4
    elif action=="pad":
     if p.velocity.y < -500: launched=true
     stop=launched and p.position.y<249
    elif action=="zip":
     if p.zipline_active: launched=true
     stop=launched and not p.zipline_active
    else:
     if action=="jump" or action=="hop": Controls.jump_held=t<(1 if action=="hop" else 27)
     if action=="double": Controls.jump_held=t<19 or (t>=20 and t<45)
     if action=="dash": Controls.dash_held=t==0
     stop=t>5 and abs(dx)<3 and abs(p.velocity.x)<13 and p.is_on_floor()
    await get_tree().physics_frame
    if level.phase!=last_phase:
     switches+=1
     last_phase=level.phase
    saw_zip=saw_zip or p.zipline_active
    saw_bounce=saw_bounce or p.velocity.y < -600
    if stop: break
   print(id," ",action," ",p.position.round()," G",level.gears,"/",level.total_gears," P",level.phase," D",level.deaths)
   if level.finished or level.deaths>0: break
  var valid=level.finished and level.gears==level.total_gears and level.deaths==0
  valid=valid and level.total_gears==(4 if id=="L1" else 3)
  if id=="L2" or id=="L4": valid=valid and switches==2 and saw_bounce
  if id=="L3": valid=valid and saw_zip
  if id=="L4": valid=valid and p.stat_dashes>0
  print("ROUTE ",id," ",valid," ",snappedf(level.time,0.01))
  if valid: passed+=1
  Controls.reset()
  level.queue_free()
  await get_tree().process_frame
 get_tree().quit(0 if passed==4 else 1)
