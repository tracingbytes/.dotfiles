// Fedora Mac Plasma layout: a macOS-style menu bar on top and a floating dock at the bottom.
// Run by apply-plasma.sh through org.kde.PlasmaShell.evaluateScript.
// @LOGO@ and @LAUNCHERS@ are filled in by apply-plasma.sh.

// Start clean: remove every existing panel (desktop widgets are left alone).
panels().forEach(function (p) { p.remove(); });

// Both panels go on the primary screen (Plasma numbers the primary screen 0).
// apply-plasma.sh replaces @SCREEN@; set FEDORA_MAC_SCREEN to pick another one.
var mainScreen = @SCREEN@;

// ── Top menu bar ────────────────────────────────────────────────
var top = new Panel("org.kde.panel");
top.screen = mainScreen;
top.location = "top";
top.height = 28;
top.floating = false;
top.hiding = "none";
try { top.opacity = "translucent"; } catch (e) {}

// "Apple menu" equivalent: Kickoff with the Fedora Mac logo
var kickoff = top.addWidget("org.kde.plasma.kickoff");
kickoff.currentConfigGroup = ["General"];
kickoff.writeConfig("icon", "@LOGO@");
kickoff.writeConfig("favoritesDisplay", 0);
kickoff.currentConfigGroup = ["Shortcuts"];
kickoff.writeConfig("global", "Alt+F1");

top.addWidget("org.kde.plasma.appmenu");          // global menu, like the macOS menu bar
top.addWidget("org.kde.plasma.panelspacer");
top.addWidget("org.kde.plasma.systemtray");

var clock = top.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "ddd d MMM");
clock.writeConfig("dateDisplayFormat", "BesideTime");
clock.writeConfig("use24hFormat", 2);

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
tasks.writeConfig("launchers", [@LAUNCHERS@]);
tasks.writeConfig("showOnlyCurrentDesktop", false);
tasks.writeConfig("groupingStrategy", 1);
tasks.writeConfig("indicateAudioStreams", true);
tasks.writeConfig("fill", false);

dock.addWidget("org.kde.plasma.marginsseparator");
dock.addWidget("org.kde.plasma.trash");
dock.addWidget("org.kde.plasma.panelspacer");
