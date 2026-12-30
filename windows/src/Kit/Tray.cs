using System;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Microsoft.Win32;
using Drawing = System.Drawing;
using Forms = System.Windows.Forms;

namespace Kit;

/// The icon next to the clock. It is a symbol from Segoe Fluent Icons, white on a dark taskbar and black on a light one.
public sealed class Tray : IDisposable
{
    readonly Forms.NotifyIcon icon = new();
    readonly System.Windows.Threading.Dispatcher dispatcher = System.Windows.Threading.Dispatcher.CurrentDispatcher;
    IntPtr handle; string glyph, text;

    public Tray(string glyph, string text, Action click, Func<Forms.ContextMenuStrip>? menu = null)
    {
        this.glyph = glyph; this.text = text; Draw(); icon.Visible = true;
        icon.MouseUp += (_, e) =>
        {
            if (e.Button == Forms.MouseButtons.Right && menu != null)
            {
                var m = menu(); Native.SetForegroundWindow(Messages.Handle); m.Show(Forms.Cursor.Position); // in front, so that a click elsewhere closes it
            }
            else if (e.Button is Forms.MouseButtons.Left or Forms.MouseButtons.Right) click();
        };
        SystemEvents.UserPreferenceChanged += Look; Application.Current.Exit += (_, _) => Dispose();
    }
    void Look(object s, UserPreferenceChangedEventArgs e) => dispatcher.BeginInvoke(Draw);
    public void Set(string glyph, string text) { if (glyph == this.glyph && text == this.text) return; this.glyph = glyph; this.text = text; Draw(); }

    void Draw()
    {
        int size = Math.Max(16, Forms.SystemInformation.SmallIconSize.Width) * 2;
        var t = Ui.Glyph(glyph, size * 0.92, new SolidColorBrush(Theme.DarkTaskbar ? Colors.White : Color.FromRgb(20, 20, 20)));
        t.Width = size; t.Height = size; t.TextAlignment = TextAlignment.Center;
        var png = Shot.Render(t, 1);
        using var s = new System.IO.MemoryStream(); var e = new PngBitmapEncoder(); e.Frames.Add(BitmapFrame.Create(png)); e.Save(s); s.Position = 0;
        if (Host.CustomData is { } d) System.IO.File.WriteAllBytes(System.IO.Path.Combine(d, "tray.png"), s.ToArray()); // for the tests
        using var b = new Drawing.Bitmap(s); var old = handle; handle = b.GetHicon();
        icon.Icon = Drawing.Icon.FromHandle(handle); icon.Text = text.Length > 63 ? text[..63] : text; if (old != IntPtr.Zero) Native.DestroyIcon(old);
    }
    /// A message in the corner of the screen.
    public void Say(string title, string body) => icon.ShowBalloonTip(5000, title, body, Forms.ToolTipIcon.None);
    public void Dispose() { SystemEvents.UserPreferenceChanged -= Look; icon.Visible = false; icon.Dispose(); if (handle != IntPtr.Zero) Native.DestroyIcon(handle); handle = IntPtr.Zero; }
}
