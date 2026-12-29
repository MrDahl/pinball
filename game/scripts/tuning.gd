class_name Tuning
## All tunable physics and scoring values.
const DT := 1.0/480.0
const R := 0.27
const GRAVITY := 17.0        # down-table acceleration
const GZ := 60.0             # slope force on the ramp
const DRAG := 0.10
const REST_WALL := 0.42
const REST_FLIP := 0.30
const REST_MIN_V := 1.4      # below this impact speed there is no bounce
const FRICTION := 0.012
const VMAX := 38.0
const FLIP_ACC := 1500.0
const FLIP_W := 19.0
const FLIP_RET := 12.0
const BUMP_V := 14.0
const MINI_V := 11.0
const SLING_V := 13.0
const LAUNCH_MIN := 22.4
const LAUNCH_MAX := 26.5
const PTS := {bump=100, mini=150, sling=25, target=250, lane=100, orbit=750, ramp=1000, bank=2500, jackpot=25000, inlane=50, outlane=500, core=500, drop=300, drops=5000, hole=1500, spin=50, star=100, stars=5000, toy=500, toy_done=7500}
const EXTRA_BALL_AT := 150000
const MAX_EXTRA := 3
const BALL_SAVE := 15.0
const COMBO_T := 5.0
const TEMPO := [0.95, 1.08, 1.2]   # overall tempo (calm, normal, fast); does not change balance
const KICK_V := 25.0
const SAVE_GRACE := 1.5
const MISSION := 10000
const ALL_MISSIONS := 100000
const POST_TIME := 25.0
const TOY_REST := 14.0        # pause before the lander / saucer is back
const HOLE_TIME := 0.75
const HOLE_REST := 9.0        # wormholes sleep this long after a trip ...
const HOLE_REST_MISSION := 2.0 # ... but not while they are the mission
