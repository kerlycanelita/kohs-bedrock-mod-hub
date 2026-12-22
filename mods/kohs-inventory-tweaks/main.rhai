// KoHs Inventory Tweaks, a mod of KoHs Bedrock (KoHs API 1).
//
// The inventory and every container to your taste, in the game's own screens and at once: their size
// (drawn bigger or smaller round the middle of the screen, with the pointer scaled back, so each slot
// stays where the pointer clicks), the colour of their panels and slots (the items keep their own),
// and a plaque with the name of what you opened. Its page in the K menu shows a live inventory.


// What the mod sets in the game -------------------------------------------------------------------

fn on_load() {
    this.applied = "";
    this.screen = "";
    this.opened = -10.0;
    this.put_screens();
}

fn on_tick() {
    this.put_screens();
    let now = screen();
    if now != this.screen {
        this.screen = now;
        this.opened = time();
    }
}

// Hands the game the size and the colour when they changed. Written down last: a call cut short does
// it all again on the next tick.
fn put_screens() {
    let key = `${option("scale")} ${option("tint")} ${option("custom")} ${option("strength")}`;
    if key == this.applied {
        return;
    }
    inventory_scale(option("scale"));
    if option("tint") {
        inventory_tint(option("custom") + hex2(option("strength") * 2.55));
    } else {
        inventory_tint("");
    }
    this.applied = key;
}

// A byte as two hex digits.
fn hex2(value) {
    let n = value.to_int();
    if n < 0 { n = 0; }
    if n > 255 { n = 255; }
    let digits = "0123456789ABCDEF";
    digits.sub_string(n / 16, 1) + digits.sub_string(n % 16, 1)
}

// A hex digit's value (0 for anything else).
fn digit(text) {
    let at = "0123456789ABCDEF".index_of(text.to_upper());
    if at < 0 { 0 } else { at }
}

// A grey of the game's panels (0 to 255) as the colour tints it, the way the game draws it (its own
// colour times the chosen one): "#RRGGBB". `color` "" is the game's own.
fn mix_grey(grey, color, strength) {
    if color == "" || color.len() < 7 {
        return "#" + hex2(grey) + hex2(grey) + hex2(grey);
    }
    let a = strength / 100.0;
    let out = "#";
    for i in 0..3 {
        let c = (digit(color.sub_string(1 + i * 2, 1)) * 16 + digit(color.sub_string(2 + i * 2, 1))).to_float() / 255.0;
        out += hex2(grey * (1.0 + (c - 1.0) * a));
    }
    out
}


// The plaque over an open container ---------------------------------------------------------------

fn on_draw(hud) {
    if !option("label") || this.screen == "" {
        return;
    }
    let t = time() - this.opened;
    let rise = if t < 0.25 { t / 0.25 } else { 1.0 };
    let name = this.screen.to_upper();
    let w = 40.0 + name.len().to_float() * 11.0;
    let x = hud.width / 2.0 - w / 2.0;
    let y = 10.0 + (1.0 - rise) * -18.0;
    let edge = if option("tint") { option("custom") } else { "#B45CFF" };
    hud.glow(hud.width / 2.0, y + 16.0, w * 0.6, edge, 0.35 * rise);
    hud.rect(x, y, w, 32.0, "#140A1EDD");
    hud.frame(x, y, w, 32.0, edge, 2);
    hud.line(x + 8.0, y + 26.0, x + w - 8.0, y + 26.0, edge + "88", 1);
    hud.text(hud.width / 2.0, y + 4.0, name, "gold", "center", w - 12.0);
}


// Its page in the K menu ----------------------------------------------------------------------------

fn on_screen(ui) {
    let gap = 24.0;
    let top = 52.0;
    let tall = ui.height - 10.0 - top;
    let tint = ui.value("tint");
    // The inventory as tall as the page lets it, at most 45 % of its width; the options beside it, in
    // two columns (the colours apart) when there is room for them.
    let pw = min(tall + 20.0, ui.width * 0.45);
    let room = ui.width - pw - gap * 3.0;
    let wide = tint && room >= 2.0 * 240.0 + gap;
    let ow = if wide { min((room - gap) / 2.0, 440.0) } else { min(room, 440.0) };
    let used = if wide { ow * 2.0 + gap } else { ow };
    let left = (ui.width - used - gap - pw) / 2.0;
    ui.title(left, 10, "KoHs Inventory Tweaks", "violet", "left", used + gap + pw);

    let y = top;
    ui.slider(left, y, ow, "scale");
    y += ui.slider_height + 10.0;
    if tint {
        ui.slider(left, y, ow, "strength");
        y += ui.slider_height + 10.0;
    }
    if wide || !tint {
        ui.toggle(left, y, ow, "tint");
        y += ui.toggle_height + 10.0;
        ui.toggle(left, y, ow, "label");
        y += ui.toggle_height + 12.0;
    } else {
        let half = (ow - 12.0) / 2.0;
        ui.toggle(left, y, half, "tint");
        ui.toggle(left + half + 12.0, y, half, "label");
        y += ui.toggle_height + 12.0;
    }
    if tint {
        if wide {
            ui.colors(left + ow + gap, top, ow, "custom");
        } else {
            ui.colors(left, y, ow, "custom");
        }
    }
    if tall > 80.0 {
        preview(ui, left + used + gap, top, pw, tall);
    }
}

// The player's inventory as the game draws it (the classic one, the recipe book hidden): its panel and
// slots in the chosen colour, the armour, the other hand, the crafting grid, the player's doll looking
// at the pointer, a fight's kit in the game's own pictures, the slot under the pointer lit, and the
// plaque, at the size chosen. Its places are the game's, in pixels of its 176 x 166 picture.
fn preview(ui, x, y, w, h) {
    let color = if ui.value("tint") { ui.value("custom") } else { "" };
    let strength = ui.value("strength");
    // The game's greys, coloured as the game colours them, once per frame of the page.
    let panel = mix_grey(198.0, color, strength);
    let light = mix_grey(255.0, color, strength);
    let shade = mix_grey(85.0, color, strength);
    let slot = mix_grey(139.0, color, strength);
    let dark = mix_grey(55.0, color, strength);
    ui.frame(x, y, w, h, "metal", 2);
    let label = ui.value("label");
    let room_top = if label { 28.0 } else { 10.0 };
    // At 200 % the inventory fills the frame; it grows and shrinks with the size, as in the game.
    let full = min((w - 16.0) / 176.0, (h - room_top - 10.0) / 166.0);
    let u = full * ui.value("scale") / 200.0;
    let px = x + (w - 176.0 * u) / 2.0;
    let py = y + room_top + (h - room_top - 10.0 - 166.0 * u) / 2.0;
    if label {
        ui.small(x + w / 2.0, y + 6.0, tr("INVENTORY", "INVENTARIO"), "gold", "center", w - 20.0);
    }
    // The panel: its black edge, light above and left, shade below and right.
    ui.rect(px, py, 176.0 * u, 166.0 * u, "#000000");
    ui.rect(px + u, py + u, 174.0 * u, 164.0 * u, light);
    ui.rect(px + 3.0 * u, py + 3.0 * u, 172.0 * u, 162.0 * u, shade);
    ui.rect(px + 3.0 * u, py + 3.0 * u, 170.0 * u, 160.0 * u, panel);
    // The slots: armour, the other hand, crafting and its result, the inventory and the hotbar.
    slots(ui, px + 7.0 * u, py + 7.0 * u, 1, 4, u, slot, dark, light);
    slots(ui, px + 76.0 * u, py + 61.0 * u, 1, 1, u, slot, dark, light);
    slots(ui, px + 97.0 * u, py + 17.0 * u, 2, 2, u, slot, dark, light);
    slots(ui, px + 153.0 * u, py + 27.0 * u, 1, 1, u, slot, dark, light);
    slots(ui, px + 7.0 * u, py + 83.0 * u, 9, 3, u, slot, dark, light);
    slots(ui, px + 7.0 * u, py + 141.0 * u, 9, 1, u, slot, dark, light);
    // The arrow to the result.
    ui.poly([px + 134.0 * u, py + 33.0 * u, px + 143.0 * u, py + 33.0 * u, px + 143.0 * u, py + 29.0 * u, px + 150.0 * u, py + 36.0 * u,
             px + 143.0 * u, py + 43.0 * u, px + 143.0 * u, py + 39.0 * u, px + 134.0 * u, py + 39.0 * u], "#8B8B8B");
    if u >= 1.3 {
        ui.small(px + 97.0 * u, py + 4.0 * u, tr("Crafting", "Fabricación"), "#404040", "left", 72.0 * u);
    }
    // The doll's black window and the player in it, looking at the pointer.
    ui.rect(px + 25.0 * u, py + 7.0 * u, 52.0 * u, 72.0 * u, light);
    ui.rect(px + 25.0 * u, py + 7.0 * u, 51.0 * u, 71.0 * u, dark);
    ui.rect(px + 26.0 * u, py + 8.0 * u, 50.0 * u, 70.0 * u, "#000000");
    ui.doll(px + 27.0 * u, py + 9.0 * u, 48.0 * u, 68.0 * u);
    // A fight's kit, as the game shows it.
    let counts = u >= 1.35;
    item(ui, px, py, u, 8, 8, "diamond_helmet", "", counts);
    item(ui, px, py, u, 8, 26, "diamond_chestplate", "", counts);
    item(ui, px, py, u, 8, 44, "diamond_leggings", "", counts);
    item(ui, px, py, u, 8, 62, "diamond_boots", "", counts);
    item(ui, px, py, u, 77, 62, "totem", "", counts);
    let hotbar = [["netherite_sword", ""], ["end_crystal", "64"], ["obsidian", "64"], ["ender_pearl", "16"], ["golden_apple", "32"],
                  ["respawn_anchor", "8"], ["glowstone", "64"], ["totem", ""], ["experience_bottle", "64"]];
    for c in 0..9 {
        item(ui, px, py, u, 8 + c * 18, 142, hotbar[c][0], hotbar[c][1], counts);
    }
    item(ui, px, py, u, 8, 84, "totem", "", counts);
    item(ui, px, py, u, 26, 84, "totem", "", counts);
    item(ui, px, py, u, 44, 84, "totem", "", counts);
    item(ui, px, py, u, 80, 102, "crying_obsidian", "64", counts);
    item(ui, px, py, u, 98, 102, "cobweb", "16", counts);
    item(ui, px, py, u, 152, 120, "end_crystal", "64", counts);
    // The slot under the pointer, lit as the game lights it.
    lit_slot(ui, px, py, u);
}

// A grid of slots from (gx, gy), each 18 of the picture's pixels: one fill, and the dark top and left
// and light bottom and right edges of every slot as lines across the grid.
fn slots(ui, gx, gy, cols, rows, u, slot, dark, light) {
    let cw = cols.to_float() * 18.0 * u;
    let ch = rows.to_float() * 18.0 * u;
    ui.rect(gx, gy, cw, ch, slot);
    for c in 0..cols {
        let sx = gx + c.to_float() * 18.0 * u;
        ui.rect(sx, gy, u, ch, dark);
        ui.rect(sx + 17.0 * u, gy, u, ch, light);
    }
    for r in 0..rows {
        let sy = gy + r.to_float() * 18.0 * u;
        ui.rect(gx, sy, cw, u, dark);
        ui.rect(gx, sy + 17.0 * u, cw, u, light);
    }
}

// An item at the game's place (ix, iy) of the picture, with its count at the bottom right.
fn item(ui, px, py, u, ix, iy, name, count, counts) {
    let x = px + ix.to_float() * u;
    let y = py + iy.to_float() * u;
    ui.item(x, y, 16.0 * u, name);
    if counts && count != "" {
        ui.small(x + 17.0 * u, y + 16.0 * u - 15.0, count, "#FFFFFF", "right", 16.0 * u);
    }
}

// The game's slots under the pointer: the one it is over gets the game's white veil.
fn lit_slot(ui, px, py, u) {
    let mx = ui.mouse_x;
    let my = ui.mouse_y;
    if mx < 0.0 {
        return;
    }
    // Each grid: its first item's place, columns and rows.
    let grids = [[8, 8, 1, 4], [77, 62, 1, 1], [98, 18, 2, 2], [154, 28, 1, 1], [8, 84, 9, 3], [8, 142, 9, 1]];
    let gx = (mx - px) / u;
    let gy = (my - py) / u;
    for g in grids {
        let c = ((gx - g[0].to_float() + 1.0) / 18.0).floor();
        let r = ((gy - g[1].to_float() + 1.0) / 18.0).floor();
        if c >= 0.0 && r >= 0.0 && c < g[2].to_float() && r < g[3].to_float() {
            ui.rect(px + (g[0].to_float() + c * 18.0) * u, py + (g[1].to_float() + r * 18.0) * u, 16.0 * u, 16.0 * u, "#FFFFFF80");
            return;
        }
    }
}

// The words of the page in the player's language (`language()`: "en" or "es").
fn tr(en, es) {
    if language() == "es" {
        es
    } else {
        en
    }
}
