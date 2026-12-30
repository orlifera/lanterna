using Xunit;
using Lanterna.Core;

public class CoreTests
{
    [Fact] public void HowDark()
    {
        var s = new AppState { Strength = 0.4, FocusStrength = 0.7 };
        Assert.Equal(0.4, s.Dim("a.exe", false)); Assert.Equal(0.7, s.Dim("a.exe", true)); Assert.Equal(0.4, (s with { FollowFocus = false }).Dim("a.exe", true));
        Assert.Equal(0.4, (s with { FocusStrength = 0.2 }).Dim(null, true)); // a focus session never makes it lighter
        var k = s.Skip("A.exe", true); Assert.Equal(0, k.Dim("a.exe", true)); Assert.Equal(0.4, k.Dim("b.exe", false)); Assert.Empty(k.Skip("a.EXE", false).Skipped); Assert.Single(k.Skip("a.exe", true).Skipped);
        Assert.Equal(0, (s with { On = false }).Dim("b.exe", true)); Assert.Equal(0.9, (s with { Strength = 5 }).Dim("b.exe", false));
    }
    [Fact] public void FocusOfMensola()
    {
        var f = MensolaFocus.Parse("""{"data":{"focus":{"running":true,"endsAt":2000000,"left":5},"note":"x"},"other":1}""");
        Assert.True(f.Active(DateTimeOffset.FromUnixTimeSeconds(1999))); Assert.False(f.Active(DateTimeOffset.FromUnixTimeSeconds(2001)));
        foreach (var bad in new[] { "", "[]", "{}", """{"data":3}""", """{"data":{}}""", """{"data":{"focus":[]}}""", """{"data":{"focus":{"running":false,"endsAt":2000000}}}""", """{"data":{"focus":{"running":true,"endsAt":"x"}}}""" })
            Assert.False(MensolaFocus.Parse(bad).Active(DateTimeOffset.FromUnixTimeSeconds(1)), bad);
    }
    [Fact] public void WhichWindowStaysBright()
    {
        Assert.True(new Pane(1, "Notepad", false, 500, 400).Bright); Assert.False(new Pane(1, "Notepad", false, 40, 400).Bright);
        foreach (var c in new[] { "Progman", "WorkerW", "Shell_TrayWnd" }) Assert.False(new Pane(1, c, false, 1900, 1000).Bright, c);
    }
    [Fact] public void SheetsStayRightBehind()
    {
        nint[] l = [9, 5, 20, 21, 6]; var mine = new HashSet<nint> { 20, 21 };
        Assert.True(Pane.Right(l, 5, mine)); Assert.False(Pane.Right(l, 9, mine)); Assert.False(Pane.Right(l, 6, mine)); Assert.False(Pane.Right(l, 99, mine));
    }
    static string Temporary() => Directory.CreateTempSubdirectory().FullName;
    [Fact] public void SettingsAreKept()
    {
        var d = Temporary(); int told = 0; var s = new Store<AppState>(d); s.Changed += () => told++;
        s.Update(x => x with { On = false }); s.Update(x => x with { On = false }); Assert.Equal(1, told); Assert.False(new Store<AppState>(d).State.On);
        File.WriteAllText(Path.Combine(d, "state.json"), """{"strength":0.5}"""); Assert.Equal(0.5, new Store<AppState>(d).State.Strength); Assert.True(new Store<AppState>(d).State.On);
    }
    [Fact] public void ADamagedFileIsKept()
    {
        var d = Temporary(); var f = Path.Combine(d, "state.json"); File.WriteAllText(f, "oops");
        Assert.True(new Store<AppState>(d).State.On); Assert.Equal("oops", File.ReadAllText(f + ".damaged"));
    }
    [Fact] public void AFailedSaveIsTold()
    {
        var d = Temporary(); File.WriteAllText(Path.Combine(d, "x"), ""); string? m = null; var s = new Store<AppState>(Path.Combine(d, "x", "y")) { Problem = t => m = t };
        s.Update(x => x with { On = false }); Assert.NotNull(m); Assert.False(s.State.On);
    }
}
