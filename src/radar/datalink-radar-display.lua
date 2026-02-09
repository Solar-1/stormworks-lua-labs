-- Datalink Radar Display
--
-- Map overlay that renders radar-linked enemy positions
-- with age-based expiration on a Stormworks screen.

gN = input.getNumber
sN = output.setNumber
gB = input.getBool
sB = output.setBool
pgN = property.getNumber
pgB = property.getBool
sin, cos, atan = math.sin, math.cos, math.atan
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

targets = {}

Vector = function(x, y)
    return {x = x, y = y}
end

function subVecs(A, B)
    return Vector(A.x - B.x, A.y - B.y)
end


function vecLength(S)
    return (S.x * S.x + S.y * S.y) ^ .5
end

function round(x, y)
    return math.floor((x + y/2) / y) * y
end

function isTouching(x, y, rectX, rectY, rectW, rectH)
    return x > rectX and y > rectY and x < rectX + rectW and y < rectY + rectH
end

function drawPixel(x, y)
    line(x, y, x + 1, y)
end

function findEnemies(e)
    for i = 1,13 do
		tx,ty = e[i].x,e[i].y
		if not (tx == 0 and ty == 0) then
    		table.insert(targets,{x=tx,y=ty,age=0})
		end
    end
end

timer = 180

function onTick()
    cx,cy = gN(1),gN(2)
    gpsX,gpsY = gN(3),gN(4)
    zoom = gN(5)
    radar = gN(6) == 1
    -- Datalink target positions (up to 13 targets)
    enemies = {
        Vector(gN(7),gN(8)),
        Vector(gN(9), gN(10)),
        Vector(gN(11), gN(12)),
        Vector(gN(13), gN(14)),
        Vector(gN(15), gN(16)),
        Vector(gN(17), gN(18)),
        Vector(gN(19), gN(20)),
        Vector(gN(21), gN(22)),
        Vector(gN(23), gN(24)),
        Vector(gN(25), gN(26)),
        Vector(gN(27), gN(28)),
        Vector(gN(29), gN(30)),
        Vector(gN(31), gN(32))
    }
    if radar then
        findEnemies(enemies)
        for i,k in pairs(targets) do
            k.age=k.age+1
             if k.age>timer then
                table.remove(targets,i)
            end
        end
    end
end

function onDraw()
    w = s.getWidth()
    h = s.getHeight()

    if radar then
        sc(255,0,0)
        for k,v in pairs(targets) do
			tpx, tpy = mapToScreen(cx, cy, zoom, w, h, v.x, v.y)
			if not isTouching(tx,ty,5, 9, w-10, 5) and not isTouching(tx,ty,0, 9, 5, h - 9) and not isTouching(tx,ty,5, 59, w-10, 5) and not isTouching(tx,ty,91, 9, 5, h - 9) then
          	    drawPixel(tpx,tpy)
			end
        end 
    end
    sc(0, 0, 0, 50)
    drf(5, 9, w-10, 5)
    drf(0, 9, 5, h - 9)
    drf(5, 59, w-10, 5)
    drf(91, 9, 5, h - 9)


end