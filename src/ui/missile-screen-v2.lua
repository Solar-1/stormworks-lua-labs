-- Missile Control Panel V2
--
-- Compact control panel for missile waypoint altitude
-- adjustment and target status display.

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
dr = s.drawRect
drf = s.drawRectF
text = s.drawText
line = s.drawLine
dc = s.drawCircle
dcf = s.drawCircleF
dtf = s.drawTriangleF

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

function isTouching(x, y, rectX, rectY, rectW, rectH)
    return x > rectX and y > rectY and x < rectX + rectW and y < rectY + rectH and press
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

function box(x, y, label, value, offset)
    offset = offset or 0
    -- Draw the text label
    sc(255, 255, 255)
    text(x + 4 + offset, y + 12, label)

    up = isTouching(tx, ty, x + 4, y + 19, 7, 7)
    down = isTouching(tx, ty, x + 35, y + 19, 7, 7)
    -- Draw the plus and minus buttons
    button(x + 4, y + 19, 7, 7, up, "+", true)
    button(x + 35, y + 19, 7, 7, down, "-", true)

    -- Draw the number box
    sc(0, 0, 0)
    drf(x + 11, y + 19, 24, 7)
    sc(255, 255, 255)
    s.drawTextBox(x + 11 + offset / 4, y + 20, 24, 7, string.format("%d", value), 0)
    return up, down
end

function onTick()
    press = gB(1)
    tx, ty = gN(3), gN(4)
    x, y, z = gN(5), gN(6), gN(7)
    HDG = gN(8)
    rng = gN(9)
    h1 = gN(10)
    h2 = gN(11)
    h3 = gN(12)
    missileCount = gN(13)
	sB(1,add1)
	sB(2,sub1)
	sB(3,add2)
	sB(4,sub2)
	sB(5,add3)
	sB(6,sub3)
	sB(7,addM)
	sB(8,subM)
    sB(9, diveBomb)
end

function onDraw()
    w = 96
    h = 64
    sc(0, 5, 10)
    drf(0, 0, w, h)
    sc(200, 200, 200)
    drf(0, -1, w, 9)
    abx, aby = 48, 0
    sc(74, 74, 80)
    dr(abx, aby + 10, 46, 52)
    add1, sub1 = box(abx, aby, "WP 1 ALT", h1)
    add2, sub2 = box(abx, aby + 17, "WP 2 ALT", h2)
    add3, sub3 = box(abx, aby + 34, "WP 2 ALT", h3)
    sc(74, 74, 80)
    dr(abx - 47, aby + 10, 47, 52)
    line(1, 33, 48, 33)
    sc(255, 255, 255)
    text(4, 12, "X:")
    s.drawTextBox(13, 12, 30, 7, string.format("%.0f", x), 0)
    text(4, 19, "Y:")
    s.drawTextBox(13, 19, 30, 7, string.format("%.0f", y - 1), 0)
    text(4, 26, "RNG:")
    s.drawTextBox(20, 26, 30, 7, string.format("%.0f", rng) .. "KM", 0)
    addM, subM = box(2, 34, "MIS/TGT", missileCount, 3)
    sc(74, 74, 80)
    line(1, 43, 48, 43)
    sc(255, 255, 255)
    o = 5
    text(4 + o, 36, "DIVE:")
    sc(10, 10, 10)
    diveBomb = toggle(isTouching(tx, ty, 29+o,35,7,6))
    if diveBomb then
        sc(0, 255, 50)
    else
        sc(125, 5, 0)
    end
    drf(29 + o, 35, 7, 7)
	sc(0,0,0)
    dr(29 + o,35,7,6)
end
