extends Resource
# Indexed by Practice / Regular / Veteran. All clocks are simulation seconds.
@export var scan_interval=PackedFloat32Array([.195,.133,.09])
@export var reach=PackedFloat32Array([33.,37.,41.])
@export var half_fov=PackedFloat32Array([64.,72.,78.])
@export var response=PackedFloat32Array([.55,.345,.235])
@export var turn_speed=PackedFloat32Array([3.25,4.32,5.45])
@export var acceleration=PackedFloat32Array([17.,25.,34.])
@export var tracking=PackedFloat32Array([.030,.019,.011])
@export var planning=PackedFloat32Array([.68,.85,1.])
@export var vision_budget=2
@export var path_budget=2
@export var ttl=1.65
@export var report_delay=Vector2(.23,.62)
@export var report_cooldown=2.7
@export var recall=3.65
@export var exploration=.15
@export var learning_cap=.65
@export var memory_half_life=26.
@export var smoke_absorption=.93
@export var commitment=Vector2(3.6,7.8)
@export var claim_time=1.4
@export var lane_time=.75
