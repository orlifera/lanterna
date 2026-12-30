using System;
using System.Windows;
using System.Windows.Input;
using Kit;
using Lanterna.Core;

namespace Lanterna;

static class Program
{
    static Store<AppState> store = null!;
    static Dimmer dimmer = null!;
    static Flyout panel = null!;

    [STAThread]
    static int Main() => Host.Run("Lanterna", Start, () => panel.Show());

    static void Start()
    {
        store = new(Host.DataFolder) { Problem = m => Host.Log("could not save: " + m) }; dimmer = new(store);
        if (Host.Env("SNAPSHOT") is { } path) { dimmer.Sample(); Shot.Save(Content(), 340, path); return; }
        dimmer.Start(); panel = new Flyout(340, Content);
        var tray = new Tray(Lamp, Tip, panel.Toggle, faint: !store.State.On); store.Changed += () => tray.Set(Lamp, Tip, !store.State.On);
        if (!Messages.HotKey(Native.MOD_CONTROL | Native.MOD_ALT, Key.L, () => { store.Update(s => s with { On = !s.On }); if (panel.Open) panel.Rebuild(); })) Host.Log("Ctrl+Alt+L is taken by another program");
        if (Host.Env("PANEL") != null) panel.Show();
    }
    const string Lamp = "\uEA80";
    static string Tip => store.State.On ? "Lanterna, on" : "Lanterna, off";

    static UIElement Content()
    {
        var s = store.State;
        var dim = Ui.Slider("Dimming", s.Strength, 0.1, 0.9, Ui.Percent, v => store.Update(x => x with { Strength = v })); dim.IsEnabled = s.On;
        var focus = Ui.Slider(dimmer.Focusing ? "While focusing (now)" : "While focusing", s.FocusStrength, 0.1, 0.9, Ui.Percent, v => store.Update(x => x with { FocusStrength = v }));
        focus.IsEnabled = s.On; focus.Visibility = s.FollowFocus ? Visibility.Visible : Visibility.Collapsed;
        var all = Ui.Column(14,
            Ui.Between(Ui.Text("Lanterna", 20, bold: true), Ui.Text("Ctrl+Alt+L", 12, faint: true), Ui.Check("On", s.On, v => { store.Update(x => x with { On = v }); dim.IsEnabled = focus.IsEnabled = v; })),
            dim, Ui.Divider(),
            Ui.Check("Darker during a Mensola focus session", s.FollowFocus, v => { store.Update(x => x with { FollowFocus = v }); focus.Visibility = v ? Visibility.Visible : Visibility.Collapsed; }), focus,
            Ui.Divider());
        void Add(FrameworkElement e, double gap = 8) { e.Margin = new Thickness(0, gap, 0, 0); all.Children.Add(e); }
        if (dimmer.App is { } app) Add(Ui.Check($"Never dim while I use {app.Name}", s.Skips(app.File), v => store.Update(x => x.Skip(app.File, v))), 14);
        Add(Ui.Check("Open when I sign in", Startup.On, v => Startup.On = v)); Add(Ui.Between(Ui.Text(""), Ui.Button("Quit", Host.Quit)), 4);
        return all;
    }
}
