-- KoHs Death Effects for Bedrock (Luau, KoHs API 2): the Java mod's Ragdoll. Whoever dies leaves a loose body that flies as
-- they were hit, with their skin and the armour they had on. The client makes the bodies (`death_effect`, `ragdoll_option`):
-- this script passes it the player's choices and draws the page, with a real one falling (`fall.avi`, cut from a fight), and a
-- button that drops one in the world to see it there (`ragdoll_try`).

-- The page's words in the player's language (`language()`: "en" or "es").
local SPANISH = language() == "es"
local function tr(en, es)
	return if SPANISH then es else en
end

local OPTIONS = { "impulse", "lifetime", "fade", "fade_seconds", "armor", "pushable" }
local ABOUT = tr(
	"Whoever dies falls loose, thrown by what killed them: a hit, a crystal, an anchor or the fall. They keep their skin and the armour they had on. Only you see it.",
	"Quien muere cae suelto, lanzado por lo que lo mató: un golpe, un cristal, un nexo o la caída. Conserva su skin y la armadura que llevaba. Solo lo ves tú."
)

function on_load()
	this.dropped = nil
	this.about = nil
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
-- What the page shows.

-- A text in lines no wider than `w`, worked out again only when that changes.
local function lines_of(text, w)
	local kept = this.about
	if kept and kept.w == w then
		return kept.lines
	end
	local lines, line = {}, ""
	for word in string.gmatch(text, "%S+") do
		local longer = if line == "" then word else line .. " " .. word
		if line ~= "" and text_width(longer, "small") > w then
			table.insert(lines, line)
			line = word
		else
			line = longer
		end
	end
	table.insert(lines, line)
	this.about = { w = w, lines = lines }
	return lines
end

-- The body falling, and under it what the mod does: how wide it all is.
local function about(ui, w, h)
	local wide = math.floor(math.min(w * 0.58, (h - 118) * 16 / 9))
	local tall = math.floor(wide * 9 / 16)
	if not ui:image(0, 0, wide, tall, "fall.avi") then
		-- (A client from before 0.5 plays no films.)
		ui:rect(0, 0, wide, tall, "#14101C")
		ui:small(wide / 2, tall / 2 - 8, tr("Update KoHs Bedrock to see one fall", "Actualiza KoHs Bedrock para ver caer uno"), "muted", "center", wide - 24)
	end
	ui:title(0, tall + 8, "Ragdoll", "text", "left", wide * 0.5)
	ui:small(wide, tall + 22, "EXPERIMENTAL", "#FF5A6E", "right", wide * 0.4)
	for i, line in lines_of(ABOUT, wide) do
		local y = tall + 48 + (i - 1) * 22
		if y + 18 <= h then
			ui:small(0, y, line, "silver", "left", wide)
		end
	end
	return wide
end

-- The options down `cols` columns that share them, each no taller than `room`; nil when they do not fit.
local function flow(ui, items, x, top, w, room, cols)
	local gap = 14
	local cw = (w - gap * (cols - 1)) / cols
	local placed = {}
	local function tall(item)
		return if item[1] == "slider" then ui.slider_height else ui.toggle_height
	end
	local share = 0
	for _, item in items do
		share += (tall(item) + 4) / cols
	end
	local col, y = 0, 0
	for _, item in items do
		local ih = tall(item)
		if y > 0 and (y + ih > room or (y + ih * 0.5 > share and col < cols - 1)) then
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
	local px = about(ui, w, h) + 24
	local pw = w - px - 8
	ui:title(px, 0, tr("How they fall", "Cómo caen"), "text", "left", pw)
	local items = { { "slider", "impulse" }, { "slider", "lifetime" }, { "toggle", "fade" } }
	if ui:value("fade") == true then
		table.insert(items, { "slider", "fade_seconds" })
	end
	table.insert(items, { "toggle", "armor" })
	table.insert(items, { "toggle", "pushable" })
	local top = 48
	local placed = nil
	-- A button drops a body in the world (a client from before 0.4 has no such thing); where the options need its room, they
	-- have it.
	local drops = false
	for _, foot in if ragdoll_try ~= nil then { 78, 34 } else { 34 } do
		-- Columns no narrower than 170, so no name has to wrap.
		for columns = 1, math.max(1, math.floor((pw + 14) / (170 + 14))) do
			placed = flow(ui, items, px, top, pw, h - top - foot, columns)
			if placed then
				break
			end
		end
		if placed then
			drops = foot == 78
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
	if drops and ui:button(px, h - 70, pw, 34, tr("Drop a body in front of me", "Soltar un cuerpo delante de mí")) then
		this.dropped = { now, ragdoll_try() }
	end
	local said = this.dropped
	if said and now - said[1] < 6 then
		ui:small(px, h - 24, if said[2] then tr("Close the menu: it falls in front of you", "Cierra el menú: cae delante de ti") else tr("Enter a world to see one fall", "Entra en un mundo para ver caer uno"), "violet", "left", pw)
	else
		ui:small(px, h - 24, deaths_status(), "dim", "left", pw)
	end
end
