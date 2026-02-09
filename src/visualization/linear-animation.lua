-- Linear Animation (WIP)
--
-- Bouncing particle simulation with reflection off canvas
-- boundaries and fading trails.

m = math
pi2 = m.pi * 2
sin = m.sin
cos = m.cos
gB = input.getBool
sC = screen.setColor

pixels = {}
move = {}
pos = {}
del = {}
totalPixels = {}

Vector = function(a, b)
    return {x = a, y = b}
end

function nilVec()
	return Vector(0,0)
end

Plane = function(Q)
    return {
        pos = nilVec(),
        rot = Vector(Q.x, Q.y)
    }
end

------------------------
-- Settings
------------------------
count = 2
trailLength = 15
precision = 15
origin = Vector(32,32)
randomMode = false
slowMode, counter = false, 5
localSpeedScale = 1
canvasX, canvasY = 64,64
backgroundSpeed = 0.5

function vecScaleN(a, n)
	return Vector(a.x * n, a.y * n)
end

function vecScale(a, b)
	return Vector(a.x * b.x, a.y * b.y)
end

function addVecs(a,b)
	return Vector(a.x + b.x, a.y + b.y)
end

function subVecs(a,b)
	return Vector(a.x - b.x, a.y - b.y)
end

function drawPixel(x,y)
	screen.drawLine(x-1, y-1, x, y)
end

function drawPixels(movement)
	for i = 1, #movement do
		dir = movement[i]
		drawPixel(dir.x+32,dir.y+32)
	end
end

function linePlaneIntersection(W, _, a0, a1)
    A = a1.x
    B = a1.y
    C = a1.z or 0
    D = 0 or 0
    t = -(A * W.x + B * W.y + C) / (A * _.x + B * _.y + C)
    res = addVecs(W, vecScaleN(_, t))
    return res
end

function dotProd(a, b)
    return a.x * b.x + a.y * b.y
end

function projectVec(S, T)
    return linePlaneIntersection(S, T.rot, T.pos, T.rot)
end

function reflect(vector, normal)
    projPlane = Plane(normal)
    tang = projectVec(vector, projPlane)
    ort = projectVectorOnLine(vector, normal)
    return subVecs(tang, ort)
end

function normalize(S)
    return divVecs(S, vecLength(S))
end

function projectVectorOnLine(vector, lineVector)
    dir = normalize(lineVector)
    return vecScaleN(dir, dotProd(vector, lineVector) / vecLength(lineVector))
end

function vecLength(S)
    return (S.x * S.x + S.y * S.y) ^ .5
end

function divVecs(A, R)
    return Vector(A.x / R, A.y / R)
end

function vecEquals(a,b)
	return a.x == b.x and a.y == b.y
end

function cloneTable(index)
	return {table.unpack(index)}
end

function round(x)
	return x % 1 > 0.5 and math.ceil(x) or math.floor(x)
end

function dist(a,b)
	return vecLength(subVecs(a,b))
end

function reverseVec(a)
	return Vector(-a.x,-a.y)
end

function roundVector(vec)
	return Vector(round(vec.x),round(vec.y))
end
function threshold(x,min,max)
	return x <= max and x >= min
end

function randomUnitVec(step)
	return vecScaleN(normalize(Vector(m.random(-step,step)/step,m.random(-step,step)/step)),localSpeedScale)
end

function rotateUnitVec(rotation)
	unitVec = Vector(1,1) --starting point of rotation, can be changed if needed
	rotationTransform = Vector(unitVec.x * cos(rotation) - unitVec.y * sin(rotation), unitVec.x * sin(rotation) + unitVec.y * cos(rotation))
	return rotationTransform
end

upTime = 0

function createMovementVec(step)
upTime = upTime + 1

	if randomMode then
		result = randomUnitVec(step)
	else
		result = rotateUnitVec(pi2*(count/upTime))
	end

	return result
end

function resetCanvas()
	upTime = 0
	pixels = {Vector(origin.x,origin.y)}
	pos = {}
	move = {}
	totalPixels = {}
end


function deltaVector(vec,id)
    del[id] = del[id] or nilVec()
    out = subVecs(vec,del[id])
    del[id] = vec
    return out
end

function onCollision(pos)
	left = pos.x <= 0
	right = pos.x >= canvasX
	top = pos.y <= 0
	base = pos.y >= canvasY
	ul = left and top
	ur = right and top
	bl = left and base
	br = right and base
		
	isCollision = left or right or top or base or ul or ur or bl or br
	
	if left then
		wallNorm = Vector(1,0)
	elseif right then
		wallNorm = Vector(-1,0)
	elseif top then
		wallNorm = Vector(0,-1)
	elseif base then
		wallNorm = Vector(0,1)
	elseif ul then
		wallNorm = normalize(Vector(1,-1))
	elseif ur then
		wallNorm = normalize(Vector(-1,-1))
	elseif bl then
		wallNorm = normalize(Vector(1,1))
	elseif br then 
		wallNorm = normalize(Vector(-1,1))
	else
		wallNorm = nilVec()
	end
	return isCollision,wallNorm
end

tick = 0

function doMovements(count)
tick = tick + 1
	if #move ~= count then
		for i = 1, count - #move do
			movementDir = createMovementVec(precision)
			table.insert(move,#move + 1, movementDir)
		end	
	pos = cloneTable(move)
	end	
	
	for i = 1, #pos do
		wallCollision, wallNormal = onCollision(addVecs(pos[i],origin))
		
		if wallCollision then
			move[i] = reflect(move[i],wallNormal)
		end		 
		pos[i] = addVecs(pos[i],move[i])
	end
	return pos
end

function doTrails(pos,r,g,b)
	for j = 1, #pos - 1 do
		current = addVecs(pos[j],origin)
		totalPixels[j] = roundVector(current) -- Round to prevent sub-pixel rendering artifacts
		delta = deltaVector(current,j)
		for k = 2,trailLength + 1 do
			trail = subVecs(current,vecScaleN(delta,k))
			sC(r/k,g/k,b/k)
			drawPixel(trail.x,trail.y)
		end
	end	
end

-- Fill background pixels where no particle exists
function loadCanvas(data,r,g,b)
	for i = 0, canvasX - 1, backgroundSpeed do
		for j = 0, canvasY - 1, backgroundSpeed do
			currentPos = Vector(i,j)
			diffusePixel(data,currentPos,r,g,b)
		end
	end
end

function diffusePixel(data,pos,r,g,b)
	
end

function runAnimation(r,g,b)
	sC(r,g,b)
	--loadCanvas(totalPixels,r,g,b)
	drawPixels(pixels)
	doTrails(pixels,r,g,b)
end

function onTick()
	start = gB(1)	
	if start then
		pixels = doMovements(count)
	else
		resetCanvas()
	end
end

function onDraw()
runAnimation(0,255,25)
end