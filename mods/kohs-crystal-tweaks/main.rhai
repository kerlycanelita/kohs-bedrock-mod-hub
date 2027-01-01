// KoHs Crystal Tweaks, a mod of KoHs Bedrock (KoHs API 3).
//
// The end crystal to your taste, drawn and played by the game itself over any resource pack: the
// colours of its three layers (the core, the inner glass and the outer glass), painted over the game's
// texture or solid, the light it gives (six styles, since 1.3), how fast it spins and floats, and the
// sound of its explosion. Its page in the K menu shows the crystal in a castle window at night, moving
// and shining as it does in the game, with every choice on it at once.


// What the mod sets in the game ------------------------------------------------------------------

fn on_load() {
    this.applied = "";
    this.layer = 0;
    this.seen = -10.0;
    this.opened = -10.0;
    this.blast = -10.0;
    this.pulse = -10.0;
    this.pulsed = -1;
    this.sound_was = -1;
    this.open_tint = 1.0;
    this.open_motion = 1.0;
    this.spin_phase = 0.0;
    this.bob_phase = 0.0;
    this.open_sound = 1.0;
    this.face = 1;
    this.open_glow = 1.0;
    this.dye = 0;
    this.colors_key = "";
    this.still_key = "";
    this.put_crystal();
}

fn on_tick() {
    this.put_crystal();
}

// Hands the game what the options say, when they changed. While everything is off nothing is asked
// for, so the game keeps its own crystal and its own explosions. What was handed is written down
// last: a call cut short does it all again on the next tick.
fn put_crystal() {
    let tint = option("paint") > 0;
    let sound = option("sound");
    let glows = option("glow");
    let light = `${glows} ${option("glow_color")} ${option("glow_second")} ${option("glow_power")} ${option("glow_size")} ${option("glow_speed")} ${option("glow_ground")}`;
    let key = light + `${tint} ${option("paint")} ${option("core")} ${option("inner")} ${option("outer")} ${option("cover")} ${option("spin")} ${option("float_speed")} ${option("float_height")} ${sound} ${option("volume")}`;
    if key == this.applied {
        return;
    }
    let first = this.applied == "";
    if tint {
        let strength = hex2(cover_of(option("paint"), option("cover")) * 2.55);
        crystal_colors(option("core") + strength, option("inner") + strength, option("outer") + strength);
    } else if !first {
        crystal_colors("", "", "");
    }
    // Its light: 50 on a slider is as it was made, in the game and here.
    if glows > 0 {
        glow("ender_crystal", #{
            style: glow_styles()[glows - 1],
            color: option("glow_color"),
            second: option("glow_second"),
            power: option("glow_power") / 50.0,
            size: option("glow_size") / 50.0,
            speed: option("glow_speed") / 100.0,
            ground: option("glow_ground") / 100.0,
        });
    } else if !first {
        glow("ender_crystal", ());
    }
    // As times the game's own: 100 % is how the game moves it.
    crystal_motion(option("spin") / 100.0, option("float_speed") / 100.0, option("float_height") / 100.0);
    if sound > 0 {
        let files = sound_files();
        if !explosion_sound(files[sound], option("volume") / 100.0) {
            log(`${files[sound]} is missing from the mod's package`);
        }
    } else if !first {
        explosion_sound("");
    }
    this.applied = key;
}

fn sound_files() {
    ["", "trueno.wav", "cristal.wav", "abismo.wav"]
}

// The words of the page in the player's language (`language()`: "en" or "es").
fn tr(en, es) {
    if language() == "es" {
        es
    } else {
        en
    }
}

// How strongly the colours cover the game's texture: all of it when painted solid.
fn cover_of(paint, cover) {
    if paint == 2 {
        100.0
    } else {
        cover
    }
}

fn sound_names() {
    [tr("The game's", "Del juego"), tr("Thunder", "Trueno"), tr("Glass", "Cristal roto"), tr("Abyss", "Abismo")]
}

// Each one line on the narrowest wing (250 units), like every hint of the page.
fn sound_hints() {
    [
        tr("The explosion as always.", "La explosión de siempre."),
        tr("It bursts and rolls like a storm.", "Estalla y rueda como tormenta."),
        tr("Glass bursting into shards.", "Vidrio que estalla en esquirlas."),
        tr("A deep blow with a metal echo.", "Un golpe hondo con eco de metal."),
    ]
}

fn glow_names() {
    [tr("None", "Ninguno"), tr("Light", "Luz"), tr("Heartbeat", "Latido"), tr("Aurora", "Aurora"), tr("Orbits", "Órbitas"), tr("Storm", "Tormenta"), tr("Souls", "Almas")]
}

fn glow_hints() {
    [
        tr("The crystal gives no light.", "El cristal no da luz."),
        tr("Its frames shine.", "Sus marcos brillan."),
        tr("It beats, and a ring opens.", "Late, y se abre un aro."),
        tr("Curtains of light round it.", "Cortinas de luz a su alrededor."),
        tr("Embers go round it.", "Brasas que lo rodean."),
        tr("Small bolts jump off it.", "Le saltan pequeños rayos."),
        tr("Souls rise from under it.", "Almas que suben desde el suelo."),
    ]
}

fn layer_ids() {
    ["core", "inner", "outer"]
}

fn layer_names() {
    [tr("Core", "Núcleo"), tr("Inner", "Interior"), tr("Outer", "Exterior")]
}


// Its page in the K menu ------------------------------------------------------------------------
//
// The crystal in a castle window in the middle, its paint on the left, its motion and its explosion
// on the right. Where the window does not fit, only the two wings.

fn on_screen(ui) {
    let now = time();
    if now - this.seen > 0.6 {
        // The page opened again: the crystal comes down into its window.
        this.opened = now;
        this.sound_was = ui.value("sound");
    }
    let dt = clampf(now - this.seen, 0.0, 0.1);
    this.seen = now;
    // The window's crystal moves as the game's will: its spin and its float, carried on from frame to frame.
    this.spin_phase = (this.spin_phase + dt * 20.0 * 0.05235988 * ui.value("spin") / 100.0) % 6.2831853;
    this.bob_phase = (this.bob_phase + dt * 20.0 * 0.2 * ui.value("float_speed") / 100.0) % 6.2831853;
    this.page_colors(ui);
    let w = ui.width;
    let h = ui.height;
    let gap = 28.0;
    let wing = clampf(w * 0.27, 250.0, 380.0);
    let middle = w - 2.0 * (wing + gap);
    if middle < 180.0 {
        wing = (w - gap) / 2.0;
    }
    this.left_wing(ui, 0.0, wing, h, now, dt);
    this.right_wing(ui, w - wing, wing, h, now, dt);
    if middle >= 180.0 {
        this.scene(ui, wing + gap, middle, h, now);
    }
}

// The colours the window paints with, made again only when one of them changes (and written down
// last, so a call cut short makes them all again).
fn page_colors(ui) {
    let tint = ui.value("paint") > 0;
    let key = `${tint} ${ui.value("paint")} ${ui.value("core")} ${ui.value("inner")} ${ui.value("outer")} ${ui.value("cover")}`;
    if key == this.colors_key {
        return;
    }
    // With the colours off it is the game's own crystal: a pink core in pale glass.
    let t = 0.0;
    if tint {
        t = cover_of(ui.value("paint"), ui.value("cover")) / 100.0;
    }
    let core = mixed(rgb_of("#B84AB0"), rgb_of(ui.value("core")), t);
    let shades = [];
    for i in 0..8 {
        shades.push(hexa(core, 0.42 + 0.083 * i.to_float(), 245.0));
    }
    this.core_shades = shades;
    this.core_light = hexa(core, 1.0, 255.0);
    this.inner_glass = glass_colors(mixed(rgb_of("#E6D9F0"), rgb_of(ui.value("inner")), t));
    this.outer_glass = glass_colors(mixed(rgb_of("#F4EDF8"), rgb_of(ui.value("outer")), t));
    this.colors_key = key;
}

fn glass_colors(c) {
    #{
        face: hexa(c, 1.0, 38.0),
        back: hexa(c, 0.7, 22.0),
        edge: hexa(c, 1.0, 235.0),
        pane: hexa(c, 1.0, 135.0),
        shard: hexa(c, 1.0, 220.0),
    }
}

// The left wing has two faces, its light and its paint, by their names at its top.
fn left_wing(ui, x, w, h, now, dt) {
    let names = [tr("Paint", "Pintura"), tr("Glow", "Brillo")];
    let half = w / 2.0;
    for j in 0..2 {
        let bx = x + j.to_float() * half;
        if ui.clicked(bx, 0.0, half, 38.0) {
            this.face = j;
        }
        let words = "dim";
        if this.face == j {
            words = "violet";
        } else if ui.hover(bx, 0.0, half, 38.0) {
            words = "text";
        }
        ui.title(bx + half / 2.0, 0.0, names[j], words, "center", half - 10.0);
    }
    ui.line(x, 36.0, x + w, 36.0, "#3A3543", 1.0);
    let at = x + this.face.to_float() * half;
    ui.line(at, 36.0, at + half, 36.0, "#B45CFF", 2.0);
    if this.face == 1 {
        this.glow_face(ui, x, w, h, now, dt);
    } else {
        this.paint_face(ui, x, w, h, now, dt);
    }
}

// Its light: the style, and hanging from it the two colours and how strong, how large, how fast it is and
// how much of it falls on the ground.
fn glow_face(ui, x, w, h, now, dt) {
    let style = ui.value("glow");
    let names = glow_names();
    let hints = glow_hints();
    let cw = (w - 16.0) / 3.0;
    let y = heading_height() + 6.0;
    let hint = hints[style];
    for j in 0..7 {
        // The six styles in two rows, and none under them, all the way across.
        let k = j - 1;
        let bx = x;
        let by = y + 72.0;
        let bw = w;
        if j > 0 {
            bx = x + (k % 3).to_float() * (cw + 8.0);
            by = y + (k / 3).to_float() * 36.0;
            bw = cw;
        }
        if ui.clicked(bx, by, bw, 30.0) && style != j {
            ui.set("glow", j);
            style = j;
            this.pulse = now;
            this.pulsed = 5;
        }
        let lit = 0.0;
        let words = "muted";
        if style == j {
            lit = 1.0;
            words = "text";
        }
        if ui.hover(bx, by, bw, 30.0) {
            words = "text";
            hint = hints[j];
        }
        ui.plate(bx, by, bw, 30.0, lit);
        ui.small(bx + bw / 2.0, by + 5.0, names[j], words, "center", bw - 12.0);
    }
    let want = 0.0;
    if style > 0 {
        want = 1.0;
    }
    this.open_glow = approach(this.open_glow, want, dt);
    let top = y + 106.0;
    ui.small(x, top, hint, "muted", "left", w);
    let open = this.open_glow;
    if open <= 0.0 {
        return;
    }
    let inset = 22.0;
    let inner = w - inset;
    let dyes = top + 26.0;
    let grid = dyes + 34.0;
    let bars = grid + ui.colors_height(inner) + 6.0;
    let step = clampf((h - bars) / 4.0, 34.0, ui.slider_height + 6.0);
    branch(ui, x + 8.0, dyes - 4.0, [dyes + 14.0, grid + 12.0, bars + 20.0], open);
    let r = reveal(open, 0.0);
    if r > 0.0 {
        let left = x + inset - (1.0 - r) * 18.0;
        let both = [tr("Colour", "Color"), tr("Second colour", "Segundo color")];
        let ids = ["glow_color", "glow_second"];
        let bw = (inner - 8.0) / 2.0;
        for j in 0..2 {
            let bx = left + j.to_float() * (bw + 8.0);
            if ui.clicked(bx, dyes, bw, 30.0) {
                this.dye = j;
            }
            let lit = 0.0;
            let words = "muted";
            if this.dye == j {
                lit = 1.0;
                words = "text";
            }
            ui.plate(bx, dyes, bw, 30.0, lit);
            ui.small(bx + bw / 2.0, dyes + 3.0, both[j], words, "center", bw - 12.0);
            ui.rect(bx + 8.0, dyes + 25.0, bw - 16.0, 3.0, ui.value(ids[j]));
        }
        let r = reveal(open, 1.0);
        if r > 0.0 && ui.colors(x + inset - (1.0 - r) * 18.0, grid, inner, ids[this.dye]) {
            this.pulse = now;
            this.pulsed = 5;
        }
    }
    let r = reveal(open, 2.0);
    if r > 0.0 {
        let at = bars;
        for id in ["glow_power", "glow_size", "glow_speed", "glow_ground"] {
            if at + ui.slider_height <= h + 4.0 {
                ui.slider(x + inset - (1.0 - r) * 18.0, at, inner, id);
            }
            at += step;
        }
    }
}

// Its paint: how the crystal is painted (not at all, over the game's texture, or solid), then, hanging
// from it, the three layers, the chosen layer's dyes and, over the texture, how strongly the colour
// covers it.
fn paint_face(ui, x, w, h, now, dt) {
    let paint = ui.value("paint");
    let want = 0.0;
    if paint > 0 {
        want = 1.0;
    }
    this.open_tint = approach(this.open_tint, want, dt);
    let inset = 26.0;
    let inner = w - inset;
    let solid = paint == 2;
    let paint_h = ui.choices_height("paint");
    let fixed = heading_height() + paint_h + 34.0 + ui.colors_height(inner) + ui.slider_height;
    let g = clampf((h - fixed - 40.0) / 4.0, 6.0, 18.0);
    let y = heading_height() + g * 0.5;
    if ui.choices(x, y, w, "paint") {
        this.pulse = now;
        this.pulsed = 3;
    }
    let top = y + paint_h;
    let chips = top + g;
    let grid = chips + 34.0 + g;
    let bar = grid + ui.colors_height(inner) + g;
    let open = this.open_tint;
    if open <= 0.0 {
        ui.small(x + 14.0, chips + 4.0, tr("Off: the game's crystal, as it is.", "Apagado: es el cristal del juego, tal cual."), "dim", "left", w - 14.0);
        return;
    }
    let ends = [chips + 17.0, grid + 12.0];
    if !solid {
        ends.push(bar + 42.0);
    }
    branch(ui, x + 12.0, top, ends, open);
    let ids = layer_ids();
    let names = layer_names();
    let r = reveal(open, 0.0);
    if r > 0.0 {
        let left = x + inset - (1.0 - r) * 18.0;
        let cw = (inner - 16.0) / 3.0;
        for j in 0..3 {
            let bx = left + j.to_float() * (cw + 8.0);
            if ui.clicked(bx, chips, cw, 34.0) && this.layer != j {
                this.layer = j;
                this.pulse = now;
                this.pulsed = j;
            }
            let lit = 0.0;
            let words = "muted";
            if this.layer == j {
                lit = 1.0;
                words = "text";
            } else if ui.hover(bx, chips, cw, 34.0) {
                words = "text";
            }
            // The layer's name, all three in one size, and its colour as a bar along the chip's foot.
            ui.plate(bx, chips, cw, 34.0, lit);
            if cw >= 96.0 {
                ui.text(bx + cw / 2.0, chips + 2.0, names[j], words, "center", cw - 14.0);
            } else {
                ui.small(bx + cw / 2.0, chips + 6.0, names[j], words, "center", cw - 10.0);
            }
            ui.rect(bx + 8.0, chips + 29.0, cw - 16.0, 3.0, ui.value(ids[j]));
        }
    }
    let r = reveal(open, 1.0);
    if r > 0.0 && ui.colors(x + inset - (1.0 - r) * 18.0, grid, inner, ids[this.layer]) {
        this.pulse = now;
        this.pulsed = this.layer;
    }
    let r = reveal(open, 2.0);
    if r > 0.0 {
        let hint = tr("Solid: each layer all in its colour.", "Sólida: cada capa toda de su color.");
        let below = bar;
        if !solid {
            if ui.slider(x + inset - (1.0 - r) * 18.0, bar, inner, "cover") {
                this.pulse = now;
                this.pulsed = 3;
            }
            hint = tr("Under 100 the game's texture shows.", "Bajo 100 se ve la textura del juego.");
            below = bar + ui.slider_height;
        }
        if below + 44.0 <= h {
            ui.small(x + inset - (1.0 - r) * 18.0, below + 4.0, hint, "dim", "left", inner);
        }
    }
}

// The right wing: how the crystal moves (its spin, how fast and how high it floats), then the
// explosion's sound and its volume.
fn right_wing(ui, x, w, h, now, dt) {
    let sound = ui.value("sound");
    let inset = 26.0;
    let inner = w - inset;
    let rest = 2.0 * heading_height() + 3.0 * ui.slider_height + 68.0 + ui.slider_height + 26.0;
    let g = clampf((h - rest) / 7.0, 4.0, 16.0);
    heading(ui, x, 0.0, w, tr("Motion", "Movimiento"));
    let y = heading_height() + g * 0.5;
    for id in ["spin", "float_speed", "float_height"] {
        if ui.slider(x, y, w, id) {
            this.pulse = now;
            this.pulsed = 4;
        }
        y += ui.slider_height + g * 0.5;
    }
    let head = y + g * 0.5;
    heading(ui, x, head, w, tr("Explosion", "Explosión"));
    let chips = head + heading_height() + g * 0.5;
    let names = sound_names();
    let hints = sound_hints();
    let cw = (w - 8.0) / 2.0;
    let hint = "";
    for j in 0..4 {
        let bx = x + (j % 2).to_float() * (cw + 8.0);
        let by = chips + (j / 2).to_float() * 38.0;
        if ui.clicked(bx, by, cw, 30.0) && sound != j {
            ui.set("sound", j);
            sound = j;
        }
        let lit = 0.0;
        let words = "muted";
        if sound == j {
            lit = 1.0;
            words = "text";
        }
        if ui.hover(bx, by, cw, 30.0) {
            words = "text";
            hint = hints[j];
        }
        ui.plate(bx, by, cw, 30.0, lit);
        ui.text(bx + cw / 2.0, by + 3.0, names[j], words, "center", cw - 16.0);
    }
    if sound != this.sound_was {
        // A new sound: the crystal in the window bursts, as it will in the game.
        if this.sound_was >= 0 {
            this.blast = now;
        }
        this.sound_was = sound;
    }
    let want = 0.0;
    if sound > 0 {
        want = 1.0;
    }
    this.open_sound = approach(this.open_sound, want, dt);
    let bar = chips + 68.0 + g;
    let r = reveal(this.open_sound, 0.0);
    if r > 0.0 {
        branch(ui, x + 12.0, chips + 68.0, [bar + 42.0], this.open_sound);
        ui.slider(x + inset - (1.0 - r) * 18.0, bar, inner, "volume");
    } else {
        ui.small(x + 14.0, bar + 4.0, tr("The game's explosion, at its volume.", "La explosión del juego, a su volumen."), "dim", "left", w - 14.0);
    }
    if hint == "" && sound > 0 {
        hint = tr("It plays over any pack.", "Suena sobre cualquier pack.");
    }
    // Every hint is one line on the narrowest wing; it shows where that line fits.
    if hint != "" && bar + ui.slider_height + 26.0 <= h {
        ui.small(x, bar + ui.slider_height + 4.0, hint, "muted", "left", w);
    }
}

// A wing's heading over its line, `heading_height()` tall.
fn heading(ui, x, y, w, words) {
    ui.title(x, y, words, "violet", "left", w);
    ui.line(x, y + 36.0, x + w, y + 36.0, "#3A3543", 1.0);
    ui.line(x, y + 36.0, x + w * 0.3, y + 36.0, "#B45CFF", 2.0);
}

fn heading_height() {
    40.0
}

// The line an option's own settings hang from, drawn as far as they have come out (`open`).
fn branch(ui, x, top, ends, open) {
    let bottom = ends[ends.len() - 1];
    let reach = top + (bottom - top) * open;
    ui.line(x, top, x, reach, "#B45CFF80", 2.0);
    for e in ends {
        if e <= reach + 0.5 {
            ui.line(x, e, x + 10.0, e, "#B45CFF80", 2.0);
        }
    }
}


// The window ---------------------------------------------------------------------------------------
//
// A castle's pointed arch at night, its curtain wall with two torches, and the crystal over an
// obsidian pillar and its bedrock, turning and bobbing as the game turns and bobs it.
//
// What never moves (the sky's bands, the moon, the towers, the wall's stones, the pillar, the
// window's stone) is worked out once for each size of the page and only handed over each frame:
// a page runs every frame, so it should only work out what changed.

fn scene(ui, x, w, h, now) {
    let top = 6.0;
    let bottom = h - 58.0;
    let tall = bottom - top;
    let spring = top + tall * 0.42;
    let wall = top + tall * 0.64;
    let cx = x + w / 2.0;
    // `s` is half the outer glass's edge; turned askew, the crystal reaches about 1.9 s from its middle.
    let s = minf(w * 0.1, tall * 0.115);
    this.still_parts(x, w, top, spring, wall, bottom, s);
    hand_over(ui, this.still_sky);
    aurora(ui, cx, w, wall, now);
    stars(ui, this.still_stars, now);
    hand_over(ui, this.still_wall);
    lights(ui, cx, w, wall, now);
    hand_over(ui, this.still_pillar);
    // The game's own spin and bob, at the speeds and height chosen, clear of the bedrock.
    let k = sin(this.bob_phase) / 2.0 + 0.5;
    let bob = (k * k + k) * 0.4 * s * 0.45 * ui.value("float_height") / 100.0;
    this.crystal_scene(ui, cx, this.block - s * 2.2 - bob, s, now, this.spin_phase, this.block);
    hand_over(ui, this.still_frame);
    status(ui, cx, w, bottom);
}

// Works the still parts out again when the page took another size. The size is written down last:
// a call cut short works them all out again on the next frame.
fn still_parts(x, w, top, spring, wall, bottom, s) {
    let key = `${x} ${w} ${bottom}`;
    if key == this.still_key {
        return;
    }
    this.still_sky = sky_parts(x, w, top, spring, wall);
    this.still_stars = star_spots(x, w, top, spring, wall);
    this.still_wall = wall_parts(x, w, top, spring, wall, bottom);
    let pillar = pillar_parts(x + w / 2.0, s, top + (bottom - top) * 0.8, bottom);
    this.still_pillar = pillar.parts;
    this.block = pillar.block;
    this.still_frame = frame_parts(x, w, top, spring, bottom);
    this.still_key = key;
}

// Draws a list of still parts, each one of:
//   [0, x, y, width, height, colour]        a box
//   [1, [x, y, x, y, ...], colour]          a shape
//   [2, x0, y0, x1, y1, colour, thickness]  a line
//   [3, x, y, radius, colour, strength]     a glow
fn hand_over(ui, parts) {
    for p in parts {
        let kind = p[0];
        if kind == 0 {
            ui.rect(p[1], p[2], p[3], p[4], p[5]);
        } else if kind == 1 {
            ui.poly(p[1], p[2]);
        } else if kind == 2 {
            ui.line(p[1], p[2], p[3], p[4], p[5], p[6]);
        } else {
            ui.glow(p[1], p[2], p[3], p[4], p[5]);
        }
    }
}

// The crystal with its light: it comes down when the page opens, flashes when a choice changes it,
// and bursts when a sound is chosen, then forms again.
fn crystal_scene(ui, cx, cy, s, now, spin, block) {
    let age = now - this.opened;
    let since = now - this.blast;
    let size = back_out(age / 0.55);
    let y = cy - (1.0 - smooth(age / 0.7)) * s * 0.9;
    if since < 0.45 {
        size = 0.0;
    } else if since < 0.8 {
        size *= back_out((since - 0.45) / 0.35);
    }
    ui.glow(cx, block, s * 1.6, this.core_light, 0.22 * size);
    let pulse = 1.0 - clampf((now - this.pulse) / 0.45, 0.0, 1.0);
    if size > 0.02 {
        // The real crystal: the game's own model and texture, turning, in the colours set now
        // (the client draws it; `s` is half the outer glass, a fifth and a half of the square).
        let big = s * size * 5.5;
        ui.crystal(cx - big / 2.0, y - big * 0.32, big, false);
    }
    if pulse > 0.0 {
        let tone = this.core_light;
        if this.pulsed == 4 {
            tone = this.outer_glass.edge;
        } else if this.pulsed == 1 {
            tone = this.inner_glass.shard;
        } else if this.pulsed == 2 {
            tone = this.outer_glass.shard;
        }
        ui.glow(cx, y, s * (1.4 + 1.2 * (1.0 - pulse)), tone, 0.55 * pulse);
    }
    if age < 0.5 {
        ui.glow(cx, y, s * (1.0 + 4.0 * age), "#F4EDFF", 0.8 * (1.0 - age / 0.5));
    }
    if since < 0.9 {
        burst(ui, cx, cy, s, since / 0.9, spin, this.core_light, this.outer_glass.shard);
    }
}

// The crystal's three cubes nested as the game nests them: each smaller, set askew of the last and
// turned with it, seen from a little above. Gives back the outer glass's corners on the page.
fn draw_crystal(ui, cx, cy, s, spin, core_shades, inner_glass, outer_glass) {
    let turn = turn_y(spin);
    let outer = mat(turn_x(0.36), mat(turn, askew()));
    let step = mat(askew(), turn);
    let inner = mat(outer, step);
    let core = mat(inner, step);
    let po = corners(outer, 1.0, cx, cy, s);
    let pi = corners(inner, 0.875, cx, cy, s);
    let pc = corners(core, 0.766, cx, cy, s);
    panes(ui, po, outer, outer_glass, false);
    panes(ui, pi, inner, inner_glass, false);
    core_faces(ui, pc, core, core_shades);
    panes(ui, pi, inner, inner_glass, true);
    panes(ui, po, outer, outer_glass, true);
    po
}

// The glass's panes that face the eye (`front`) or away from it: a pale sheet, its edges and the
// frame inside it that the game's glass has.
fn panes(ui, p, m, glass, front) {
    let faces = cube_faces();
    for k in 0..6 {
        let axis = k / 2;
        let facing = m[6 + axis];
        if k % 2 == 1 {
            facing = -facing;
        }
        if (facing > 0.0) != front {
            continue;
        }
        let f = faces[k];
        let a = p[f[0]];
        let b = p[f[1]];
        let c = p[f[2]];
        let d = p[f[3]];
        if !front {
            ui.poly([a[0], a[1], b[0], b[1], c[0], c[1], d[0], d[1]], glass.back);
            continue;
        }
        ui.poly([a[0], a[1], b[0], b[1], c[0], c[1], d[0], d[1]], glass.face);
        ui.line(a[0], a[1], b[0], b[1], glass.edge, 1.5);
        ui.line(b[0], b[1], c[0], c[1], glass.edge, 1.5);
        ui.line(c[0], c[1], d[0], d[1], glass.edge, 1.5);
        ui.line(d[0], d[1], a[0], a[1], glass.edge, 1.5);
        let mx = (a[0] + b[0] + c[0] + d[0]) * 0.25;
        let my = (a[1] + b[1] + c[1] + d[1]) * 0.25;
        let q = 0.62;
        let ax = mx + (a[0] - mx) * q;
        let ay = my + (a[1] - my) * q;
        let bx = mx + (b[0] - mx) * q;
        let by = my + (b[1] - my) * q;
        let qx = mx + (c[0] - mx) * q;
        let qy = my + (c[1] - my) * q;
        let dx = mx + (d[0] - mx) * q;
        let dy = my + (d[1] - my) * q;
        ui.line(ax, ay, bx, by, glass.pane, 1.0);
        ui.line(bx, by, qx, qy, glass.pane, 1.0);
        ui.line(qx, qy, dx, dy, glass.pane, 1.0);
        ui.line(dx, dy, ax, ay, glass.pane, 1.0);
    }
}

// The core's faces toward the eye, each as bright as it faces a light above, left and in front.
fn core_faces(ui, p, m, shades) {
    let faces = cube_faces();
    for k in 0..6 {
        let axis = k / 2;
        let sign = 1.0;
        if k % 2 == 1 {
            sign = -1.0;
        }
        if sign * m[6 + axis] <= 0.0 {
            continue;
        }
        let light = clampf(sign * (0.7 * m[3 + axis] + 0.58 * m[6 + axis] - 0.42 * m[axis]), 0.0, 1.0);
        let f = faces[k];
        let a = p[f[0]];
        let b = p[f[1]];
        let c = p[f[2]];
        let d = p[f[3]];
        ui.poly([a[0], a[1], b[0], b[1], c[0], c[1], d[0], d[1]], shades[clampf(floor(light * 7.99), 0.0, 7.0).to_int()]);
    }
}

// The glow's shell: the outer glass's edges (its corners `glass` on the page) `grow` times as far
// from the middle, in the glow's colour. The perspective scales with the size, so this is exact.
fn draw_shell(ui, glass, cx, cy, grow, color) {
    let p = [];
    for c in glass {
        p.push([cx + (c[0] - cx) * grow, cy + (c[1] - cy) * grow]);
    }
    for i in 0..8 {
        for bit in [1, 2, 4] {
            if (i & bit) == 0 {
                let a = p[i];
                let b = p[i | bit];
                ui.line(a[0], a[1], b[0], b[1], color, 2.0);
            }
        }
    }
}

// A crystal bursting: a flash, a ring along the ground and shards that fly and fall (`t` 0 to 1).
fn burst(ui, cx, cy, s, t, spin, core, glass) {
    let fade = 1.0 - t;
    ui.glow(cx, cy, s * (1.2 + 2.8 * t), "#F4EDFF", 0.9 * fade * fade);
    ui.glow(cx, cy, s * (1.8 + 3.5 * t), core, 0.6 * fade);
    let ring = s * (0.5 + 4.0 * smooth(t));
    let tone = "#B45CFF40";
    if t < 0.33 {
        tone = "#F4EDFFE0";
    } else if t < 0.66 {
        tone = "#D9C2FF90";
    }
    let px = cx + ring;
    let py = cy;
    for i in 1..17 {
        let a = i.to_float() * 0.3926991;
        let nx = cx + cos(a) * ring;
        let ny = cy + sin(a) * ring * 0.35;
        ui.line(px, py, nx, ny, tone, 2.0);
        px = nx;
        py = ny;
    }
    for i in 0..10 {
        let f = i.to_float();
        let a = f * 0.6283185 + noise(f + 90.0) * 0.5;
        let speed = s * (2.2 + 2.6 * noise(f + 95.0));
        let sx = cx + cos(a) * speed * t * 1.3;
        let sy = cy + sin(a) * speed * t * 0.9 + s * 3.0 * t * t;
        let r = 3.0 + 5.0 * fade;
        let turn = spin * 3.0 + f;
        let color = glass;
        if i % 2 == 0 {
            color = core;
        }
        ui.poly([sx + cos(turn) * r, sy + sin(turn) * r, sx + cos(turn + 2.3) * r, sy + sin(turn + 2.3) * r, sx + cos(turn + 4.1) * r * 0.6, sy + sin(turn + 4.1) * r * 0.6], color);
    }
}

// The night inside the arch: bands from the dark top to the violet horizon.
fn sky_parts(x, w, top, spring, wall) {
    let cx = x + w / 2.0;
    let sky = sky_colors();
    let last = sky.len() - 1;
    let parts = [];
    for i in 0..8 {
        let y0 = top + (spring - top) * i.to_float() / 8.0;
        let y1 = top + (spring - top) * (i + 1).to_float() / 8.0 + 1.0;
        let a = arch_half(w, top, spring, y0);
        let b = arch_half(w, top, spring, y1);
        parts.push([1, [cx - a, y0, cx + a, y0, cx + b, y1, cx - b, y1], sky[shade_at(y1 - top, wall - top, last)]]);
    }
    for i in 0..3 {
        let y0 = spring + (wall - spring) * i.to_float() / 3.0;
        let y1 = spring + (wall - spring) * (i + 1).to_float() / 3.0;
        parts.push([0, x, y0, w, y1 - y0 + 1.0, sky[shade_at(y1 - top, wall - top, last)]]);
    }
    parts
}

// An aurora low over the wall, drifting.
fn aurora(ui, cx, w, wall, now) {
    for k in 0..3 {
        let f = k.to_float();
        let tone = "#8A45E0";
        if k == 1 {
            tone = "#D45CFF";
        }
        ui.glow(cx + sin(now * 0.13 + f * 2.1) * w * 0.26, wall - 18.0, w * 0.2, tone, 0.14 + 0.05 * sin(now * 0.7 + f));
    }
}

// Where the stars are, inside the arch: [x, y, size, how fast it twinkles, when].
fn star_spots(x, w, top, spring, wall) {
    let cx = x + w / 2.0;
    let spots = [];
    for i in 0..16 {
        let f = i.to_float();
        let sy = top + 10.0 + noise(f + 30.0) * (wall - top - 80.0);
        let sx = cx + (noise(f) * 2.0 - 1.0) * w * 0.5;
        if abs(sx - cx) > arch_half(w, top, spring, sy) - 8.0 {
            continue;
        }
        let size = 2.0;
        if noise(f + 13.0) > 0.78 {
            size = 3.0;
        }
        spots.push([sx, sy, size, 1.1 + noise(f + 7.0) * 2.4, f * 1.7]);
    }
    spots
}

fn stars(ui, spots, now) {
    let tones = star_colors();
    for star in spots {
        // A sine stays within -1..1, so this is always 0 to 3.
        let twinkle = sin(now * star[3] + star[4]);
        ui.rect(star[0], star[1], star[2], star[2], tones[floor(1.6 + twinkle * 1.6).to_int()]);
    }
}

// A moon, where the arch leaves room for it, the castle's far towers, and the curtain wall: merlons
// along its top and coursed stone down to the sill.
fn wall_parts(x, w, top, spring, wall, bottom) {
    let cx = x + w / 2.0;
    let parts = [];
    let mx = cx - w * 0.3;
    let my = top + (spring - top) * 0.55;
    if arch_half(w, top, spring, my - 16.0) > w * 0.3 + 18.0 {
        parts.push([3, mx, my, 50.0, "#B9A2F0", 0.3]);
        parts.push([1, circle(mx, my, 14.0), "#E9E0F7"]);
        parts.push([1, circle(mx + 4.0, my - 3.0, 4.0), "#D2C6E8"]);
    }
    for side in [-1.0, 1.0] {
        let tx = cx + side * w * 0.33;
        let tt = wall - 58.0;
        parts.push([0, tx - 15.0, tt, 30.0, wall - tt + 6.0, "#150C21"]);
        parts.push([1, [tx - 20.0, tt + 1.0, tx + 20.0, tt + 1.0, tx, tt - 32.0], "#1C102B"]);
    }
    parts.push([0, x, wall, w, bottom - wall, "#0D0913"]);
    // On a big page the merlons and the stones grow, so their count stays within the page's
    // commands: about 24 merlons and 8 courses of 8 stones at most.
    let stone = stone_colors();
    let step = maxf(38.0, w / 24.0);
    let merlon = step * 0.58;
    let count = floor(w / step).to_int();
    let first = cx - (count.to_float() * step - (step - merlon)) / 2.0;
    for i in 0..count {
        parts.push([0, first + i.to_float() * step, wall - 14.0, merlon, 15.0, stone[i % 3]]);
    }
    parts.push([2, x, wall + 0.5, x + w, wall + 0.5, "#4A4157", 1.5]);
    let course = maxf(24.0, (bottom - wall) / 8.0);
    let width = maxf(62.0, w / 8.0);
    let row = 0;
    let y = wall + 2.0;
    while y < bottom {
        let tall = minf(course - 2.0, bottom - y);
        let bx = x;
        if row % 2 == 1 {
            bx = x - width / 2.0;
        }
        let n = 0;
        while bx < x + w {
            let l = maxf(bx, x);
            let r = minf(bx + width - 2.0, x + w);
            if r > l {
                parts.push([0, l, y, r - l, tall, stone[floor(noise((row * 13 + n).to_float()) * 2.99).to_int()]]);
            }
            bx += width;
            n += 1;
        }
        y += course;
        row += 1;
    }
    parts
}

// What burns in the night: a window in each far tower and the two torches on the wall.
fn lights(ui, cx, w, wall, now) {
    for side in [-1.0, 1.0] {
        let window = "#FFC85C90";
        if sin(now * 2.3 + side * 1.9) + 0.4 * sin(now * 7.1 + side) > 0.2 {
            window = "#FFC85CE0";
        }
        ui.rect(cx + side * w * 0.33 - 3.0, wall - 42.0, 6.0, 9.0, window);
        let tx = cx + side * w * 0.3;
        let ty = wall + 30.0;
        let f = 0.8 + 0.12 * sin(now * 13.0 + side * 3.0) + 0.08 * sin(now * 31.0 + side);
        ui.glow(tx, ty - 8.0, 36.0, "#FFB050", 0.16 + 0.1 * f);
        ui.rect(tx - 2.0, ty, 4.0, 13.0, "#5B4632");
        ui.poly([tx, ty - 16.0 * f, tx + 5.0, ty - 5.0, tx, ty + 1.0, tx - 5.0, ty - 5.0], "#FF8A2E");
        ui.poly([tx, ty - 10.0 * f, tx + 2.5, ty - 3.5, tx, ty, tx - 2.5, ty - 3.5], "#FFE6A0");
    }
}

// The obsidian pillar and the bedrock block on it, as in the End, and where the block's top is.
fn pillar_parts(cx, s, pillar, bottom) {
    let parts = [];
    let pw = s * 2.0;
    parts.push([0, cx - pw / 2.0, pillar, pw, bottom - pillar, "#160B22"]);
    parts.push([0, cx + pw / 6.0, pillar, pw / 3.0, bottom - pillar, "#0E0717"]);
    for i in 0..5 {
        let f = i.to_float();
        parts.push([0, cx - pw / 2.0 + 4.0 + noise(f + 60.0) * (pw - 12.0), pillar + 8.0 + noise(f + 70.0) * maxf(bottom - pillar - 16.0, 1.0), 5.0, 3.0, "#3E2360"]);
    }
    let lip = s * 0.24;
    parts.push([0, cx - pw / 2.0, pillar - lip, pw, lip, "#24143A"]);
    let b = s * 1.25;
    let low = pillar - lip * 0.5;
    parts.push([0, cx - b / 2.0, low - b, b, b, "#3B3741"]);
    parts.push([0, cx - b / 2.0, low - b * 1.2, b, b * 0.2, "#56515E"]);
    for i in 0..6 {
        let f = i.to_float();
        let fleck = "#6A6572";
        if i % 2 == 0 {
            fleck = "#25222A";
        }
        parts.push([0, cx - b / 2.0 + 3.0 + noise(f + 80.0) * (b - 9.0), low - b + 3.0 + noise(f + 85.0) * (b - 9.0), 4.0, 4.0, fleck]);
    }
    #{ parts: parts, block: low - b * 1.2 }
}

// The window's stone: the arch, its sides, the sill and a keystone at the top.
fn frame_parts(x, w, top, spring, bottom) {
    let cx = x + w / 2.0;
    let parts = [];
    for i in 0..8 {
        let y0 = top + (spring - top) * i.to_float() / 8.0;
        let y1 = top + (spring - top) * (i + 1).to_float() / 8.0;
        let a = arch_half(w, top, spring, y0);
        let b = arch_half(w, top, spring, y1);
        parts.push([2, cx - a, y0, cx - b, y1, "#3A3543", 3.0]);
        parts.push([2, cx + a, y0, cx + b, y1, "#3A3543", 3.0]);
    }
    parts.push([2, x, spring, x, bottom, "#3A3543", 3.0]);
    parts.push([2, x + w, spring, x + w, bottom, "#3A3543", 3.0]);
    parts.push([0, x - 8.0, bottom, w + 16.0, 7.0, "#2B2436"]);
    parts.push([2, x - 8.0, bottom, x + w + 8.0, bottom, "#4A4157", 1.5]);
    parts.push([1, [cx, top - 4.0, cx + 8.0, top + 6.0, cx, top + 16.0, cx - 8.0, top + 6.0], "#C9C3D6"]);
    parts.push([1, [cx, top, cx + 4.0, top + 6.0, cx, top + 12.0, cx - 4.0, top + 6.0], "#B45CFF"]);
    parts
}

// What the window cannot show: whether the game already draws this crystal.
fn status(ui, cx, w, bottom) {
    let y = bottom + 14.0;
    let moved = ui.value("spin") != 100.0 || ui.value("float_speed") != 100.0 || ui.value("float_height") != 100.0;
    if ui.value("paint") == 0 && ui.value("glow") == 0 && !moved {
        ui.small(cx, y + 8.0, tr("The game's crystal, unchanged.", "El cristal del juego, sin cambios."), "dim", "center", w);
    } else if crystal_ready() {
        ui.small(cx, y + 8.0, tr("The game already draws your crystal.", "El juego ya dibuja tu cristal."), "green", "center", w);
    } else {
        // The game read its crystal before KoHs came in: from the next start it is the mod's.
        ui.small(cx, y - 1.0, tr("Not in the game yet.", "Aún no se ve en el juego."), "gold", "center", w);
        ui.small(cx, y + 21.0, tr("It shows after a restart.", "Se verá al reiniciarlo."), "muted", "center", w);
    }
}

fn sky_colors() {
    ["#07040D", "#0B0614", "#10081C", "#150A25", "#1B0D2F", "#22103A", "#2A1446", "#331852", "#3D1D5E"]
}

fn star_colors() {
    ["#FFFFFF30", "#F4EDFF70", "#F4EDFFB0", "#FFFFFFF0"]
}

fn stone_colors() {
    ["#2B2436", "#251F2F", "#312940"]
}

fn shade_at(y, depth, last) {
    clampf(floor(y / depth * last.to_float()), 0.0, last.to_float()).to_int()
}

// A pointed arch's half width at height `y`: two arcs that meet at `top` and stand on `spring`.
fn arch_half(w, top, spring, y) {
    if y >= spring {
        return w / 2.0;
    }
    let u = clampf((spring - y) / (spring - top), 0.0, 1.0);
    w * (sqrt(1.0 - 0.75 * u * u) - 0.5)
}

fn circle(x, y, r) {
    let points = [];
    for i in 0..12 {
        let a = i.to_float() * 0.5235988;
        points.push(x + cos(a) * r);
        points.push(y + sin(a) * r);
    }
    points
}


// Turning cubes ---------------------------------------------------------------------------------

fn mat(a, b) {
    [
        a[0] * b[0] + a[1] * b[3] + a[2] * b[6],
        a[0] * b[1] + a[1] * b[4] + a[2] * b[7],
        a[0] * b[2] + a[1] * b[5] + a[2] * b[8],
        a[3] * b[0] + a[4] * b[3] + a[5] * b[6],
        a[3] * b[1] + a[4] * b[4] + a[5] * b[7],
        a[3] * b[2] + a[4] * b[5] + a[5] * b[8],
        a[6] * b[0] + a[7] * b[3] + a[8] * b[6],
        a[6] * b[1] + a[7] * b[4] + a[8] * b[7],
        a[6] * b[2] + a[7] * b[5] + a[8] * b[8],
    ]
}

fn turn_y(t) {
    let c = cos(t);
    let s = sin(t);
    [c, 0.0, s, 0.0, 1.0, 0.0, -s, 0.0, c]
}

fn turn_x(t) {
    let c = cos(t);
    let s = sin(t);
    [1.0, 0.0, 0.0, 0.0, c, -s, 0.0, s, c]
}

// Sixty degrees about (sin 45, 0, sin 45): how the game sets each layer askew of the one round it.
fn askew() {
    [0.75, -0.6123724, 0.25, 0.6123724, 0.5, -0.6123724, 0.25, 0.6123724, 0.75]
}

// A cube's eight corners on the page: half-size `half`, turned by `m`, `s` units to one, with a
// little perspective (x right, y up, z toward the eye).
fn corners(m, half, cx, cy, s) {
    let out = [];
    for i in 0..8 {
        let x = -half;
        let y = -half;
        let z = -half;
        if (i & 1) != 0 {
            x = half;
        }
        if (i & 2) != 0 {
            y = half;
        }
        if (i & 4) != 0 {
            z = half;
        }
        let f = s * 9.0 / (9.0 - (m[6] * x + m[7] * y + m[8] * z));
        out.push([cx + (m[0] * x + m[1] * y + m[2] * z) * f, cy - (m[3] * x + m[4] * y + m[5] * z) * f]);
    }
    out
}

// The faces as corners in order round each: +x, -x, +y, -y, +z, -z.
fn cube_faces() {
    [[1, 3, 7, 5], [0, 4, 6, 2], [2, 6, 7, 3], [0, 1, 5, 4], [4, 5, 7, 6], [0, 2, 3, 1]]
}


// Numbers and colours -------------------------------------------------------------------------

fn clampf(v, lo, hi) {
    if v < lo {
        lo
    } else if v > hi {
        hi
    } else {
        v
    }
}

fn minf(a, b) {
    if a < b {
        a
    } else {
        b
    }
}

fn maxf(a, b) {
    if a > b {
        a
    } else {
        b
    }
}

// Toward `target` in about a sixth of a second, whatever the frame rate.
fn approach(v, target, dt) {
    if v < target {
        minf(v + dt * 6.0, target)
    } else {
        maxf(v - dt * 6.0, target)
    }
}

fn smooth(t) {
    let t = clampf(t, 0.0, 1.0);
    t * t * (3.0 - 2.0 * t)
}

// Past its end and back: a thing that lands with a little bounce.
fn back_out(t) {
    let u = clampf(t, 0.0, 1.0) - 1.0;
    1.0 + 2.70158 * u * u * u + 1.70158 * u * u
}

// How far the `k`th setting under an option has come out (0 to 1) as the option opens (`open`).
fn reveal(open, k) {
    smooth((open - k * 0.2) / 0.6)
}

// A steady number in 0..1 for `i`: where a star or a fleck goes.
fn noise(i) {
    let x = sin(i * 12.9898 + 4.1414) * 43758.5453;
    x - floor(x)
}

fn hex2(v) {
    let n = clampf(floor(v + 0.5), 0.0, 255.0).to_int();
    let digits = "0123456789ABCDEF";
    digits.sub_string(n / 16, 1) + digits.sub_string(n % 16, 1)
}

fn rgb_of(hex) {
    [parse_int(hex.sub_string(1, 2), 16).to_float(), parse_int(hex.sub_string(3, 2), 16).to_float(), parse_int(hex.sub_string(5, 2), 16).to_float()]
}

fn mixed(a, b, t) {
    [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]
}

fn hexa(c, light, alpha) {
    "#" + hex2(c[0] * light) + hex2(c[1] * light) + hex2(c[2] * light) + hex2(alpha)
}
