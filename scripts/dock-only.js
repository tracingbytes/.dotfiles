// Rebuild only the bottom dock (keeps the top bar and your pinned apps).
// Used by: scripts/apply-plasma.sh --dock-only
var mainScreen = @SCREEN@;
var pinned = null;
panels().forEach(function (p) {
    if (p.location !== "bottom") return;
    p.widgets("org.kde.plasma.icontasks").forEach(function (w) {
        w.currentConfigGroup = ["General"];
        var l = w.readConfig("launchers", "");
        if (l && l.length) pinned = l;
    });
    p.remove();
});
if (pinned === null) pinned = [@LAUNCHERS@];
if (typeof pinned === "string") pinned = pinned.split(",");
// ── Bottom dock ─────────────────────────────────────────────────
// Full width so auto-hide reveals it anywhere along the bottom edge (handy on
// ultrawides), tall for big icons; spacers keep the icons centred like a Mac dock.
var dock = new Panel("org.kde.panel");
dock.screen = mainScreen;
dock.location = "bottom";
dock.height = 72;
dock.floating = true;
dock.lengthMode = "fill";
dock.hiding = "autohide";
try { dock.opacity = "translucent"; } catch (e) {}

dock.addWidget("org.kde.plasma.panelspacer");

// Launchpad: the full-screen app grid
var launchpad = dock.addWidget("org.kde.plasma.kickerdash");
launchpad.currentConfigGroup = ["General"];
launchpad.writeConfig("icon", "view-app-grid");

var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", pinned);
tasks.writeConfig("showOnlyCurrentDesktop", false);
tasks.writeConfig("groupingStrategy", 1);
tasks.writeConfig("indicateAudioStreams", true);
tasks.writeConfig("fill", false);

dock.addWidget("org.kde.plasma.marginsseparator");
dock.addWidget("org.kde.plasma.trash");
dock.addWidget("org.kde.plasma.panelspacer");
