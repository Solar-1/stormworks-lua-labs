-- AWACS Radar to XYZ
--
-- Converts bearing/distance readings from up to 7 radar targets
-- into world-space XY positions with velocity extrapolation.
-- Includes an inline copy of the common vector library.

------------------------
-- I/O and math aliases
------------------------
gN = input.getNumber
sN = output.setNumber
gB = input.getBool
sB = output.setBool
pgN = property.getNumber
pgB = property.getBool
sin = math.sin
cos = math.cos
atan = math.atan
acos = math.acos
asin = math.asin
log = math.log
exp = math.exp
abs = math.abs
pi = math.pi
pi2 = pi * 2

Vector = function(b, c, e)
    return {x = b or 0, y = c or 0, z = e or 0}
end

nilVec = Vector(0,0,0)

function removeNaN(x)
    return (x ~= x or abs(x) == math.huge) and 0 or x
end

function sign(x) 
	return x < 0 and -1 or 1
end

function clamp(a, b, c)
    return math.min(math.max(a, b), c)
end

function addVecs(A, B)
    return Vector(A.x + B.x, A.y + B.y, A.z + B.z)
end

function subVecs(A, B)
    return Vector(A.x - B.x, A.y - B.y, A.z - B.z)
end

function vecEquals(a)
    return Vector(a, a, a)
end

function divVecs(A, R)
    return Vector(A.x / R, A.y / R, A.z / R)
end

function vecLength(S)
    return (S.x * S.x + S.y * S.y + S.z * S.z) ^ .5
end

function vecPowerN(a, n)
    return Vector(a.x ^ n, a.y ^ n, a.z ^ n)
end

function dist3D(a,b)
	return vecLength(subVecs(a, b))
end

del = {}
function deltaVec(vec,id)
    del[id] = del[id] or Vector(0,0,0)
    out = subVecs(vec,del[id])
    del[id] = vec
    return out
end

function vecScale(A, B)
    return Vector(A.x * B.x, A.y * B.y, A.z * B.z)
end

function vecScaleN(A, n)
    return Vector(A.x * n, A.y * n, A.z * n)
end

function normalize(S)
    return divVecs(S, vecLength(S))
end

function crossProd(a, b)
    return Vector(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
end

function dotProd(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

function vecFromEuler(yawangle, pitchangle, distance)
     c = distance or 1
     plane = (cos(pitchangle) * c)
     return Vector(
         (sin(yawangle) * plane),
         (cos(yawangle) * plane),
         (sin(pitchangle) * c)
     )

end

function vecToEuler(vec)
 	return Vector(
 		acos(normalize(Vector(vec.x, vec.y, 0)).y) * sign(vec.x),
 		asin(normalize(vec).z), 
 		0
 	)
end

function toGlobalVec(vec, relAxes)
    return addVecs(
        addVecs(vecScaleN(relAxes.r, vec.x), vecScaleN(relAxes.fwd, vec.y)),
        vecScaleN(relAxes.up, vec.z)
    )
end

function toLocalVec(vec,relAxes)
	return Vector(
	dotProd(vec,relAxes.r),
	dotProd(vec,relAxes.fwd),
	dotProd(vec,relAxes.up)
		)
end

function relativeAxes(HDG_forward, tilt_forward, HDG_right, tilt_right)
    forward_directional = vecFromEuler(-HDG_forward, tilt_forward, 1)
    right_directional = vecFromEuler(-HDG_right, tilt_right, 1)
    vertical_directional = crossProd(right_directional, forward_directional)

    index = {
        fwd = forward_directional,
        r = right_directional,
        up = vertical_directional
    }

    return index
end

-- Per-tick delta for velocity estimation
del = {}
function deltaVec(vec, id)
    del[id] = del[id] or Vector(0, 0, 0)
    out = subVecs(vec, del[id])
    del[id] = vec
    return out
end

targets = {}
targetPos = nilVec
function findTargets(x,y,dist)
    for i = 1, 7 do
    radarX = x[i] * pi2
    radarY = y[i] * pi2
    targetDist = dist[i]
    -- Extrapolate target position with velocity compensation
        if dist[i] ~= 0 then
           targetPos = addVecs(toGlobalVec(vecFromEuler(radarX,radarY,targetDist),relAxes),gpsPos)
            targetPosDelta = deltaVec(targetPos,i)
            targetPosExtr = addVecs(targetPos,vecScaleN(targetPosDelta,tickDelay))
            targets[i] = targetPosExtr
        else
            targets[i] = nilVec
        end
    end
    return targets
end

gpsOffset = Vector(pgN("GPS Offset X"),pgN("GPS Offset Y"),pgN("GPS Offset Z"))
altOffset = Vector(pgN("Alt Offset X"),pgN("Alt Offset Y"),pgN("Alt Offset Z"))
tickDelay = pgN("Tick compensation")

function onTick()
    distances = {gN(1),gN(5),gN(9),gN(13),gN(17),gN(21),gN(25)}
    xAngles = {gN(2),gN(6),gN(10),gN(14),gN(18),gN(22),gN(26)}
	yAngles = {gN(3),gN(7),gN(11),gN(15),gN(19),gN(23),gN(27)}
    HDG = gN(15) * pi2
    rHDG = gN(16) * pi2
    ptch = gN(17) * pi2
    rPtch = gN(18) * pi2
	gpsPos = Vector(gN(19),gN(20),gN(21))
    startChannel = gN(22)

    relAxes = relativeAxes(HDG,ptch,rHDG,rPtch)

    gpsGlobalOffset = vecScale(toGlobalVec(gpsOffset, relAxes), Vector(-1, -1, 0))
	altGlobalOffset = vecScale(toGlobalVec(altOffset, relAxes), Vector(0, 0, -1))
	trackerPos = addVecs(addVecs(gpsPos, gpsGlobalOffset), altGlobalOffset)

    targetIndex = findTargets(xAngles,yAngles,distances)

    sN(startChannel,targetIndex[1].x)
    sN(startChannel + 1,targetIndex[1].y)
    sN(startChannel + 2,targetIndex[2].x)
    sN(startChannel + 3,targetIndex[2].y)
    sN(startChannel + 4,targetIndex[3].x)
    sN(startChannel + 5,targetIndex[3].y)
    sN(startChannel + 6,targetIndex[4].x)
    sN(startChannel + 7,targetIndex[4].y)
    sN(startChannel + 8,targetIndex[5].x)
    sN(startChannel + 9,targetIndex[5].y)
    sN(startChannel + 10,targetIndex[6].x)
    sN(startChannel + 11,targetIndex[6].y)
    sN(startChannel + 12,targetIndex[7].x)
    sN(startChannel + 13,targetIndex[7].y)
end