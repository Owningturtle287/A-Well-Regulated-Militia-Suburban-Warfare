extends RefCounted
const TIME=360.0
const LIMIT=40
const COOLDOWN=45.
const VEIL=5.0
const ECHO=4.0
const RALLY=12.0
const READY=.18
const QUICK=.09
const FLINCH=.35
const WALK=4.6
const RUN=6.8
const ENDURANCE=6.0
# The five ratings are fictional match tuning in points out of 100.
# They drive both the Classes panel and live play. No cartridge data.
const PROFILE={"Damage":50,"Range":64,"Accuracy":71,"Mobility":74,"Fire rate":80}
const ADS=.368-PROFILE["Mobility"]*.002
const STRAFE=.9+PROFILE["Mobility"]*.025
const REACH=56.+PROFILE["Range"]
const FLAT_ZONE=REACH*.20
const AIM_ERROR=.006-(PROFILE["Accuracy"]*.00006)
const TRAVEL=270.
const WEIGHT=7.6
const DECAY=.17
const HEALTH=100.
const ZONES={"HEAD":34,"TORSO":20,"LIMBS":17,"MELEE":100}
const DAMAGE=ZONES.TORSO
const RECOIL={"classic":{"first":.0036,"ramp":.00104,"side":.00245,"rise":.084,"drift":.012,"decay":Vector2(8.6,12.8),"delay":.106}}
const MELEE_TIME=.78
const STRIKE=.245
const SMOKE_DELAY=2.
const REMAINS=20.
const LOOT=40.
const MARK=10.
const COLORS=["Pearl","Apricot","Glacier","Iris"]
const TINT=["f6f4ed","ff9b5e","6ad9ed","c099ff"]
const INTERVAL=.24-PROFILE["Fire rate"]*.002
const CAP=25
const STOCK=100
const PARTIAL=2.20
const EMPTY=3.16
const DELAY=2.0
const TEAM=["LAKE","GROVE"]
const NAMES=["YOU","Vale","Kite","June","Finch","Moss","Hale","North"]
const DIFFICULTY=["Practice","Regular","Veteran"]
const CLASSES=["Runner","Anchor","Custom"]
const PRESETS=[[0,0,0,0],[1,1,1,1]]
const SLOTS=["Tactical","Field upgrade","Perk","Finish"]
const ITEMS=[["Echo","Smoke Bomb"],["Rally","Reserve"],["Quickstep","Composure","Salvager"],["Walnut","Smoked oak"]]
const KEYS=["Forward","Back","Left","Right","Sprint","Crouch / prone / slide","Jump","Reload","Tactical","Field","Scoreboard","Inspect","Toggle HUD","Fire","Aim","Fire mode","Pocket knife"]
const BINDS=[KEY_W,KEY_S,KEY_A,KEY_D,KEY_SHIFT,KEY_C,KEY_SPACE,KEY_R,KEY_Q,KEY_E,KEY_TAB,KEY_I,KEY_H,-1,-2,KEY_V,KEY_G]
static func notes(i,v):
	return [
		["Decoy footsteps for %d s. Leaves sightlines clear."%ECHO,"Reduces visibility for both teams for %d s."%VEIL],
		["Restore squad stamina within %d m. %d s cooldown."%[RALLY,COOLDOWN],"Refill Echo or add reserve with Smoke Bomb. %d s."%COOLDOWN],
		["Ready after sprint in %d ms instead of %d ms."%[QUICK*1000,READY*1000],"Reduce visible flinch by %d%%. Normal sprint recovery."%roundi((1.-FLINCH)*100),"Collect spare ammo and smoke from fallen players."],
		["Oiled walnut. Cosmetic only.","Dark stained wood. Cosmetic only."]][i][v]
