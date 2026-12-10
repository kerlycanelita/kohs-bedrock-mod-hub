// FPS & Totems: the example mod of KoHs API 1.
// on_load, on_tick and on_draw share their state in `this`.

fn on_load() {
    this.fps = 0.0;
    this.low = 9999.0;
    this.since = time();
}

// Twenty times a second, on the mods' thread (never on the game's).
fn on_tick() {
    let now = fps();
    this.fps = now;
    if now > 0.0 && now < this.low {
        this.low = now;
    }
    // Forget the lowest every ten seconds.
    if time() - this.since > 10.0 {
        this.since = time();
        this.low = now;
    }
}

// While the player plays: draw on the HUD (units: about one pixel at 1080p).
fn on_draw(hud) {
    let w = 150;
    let h = if option("totems") { 58 } else { 38 };
    let corner = option("corner");
    let x = if corner == 1 || corner == 3 { hud.width - w - 12 } else { 12 };
    let y = if corner >= 2 { hud.height - h - 12 } else { 12 };

    hud.rect(x, y, w, h, "glass");
    hud.frame(x, y, w, h, "purple", 2);
    let color = if this.fps < 60.0 { "crimson" } else { "violet" };
    hud.text(x + 10, y + 6, `${this.fps.to_int()} FPS`, color);
    hud.small(x + w - 10, y + 10, `low ${this.low.to_int()}`, "muted", "right");
    if option("totems") {
        let n = totems();
        hud.small(x + 10, y + 34, `Totems: ${n}`, if totem_in_hand() { "gold" } else { "text" });
    }
}
