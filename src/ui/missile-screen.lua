---@diagnostic disable: lowercase-global
-- Missile Drone Control Screen
--
-- Map-based control interface for guided missile drones.
-- Supports waypoint placement, radar overlay, and drone tracking.
gN = input.getNumber
sN = output.setNumber
gB = input.getBool
sB = output.setBool
pgN = property.getNumber
pgB = property.getBool
sin, cos, atan, abs = math.sin, math.cos, math.atan, math.abs
pi = math.pi
pi2 = pi * 2
s = screen

mapToScreen = map.mapToScreen
screenToMap = map.screenToMap

sc = s.setColor
drf = s.drawRectF
text = s.drawText
line = s.drawLine
dc = s.drawCircle
dcf = s.drawCircleF
dtf = s.drawTriangleF

Vector = function(x, y)
    return {x = x, y = y}
end

nilVec = Vector(0, 0)

function isTouching(x, y, rectX, rectY, rectW, rectH)
    return x > rectX and y > rectY and x < rectX + rectW and y < rectY + rectH
end

out = false
canPress = false
function toggle(press)
    if press then
        if canPress then
            out = not out
            canPress = false
        end
    else
        canPress = true
    end
    return out
end

function button(x, y, w, h, pressed, txt, shift)
    shift = shift or false
    txt = txt or ""
    if pressed then
        sc(20, 20, 20)
    else
        sc(50, 50, 55)
    end
    drf(x, y, w, h)
    sc(100, 100, 100)
    text(shift and x + 2 or x + 1, y + 1, txt)
end

function drawPixel(x, y)
    line(x, y, x + 1, y)
end

function drawPointer(x, y, s, r, a)
    a = (a or 30) * pi / 360
    x = x + s / 2 * sin(r)
    y = y - s / 2 * cos(r)
    dtf(x, y, x - s * sin(r + a), y + s * cos(r + a), x - s * sin(r - a), y + s * cos(r - a))
end

function drawWaypoints(origin, points)
    for i = 1, #points do
        if waypointsXYZ[i].x ~= 0 and waypointsXYZ[i].y ~= 0 then
            base = i > 1 and points[i - 1] or origin
            sc(75, 150, 255)
            line(base.x, base.y, points[i].x, points[i].y)
            sc(50, 50, 80)
            drf(points[i].x, points[i].y, 3, 3)
        end
    end
    for i = 1, #points do
        if waypointsXYZ[i].x ~= 0 and waypointsXYZ[i].y ~= 0 then
            base = i > 1 and points[i - 1] or origin
            sc(50, 50, 80)
            drf(points[i].x, points[i].y, 3, 3)
        end
    end
end

targets = {}
function findEnemies(dist, a)
    for i = 1, 7 do
        targetFound = dist[i] > 10
        if targetFound then
            reference = (-HDG + a[i]) * pi2
            tx, ty = dist[i] * sin(reference), dist[i] * cos(reference)
            table.insert(targets,{x=tx,y=ty,age=0,})
        end
    end
end

function drawDrone(base, dHDG, pos)
    sc(170,200,255)
    line(base.x, base.y, pos.x, pos.y)
    sc(0, 170, 255)
    drawPointer(pos.x, pos.y, 8, -dHDG * pi2)
end

function round(x, y)
    return math.floor((x + y/2) / y) * y
end

function smoothSignal(prev,self,n)
    return (1 - n) * self + n * prev
end

function drawRadar(a, HDG)
    if rng > 0 then
        sc(200, 235, 255, 200)
        c, c2 = mapToScreen(gpsX, gpsY, zoom, w, h, gpsX + rng, gpsY + rng)
        r, r2 = c - w / 2, c2 - h / 2
        dc(gpsCoords.x, gpsCoords.y, r)
        reference = (-HDG + a % 1) * pi2
        rx, ry = sin(reference) * rng, cos(reference) * rng
        lx, ly = mapToScreen(cx, cy, zoom, w, h, gpsX + rx, gpsY + ry)
        line(gpsCoords.x, gpsCoords.y, lx, ly)
        text(gpsCoords.x - 20, gpsCoords.y + r2 - 5, "RADAR RNG")
    end
end

waypoint1, waypoint2, waypoint3 = nilVec, nilVec, nilVec
moveX, moveY = 0, 0
distances = {}
angles = {}

rng = pgN("Radar Range")
nSignal = pgN("Noise Constant")

timer = 60 * 3
lastpx,lastpy = 0,0

function onTick()
    press = gB(1)
    x, y = gN(3), gN(4)
    pg = gN(5)

    distances = {gN(6), gN(7), gN(8), gN(9), gN(10), gN(11), gN(12)}
    angles = {gN(13), gN(14), gN(15), gN(16), gN(17), gN(17), gN(19)}
    
    zoom = gN(20)

    gpsX, gpsY = gN(21), gN(22)

    HDG = gN(23)
    radarAngle = gN(24)

    droneX, droneY, droneZ = gN(25), gN(26), gN(27)
    droneHDG = gN(28)

    firstPg = pg == 1

    up = (press and isTouching(x, y, 0, 9, w, 5) and firstPg) and 1 or 0
    left = (press and isTouching(x, y, 0, 9, 5, h - 9) and firstPg) and -1 or 0
    down = (press and isTouching(x, y, 0, 59, w, 5) and firstPg) and -1 or 0
    right = (press and isTouching(x, y, 91, 9, 5, h - 9) and firstPg) and 1 or 0

    zoomIn = press and isTouching(x, y, 5, 43, 7, 7) and firstPg
    zoomOut = press and isTouching(x, y, 5, 51, 7, 7) and firstPg
    radar = toggle(press and isTouching(x, y, 83, 43, 7, 7) and firstPg)
    clear = press and isTouching(x, y, 83, 51, 7, 7) and firstPg

    moveX = moveX + (left + right)
    moveY = moveY + (up + down)

    cx, cy = gpsX + (moveX * zoom * 5), gpsY + (moveY * zoom * 5)

    waypointSet =
        press and isTouching(x, y, 5, 14, 86, 45) and not (zoomIn or zoomOut or clear or (press and isTouching(x, y, 83, 43, 7, 7))) and firstPg

    if waypointSet and not set1 then
        waypoint1 = Vector(screenToMap(cx, cy, zoom, w, h, x, y))
        currentX, currentY = x, y
        set1 = true
    end

    if waypointSet and not set2 and x ~= currentX and y ~= currentY then
        waypoint2 = Vector(screenToMap(cx, cy, zoom, w, h, x, y))
        currentX, currentY = x, y
        set2 = true
    end

    if waypointSet and not set3 and x ~= currentX and y ~= currentY then
        waypoint3 = Vector(screenToMap(cx, cy, zoom, w, h, x, y))
        currentX, currentY = x, y
        set3 = true
    end

    waypointsXYZ = {waypoint1, waypoint2, waypoint3}
    waypoints = {
        Vector(mapToScreen(cx, cy, zoom, w, h, waypoint1.x, waypoint1.y)),
        Vector(mapToScreen(cx, cy, zoom, w, h, waypoint2.x, waypoint2.y)),
        Vector(mapToScreen(cx, cy, zoom, w, h, waypoint3.x, waypoint3.y))
    }

    if clear then
        set1, set2, set3 = false, false, false
        waypoint1, waypoint2, waypoint3 = nilVec, nilVec, nilVec
    end
    
    if radar then
        findEnemies(distances, angles)
        for i,k in pairs(targets) do
            k.age=k.age+1
             if k.age>timer then
                table.remove(targets,i)
            end
        end
    end

    sN(1, waypoint1.x)
    sN(2, waypoint1.y)
    sN(3, waypoint2.x)
    sN(4, waypoint2.y)
    sN(5, waypoint3.x)
    sN(6, waypoint3.y)
    sN(7,cx)
    sN(8,cy)
    sB(1, zoomIn)
    sB(2, zoomOut)
    sB(3, radar)
    sB(4,clear)
end

function onDraw() -- Draw order: map, enemies, drone, waypoints, buttons, overlay
    w = s.getWidth()
    h = s.getHeight()

    gpsCoords = Vector(mapToScreen(cx, cy, zoom, w, h, gpsX, gpsY))
    droneCoords = Vector(mapToScreen(cx, cy, zoom, w, h, droneX, droneY))

    s.drawMap(cx, cy, zoom)
    s.setMapColorGrass(35, 73, 104, 120)
    s.setMapColorLand(35, 73, 104, 120)
    s.setMapColorOcean(32, 44, 65, 110)
    s.setMapColorSand(35, 73, 104, 120)
    s.setMapColorShallows(32, 44, 65, 120)
    s.setMapColorSnow(255, 255, 255)

    drawWaypoints(gpsCoords, waypoints)
    drawDrone(gpsCoords, droneHDG, droneCoords)

    if radar then
        drawRadar(radarAngle, HDG)
        sc(255,0,0)
        for k,v in pairs(targets) do
            tpx, tpy = mapToScreen(cx, cy, zoom, w, h, round(gpsX + v.x,5), round(gpsY + v.y,5))
            drawPixel(tpx,tpy)
            lastpx,lastpy = tpx,tpy
        end 
    end

    sc(0, 0, 0, 50)

    drf(5, 9, w-10, 5)
    drf(0, 9, 5, h - 9)
    drf(5, 59, w-10, 5)
    drf(91, 9, 5, h - 9)

    button(6, 51, 7, 7, zoomOut, "-", true)
    button(83, 51, 7, 7, clear, "C")
    button(6, 43, 7, 7, zoomIn, "+", true)
    button(83, 43, 7, 7, radar, "R")
end
