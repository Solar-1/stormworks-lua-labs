---@diagnostic disable: undefined-field
-- Mandelbrot Set Visualizer
--
-- Progressive Mandelbrot set renderer with HSB color mapping
-- for Stormworks monitor output.

gN = input.getNumber
sN = output.setNumber
gB = input.getBool
sB = output.setBool
pgN = property.getNumber
pgB = property.getBool
sin, cos, atan, abs, sqrt = math.sin, math.cos, math.atan, math.abs, math.sqrt
pi = math.pi
pi2 = pi * 2
s = screen

sc = s.setColor
drf = s.drawRectF
text = s.drawText
line = s.drawLine
dc = s.drawCircle
dcf = s.drawCircleF
dtf = s.drawTriangleF

pixelsPerFrame = pgN("Render Speed (Pixels/Tick)")
hueAdjustment = pgN("Hue")
maxHue = pgN("Range") * 360
saturationAdjustment = pgN("Saturation")
brightnessAdjustment = pgN("Brightness")

w,h = 288,160

function complexNum(real,imag)
	return {r = real, i = imag}
end

function drawPixel(x,y)
	 drf(math.floor(x+0.5),math.floor(y+0.5),1,1)
end

function complexAbs(z)
    return sqrt(z.r * z.r + z.i * z.i)
end

function inMandelbrotSet(c,iterations)
	z = complexNum(0,0)
	for i = 1, iterations do
		zRealTemp = z.r
		z.r = z.r ^ 2 - z.i ^ 2 + c.r
		z.i = 2 * zRealTemp * z.i + c.i
		
		if complexAbs(z) > 2 then
			return false,i
		end
	end
	return true,iterations
end

function pixelToComplexNum(x,y,zoom)
	dx = (x / w - 0.5) * (4 / zoom)
	dy = (y / h - 0.5) * (4 / zoom)
	return complexNum(xCenter + dx, yCenter - dy)
end

function generateColor(iterations)
	--hue based on iterations
	hue = ((iterations / iterationCount) * maxHue + hueAdjustment) % maxHue
	
	--HSB to RGB
	chroma = (1 - abs(2 * brightnessAdjustment - 1)) * saturationAdjustment
	hueSegment = hue / 60
	c = chroma * (1 - abs(hueSegment % 2 - 1))
	
	r,g,b = 0,0,0
	if hueSegment < 1 then
		r,g,b = chroma, c, 0
	elseif hueSegment < 2 then
		r,g,b = c, chroma, 0
	elseif hueSegment < 3 then
		r,g,b = 0, chroma, c
	elseif hueSegment < 4 then
		r,g,b = 0, c, chroma
	elseif hueSegment < 5 then
		r,g,b = c, 0, chroma
	else
		r,g,b = chroma, 0, c
	end
	
	m = brightnessAdjustment - chroma / 2
	r,g,b = r + m, g + m, b + m
	
	r,g,b = math.floor(r * 255), math.floor(g * 255), math.floor(b * 255)
	
	return r,g,b
end

function generateMandelbrotSet(maxIterations,zoom)
	if renderInProgress then	
		for i = 1, pixelsPerFrame do
			if renderY < h then
				c = pixelToComplexNum(renderX,renderY,zoom)
				setContains, escapePoint = inMandelbrotSet(c,maxIterations)
				cr,cg,cb = generateColor(escapePoint)
				
				--store points in render buffer
				renderBuffer[renderY][renderX] = {r = cr, g = cg, b = cb}

				
				renderX = renderX + 1
				
				if renderX >= w then
					renderX = 0
					renderY = renderY + 1
				end
			else
				renderInProgress = false
				break
			end
		end
	end
	
	--redraw render buffer
	 for row = 0, h - 1 do
        for column = 0, w - 1 do
            local pixel = renderBuffer[row][column]
            if pixel then
                sc(pixel.r, pixel.g, pixel.b)
                drawPixel(column, row)
            end
        end
    end
end

renderInProgress = false
initialRender = true
function onTick()
	inputZoom = gN(1)
	zoom = inputZoom + math.max(math.exp(inputZoom-7),0)
	iterationCount = gN(2)
	xCenter,yCenter = gN(3),gN(4)
	--progressive rendering to improve performance
	if not renderInProgress then
		renderX,renderY = 0,0
		if initialRender then
			renderBuffer = {}
			for y = 0, h - 1 do
				renderBuffer[y] = {}
			end
		initialRender = false
		end
	end
	renderInProgress = gB(1)
end

function onDraw()
	if renderInProgress then
		generateMandelbrotSet(iterationCount,zoom)
	end
end