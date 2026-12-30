using System.Text.Json;

namespace Lanterna.Core;

public sealed record AppState
{
    public bool On { get; init; } = true;
    /// How dark the rest of the screen gets, from 0 to 1.
    public double Strength { get; init; } = 0.35;
    /// The same, during a focus session in Mensola.
    public double FocusStrength { get; init; } = 0.65;
    public bool FollowFocus { get; init; } = true;
    /// Program files, such as "photoshop.exe", that nothing is dimmed for.
    public List<string> Skipped { get; init; } = [];

    /// How dark it should be now. 0 is no dimming at all.
    public double Dim(string? app, bool focusing) =>
        !On || (app != null && Skips(app)) ? 0 : Math.Clamp(FollowFocus && focusing ? Math.Max(Strength, FocusStrength) : Strength, 0, 0.9);
    public bool Skips(string app) => Skipped.Contains(app, StringComparer.OrdinalIgnoreCase);
    public AppState Skip(string app, bool on) { var l = Skipped.Where(a => !a.Equals(app, StringComparison.OrdinalIgnoreCase)).ToList(); if (on) l.Add(app); return this with { Skipped = l }; }
}

/// The focus timer of Mensola, read from its settings file. Lanterna never writes there.
public readonly record struct MensolaFocus(bool Running, double EndsAt)
{
    public bool Active(DateTimeOffset now) => Running && now.ToUnixTimeMilliseconds() < EndsAt;
    public static MensolaFocus Parse(string json)
    {
        try
        {
            using var d = JsonDocument.Parse(json);
            if (d.RootElement.ValueKind != JsonValueKind.Object || !d.RootElement.TryGetProperty("data", out var data) || data.ValueKind != JsonValueKind.Object || !data.TryGetProperty("focus", out var f) || f.ValueKind != JsonValueKind.Object) return default;
            return new(f.TryGetProperty("running", out var r) && r.ValueKind == JsonValueKind.True, f.TryGetProperty("endsAt", out var e) && e.ValueKind == JsonValueKind.Number ? e.GetDouble() : 0);
        }
        catch (JsonException) { return default; }
    }
}

/// One window on the screen, in the order from front to back.
public readonly record struct Pane(nint Id, string Class, bool Topmost, int Width, int Height)
{
    /// The desktop, the taskbar and the Start menu are not windows to work in.
    static readonly HashSet<string> shell = ["Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "Windows.UI.Core.CoreWindow", "XamlExplorerHostIslandWindow", "TopLevelWindowForOverflowXamlIsland", "MultitaskingViewFrame", "ForegroundStaging"];
    /// Whether the rest is dimmed for it. Small things such as tooltips do not count.
    public bool Bright => !shell.Contains(Class) && Width >= 120 && Height >= 80;
    /// Whether the sheets already lie right under that window.
    public static bool Right(IReadOnlyList<nint> order, nint under, IReadOnlySet<nint> mine)
    {
        int k = order.ToList().IndexOf(under);
        return k >= 0 && mine.SetEquals(order.Skip(k + 1).Take(mine.Count));
    }
}
