-- KoHs Death Effects for Bedrock (Luau, KoHs API 2): the Java mod's Ragdoll. Whoever dies leaves a loose body that flies as
-- they were hit, with their skin and their armour. The client makes the bodies (`death_effect`, `ragdoll_option`): this
-- script passes it the player's choices and draws the page, where a body falls with them.

-- The page's words in the player's language (`language()`: "en" or "es").
local SPANISH = language() == "es"
local function tr(en, es)
	return if SPANISH then es else en
end

local OPTIONS = { "impulse", "lifetime", "fade", "fade_seconds", "armor", "pushable" }

function on_load()
	this.fall = nil
end

-- Every tick: the ragdoll and its options, as the player set them. The client leaves the game's own death three seconds after
-- this stops saying it (the mod switched off, or taken away).
function on_tick()
	death_effect("ragdoll")
	for _, key in OPTIONS do
		local value = option(key)
		if value ~= nil then
			ragdoll_option(key, value)
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- The body on the page: ten points held together, in the game's own model pixels (32 tall), y down, the ground at 0.

local HEAD, SHOULDER_L, SHOULDER_R, HIP_L, HIP_R, HAND_L, HAND_R, FOOT_L, FOOT_R = 1, 2, 3, 4, 5, 6, 7, 8, 9
local STANDING = { { 0, -31 }, { -6, -23 }, { 6, -23 }, { -3, -12 }, { 3, -12 }, { -7, -12 }, { 7, -12 }, { -3, -1 }, { 3, -1 } }
-- Which points hold each other, and which only keep apart.
local HOLD = {
	{ SHOULDER_L, SHOULDER_R }, { HIP_L, HIP_R }, { SHOULDER_L, HIP_L }, { SHOULDER_R, HIP_R }, { SHOULDER_L, HIP_R }, { SHOULDER_R, HIP_L },
	{ HEAD, SHOULDER_L }, { HEAD, SHOULDER_R }, { SHOULDER_L, HAND_L }, { SHOULDER_R, HAND_R }, { HIP_L, FOOT_L }, { HIP_R, FOOT_R },
}
local APART = { { HEAD, HIP_L, 16 }, { HEAD, HIP_R, 16 }, { FOOT_L, FOOT_R, 4 }, { HAND_L, HIP_L, 5 }, { HAND_R, HIP_R, 5 }, { FOOT_L, SHOULDER_L, 12 }, { FOOT_R, SHOULDER_R, 12 } }
for _, h in HOLD do
	local a, b = STANDING[h[1]], STANDING[h[2]]
	h[3] = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
end
local STEP = 1 / 60
local GRAVITY = 260

local function stand(x, now, side)
	local points = {}
	for i, p in STANDING do
		points[i] = { x + p[1], p[2], x + p[1], p[2] }
	end
	return { points = points, began = now, last = now, side = side, blown = nil, x = x }
end

-- A blast at (x, y): each point flies from it, the nearest the most, and up.
local function blow(body, x, y, strength, now)
	body.blown = body.blown or now
	body.flash = { x, y, now }
	for i, p in body.points do
		local dx, dy = p[1] - x, p[2] - y - 6
		local far = math.max(math.sqrt(dx * dx + dy * dy), 6)
		local push = strength * 118 * math.clamp(1.35 - far / 90, 0.15, 1.2)
		p[3] = p[1] - (dx / far * push * (0.9 + 0.2 * math.sin(i * 2.7))) * STEP
		p[4] = p[2] - (dy / far * push * 0.7 - 62 * strength) * STEP
	end
end

local function solve(p, q, length, only_apart)
	local dx, dy = q[1] - p[1], q[2] - p[2]
	local far = math.sqrt(dx * dx + dy * dy)
	if far < 0.001 or (only_apart and far >= length) then
		return
	end
	local move = (far - length) / far * 0.5
	p[1] += dx * move
	p[2] += dy * move
	q[1] -= dx * move
	q[2] -= dy * move
end

local function step(body, half)
	local points = body.points
	for _, p in points do
		local vx, vy = (p[1] - p[3]) * 0.995, (p[2] - p[4]) * 0.995
		if p[2] >= -2 then
			vx *= 0.8
		end
		p[3], p[4] = p[1], p[2]
		p[1] += vx
		p[2] += vy + GRAVITY * STEP * STEP
	end
	for _ = 1, 8 do
		for _, h in HOLD do
			solve(points[h[1]], points[h[2]], h[3], false)
		end
		for _, a in APART do
			solve(points[a[1]], points[a[2]], a[3], true)
		end
		for i, p in points do
			local over = if i == HEAD then -4 else -2
			p[2] = math.min(p[2], over)
			p[1] = math.clamp(p[1], -half, half)
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- What the page shows.

-- A piece of a limb that goes from (ax, ay) to (bx, by), in model pixels: from `from` to `to` along it, `wide` across.
local function piece(ui, put, ax, ay, bx, by, from, to, wide, color, side)
	local dx, dy = bx - ax, by - ay
	local far = math.max(math.sqrt(dx * dx + dy * dy), 0.001)
	dx /= far
	dy /= far
	local l, r = (side or 0) - wide / 2, (side or 0) + wide / 2
	local corners = {}
	for _, c in { { from, l }, { from, r }, { to, r }, { to, l } } do
		local x, y = put(ax + dx * c[1] - dy * c[2], ay + dy * c[1] + dx * c[2])
		table.insert(corners, x)
		table.insert(corners, y)
	end
	ui:poly(corners, color)
end

local function draw_body(ui, body, put, armoured)
	local p = body.points
	local function middle(a, b)
		return (p[a][1] + p[b][1]) / 2, (p[a][2] + p[b][2]) / 2
	end
	local nx, ny = middle(SHOULDER_L, SHOULDER_R)
	local hx, hy = middle(HIP_L, HIP_R)
	local function limb(a, b, long, sleeve, skin, plate, plate_long, boot)
		piece(ui, put, p[a][1], p[a][2], p[b][1], p[b][2], -1, long, 4, sleeve)
		if skin then
			piece(ui, put, p[a][1], p[a][2], p[b][1], p[b][2], long - 3, long, 4, skin)
		end
		if armoured then
			piece(ui, put, p[a][1], p[a][2], p[b][1], p[b][2], -1.4, plate_long, 5, plate)
			if boot then
				piece(ui, put, p[a][1], p[a][2], p[b][1], p[b][2], long - 4.5, long + 0.4, 5, boot)
			end
		end
	end
	limb(SHOULDER_L, HAND_L, 11, "#2A1B45", "#D9B493", "#4A4250", 5, nil)
	limb(HIP_L, FOOT_L, 12, "#17121F", nil, "#3F3846", 7, "#4A4250")
	limb(HIP_R, FOOT_R, 12, "#1D1728", nil, "#48404F", 7, "#544B5B")
	-- The body, with the light of the rune on its chest.
	piece(ui, put, nx, ny, hx, hy, -1, 11.4, 8, "#34215A")
	if armoured then
		piece(ui, put, nx, ny, hx, hy, -1.5, 9.5, 9, "#544B5B")
		piece(ui, put, nx, ny, hx, hy, 0.5, 7.5, 1.2, "#7D7288")
	else
		piece(ui, put, nx, ny, hx, hy, 2.5, 6, 2.4, "#A45CFF")
	end
	limb(SHOULDER_R, HAND_R, 11, "#34215A", "#E8C6A6", "#5B5263", 5, nil)
	-- The head: the hair over the face, two violet eyes; or the helmet.
	local tx, ty = p[HEAD][1], p[HEAD][2]
	piece(ui, put, nx, ny, tx, ty, 0.6, 8.6, 8, "#E8C6A6")
	piece(ui, put, nx, ny, tx, ty, 6, 8.9, 8.4, if armoured then "#5B5263" else "#22123C")
	piece(ui, put, nx, ny, tx, ty, 3.6, 4.8, 1.4, "#8E4DFF", -2)
	piece(ui, put, nx, ny, tx, ty, 3.6, 4.8, 1.4, "#8E4DFF", 2)
	if armoured then
		piece(ui, put, nx, ny, tx, ty, 0.8, 8, 1.4, "#544B5B", -3.8)
		piece(ui, put, nx, ny, tx, ty, 0.8, 8, 1.4, "#544B5B", 3.8)
	end
end

-- A grave: an arched stone.
local function grave(ui, x, y, w, h, stone, edge)
	local arch = { x, y + h, x, y + w * 0.5 }
	for i = 1, 5 do
		local a = math.pi - (i / 6) * math.pi
		table.insert(arch, x + w * 0.5 + math.cos(a) * w * 0.5)
		table.insert(arch, y + w * 0.5 - math.sin(a) * w * 0.5)
	end
	table.insert(arch, x + w)
	table.insert(arch, y + w * 0.5)
	table.insert(arch, x + w)
	table.insert(arch, y + h)
	ui:poly(arch, stone)
	ui:line(x, y + h, x, y + w * 0.5, edge, 1.5)
	ui:line(x + w, y + w * 0.5, x + w, y + h, edge, 1.5)
end

-- The night over the graves: sky, moon, stars, mist that drifts.
local function night(ui, w, h, floor, now)
	ui:gradient(0, 0, w, floor, "#0B0614F2", "#25133DF2", true)
	ui:glow(w * 0.86, h * 0.16, 70, "#E8DFFF", 0.35)
	ui:glow(w * 0.86, h * 0.16, 14, "#F4EDFF", 0.95)
	for i = 0, 17 do
		local twinkle = 0.35 + 0.35 * math.sin(now * (1.3 + i * 0.17) + i)
		ui:rect((i * 97.3) % w, (i * 41.7) % (h * 0.4), 2, 2, "#F4EDFF" .. string.format("%02X", math.floor(twinkle * 255)))
	end
	for i, at in { 0.07, 0.24, 0.71, 0.9 } do
		local tall = floor * (0.2 + 0.05 * (i % 2))
		grave(ui, w * at - tall * 0.3, floor - tall, tall * 0.6, tall + 2, "#231F2E", "#3D3750")
	end
	for i = 0, 3 do
		ui:glow((now * (8 + i * 3) + i * w * 0.3) % (w + 200) - 100, floor - 8 - i * 12, 110, "#B8A8D8", 0.08)
	end
end

-- The body's round: it stands, the crystal beside it goes off, it lies there and goes. A click blows it from the pointer, and
-- the pointer pushes it where the player may.
local function scene(ui, w, h, now)
	local k = math.clamp(h / 120, 2.4, 6)
	local earth = math.floor(10 * k)
	local floor = h - earth
	local half = w / 2 / k - 6
	local body = this.fall
	if body == nil or body.w ~= w or body.h ~= h then
		body = stand(0, now, 1)
		body.w, body.h = w, h
		this.fall = body
	end
	local strength = (tonumber(ui:value("impulse")) or 100) / 100
	local crystal_x = body.x - body.side * 20
	if body.blown == nil and now - body.began > 1.5 then
		blow(body, crystal_x, -6, strength, now)
	end
	local mx, my = (ui.mouse_x - w / 2) / k, (ui.mouse_y - floor) / k
	local inside = ui:hover(0, 0, w, h)
	if ui:clicked(0, 0, w, h) then
		blow(body, mx, math.min(my, -1), strength, now)
		body.blown = now
	end
	-- As many steps as time has gone by, four at most: a page that waited does not run after it.
	local due = math.min(math.floor((now - body.last) / STEP), 4)
	if due > 0 then
		body.last = if due == 4 then now else body.last + due * STEP
	end
	local lies = if body.blown then now - body.blown else 0
	local sinks = ui:value("fade") == true
	local sinking = if sinks then math.clamp((lies - 5) / math.min(tonumber(ui:value("fade_seconds")) or 3, 3), 0, 1) else 0
	if body.blown and sinking == 0 then
		for _ = 1, due do
			if inside and ui:value("pushable") == true then
				for _, p in body.points do
					local dx, dy = p[1] - mx, p[2] - my
					local far = math.sqrt(dx * dx + dy * dy)
					if far < 7 and far > 0.01 then
						p[1] += dx / far * (7 - far) * 0.35
						p[2] += dy / far * (7 - far) * 0.35
					end
				end
			end
			step(body, half)
		end
	end

	night(ui, w, h, floor, now)
	local down = sinking * 11
	local function put(x, y)
		return w / 2 + x * k, floor + (y + down) * k
	end
	if body.blown == nil then
		local x, y = put(crystal_x, -9 - math.sin(now * 3) * 0.8)
		ui:glow(x, y, 26 * k / 3, "violet", 0.35)
		ui:crystal(x - 9 * k, y - 9 * k, 18 * k, false)
	end
	if not (body.blown and not sinks and lies > 5) and sinking < 1 then
		draw_body(ui, body, put, ui:value("armor") == true)
	end
	-- The ground comes over what has sunk into it.
	ui:rect(0, floor, w, earth, "#0E0A14")
	ui:rect(0, floor, w, 2, "#3A2E4C")
	if body.flash then
		local age = now - body.flash[3]
		if age < 0.35 then
			local x, y = w / 2 + body.flash[1] * k, floor + body.flash[2] * k
			ui:glow(x, y, (12 + age * 120) * k / 2, "#F2E4FF", 0.9 * (1 - age / 0.35))
			ui:glow(x, y, (20 + age * 200) * k / 2, "violet", 0.5 * (1 - age / 0.35))
		end
	end
	if body.blown and lies > (if sinks then 5.6 + math.min(tonumber(ui:value("fade_seconds")) or 3, 3) else 5.6) then
		local next_body = stand(0, now, -body.side)
		next_body.w, next_body.h = w, h
		this.fall = next_body
	end
end

-- The options down `cols` columns, each no taller than `room`; nil when they do not fit.
local function flow(ui, items, x, top, w, room, cols)
	local gap = 14
	local cw = (w - gap * (cols - 1)) / cols
	local placed = {}
	local col, y = 0, 0
	for _, item in items do
		local ih = if item[1] == "slider" then ui.slider_height else ui.toggle_height
		if y + ih > room and y > 0 then
			col += 1
			y = 0
		end
		if col >= cols or ih > room then
			return nil
		end
		table.insert(placed, { item[1], item[2], x + col * (cw + gap), top + y, cw })
		y += ih + 4
	end
	return placed
end

function on_screen(ui)
	local now = time()
	local w, h = ui.width, ui.height
	local left = math.floor(w * 0.52)
	scene(ui, left, h, now)
	ui:title(16, 8, "Ragdoll", "text", "left", left * 0.5)
	ui:small(16, 50, tr("Click: blow it from there", "Clic: hazlo volar desde ahí"), "muted", "left", left * 0.6)
	ui:small(16, h - 24, "EXPERIMENTAL", "#FF5A6E", "left", left * 0.4)

	local px = left + 18
	local pw = w - px - 8
	ui:title(px, 8, tr("How they fall", "Cómo caen"), "text", "left", pw)
	ui:small(px, 50, if pw >= 420 then tr("Whoever dies falls loose, thrown as they were hit", "Quien muere cae suelto y vuela según el golpe") else tr("Loose, as they were hit", "Sueltos, según el golpe"), "muted", "left", pw)
	local items = { { "slider", "impulse" }, { "slider", "lifetime" }, { "toggle", "fade" } }
	if ui:value("fade") == true then
		table.insert(items, { "slider", "fade_seconds" })
	end
	table.insert(items, { "toggle", "armor" })
	table.insert(items, { "toggle", "pushable" })
	local top = 84
	local room = h - top - 34
	local placed = nil
	-- Columns no narrower than 170, so no name has to wrap.
	for columns = 1, math.max(1, math.floor((pw + 14) / (170 + 14))) do
		placed = flow(ui, items, px, top, pw, room, columns)
		if placed then
			break
		end
	end
	for _, p in placed or {} do
		if p[1] == "slider" then
			ui:slider(p[3], p[4], p[5], p[2])
		else
			ui:toggle(p[3], p[4], p[5], p[2])
		end
	end
	ui:small(px, h - 24, deaths_status(), "dim", "left", pw)
end
