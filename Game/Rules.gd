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
const ADS=.22
const HEALTH=100.
const DAMAGE=25.
const INTERVAL=.11
const CAP=25
const STOCK=100
const PARTIAL=1.38
const EMPTY=1.79
const DELAY=2.0
const TEAM=["LAKE","GROVE"]
const NAMES=["YOU","Vale","Kite","June","Finch","Moss","Hale","North"]
const DIFFICULTY=["Practice","Regular","Veteran"]
const CLASSES=["Runner","Anchor","Custom"]
const PRESETS=[[0,0,0,0],[1,1,1,1]]
const SLOTS=["Tactical","Field upgrade","Perk","Finish"]
const ITEMS=[["Echo","Veil"],["Rally","Reserve"],["Quickstep","Composure"],["Walnut","Smoked oak"]]
const KEYS=["Forward","Back","Left","Right","Sprint","Crouch","Jump","Reload","Tactical","Field","Scoreboard","Inspect","Toggle HUD","Fire","Aim","Fire mode"]
const BINDS=[KEY_W,KEY_S,KEY_A,KEY_D,KEY_SHIFT,KEY_CTRL,KEY_SPACE,KEY_R,KEY_Q,KEY_E,KEY_TAB,KEY_I,KEY_H,-1,-2,KEY_V]
static func notes(i,v):
	return [
		["Decoy footsteps for %d s. Leaves sightlines clear."%ECHO,"Blocks vision for both teams for %d s."%VEIL],
		["Restore squad stamina within %d m. %d s cooldown."%[RALLY,COOLDOWN],"Restock a spent tactical. %d s cooldown."%COOLDOWN],
		["Ready after sprint in %d ms instead of %d ms."%[QUICK*1000,READY*1000],"Reduce visible flinch by %d%%. Normal sprint recovery."%roundi((1.-FLINCH)*100)],
		["Oiled walnut. Cosmetic only.","Dark stained wood. Cosmetic only."]][i][v]
