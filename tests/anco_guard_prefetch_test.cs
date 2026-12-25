using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using vnnhan00000;

public static class AncoGuardPrefetchTests
{
    private static int active, peak;
    private static readonly object Sync = new object();
    private static readonly Dictionary<string,int> Calls = new Dictionary<string,int>();

    private static void Require(bool condition, string name)
    {
        if (!condition) throw new Exception("FAIL: " + name);
        Console.WriteLine("PASS: " + name);
    }

    private static string Request(string id, int lane)
    {
        lock (Sync)
        {
            active++;
            peak = Math.Max(peak, active);
            Calls[id] = Calls.ContainsKey(id) ? Calls[id] + 1 : 1;
            if (lane < 0 || lane >= GuardedDetailWindow.MaxParallel) throw new Exception("invalid lane");
        }
        try
        {
            Thread.Sleep(id.EndsWith("0") ? 80 : 35);
            if (id == "FAIL") throw new TimeoutException("source unavailable");
            return "body:" + id;
        }
        finally { lock (Sync) active--; }
    }

    public static void Run()
    {
        Require(GuardedDetailWindow.WindowSize == 8 && GuardedDetailWindow.MaxParallel == 4, "bounded windows and lanes");
        var ids = Enumerable.Range(0, 8).Select(i => "item" + i).ToList();
        var slots = GuardedDetailWindow.Fetch(ids, Request);
        Require(slots.Count == 8 && ids.All(id => slots[id].Body == "body:" + id && slots[id].Error == null), "out-of-order completion preserves exact log identity");
        Require(ids.All(id => Calls[id] == 1), "exactly one source request for each ID");
        Require(peak >= 2 && peak <= 4 && active == 0, "parallel reads are bounded and finish before consumption");
        var withFailure = new List<string> { "before", "FAIL", "after" };
        var failed = GuardedDetailWindow.Fetch(withFailure, Request);
        Require(failed["FAIL"].Error is TimeoutException && failed["before"].Body == "body:before" && failed["after"].Body == "body:after", "failed read remains attached to exact ID, no retry or substitution");
        Require(Calls["FAIL"] == 1, "no silent retry");
        var one = Task.Run(() => GuardedDetailWindow.Fetch(Enumerable.Range(0,8).Select(i => "A"+i).ToList(), Request));
        var two = Task.Run(() => GuardedDetailWindow.Fetch(Enumerable.Range(0,8).Select(i => "B"+i).ToList(), Request));
        Task.WaitAll(one,two);
        Require(peak <= 4 && one.Result.Count == 8 && two.Result.Count == 8 && active == 0, "global concurrency cap across two simultaneous windows");
        Require(GuardedDetailWindow.Fetch(new List<string>(), Request).Count == 0, "zero non-delete logs causes no reads");
        bool oversize = false, duplicate = false;
        try { GuardedDetailWindow.Fetch(Enumerable.Range(0,9).Select(i => i.ToString()).ToList(), Request); } catch (ArgumentOutOfRangeException) { oversize = true; }
        try { GuardedDetailWindow.Fetch(new List<string>{"same","same"}, Request); } catch (ArgumentException) { duplicate = true; }
        Require(oversize && duplicate, "oversized or ambiguous batch fails closed");
    }
}
