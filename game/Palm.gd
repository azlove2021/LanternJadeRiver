extends RefCounted
## Draw anywhere. All reference distances are screen pixels in the canvas after scaling.
## Gesture timing is NEVER used to calculate force. Orientation acts only on direction.
const DEAD=.12
const MAX=1.55
const TRAVEL=.187
# A resting thumb may drift. Make the centre generous but preserve delicate
# shots with a smooth transition to the calibrated linear control at 0.26.
const KNEE=.26
var gate=DEAD
var idle_radius=0.
const INVALID=-2147483000
var id=INVALID
var armed=false
var locked=false
var fingers={}
var anchor=Vector2.ZERO
var point=Vector2.ZERO
var last_displacement=Vector2.ZERO
var pulling=Vector2.ZERO
var unassisted=Vector2.ZERO
var local_scale=200.
var flatten=1.
var yaw=0.
var step=-1
var reason=""
func configure(normalized_units_per_pixel,short_axis_correction,intent_px=0.):
 local_scale=normalized_units_per_pixel
 flatten=maxf(short_axis_correction,.55)
 gate=clampf(intent_px*local_scale*MAX/1000.,DEAD,.2)
 idle_radius=gate*1000./(local_scale*MAX)
 clear()
func clear():
 id=INVALID
 armed=false
 locked=false
 fingers.clear()
 point=Vector2.ZERO
 anchor=Vector2.ZERO
 pulling=Vector2.ZERO
 unassisted=Vector2.ZERO
 step=-1
 reason=""
func down(which,p,allowed,_ms):
 if fingers.has(which):return
 fingers[which]=p
 if fingers.size()>1 or locked:
  locked=true
  id=INVALID
  armed=false
  pulling=Vector2.ZERO
  unassisted=Vector2.ZERO
  reason="双指观察"
  return
 if allowed:
  id=which
  anchor=p
  point=p
  last_displacement=Vector2.ZERO
  armed=true
  pulling=Vector2.ZERO
  unassisted=Vector2.ZERO
  step=-1
  reason=""
func corrected(v):
 return Vector2(v.x,v.y/flatten).rotated(-yaw)
func move(which,p,_ms):
 if fingers.has(which):fingers[which]=p
 if which!=id or locked or not armed:return
 last_displacement=p-point
 point=p
 var v=point-anchor
 var d=minf(MAX,v.length()*local_scale*MAX/1000.)
 if d<=gate:d=0.
 elif d<KNEE and gate>DEAD+.001:
  var u=(d-gate)/(KNEE-gate)
  # Cubic Hermite: zero slope at rest, unit slope at KNEE, continuous force.
  d=DEAD+(KNEE-DEAD)*u*u*(3.-2.*u)+(KNEE-gate)*u*u*(u-1.)
 unassisted=corrected(v).normalized()*d
 pulling=unassisted
# Android can encode a final sample solely in UP. Do not quantize a straight,
# still-extending pull to the preceding MOVE. A side slip, shallow return,
# duplicate held point or adjustment in fine-aim keeps the existing jitter guard.
# Compare geometry, never elapsed time. The threshold cannot arm a resting tap.
func accepts_endpoint(p,short_edge:float,adjusting:bool):
 var extension=p-point
 if extension.length()>maxf(1.4,short_edge*.004):return true
 var chord=point-anchor
 if (p-anchor).length()<=idle_radius:return true
 if adjusting or chord.length()<=idle_radius or last_displacement.is_zero_approx():return false
 var axis=chord.normalized()
 return axis.dot(last_displacement.normalized())>.98 and axis.dot(extension.normalized())>.985
func up(which,cancelled,_ms=-1.):
 if cancelled:
  clear()
  reason="手势中断"
  return Vector2.ZERO
 if not fingers.has(which):return Vector2.ZERO
 fingers.erase(which)
 if locked:
  if fingers.is_empty():locked=false
  return Vector2.ZERO
 if which!=id or not armed:return Vector2.ZERO
 var result=pulling
 id=INVALID
 armed=false
 pulling=Vector2.ZERO
 unassisted=Vector2.ZERO
 step=-1
 if result.length()<=DEAD:
  reason="未弹出"
  return Vector2.ZERO
 return result
