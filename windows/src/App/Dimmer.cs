using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Windows.Controls;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Threading;
using Kit;
using Lanterna.Core;

namespace Lanterna;

/// One dark sheet per display, kept right behind the window in use.
sealed class Dimmer
{
    readonly Store<AppState> store; readonly string mensola; readonly Native.WinEventProc hear;
    readonly DispatcherTimer fader = new() { Interval = TimeSpan.FromMilliseconds(15) };
    List<HwndSource> sheets = []; nint under; double level, want; DateTime stamp; MensolaFocus focus; bool shown;
    /// The program in use, such as "notepad.exe", and its name for people.
    public (string File, string Name)? App { get; private set; }
    public bool Focusing => focus.Active(DateTimeOffset.Now);
    public event Action? AppChanged;

    public Dimmer(Store<AppState> store)
    {
        this.store = store; mensola = Host.Env("MENSOLA") ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Mensola", "state.json");
        fader.Tick += (_, _) => Step(); store.Changed += Update; hear = (_, _, _, _, _, _, _) => Update();
    }
    public void Start()
    {
        Build(); ReadFocus();
        // Windows says when another window comes to the front. The timer is for windows that change places without that.
        Native.SetWinEventHook(Native.EVENT_SYSTEM_FOREGROUND, Native.EVENT_SYSTEM_FOREGROUND, 0, hear, 0, 0, Native.WINEVENT_OUTOFCONTEXT);
        Native.SetWinEventHook(Native.EVENT_SYSTEM_MINIMIZESTART, Native.EVENT_SYSTEM_MINIMIZEEND, 0, hear, 0, 0, Native.WINEVENT_OUTOFCONTEXT);
        Microsoft.Win32.SystemEvents.DisplaySettingsChanged += (_, _) => fader.Dispatcher.BeginInvoke(Build);
        Host.Every(0.25, Update); Host.Every(3, ReadFocus);
    }
    void Build()
    {
        sheets.ForEach(s => s.Dispose()); level = 0; want = 0; under = 0; shown = false;
        sheets = Display.All().Select(d =>
        {
            var s = new HwndSource(new HwndSourceParameters("Lanterna")
            {
                WindowStyle = unchecked((int)Native.WS_POPUP), PositionX = d.Bounds.Left, PositionY = d.Bounds.Top, Width = d.Bounds.Width, Height = d.Bounds.Height,
                ExtendedWindowStyle = (int)(Native.WS_EX_LAYERED | Native.WS_EX_TRANSPARENT | Native.WS_EX_TOOLWINDOW | Native.WS_EX_NOACTIVATE),
            }) { RootVisual = new Border { Background = Brushes.Black } };
            Native.SetLayeredWindowAttributes(s.Handle, 0, 0, Native.LWA_ALPHA); return s;
        }).ToList();
        Update();
    }
    void ReadFocus()
    {
        var t = File.GetLastWriteTimeUtc(mensola); if (t == stamp) return;
        try { focus = File.Exists(mensola) ? MensolaFocus.Parse(File.ReadAllText(mensola)) : default; stamp = t; } catch (IOException) { } // being written: next time
    }
    public void Update()
    {
        var front = Native.GetForegroundWindow(); uint pid = Native.ProcessId(front); bool mine = pid == Environment.ProcessId;
        var pane = Look(front);
        if (front != 0 && !mine && pane.Bright) Remember(pid);
        var next = front == 0 || mine || !pane.Bright ? 0 : store.State.Dim(App?.File, Focusing);
        if (mine && shown) next = level > 0 ? store.State.Dim(App?.File, Focusing) : 0; // while the panel is open, show what the slider does
        if (next == 0 && level == 0 && want == 0) return;
        if (next > 0 && !mine && (!shown || front != under || !Pane.Right(Order(), front, sheets.Select(s => (nint)s.Handle).ToHashSet()))) Place(front, pane.Topmost);
        Fade(next);
    }
    void Place(nint front, bool topmost)
    {
        foreach (var s in sheets)
        {
            // After a window that is always on top, the sheet would be on top of everything too: it goes first among the normal ones.
            if (topmost) Native.SetWindowPos(s.Handle, Native.HWND_NOTOPMOST, 0, 0, 0, 0, Flags);
            Native.SetWindowPos(s.Handle, topmost ? Native.HWND_TOP : front, 0, 0, 0, 0, Flags);
        }
        under = front; shown = true;
    }
    const uint Flags = Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE | Native.SWP_SHOWWINDOW | Native.SWP_NOOWNERZORDER;

    void Remember(uint pid)
    {
        if (Native.ProgramOf(pid) is not { } path) { if (App != null) { App = null; AppChanged?.Invoke(); } return; }
        var file = Path.GetFileName(path).ToLowerInvariant(); if (file == App?.File) return;
        string? name = null; try { name = System.Diagnostics.FileVersionInfo.GetVersionInfo(path).FileDescription; } catch (IOException) { }
        App = (file, string.IsNullOrWhiteSpace(name) ? Path.GetFileNameWithoutExtension(path) : name.Trim()); AppChanged?.Invoke();
    }
    static Pane Look(nint h)
    {
        if (h == 0) return default;
        Native.GetWindowRect(h, out var r); return new(h, Native.ClassName(h), ((long)Native.GetWindowLongPtr(h, Native.GWL_EXSTYLE) & Native.WS_EX_TOPMOST) != 0, r.Width, r.Height);
    }
    /// Windows that can be seen, from the one in use down to the sheets.
    List<nint> Order()
    {
        var l = new List<nint>();
        for (nint h = under; h != 0 && l.Count <= sheets.Count + 1; h = Native.GetWindow(h, Native.GW_HWNDNEXT)) if (Native.IsWindowVisible(h) && !Native.IsCloaked(h)) l.Add(h);
        return l;
    }
    void Fade(double v) { if (v == want) return; want = v; if (Theme.Still) { level = v; Show(); } else fader.Start(); }
    void Step() { level = Math.Abs(want - level) < 0.03 ? want : level + (want - level) * 0.22; Show(); if (level == want) fader.Stop(); }
    void Show()
    {
        foreach (var s in sheets) Native.SetLayeredWindowAttributes(s.Handle, 0, (byte)Math.Round(level * 255), Native.LWA_ALPHA);
        if (level == 0) { sheets.ForEach(s => Native.ShowWindow(s.Handle, 0)); shown = false; under = 0; }
    }
    /// For the pictures.
    public void Sample() { App = ("winword.exe", "Word"); ReadFocus(); }
}
