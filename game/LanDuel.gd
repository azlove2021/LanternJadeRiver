extends "res://MoonMatch.gd"
## No computer move generation, no difficulty and no paid tools. Blue and
## vermilion share the exact same MoonMatch.fire() and .settle() as offline.
func _init(local=0,starter=0):
 network=true
 local_side=local
 super(0,starter,0)
func prepare():
 stage="sync"
 elapsed=0.
 pull=Vector2.ZERO
func unlock():
 if stage=="sync":
  stage="aim" if shooter==local_side else "wait"
  elapsed=0.
func can_shoot():
 return stage=="aim" and shooter==local_side and not game.in_motion
func shoot(side,stroke):
 if side!=shooter or game.in_motion or stage not in ["aim","wait","pending"]:return false
 if not fire(game,side,stroke):return false
 stage="rolling"
 elapsed=0.
 strikes.append([round_no,side,stroke])
 return true
func tick(dt,_budget=4200):
 if stage!="reveal":return ""
 elapsed+=minf(dt,.10)
 if elapsed<1.05:return ""
 stage="score"
 return "score"

