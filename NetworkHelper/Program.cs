using System.ComponentModel;
using System.Diagnostics;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Text;
using Microsoft.Diagnostics.Tracing;
using Microsoft.Diagnostics.Tracing.Session;
using Microsoft.Win32;

/// <summary>
/// Writes the processes with the highest download and upload speed to the registry, for the network skin. The values
/// Download and Upload are "unix time|name|bytes per second|name|bytes per second|...", highest first.
/// </summary>
static class Program
{
    const string NAME = "RainmeterNetworkHelper";
    const string USAGE =
        "RainmeterNetworkHelper <path of the skin's ini file>\n    Runs until the skin is closed.\n\n" +
        "RainmeterNetworkHelper --allow\n    Lets the group Performance Log Users read the network events of Windows. " +
        "Run it once as administrator.\n\n" +
        "RainmeterNetworkHelper --disallow\n    Restores the default permissions.";

    const int TOP_PROCESS_COUNT = 10;  // the skin shows fewer, but it can leave some out
    // The speeds are averages of the last second. Updating them more often keeps them close to the time when the skin
    // reads them, and finds the names of processes that exit soon.
    const int INTERVAL_MS = 250;
    const int INTERVAL_COUNT = 4;
    const int SKIN_TIMEOUT_MS = 5000;  // the skin's window can be missing for a moment during a refresh
    // A lookup takes about 20 ms for processes of other users. Windows reuses process IDs, so names can't be kept forever.
    const int NAME_TIMEOUT_MS = 30000;

    static readonly Guid KernelNetworkProvider = new("7dd42a49-5329-4832-8dfd-43d979153a88");
    const ulong KEYWORDS = 0x10 | 0x20;  // IPv4, IPv6

    static readonly object bytesLock = new();
    static Dictionary<int, long> receivedBytes = new();
    static Dictionary<int, long> sentBytes = new();

    static readonly Dictionary<int, (string Name, long LastUsed)> processNames = new();

    record Interval(double Seconds, Dictionary<string, long> Received, Dictionary<string, long> Sent);

    static int Main(string[] args)
    {
        switch (args)
        {
            case ["--allow"]:
                return ChangePermissions(AllowPerformanceLogUsers, "The network skin can now show processes.");
            case ["--disallow"]:
                return ChangePermissions(RestoreDefaultPermissions, "Restored the default permissions.");
            case [var skinPath] when !skinPath.StartsWith('-'):
                Run(skinPath);
                return 0;
            default:
                ShowMessage(USAGE);
                return 1;
        }
    }

    static void Run(string skinPath)
    {
        using var mutex = new Mutex(true, NAME, out bool isFirstInstance);
        if (!isFirstInstance) return;

        // Volatile, so that it's never written to disk
        using RegistryKey key = Registry.CurrentUser.CreateSubKey(@"Software\" + NAME, true, RegistryOptions.Volatile);

        // Replaces the session of an instance that didn't exit normally
        using var session = new TraceEventSession(NAME);
        session.EnableProvider(KernelNetworkProvider, TraceEventLevel.Informational, KEYWORDS);
        session.Source.AllEvents += OnEvent;
        new Thread(() => session.Source.Process()) { IsBackground = true }.Start();

        var intervals = new Queue<Interval>();
        var stopwatch = Stopwatch.StartNew();
        var skinStopwatch = Stopwatch.StartNew();
        while (skinStopwatch.ElapsedMilliseconds < SKIN_TIMEOUT_MS)
        {
            Thread.Sleep(INTERVAL_MS);
            // Windows delivers the events only once per second by default
            session.Flush();

            intervals.Enqueue(TakeInterval(stopwatch.Elapsed.TotalSeconds));
            stopwatch.Restart();
            if (intervals.Count > INTERVAL_COUNT) intervals.Dequeue();

            double seconds = intervals.Sum(interval => interval.Seconds);
            key.SetValue("Download", FormatTopProcesses(intervals.SelectMany(interval => interval.Received), seconds));
            key.SetValue("Upload", FormatTopProcesses(intervals.SelectMany(interval => interval.Sent), seconds));

            // Rainmeter uses the path of the ini file as the window title
            if (FindWindow(null, skinPath) != 0) skinStopwatch.Restart();
        }
    }

    /// <summary>
    /// All these events start with: uint PID, uint size, destination address, source address.
    /// </summary>
    static void OnEvent(TraceEvent data)
    {
        bool isSent, isIPv6;
        switch ((int)data.ID)
        {
            case 10 or 42: (isSent, isIPv6) = (true, false); break;  // TCP, UDP
            case 11 or 43: (isSent, isIPv6) = (false, false); break;
            case 26 or 58: (isSent, isIPv6) = (true, true); break;
            case 27 or 59: (isSent, isIPv6) = (false, true); break;
            default: return;
        }
        int addressSize = isIPv6 ? 16 : 4;
        if (data.EventDataLength < 8 + 2 * addressSize) return;

        // Traffic inside the PC. It also covers localhost, both addresses are the same there.
        Span<byte> addresses = stackalloc byte[2 * addressSize];
        for (int i = 0; i < addresses.Length; i++)
        {
            addresses[i] = Marshal.ReadByte(data.DataStart, 8 + i);
        }
        if (addresses[..addressSize].SequenceEqual(addresses[addressSize..])) return;

        int pid = Marshal.ReadInt32(data.DataStart, 0);
        uint size = (uint)Marshal.ReadInt32(data.DataStart, 4);
        lock (bytesLock)
        {
            Dictionary<int, long> bytes = isSent ? sentBytes : receivedBytes;
            bytes[pid] = bytes.GetValueOrDefault(pid) + size;
        }
    }

    static Interval TakeInterval(double seconds)
    {
        Dictionary<int, long> received, sent;
        lock (bytesLock)
        {
            (received, receivedBytes) = (receivedBytes, new());
            (sent, sentBytes) = (sentBytes, new());
        }
        var interval = new Interval(seconds, SumByName(received), SumByName(sent));

        long oldestUse = Environment.TickCount64 - NAME_TIMEOUT_MS;
        foreach (int pid in processNames.Where(pair => pair.Value.LastUsed < oldestUse).Select(pair => pair.Key).ToList())
        {
            processNames.Remove(pid);
        }
        return interval;
    }

    static Dictionary<string, long> SumByName(Dictionary<int, long> bytes)
    {
        return bytes.GroupBy(pair => GetProcessName(pair.Key), pair => pair.Value)
            .ToDictionary(group => group.Key, group => group.Sum());
    }

    static string GetProcessName(int pid)
    {
        string name = processNames.TryGetValue(pid, out var cached) ? cached.Name : FindProcessName(pid);
        processNames[pid] = (name, Environment.TickCount64);
        return name;
    }

    static string FindProcessName(int pid)
    {
        try
        {
            using var process = Process.GetProcessById(pid);
            return process.ProcessName;
        }
        catch (Exception e) when (e is ArgumentException or InvalidOperationException)
        {
            return $"PID {pid} (exited)";
        }
    }

    static string FormatTopProcesses(IEnumerable<KeyValuePair<string, long>> bytes, double seconds)
    {
        var text = new StringBuilder(DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString(CultureInfo.InvariantCulture));
        var topProcesses = bytes
            .GroupBy(pair => pair.Key, pair => pair.Value)
            .Select(group => (Name: group.Key, Speed: group.Sum() / seconds))
            .OrderByDescending(process => process.Speed)
            .Take(TOP_PROCESS_COUNT);
        foreach (var (name, speed) in topProcesses)
        {
            text.Append(CultureInfo.InvariantCulture, $"|{name}|{speed:0}");
        }
        return text.ToString();
    }

    static uint AllowPerformanceLogUsers()
    {
        var group = new SecurityIdentifier(WellKnownSidType.BuiltinPerformanceLoggingUsersSid, null);
        byte[] sid = new byte[group.BinaryLength];
        group.GetBinaryForm(sid, 0);
        return EventAccessControl(KernelNetworkProvider, EVENT_SECURITY_ADD_DACL, sid, TRACELOG_GUID_ENABLE, true);
    }

    static uint RestoreDefaultPermissions()
    {
        return EventAccessRemove(KernelNetworkProvider);
    }

    static int ChangePermissions(Func<uint> change, string successMessage)
    {
        uint error = change();
        ShowMessage(error == 0 ? successMessage : new Win32Exception((int)error).Message);
        return (int)error;
    }

    static void ShowMessage(string text)
    {
        MessageBox(0, text, NAME, 0);
    }

    const uint EVENT_SECURITY_ADD_DACL = 2;
    const uint TRACELOG_GUID_ENABLE = 0x80;

    [DllImport("advapi32.dll")]
    static extern uint EventAccessControl(in Guid guid, uint operation, byte[] sid, uint rights,
        [MarshalAs(UnmanagedType.U1)] bool allowOrDeny);

    [DllImport("advapi32.dll")]
    static extern uint EventAccessRemove(in Guid guid);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern nint FindWindow(string? className, string windowName);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int MessageBox(nint window, string text, string caption, uint type);
}
