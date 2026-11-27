// Nova Shell layout: floating top bar (the dock is Nova Dock, see /etc/xdg/autostart/nova-dock.desktop).
var NOVA_WALLPAPER = "file:///usr/share/wallpapers/Nova/";

// Floating is set in /etc/xdg/plasmashellrc (Plasma 5.27 has no scripting property for it).

// ---------------------------------------------------------------- desktop
var ds = desktops();
for (var i = 0; i < ds.length; i++) {
    ds[i].wallpaperPlugin = "org.kde.image";
    ds[i].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    ds[i].writeConfig("Image", NOVA_WALLPAPER);
    ds[i].currentConfigGroup = ["General"];
    ds[i].writeConfig("showToolbox", false);
}

// ---------------------------------------------------------------- top bar
var top = new Panel;
top.location = "top";
top.height = 2 * Math.round(gridUnit * 1.6 / 2);

var launcher = top.addWidget("org.kde.plasma.kickoff");
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", "nova-logo");
launcher.writeConfig("favoritesPortedToKAstats", true);

top.addWidget("org.kde.plasma.pager");
top.addWidget("org.kde.plasma.panelspacer");

var clock = top.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateDisplayFormat", "BesideTime");
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "ddd d MMM");
clock.writeConfig("use24hFormat", 2);

top.addWidget("org.kde.plasma.panelspacer");
top.addWidget("org.kde.plasma.systemtray");

// The dock is the Nova Dock (Latte + org.nova.indicator), started from /etc/xdg/autostart.
